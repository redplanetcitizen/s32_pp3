# S32 aggregation of the BEA Summary tables (Use, Make, import matrix), keeping the source state of every cell.
# A "..." cell is never zero here (par. 3, card P2): an S32 value containing one stays missing; the value it would
# take under the P2 proposal is given apart, only where the published line total proves the "..." cells add nothing.
# Split Summary codes (23, 5412OP, 81) stay whole as SPLIT_<code> rows and columns (card P2).

const SPLIT_PREFIX = "SPLIT_"

"""S32 key of a Summary code: group, Used/Other, or SPLIT_<code>; an unattributed code stops the build."""
function s32_of(cls, code::AbstractString)
    a = summary_attribution(cls, code)
    a === nothing && error("unattributed Summary code $code")
    return a === :split ? SPLIT_PREFIX * code : String(a)
end
s32_keys(cls) = vcat(cls.groups, [SPLIT_PREFIX * p for p in sort(collect(keys(cls.split_detail)))], collect(SPECIAL_ACCOUNTS))

"""Row index of a total row identified by its label (column 2) after the last code row."""
function label_row(s::IOSheet, label::AbstractString)
    last = s.rowindex[s.rowcodes[end]]
    for i in last+1:size(s.m, 1)
        !ismissing(s.m[i, 2]) && strip(string(s.m[i, 2])) == label && return i
    end
    return nothing
end

const LINE_HEADER = ["table", "year", "axis", "code", "n_cells", "n_numeric", "n_dots", "numeric_sum", "published_total",
                     "published_kind", "difference", "tolerance", "holds"]

"""
Line totals against the numeric cells (evidence for P2). Use: columns, against "Total Intermediate" for industry
columns and "Total Industry Output" for final-use columns. Make: commodity columns against "Total Commodity
Output". Import matrix: commodity rows against -F050. Tolerance: half a unit per numeric cell plus half for the total.
"""
function line_checks(s::IOSheet, table::String, year::Int)
    rows = Vector{Vector{Any}}(); holds = Dict{String,Bool}()
    function check(axis, code, kinds, pub)
        any(k -> k[1] == :other, kinds) && error("unexpected token in $table $year $axis $code")
        nn = count(k -> k[1] == :numeric, kinds); nd = count(k -> k[1] == :dots, kinds)
        sm = sum((k[2] for k in kinds if k[1] == :numeric); init = 0.0)
        pk, pv, _ = pub
        tol = 0.5 * (nn + 1)
        ok = pk == :numeric && abs(sm - pv) <= tol
        holds[code] = ok
        push!(rows, Any[table, year, axis, code, length(kinds), nn, nd, sm, pk == :numeric ? pv : missing, string(pk),
                        pk == :numeric ? sm - pv : missing, tol, ok])
    end
    if table == "use"
        ti = label_row(s, "Total Intermediate"); to = label_row(s, "Total Industry Output")
        (ti === nothing || to === nothing) && error("Use $year: total rows not found")
        for c in vcat(body_columns(s), final_use_columns(s))
            r = is_final_use(c) ? to : ti
            check("column", c, [classify_cell(cell(s, p, c)) for p in s.rowcodes], classify_cell(s.m[r, s.colindex[c]]))
        end
    elseif table == "make"
        tc = label_row(s, "Total Commodity Output"); tc === nothing && error("Make $year: total row not found")
        for c in s.colcodes
            check("column", c, [classify_cell(cell(s, i, c)) for i in s.rowcodes], classify_cell(s.m[tc, s.colindex[c]]))
        end
    elseif table == "import"
        for p in s.rowcodes
            cells = [classify_cell(cell(s, p, c)) for c in s.colcodes if c != "F050" && !is_total(c)]
            k, v, raw = classify_cell(cell(s, p, "F050"))
            check("row", p, cells, k == :numeric ? (:numeric, -v, raw) : (k, v, raw))
        end
    end
    return rows, holds
end

"""
Aggregate one table to S32. Rows and columns of the body map through s32_of; final-use columns keep their code.
Each aggregate records numeric sum, counts, and the value under the P2 proposal (all its "..." cells in lines
whose published total holds).
"""
function aggregate_table(s::IOSheet, table::String, year::Int, cls, holds::Dict{String,Bool})
    acc = Dict{Tuple{String,String},Vector{Float64}}()       # [sum, n_num, n_dots, n_dots_verified, n_blank]
    cols = table == "make" ? s.colcodes : vcat(body_columns(s), final_use_columns(s))
    for r in s.rowcodes, c in cols
        k, v, _ = classify_cell(cell(s, r, c))
        k == :other && error("unexpected token in $table $year $r $c")
        rk = s32_of(cls, r); ck = (table != "make" && is_final_use(c)) ? c : s32_of(cls, c)
        a = get!(acc, (rk, ck), zeros(5))
        if k == :numeric
            a[1] += v; a[2] += 1
        elseif k == :dots
            a[3] += 1
            line = table == "import" ? r : c
            get(holds, line, false) && (a[4] += 1)
        else
            a[5] += 1
        end
    end
    out = Vector{Vector{Any}}()
    for ((rk, ck), a) in sort(collect(acc); by = first)
        nd = Int(a[3]); nv = Int(a[4])
        status = nd == 0 ? "completa" : nv == nd ? "puntini_P2_verificati" : "puntini_P2_non_verificati"
        push!(out, Any[year, rk, ck, nd == 0 ? a[1] : missing, status, a[1], Int(a[2]), nd, nv, Int(a[5]),
                       nd == nv ? a[1] : missing])
    end
    return out
end
const AGG_HEADER = ["year", "row_s32", "column", "value_million_usd", "status", "numeric_cells_sum", "n_numeric", "n_dots",
                    "n_dots_in_verified_lines", "n_blank", "value_under_P2_proposal"]

"""Published totals by S32 key: industry output (Use), commodity output (Make), imports (-F050 of the import matrix)."""
function published_totals(use::IOSheet, make::IOSheet, imp::IOSheet, year::Int, cls)
    rows = Vector{Vector{Any}}()
    add!(acc, key, kv) = (a = get!(acc, key, Any[0.0, 0, 0]); kv[1] == :numeric ? (a[1] += kv[2]; a[2] += 1) : (a[3] += 1))
    xo = Dict{String,Vector{Any}}(); to = label_row(use, "Total Industry Output")
    for c in body_columns(use); add!(xo, s32_of(cls, c), classify_cell(use.m[to, use.colindex[c]])); end
    qo = Dict{String,Vector{Any}}(); tc = label_row(make, "Total Commodity Output")
    for c in make.colcodes; add!(qo, s32_of(cls, c), classify_cell(make.m[tc, make.colindex[c]])); end
    mo = Dict{String,Vector{Any}}()
    for p in imp.rowcodes
        k, v, raw = classify_cell(cell(imp, p, "F050"))
        add!(mo, s32_of(cls, p), k == :numeric ? (:numeric, -v, raw) : (k, v, raw))
    end
    for (name, d) in (("industry_output_x", xo), ("commodity_output_q", qo), ("imports_m", mo)), (k, a) in sort(collect(d); by = first)
        push!(rows, Any[year, name, k, a[3] == 0 ? a[1] : missing, a[3] == 0 ? "pubblicato" : "totale_non_numerico_P2", a[2], a[3]])
    end
    return rows
end
const TOT_HEADER = ["year", "item", "s32", "value_million_usd", "status", "n_codes_numeric", "n_codes_not_numeric"]
