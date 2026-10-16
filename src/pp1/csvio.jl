# Minimal CSV writer and reader. Values are written without thousands separators;
# a missing value is an empty field and is never written as zero.

fmtcell(::Missing) = ""
fmtcell(::Nothing) = ""
fmtcell(x::Bool) = x ? "true" : "false"
fmtcell(x::Integer) = string(x)
function fmtcell(x::AbstractFloat)
    isfinite(x) || error("non-finite value cannot be written: $x")
    return isinteger(x) && abs(x) < 1e15 ? string(Int64(x)) : string(x)
end
fmtcell(x) = string(x)

function csvquote(s::AbstractString)
    needs = occursin(',', s) || occursin('"', s) || occursin('\n', s) || occursin('\r', s)
    return needs ? "\"" * replace(s, "\"" => "\"\"") * "\"" : s
end

function write_csv(path::AbstractString, header::Vector{String}, rows)
    mkpath(dirname(path))
    open(path, "w") do io
        println(io, join(csvquote.(header), ","))
        for r in rows
            length(r) == length(header) || error("row width $(length(r)) != header width $(length(header)) in $path")
            println(io, join((csvquote(fmtcell(x)) for x in r), ","))
        end
    end
    return path
end

"""Parse a CSV written by `write_csv`. Returns (header, rows) with every field as String."""
function read_csv(path::AbstractString)
    text = read(path, String)
    records = Vector{Vector{String}}()
    field = IOBuffer(); rec = String[]; inq = false; i = firstindex(text)
    while i <= lastindex(text)
        c = text[i]
        if inq
            if c == '"'
                nxt = nextind(text, i)
                if nxt <= lastindex(text) && text[nxt] == '"'
                    write(field, '"'); i = nxt
                else
                    inq = false
                end
            else
                write(field, c)
            end
        elseif c == '"'
            inq = true
        elseif c == ','
            push!(rec, String(take!(field)))
        elseif c == '\n'
            push!(rec, String(take!(field))); push!(records, rec); rec = String[]
        elseif c != '\r'
            write(field, c)
        end
        i = nextind(text, i)
    end
    if position(field) > 0 || !isempty(rec)
        push!(rec, String(take!(field))); push!(records, rec)
    end
    isempty(records) && error("empty CSV: $path")
    return records[1], records[2:end]
end

"""Rows of a CSV as dictionaries keyed by column name."""
function read_csv_dicts(path::AbstractString)
    header, rows = read_csv(path)
    return [Dict(zip(header, r)) for r in rows]
end
