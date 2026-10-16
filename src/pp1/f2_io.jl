# Benchmark 2017 technology on S32: Make, Use and Import Detail aggregated with the approved
# classification. Products and industries keep separate axes; Used and Other stay separate rows.

struct S32Tables
    products::Vector{String}                 # the 32 S32 groups (product axis)
    industries::Vector{String}               # the 32 S32 groups (industry axis)
    U::Matrix{Float64}                       # products x industries, intermediate use (producers' prices)
    Imp::Matrix{Float64}                     # products x industries, imported intermediate use
    Make::Matrix{Float64}                    # industries x products
    special_use::Dict{String,Vector{Float64}}     # Used / Other rows over industries
    special_make::Dict{String,Vector{Float64}}    # Used / Other produced by industries
    final::Dict{String,Vector{Float64}}           # summary final-use code -> product vector
    final_imp::Dict{String,Vector{Float64}}       # imports by final-use column
    final_special::Dict{Tuple{String,String},Float64}   # (account, column) -> value
    compensation::Vector{Float64}            # V00100 by S32 industry
    maint_detail::Dict{String,Vector{Float64}}    # maintenance group -> industry vector (detail rows)
end

function cellnum(x, where)
    k, v, raw = classify_cell(x)
    k == :numeric && return v
    k == :blank && return 0.0
    error("benchmark cell '$raw' at $where is not numeric or blank: review before F2")
end

"""Aggregate a detail sheet to S32 along its rows and columns with `rowmap`/`colmap`."""
function aggregate_detail(s::IOSheet, rowmap, colmap, nr, nc)
    M = zeros(nr, nc)
    for r in s.rowcodes
        i = rowmap(r); i === nothing && continue
        for c in body_columns(s)
            j = colmap(c); j === nothing && continue
            M[i, j] += cellnum(cell(s, r, c), "$(s.entry)/$(s.sheet) $r $c")
        end
    end
    return M
end

function build_s32_tables(a::IOArchive, cls::S32Classification, cfg0, d2s, year::Int)
    io = cfg0["io"]; G = cls.groups; idx = Dict(g => i for (i, g) in enumerate(G))
    attr(code) = begin
        parent = haskey(cls.special_detail, code) ? cls.special_detail[code] : get(d2s, code, nothing)
        detail_attribution(cls, code, parent)
    end
    gi(code) = (g = attr(code); g === nothing ? error("unattributed detail code $code") : g in SPECIAL_ACCOUNTS ? nothing : idx[g])
    use = io_sheet(a, io["use_detail"], string(year); purpose = "f2_technology")
    mk = io_sheet(a, io["make_detail"], string(year); purpose = "f2_technology")
    imp = io_sheet(a, io["import_detail"], string(year); purpose = "f2_technology")
    n = length(G)
    U = aggregate_detail(use, gi, gi, n, n)
    Imp = aggregate_detail(imp, gi, gi, n, n)
    Make = aggregate_detail(mk, gi, gi, n, n)          # rows industries, columns products
    special_use = Dict(acc => zeros(n) for acc in SPECIAL_ACCOUNTS)
    for r in use.rowcodes
        g = attr(r); g in SPECIAL_ACCOUNTS || continue
        for c in body_columns(use)
            j = gi(c); j === nothing && continue
            special_use[g][j] += cellnum(cell(use, r, c), "use $r $c")
        end
    end
    special_make = Dict(acc => zeros(n) for acc in SPECIAL_ACCOUNTS)
    for r in mk.rowcodes
        i = gi(r); i === nothing && continue
        for c in body_columns(mk)
            g = attr(c); g in SPECIAL_ACCOUNTS || continue
            special_make[g][i] += cellnum(cell(mk, r, c), "make $r $c")
        end
    end
    final = Dict{String,Vector{Float64}}(); final_imp = Dict{String,Vector{Float64}}()
    final_special = Dict{Tuple{String,String},Float64}()
    for (sheet, store) in ((use, final), (imp, final_imp))
        for c in final_use_columns(sheet)
            sc = summary_final_use(c)
            v = get!(store, sc, zeros(n))
            for r in sheet.rowcodes
                g = attr(r)
                x = cellnum(cell(sheet, r, c), "$(sheet.entry) $r $c")
                if g in SPECIAL_ACCOUNTS
                    sheet === use && (final_special[(g, sc)] = get(final_special, (g, sc), 0.0) + x)
                else
                    v[idx[g]] += x
                end
            end
        end
    end
    vrow = findfirst(i -> !ismissing(use.m[i, 1]) && codestr(use.m[i, 1]) == "V00100", 1:size(use.m, 1))
    vrow === nothing && error("V00100 row not found in Use detail $year")
    comp = zeros(n)
    for c in body_columns(use)
        j = gi(c); j === nothing && continue
        comp[j] += cellnum(use.m[vrow, use.colindex[c]], "V00100 $c")
    end
    # Detail maintenance rows by S32 industry (for m and for the BMR hours proposal).
    maint = Dict{String,Vector{Float64}}()
    for r in use.rowcodes
        g = attr(r); g in ("BMR", "AVM", "EPM", "IMM") || continue
        v = get!(maint, g, zeros(n))
        for c in body_columns(use)
            j = gi(c); j === nothing && continue
            v[j] += cellnum(cell(use, r, c), "use $r $c")
        end
    end
    return S32Tables(G, G, U, Imp, Make, special_use, special_make, final, final_imp, final_special, comp, maint)
end

"""Detail compensation (V00100) of the detail industries mapped to `group` within a split parent."""
function detail_compensation(a::IOArchive, cls, cfg0, d2s, year, parent::String)
    use = io_sheet(a, cfg0["io"]["use_detail"], string(year); purpose = "f2_hours_bmr")
    vrow = findfirst(i -> !ismissing(use.m[i, 1]) && codestr(use.m[i, 1]) == "V00100", 1:size(use.m, 1))
    out = Dict{String,Float64}()
    for c in body_columns(use)
        get(d2s, c, nothing) == parent || continue
        g = detail_attribution(cls, c, parent)
        out[g] = get(out, g, 0.0) + cellnum(use.m[vrow, use.colindex[c]], "V00100 $c")
    end
    return out
end

"""Summary compensation (V001) of single summary industries in `year`."""
function summary_compensation(a::IOArchive, cfg0, year, codes)
    use = io_sheet(a, cfg0["io"]["use_summary"], string(year); purpose = "f2_hours_real_estate")
    vrow = findfirst(i -> !ismissing(use.m[i, 1]) && codestr(use.m[i, 1]) == "V001", 1:size(use.m, 1))
    return Dict(c => cellnum(use.m[vrow, use.colindex[c]], "V001 $c") for c in codes)
end
