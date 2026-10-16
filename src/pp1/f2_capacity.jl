# Capacity block of the 11 active sectors: utilization ceiling, opening capacities, kappa E+S and
# the paired d of par. 7, with the accounting comparators.

"""Monthly G.17 series (code -> year -> 12 values) for years in `years`."""
function g17_monthly(path, years)
    pat = r"^\"([^\"\n]+)\"\s+(\d{4})\s+(.+)$"
    data = Dict{String,Dict{Int,Vector{Float64}}}()
    for line in eachline(path)
        m = match(pat, line); m === nothing && continue
        y = parse(Int, m[2]); y in years || continue
        v = parse.(Float64, split(m[3]))
        length(v) == 12 || error("G.17 $(m[1]) $y has $(length(v)) months")
        get!(data, m[1], Dict{Int,Vector{Float64}}())[y] = v
    end
    return data
end

"""FA table values for `year` by line (millions of current dollars)."""
function fa_lines(path, year)
    data, _ = bea_api_rows(path)
    out = Dict{Int,Float64}(); desc = Dict{Int,String}()
    for r in data
        string(r["TimePeriod"]) == string(year) || continue
        string(get(r, "UNIT_MULT", "6")) == "6" || error("unexpected UNIT_MULT in $path")
        ln = parse(Int, string(r["LineNumber"]))
        out[ln] = parse_bea_number(r["DataValue"]); desc[ln] = String(r["LineDescription"])
    end
    return out, desc
end

function capacity_block(cfg0, f2cfg, g17cfg, srcs, srcs2, x::Dict{String,Float64})
    ccfg = f2cfg["capacity"]; years = (ccfg["first_year"] - 1):ccfg["last_year"]
    cap = g17_monthly(srcpath(srcs, "G17_CAPACITY"), years)
    util = g17_monthly(srcpath(srcs, "G17_UTILIZATION"), years)
    kcfg = f2cfg["capital"]; y = kcfg["year"]
    tab(id, yy) = fa_lines(srcpath(srcs2, id), yy)
    stock = [tab(id, y)[1] for id in kcfg["stock_tables"]]
    stock_prev = [tab(id, y - 1)[1] for id in kcfg["stock_tables"]]
    dep = [tab(id, y)[1] for id in kcfg["depreciation_tables"]]
    inv = [tab(id, y)[1] for id in kcfg["investment_tables"]]
    _, desc = tab(kcfg["stock_tables"][1], y)
    rows = Vector{Vector{Any}}(); pairs = Vector{Vector{Any}}(); out = Dict{String,Dict{String,Float64}}()
    for mt in g17cfg["match"]
        j = mt["s32"]; code = mt["g17"]
        ubar_by_year = Dict(yy => sum(util[code][yy]) / 12 / 100 for yy in ccfg["first_year"]:ccfg["last_year"])
        ubar = maximum(values(ubar_by_year)); peak = first(yy for yy in sort(collect(keys(ubar_by_year))) if ubar_by_year[yy] == ubar)
        i2017 = [cap[code][2017][m] * util[code][2017][m] / 100 for m in 1:12]
        scale = x[j] / (sum(i2017) / 12)
        C18 = scale * cap[code][2017][12]; C17 = scale * cap[code][2016][12]
        lines = kcfg["fa_lines"][j]
        sumv(t) = sum(t[l] for l in lines)
        K = sum(sumv(t) for t in stock); Kprev = sum(sumv(t) for t in stock_prev)
        J = sum(sumv(t) for t in inv); Dp = sum(sumv(t) for t in dep)
        J_E = sumv(inv[1]); J_S = sumv(inv[2])
        kappa0 = K / C18
        out[j] = Dict("ubar" => ubar, "C2018" => C18, "C2017" => C17, "x2017" => x[j], "K" => K, "J" => J,
                      "J_E" => J_E, "J_S" => J_S, "dep" => Dp, "kappa0" => kappa0, "Kprev" => Kprev, "peak" => Float64(peak))
        push!(rows, Any[j, code, join(lines, ";"), join([desc[l] for l in lines], ";"), x[j], ubar, peak,
                        C17, C18, C18 / C17 - 1, K, sumv(stock[1]), sumv(stock[2]), J, J_E, J_S, Dp, kappa0])
        for f in kcfg["kappa_factors"]
            kap = f * kappa0
            d = 1 - (C18 - J / kap) / C17
            acc_rate = Dp / Kprev                 # accounting depreciation / net stock at end of 2016
            acc_per_cap = Dp / C17                # accounting depreciation per unit of capacity in service
            push!(pairs, Any[j, f, kap, d, 0 <= d < 1 ? "in_domain" : "OUT_OF_DOMAIN", kap * d, acc_per_cap,
                             kap * d - acc_per_cap, acc_rate, d - acc_rate])
        end
    end
    return out, rows, pairs
end
