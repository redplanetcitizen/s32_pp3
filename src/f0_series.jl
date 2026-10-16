# Series of the F0 package: consumption by component, gross-output price indices, December capacity (raccordo of
# S32-PP1 F2 applied to another year), labour supply H, and the year coverage of the F1 and F2 inputs.

"""Consumption by S32 product and component from the aggregated Use rows (value only if every column is complete)."""
function consumption_rows(use_agg, f0cfg)
    comp = f0cfg["components"]; out = Vector{Vector{Any}}()
    byk = Dict((r[1], r[2], r[3]) => r for r in use_agg)
    years = sort(unique(r[1] for r in use_agg)); prods = sort(unique(r[2] for r in use_agg))
    for y in years, p in prods, (cname, cols) in sort(collect(comp); by = first)
        rs = [get(byk, (y, p, c), nothing) for c in cols]
        rs = [r for r in rs if r !== nothing]
        isempty(rs) && continue
        nd = sum(r[8] for r in rs); nv = sum(r[9] for r in rs)
        val = nd == 0 ? sum(r[6] for r in rs) : missing
        p2 = nd == nv ? sum(r[6] for r in rs) : missing
        st = nd == 0 ? "completa" : nd == nv ? "puntini_P2_verificati" : "puntini_P2_non_verificati"
        push!(out, Any[y, p, cname, join(cols, ";"), val, st, nd, nv, p2])
    end
    return out
end
const CONS_HEADER = ["year", "s32", "component", "columns", "value_million_usd", "status", "n_dots", "n_dots_in_verified_lines",
                     "value_under_P2_proposal"]

"""GDP-by-Industry table rows by Summary code and year (units of the table: index 2017 = 100, or millions)."""
function gdpbi_series(path, years; to_millions = false)
    data, _ = bea_api_rows(path)
    out = Dict{Tuple{String,Int},Float64}()
    for r in data
        get(r, "Frequency", "A") == "A" || continue
        y = parse(Int, string(r["Year"])); y in years || continue
        v = parse_bea_number(r["DataValue"]); v === nothing && continue
        out[(String(r["Industry"]), y)] = to_millions ? 1000 * v : v
    end
    return out
end

"""
Capacity conversion factors P_j(t+1)/P_j(t) for the 11 capacity sectors, from the gross-output price indices of their
Summary industries, in three aggregations (card L-01, none adopted): Laspeyres with weights of t, Paasche with weights
of t+1, Fisher. Weights: nominal gross output (GDP by Industry table 15).
"""
function capacity_price_factors(cls, P, GO, origins)
    rows = Vector{Vector{Any}}()
    for j in [g for g in cls.groups if cls.capacity_active[g]], t in origins[1:end-1]
        codes = [s for (s, g) in cls.summary_group if g == j]
        miss = [c for c in codes for y in (t, t + 1) if !(haskey(P, (c, y)) && haskey(GO, (c, y)))]
        if !isempty(miss)
            push!(rows, Any[j, t, t + 1, join(sort(codes), ";"), missing, missing, missing, "mancante_L-01: " * join(unique(miss), ";")]); continue
        end
        las = sum(GO[(c, t)] * P[(c, t + 1)] / P[(c, t)] for c in codes) / sum(GO[(c, t)] for c in codes)
        paa = sum(GO[(c, t + 1)] for c in codes) / sum(GO[(c, t + 1)] * P[(c, t)] / P[(c, t + 1)] for c in codes)
        push!(rows, Any[j, t, t + 1, join(sort(codes), ";"), las, paa, sqrt(las * paa), "proposta_L-01_non_adottata"])
    end
    return rows
end

"""
December capacity of the 11 sectors with the raccordo of S32-PP1 F2 (src/pp1/f2_capacity.jl): scale = x_j(y) /
mean over the months of y of (G.17 capacity x utilization / 100); C(December y) = scale x G.17 capacity of December y.
x_j(y) is the Summary industry output of the Use table (card L-03; S32-PP1 used the 2017 Make Detail).
"""
function december_capacity(cls, g17cfg, cap, util, xs32::Dict{String,Float64}, y)
    rows = Vector{Vector{Any}}()
    for mt in g17cfg["match"]
        j = mt["s32"]; code = mt["g17"]
        if !(haskey(cap, code) && haskey(cap[code], y) && haskey(util, code) && haskey(util[code], y) && haskey(xs32, j))
            push!(rows, Any[y, j, code, missing, missing, missing, missing, missing, "mancante_P3"]); continue
        end
        I = sum(cap[code][y][m] * util[code][y][m] / 100 for m in 1:12) / 12
        scale = xs32[j] / I
        push!(rows, Any[y, j, code, xs32[j], I, scale, cap[code][y][12], scale * cap[code][y][12], "calcolata"])
    end
    return rows
end
const CAP_HEADER = ["year", "s32", "g17_series", "x_summary_million", "g17_output_index_mean", "scale", "g17_capacity_december",
                    "C_december_million", "status"]

const WEEK_MIDPOINTS = Dict("50-52" => 51.0, "48-49" => 48.5, "40-47" => 43.5, "27-39" => 33.0, "14-26" => 20.0, "1-13" => 7.0)

"""H_t (millions of hours) from the archived BLS transcription, as approved with L12 in S32-PP1 (pref5.jl, labor_supply)."""
function labor_supply_rows(path, years)
    rows = read_csv_dicts(path); num(s) = parse(Float64, s)
    get1(series, y) = only(num(r["value"]) for r in rows if r["series"] == series && r["year"] == string(y))
    out = Vector{Vector{Any}}()
    for y in years
        clf = get1("civilian_labor_force", y); h = get1("avg_weekly_hours_total_at_work_all_industries", y)
        w = Dict((r["series"], r["class"]) => num(r["value"]) for r in rows
                 if startswith(r["series"], "weeks_") && r["year"] == string(y) && r["edition"] == "first_publication")
        length(w) == 12 || error("weeks of $y incomplete")
        weeks = sum(v * WEEK_MIDPOINTS[k[2]] for (k, v) in w) / sum(values(w))
        push!(out, Any[y, clf, h, weeks, clf * h * weeks / 1000, clf * h * 52 / 1000])
    end
    return out
end
const H_HEADER = ["year", "civilian_labor_force_thousands", "avg_weekly_hours", "avg_weeks_worked", "H_million_hours",
                  "H_52_weeks_million_hours"]

"""Years present in an availability source (JSON API tables: TimePeriod or Year; workbooks: numeric sheet names)."""
function source_years(path)
    if endswith(path, ".json")
        data, _ = bea_api_rows(path)
        ys = Set{Int}()
        for r in data
            t = string(get(r, "TimePeriod", get(r, "Year", "")))
            m = match(r"^(\d{4})$", t); m === nothing || push!(ys, parse(Int, m[1]))
        end
        return sort(collect(ys))
    elseif endswith(path, ".xlsx")
        names = XLSX.sheetnames(XLSX.readxlsx(path))
        return sort([parse(Int, n) for n in names if occursin(r"^\d{4}$", n)])
    end
    return Int[]
end
