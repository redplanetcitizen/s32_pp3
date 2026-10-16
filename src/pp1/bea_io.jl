# Readers for the BEA I-O workbooks inside the archived ZIP. Cells keep their source state:
# numeric, "..." (BEA dots, meaning not stated in the file), blank (source note: "Selected data
# with zero values are not shown") or another token. Nothing is converted here.

"""Every (source, entry, sheet) read during a build: the input of the temporal-wall test."""
const READ_LOG = Vector{Dict{String,Any}}()

function log_read!(source, entry, sheet; purpose = "")
    push!(READ_LOG, Dict{String,Any}("source" => source, "entry" => entry, "sheet" => string(sheet), "purpose" => purpose))
end

function codestr(x)
    x isa Integer && return string(x)
    x isa AbstractFloat && isinteger(x) && return string(Int(x))
    return strip(string(x))
end

is_code(s::AbstractString) = occursin(r"^[0-9A-Za-z]+$", s)

"""Source state of a cell: (kind, value, raw). `kind` is :numeric, :dots, :blank or :other."""
function classify_cell(x)
    ismissing(x) && return (:blank, missing, "")
    x isa Bool && return (:other, missing, string(x))
    x isa Real && return (:numeric, Float64(x), string(x))
    s = strip(string(x))
    isempty(s) && return (:blank, missing, "")
    s == "..." && return (:dots, missing, s)
    return (:other, missing, s)
end

struct IOSheet
    entry::String
    sheet::String
    level::Symbol                 # :summary or :detail
    m::Matrix{Any}
    rowcodes::Vector{String}
    rowlabels::Vector{String}
    rowindex::Dict{String,Int}
    colcodes::Vector{String}
    colindex::Dict{String,Int}
    totalrow::Union{Int,Nothing}  # row holding column totals, if the table has one
end

const SUMMARY_HEADERS = ("Commodities/Industries", "Industries/Commodities", "Commodity / Industry")

function parse_io_sheet(m::Matrix{Any}, entry, sheet)
    nr, nc = size(m)
    h = findfirst(i -> !ismissing(m[i, 1]) && codestr(m[i, 1]) == "Code", 1:min(nr, 15))
    level = :detail
    first_data = h === nothing ? 0 : h + 1
    if h === nothing
        h = findfirst(i -> !ismissing(m[i, 2]) && strip(string(m[i, 2])) in SUMMARY_HEADERS, 1:min(nr, 15))
        h === nothing && error("header row not found in $entry / $sheet")
        level = :summary
        first_data = h + 2
    end
    colcodes = String[]; colindex = Dict{String,Int}()
    for j in 3:nc
        ismissing(m[h, j]) && continue
        c = codestr(m[h, j])
        is_code(c) || continue
        haskey(colindex, c) && error("duplicate column code $c in $entry / $sheet")
        push!(colcodes, c); colindex[c] = j
    end
    rowcodes = String[]; rowlabels = String[]; rowindex = Dict{String,Int}()
    for i in first_data:nr
        ismissing(m[i, 1]) && continue
        c = codestr(m[i, 1])
        (startswith(c, "T0") || startswith(c, "V00")) && break
        is_code(c) || continue
        haskey(rowindex, c) && error("duplicate row code $c in $entry / $sheet")
        push!(rowcodes, c); push!(rowlabels, ismissing(m[i, 2]) ? "" : strip(string(m[i, 2]))); rowindex[c] = i
    end
    totalrow = nothing
    for i in first_data:nr
        lab = ismissing(m[i, 2]) ? "" : strip(string(m[i, 2]))
        code = ismissing(m[i, 1]) ? "" : codestr(m[i, 1])
        if lab == "Total Industry Output" || code == "T008"
            totalrow = i; break
        end
    end
    return IOSheet(entry, string(sheet), level, m, rowcodes, rowlabels, rowindex, colcodes, colindex, totalrow)
end

cell(s::IOSheet, row::AbstractString, col::AbstractString) = s.m[s.rowindex[row], s.colindex[col]]
total_cell(s::IOSheet, col::AbstractString) = s.totalrow === nothing ? missing : s.m[s.totalrow, s.colindex[col]]

is_final_use(c::AbstractString) = occursin(r"^F\d", c)
is_total(c::AbstractString) = startswith(c, "T0")
"""Column codes that are industries (Use, Import) or commodities (Make): neither totals nor final uses."""
body_columns(s::IOSheet) = [c for c in s.colcodes if !is_final_use(c) && !is_total(c)]
final_use_columns(s::IOSheet) = [c for c in s.colcodes if is_final_use(c)]

"""Summary final-use code of a detail final-use code: F01000 -> F010, F06C00 -> F06C."""
summary_final_use(c::AbstractString) = length(c) == 6 && endswith(c, "00") ? c[1:4] : c

struct IOArchive
    source_id::String
    zr::ZipReader
    cache::Dict{String,Any}
end

IOArchive(source_id, path::AbstractString) = IOArchive(source_id, ZipReader(read(path)), Dict{String,Any}())

function workbook(a::IOArchive, entry::AbstractString)
    get!(a.cache, entry) do
        XLSX.readxlsx(IOBuffer(zip_readentry(a.zr, entry)))
    end
end

function io_sheet(a::IOArchive, entry::AbstractString, sheet; purpose = "")
    key = entry * "::" * string(sheet)
    haskey(a.cache, key) && return a.cache[key]
    log_read!(a.source_id, entry, sheet; purpose)
    wb = workbook(a, entry)
    s = parse_io_sheet(Matrix{Any}(XLSX.getdata(wb[string(sheet)])), entry, sheet)
    a.cache[key] = s
    return s
end

"""
Detail -> Summary concordance from the "NAICS Codes" sheet of a detail workbook.
Summary rows carry the code in column 2; detail rows carry it in column 4 (columns 1-3 empty).
"""
function detail_to_summary(a::IOArchive, entry::AbstractString)
    log_read!(a.source_id, entry, "NAICS Codes"; purpose = "detail_to_summary_concordance")
    m = Matrix{Any}(XLSX.getdata(workbook(a, entry)["NAICS Codes"]))
    d2s = Dict{String,String}(); labels = Dict{String,String}()
    current = nothing
    for i in 1:size(m, 1)
        if ismissing(m[i, 1]) && !ismissing(m[i, 2]) && !ismissing(m[i, 3]) && ismissing(m[i, 4])
            c = codestr(m[i, 2])
            is_code(c) && (current = c)
        elseif ismissing(m[i, 1]) && ismissing(m[i, 2]) && ismissing(m[i, 3]) && !ismissing(m[i, 4]) && !ismissing(m[i, 5])
            d = codestr(m[i, 4])
            is_code(d) || continue
            current === nothing && error("detail code $d before any summary code in $entry")
            haskey(d2s, d) && d2s[d] != current && error("detail code $d mapped to two summary codes")
            d2s[d] = current
            labels[d] = strip(string(m[i, 5]))
        end
    end
    return d2s, labels
end
