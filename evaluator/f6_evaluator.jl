# Evaluator of S32-PP2 (par. 8), fingerprinted in F5 and separate from the plan: no file under src/ includes it. It is
# loaded into the package module only after the plans of the F6 are written (Base.include(S32PP2, this file)), reads the F6
# tables, the approved F1 and F2 packages and the observed area data/observed/f0 (2015-2019). Descriptive only: no value it
# computes enters a plan.
# Prices: forecasts and plans are at the prices of their origin; the evaluator brings consumption to 2017 prices with the
# central deflators of F1 (src/pp1/f1_forecast.jl, price_ratio and at_prices, unchanged), and groups the units with the
# split shares of the last benchmark <= origin. Imports and capacity are compared at their own price bases, declared.

const OBSERVED_DIR = joinpath("data", "observed", "f0")

"""F1 deflator data extended to the observed years: nominal by unit from F1 (plan years) and from the observed area."""
function evaluator_data(repo, cls, ev)
    f1cfg = TOML.parsefile(joinpath(repo, "config", "f1.toml")); cfg0 = TOML.parsefile(joinpath(repo, "config", "f0.toml"))
    srcs = verify_sources(cfg0, TOML.parsefile(joinpath(repo, "config", "sources.toml")))
    oy = ev["observed_years"]; years = f1cfg["years"]["first"]:maximum(oy)
    units = forecast_units(cls, f1cfg)
    nominal = Dict{Tuple{String,Int},Float64}()
    for r in read_csv_dicts(joinpath(repo, "data", "plan", "f1", "nominal_by_unit.csv"))
        y = parse(Int, r["year"]); y < first(oy) && (nominal[(r["unit"], y)] = parse(Float64, r["value_million_usd"]))
    end
    obs = Dict((parse(Int, r["year"]), r["s32"], r["component"]) => r for r in read_csv_dicts(joinpath(repo, OBSERVED_DIR, "observed_consumption_s32.csv")))
    missing_units = Tuple{String,Int}[]
    for u in units, y in oy
        key = unit_row(u, f1cfg); r = obs[(y, key...)]
        v = r["value_under_P2_proposal"]
        isempty(v) ? push!(missing_units, (u.id, y)) : (nominal[(u.id, y)] = parse(Float64, v))
    end
    weights, _, _ = load_bridge(srcpath(srcs, "BEA_PCE_BRIDGE_SUMMARY"), units, years)
    price, _, _ = nipa_index(srcpath(srcs, f1cfg["deflators"]["households_price_table"]), years)
    gp, gdesc, _ = nipa_index(srcpath(srcs, f1cfg["deflators"]["government_price_table"]), years)
    gline = minimum(l for (l, dd) in gdesc if dd == f1cfg["deflators"]["government_price_line_description"])
    d = F1Data(years, units, nominal, weights, price, Dict(y => gp[(gline, y)] for y in years),
               Dict{Tuple{String,Int},Float64}(), Dict{Tuple{String,Int},Float64}())
    shares = Dict{Tuple{Int,String,String,String},Union{Missing,Float64}}()
    for r in read_csv_dicts(joinpath(repo, "data", "plan", "f1", "split_shares.csv"))
        shares[(parse(Int, r["benchmark"]), r["parent"], r["component"], r["s32"])] = r["share"] == "" ? missing : parse(Float64, r["share"])
    end
    return d, units, shares, f1cfg, Set(missing_units), srcs
end

"""Group values at 2017 prices of observed consumption in year t, grouped with the shares of the last benchmark <= origin."""
function observed_groups(d, units, shares, cls, f1cfg, t, origin, P, miss)
    any(u -> (u.id, t) in miss, units) && return nothing
    vals = Dict(u.id => at_prices(d, u, t, P, "central") for u in units)
    return assemble_groups(cls, units, vals, shares, f1cfg["years"]["benchmark"], origin, f1cfg)
end

"""Forecasts of origin r and horizon h at 2017 prices (unit values from F1 converted with the deflators of year r)."""
function forecast_groups(d, units, shares, cls, f1cfg, urows, r, h, P)
    byid = Dict(u.id => u for u in units)
    vals = Dict{String,Float64}()
    for x in urows
        (x["origin"] == string(r) && x["horizon"] == string(h)) || continue
        u = byid[x["unit"]]; v = parse(Float64, x["forecast"])
        vals[u.id] = v == 0 ? 0.0 : v * price_ratio(d, u, r, P, "central")
    end
    length(vals) == length(units) || error("forecasts of origin $r horizon $h incomplete")
    return assemble_groups(cls, units, vals, shares, f1cfg["years"]["benchmark"], r, f1cfg)
end

"""Read a file of S32-PP1 at the pinned commit (comparison only), with its fingerprint."""
function pp1_file(repo, ev_pr, rel)
    b = ev_pr["bridge"]
    txt = read(`git -C $(normpath(joinpath(repo, b["pp1_repository"]))) show $(b["pp1_commit"]):$(rel)`, String)
    tmp = tempname() * ".csv"; write(tmp, txt); rows = read_csv_dicts(tmp); rm(tmp)
    return rows, bytes2hex(sha256(txt))
end

"""
Evaluation of the F6 tables in `f6dir` (plan_consumption, plan_aggregates, plan_imports, plan_capacity), written to `outdir`.
Returns the tables and the fingerprints of the comparison files of S32-PP1.
"""
function evaluate_f6(repo, f6dir, outdir)
    pr = load_prereg(repo); ev = pr["evaluator"]; P = ev["price_year"]; oy = ev["observed_years"]
    cls = load_classification(joinpath(repo, "config", "s32_classification.toml"))
    d, units, shares, f1cfg, miss, _ = evaluator_data(repo, cls, ev)
    num(s) = parse(Float64, s); rd(f) = read_csv_dicts(joinpath(f6dir, f))
    mkpath(outdir); W(f, h, r) = write_csv(joinpath(outdir, f), h, r)
    urows = read_csv_dicts(joinpath(repo, "data", "plan", "f1", "forecasts_R0_units.csv"))
    grows = read_csv_dicts(joinpath(repo, "data", "plan", "f1", "forecasts_R0.csv"))

    # 1. Forecast error by origin and horizon, targets in the observed years, 2017 prices.
    fe = Vector{Vector{Any}}(); wape = Vector{Vector{Any}}()
    for r in pr["origins"]["years"], h in f1cfg["years"]["horizons"]
        t = r + h; t in oy || continue
        og = observed_groups(d, units, shares, cls, f1cfg, t, r, P, miss)
        if og === nothing
            push!(wape, Any[r, h, t, missing, missing, missing, "non_valutabile_dato_osservato_mancante"]); continue
        end
        fg = forecast_groups(d, units, shares, cls, f1cfg, urows, r, h, P)
        se = 0.0; so = 0.0
        for k in sort(collect(keys(fg)))
            e = fg[k] - og[k]; se += abs(e); so += og[k]
            push!(fe, Any[r, h, t, k[1], k[2], fg[k], og[k], e, abs(e)])
        end
        push!(wape, Any[r, h, t, se, so, so > 0 ? se / so : missing, "valutato"])
    end
    W("forecast_error_by_origin_horizon.csv", ["origin", "horizon", "target", "s32", "component", "forecast_2017_prices", "observed_2017_prices",
                                               "error", "abs_error"], fe)
    W("forecast_wape_by_origin_horizon.csv", ["origin", "horizon", "target", "sum_abs_error", "sum_observed", "wape", "status"], wape)

    # 2. Applied years: planned consumption against observed, split into forecast error and gap from forecast (2017 prices).
    cons = rd("plan_consumption.csv"); ap = Vector{Vector{Any}}(); apt = Vector{Vector{Any}}()
    origin_price(r, h, g, comp) = sum((num(x["forecast_origin_prices"]) for x in grows if x["origin"] == string(r) && x["horizon"] == string(h) &&
                                      x["s32"] == g && x["component"] == comp); init = 0.0)
    for cfg in unique(x["configuration"] for x in cons), r in pr["origins"]["years"]
        t = r + 1; t in oy || continue
        rows = [x for x in cons if x["configuration"] == cfg && x["origin"] == string(r) && x["year"] == string(t)]
        isempty(rows) && continue
        og = observed_groups(d, units, shares, cls, f1cfg, t, r, P, miss); fg = forecast_groups(d, units, shares, cls, f1cfg, urows, r, 1, P)
        tot = Dict(k => 0.0 for k in ("chat", "c", "obs"))
        for x in rows, (comp, cc, hc) in (("households", "c_households", "chat_households"), ("government", "c_government", "chat_government"))
            g = x["s32"]; haskey(fg, (g, comp)) || continue
            chat0 = num(x[hc]); c0 = num(x[cc]); f0 = origin_price(r, 1, g, comp)
            factor = f0 > 0 ? fg[(g, comp)] / f0 : 1.0                       # implicit group deflator of the forecast
            chat = chat0 * factor; c = c0 * factor; o = og === nothing ? missing : og[(g, comp)]
            push!(ap, Any[cfg, r, t, g, comp, chat, c, o, ismissing(o) ? missing : chat - o, chat - c, ismissing(o) ? missing : c - o, factor])
            tot["chat"] += chat; tot["c"] += c; ismissing(o) || (tot["obs"] += o)
        end
        push!(apt, Any[cfg, r, t, tot["chat"], tot["c"], og === nothing ? missing : tot["obs"], og === nothing ? missing : tot["chat"] - tot["obs"],
                       tot["chat"] - tot["c"], og === nothing ? "non_valutabile_dato_osservato_mancante" : "valutato"])
    end
    W("applied_consumption.csv", ["configuration", "origin", "year", "s32", "component", "chat_2017_prices", "c_planned_2017_prices",
                                  "observed_2017_prices", "forecast_error_chat_minus_observed", "gap_from_forecast", "planned_minus_observed",
                                  "implicit_group_deflator"], ap)
    W("applied_consumption_totals.csv", ["configuration", "origin", "year", "chat", "c_planned", "observed", "forecast_error",
                                         "gap_from_forecast", "status"], apt)

    # 3. Hours: planned against observed and against H; unsupported share 1 - lambda.
    Hobs = Dict(parse(Int, r["year"]) => num(r["H_million_hours"]) for r in read_csv_dicts(joinpath(repo, OBSERVED_DIR, "observed_labor_supply_H.csv")))
    hr = Vector{Vector{Any}}()
    for x in rd("plan_aggregates.csv")
        r = parse(Int, x["origin"]); t = parse(Int, x["year"]); t == r + 1 || continue
        opt(k) = x[k] == "" ? missing : num(x[k])
        lam = opt("lambda"); lP = opt("lambda_P"); lR = opt("lambda_R"); hp = num(x["hours_million"]); H = num(x["H_million"])
        push!(hr, Any[x["configuration"], r, t, lam, ismissing(lam) ? missing : 1 - lam, lP, ismissing(lP) ? missing : 1 - lP, lR,
                      ismissing(lR) ? missing : 1 - lR, hp, H, get(Hobs, t, missing), hp / H,
                      haskey(Hobs, t) ? hp / Hobs[t] : missing, haskey(Hobs, t) ? H - Hobs[t] : missing])
    end
    W("applied_hours.csv", ["configuration", "origin", "year", "lambda", "unsupported_share", "lambda_P", "unsupported_share_P", "lambda_R",
                            "unsupported_share_R", "hours_planned", "H_plan", "H_observed",
                            "hours_over_H", "hours_over_H_observed", "H_plan_minus_observed"], hr)

    # 4. Imports: planned (origin prices) against observed published -F050 (current prices), by published key and in total.
    pub = Dict((parse(Int, r["year"]), r["item"], r["s32"]) => r for r in read_csv_dicts(joinpath(repo, OBSERVED_DIR, "observed_published_totals.csv")))
    keyof(g) = (ps = [p for p in keys(cls.split_detail) if g in split_groups(cls, p)]; isempty(ps) ? g : SPLIT_PREFIX * only(ps))
    im = Vector{Vector{Any}}(); imt = Vector{Vector{Any}}()
    impl = rd("plan_imports.csv")
    for cfg in unique(x["configuration"] for x in impl), r in pr["origins"]["years"]
        t = r + 1; t in oy || continue
        rows = [x for x in impl if x["configuration"] == cfg && x["origin"] == string(r) && x["year"] == string(t)]
        isempty(rows) && continue
        byk = Dict{String,Float64}()
        for x in rows; k = keyof(x["s32"]); byk[k] = get(byk, k, 0.0) + num(x["imports_m"]); end
        sp = 0.0; so = 0.0; nn = 0
        for k in sort(collect(keys(byk)))
            p = get(pub, (t, "imports_m", k), nothing)
            o = p === nothing || p["status"] != "pubblicato" ? missing : num(p["value_million_usd"])
            push!(im, Any[cfg, r, t, k, byk[k], o, ismissing(o) ? "osservato_non_numerico" : "confrontato"])
            sp += byk[k]; ismissing(o) ? (nn += 1) : (so += o)
        end
        push!(imt, Any[cfg, r, t, sp, so, nn, "prezzi dell'origine $(r) contro valori correnti $(t)"])
    end
    W("applied_imports.csv", ["configuration", "origin", "year", "published_key", "imports_planned", "imports_observed", "status"], im)
    W("applied_imports_totals.csv", ["configuration", "origin", "year", "planned_total", "observed_total_numeric_keys", "keys_not_numeric", "price_basis"], imt)

    # 5. Capacity: C left by the applied year against the observed raccordo of December of the same year (proxy against proxy).
    craw = Dict((parse(Int, r["year"]), r["s32"]) => num(r["C_december_million"]) for r in read_csv_dicts(joinpath(repo, OBSERVED_DIR, "observed_capacity_raccordo.csv")))
    cp = Vector{Vector{Any}}()
    for x in rd("plan_capacity.csv")
        r = parse(Int, x["origin"]); t = parse(Int, x["year"]); t == r + 1 || continue
        o = get(craw, (t, x["s32"]), missing)
        push!(cp, Any[x["configuration"], r, t, x["s32"], num(x["C_next"]), o, ismissing(o) ? missing : num(x["C_next"]) / o,
                      "piano ai prezzi $(r), raccordo ai prezzi $(t)"])
    end
    W("applied_capacity.csv", ["configuration", "origin", "year", "s32", "C_plan_end_of_year", "C_observed_raccordo_december", "ratio", "price_basis"], cp)

    # 6. 2018 and 2019 against the approved outcomes of S32-PP1 (different model and data, declared).
    pp = Vector{Vector{Any}}(); fps = Tuple{String,String}[]
    po, h1 = pp1_file(repo, pr, ev["pp1_files"][1]); pc, h2 = pp1_file(repo, pr, ev["pp1_files"][2]); ph, h3 = pp1_file(repo, pr, ev["pp1_files"][3])
    append!(fps, [(ev["pp1_files"][1], h1), (ev["pp1_files"][2], h2), (ev["pp1_files"][3], h3)])
    for t in ev["pp1_comparison_years"]
        o1 = only(x for x in po if x["configuration"] == "central" && x["year"] == string(t))
        c1 = sum(num(x["c_planned"]) for x in pc if x["configuration"] == "central" && x["year"] == string(t))
        hh = only(x for x in ph if x["configuration"] == "central" && x["year"] == string(t))
        mine = [x for x in apt if x[1] == "central" && x[3] == t]
        hm = [x for x in hr if x[1] == "central" && x[3] == t]
        push!(pp, Any[t, num(o1["objective_L1"]), isempty(hm) ? missing : hm[1][4], c1, isempty(mine) ? missing : mine[1][5],
                      num(hh["hours_planned_million"]), isempty(hm) ? missing : hm[1][10], "modelli e dati diversi: confronto descrittivo"])
    end
    W("comparison_S32PP1_2018_2019.csv", ["year", "lambda_S32PP1", "lambda_S32PP2_central", "consumption_planned_S32PP1_2017_prices",
                                          "consumption_planned_S32PP2_central_2017_prices", "hours_S32PP1", "hours_S32PP2_central", "note"], pp)
    return Dict("forecast_error" => fe, "wape" => wape, "applied" => apt, "hours" => hr, "imports" => imt, "capacity" => cp, "pp1" => pp,
                "pp1_fingerprints" => fps, "missing_observed_units" => sort(collect(miss)))
end
