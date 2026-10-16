# Series at origin prices, forecasts by unit, assembly into S32 groups, rolling-origin verification.

"""P_r / P_s for unit `u` (par. 6.6 and L08). `missing` when the unit has no weight in year s."""
function price_ratio(d::F1Data, u::Unit, s::Int, r::Int, variant::String)
    u.component == "government" && return d.gov_price[r] / d.gov_price[s]
    if variant == "central"
        w = d.weights[(u.id, s)]
        den = sum(values(w); init = 0.0)
        den == 0 && return missing
        return sum(v * d.price[(c, r)] / d.price[(c, s)] for (c, v) in w if v != 0) / den
    elseif variant == "sensitivity"
        ws = [(q, get(d.code_nominal, (q, s), 0.0)) for q in u.codes]
        den = sum((v for (_, v) in ws); init = 0.0)
        den == 0 && return missing
        return sum(v * d.sens_price[(q, r)] / d.sens_price[(q, s)] for (q, v) in ws if v != 0) / den
    end
    error("unknown deflator variant $variant")
end

"""Value of unit `u` in year s at prices of year r."""
function at_prices(d::F1Data, u::Unit, s::Int, r::Int, variant::String)
    n = d.nominal[(u.id, s)]
    n == 0 && return 0.0
    q = price_ratio(d, u, s, r, variant)
    ismissing(q) && error("unit $(u.id): nonzero value in $s without deflator weights")
    return n * q
end

"""History of `u` up to origin r at origin prices: reads only years <= r (temporal wall)."""
function history_at(d::F1Data, u::Unit, r::Int, variant::String)
    ys = first(d.years):r
    return ys, [at_prices(d, u, s, r, variant) for s in ys]
end

function unit_forecasts(d::F1Data, u::Unit, r::Int, h::Int, rcfg, variant::String; rules = RULES)
    ys, vals = history_at(d, u, r, variant)
    return Dict(rule => apply_rule(rule, ys, vals, h, rcfg) for rule in rules)
end

"""Share table of F0 (rule L04-L06): (benchmark, parent, component, group) -> share or missing."""
function load_shares(f0dir)
    out = Dict{Tuple{Int,String,String,String},Union{Missing,Float64}}()
    for r in read_csv_dicts(joinpath(f0dir, "split_benchmark_shares.csv"))
        out[(parse(Int, r["benchmark"]), r["parent"], r["component"], r["s32"])] =
            r["status"] == "share" ? parse(Float64, r["share"]) : missing
    end
    return out
end

last_benchmark(benchmarks, r) = maximum(b for b in benchmarks if b <= r)

"""
Group values from unit values (forecast or observed, same base). Split children take the share of
the last benchmark not after the origin; a missing share is admissible only with a zero parent.
"""
function assemble_groups(cls, units, vals::Dict{String,Float64}, shares, benchmarks, r, f1cfg)
    out = Dict{Tuple{String,String},Float64}()
    b = last_benchmark(benchmarks, r)
    byid = Dict(u.id => u for u in units)
    for g in cls.groups
        if haskey(byid, g) && byid[g].component == "households"
            out[(g, "households")] = vals[g]; continue
        end
        v = 0.0
        for p in parents_of(cls, g)
            pv = vals["P" * p]
            sh = shares[(b, p, "households", g)]
            if ismissing(sh)
                pv == 0 || error("share of $g in $p ($b) undefined but parent value $pv at origin $r")
            else
                v += sh * pv
            end
        end
        g == "PBSR" && (v += vals[f1cfg["series"]["pbsr_whole_unit"]])
        out[(g, "households")] = v
    end
    gg = f1cfg["series"]["government_group"]
    out[(gg, "government")] = vals[gg * "_PUB"]
    return out
end

"""Rolling-origin verification for one deflator variant (par. 5)."""
function run_verification(d::F1Data, cls, f1cfg, shares, benchmarks, variant)
    ycfg = f1cfg["years"]; rcfg = f1cfg["rules"]
    unit_rows = Vector{Vector{Any}}(); series_rows = Vector{Vector{Any}}()
    for h in ycfg["horizons"], r in ycfg["validation_origin_first"]:(ycfg["final_origin"] - h)
        fc = Dict(rule => Dict{String,Float64}() for rule in RULES)
        obs = Dict{String,Float64}()
        for u in d.units
            res = unit_forecasts(d, u, r, h, rcfg, variant)
            obs[u.id] = at_prices(d, u, r + h, r, variant)       # ex post, same base (prices of r)
            for rule in RULES
                x = res[rule]; fc[rule][u.id] = x.forecast
                push!(unit_rows, Any[variant, rule, r, h, r + h, u.id, x.forecast, x.raw, x.fallback, x.s_method, obs[u.id]])
            end
        end
        og = assemble_groups(cls, d.units, obs, shares, benchmarks, r, f1cfg)
        for rule in RULES
            fg = assemble_groups(cls, d.units, fc[rule], shares, benchmarks, r, f1cfg)
            for k in sort(collect(keys(fg)))
                e = fg[k] - og[k]
                push!(series_rows, Any[variant, rule, r, h, r + h, k[1], k[2], fg[k], og[k], e, abs(e)])
            end
        end
    end
    return unit_rows, series_rows
end

function wape_table(series_rows, horizons)
    acc = Dict{Tuple{String,String,Int},Vector{Float64}}()
    for r in series_rows
        a = get!(acc, (r[1], r[2], r[4]), [0.0, 0.0, 0.0])
        a[1] += r[11]; a[2] += r[9]; a[3] += 1
    end
    rows = Vector{Vector{Any}}()
    for (k, a) in sort(collect(acc); by = first)
        push!(rows, Any[k[1], k[2], k[3], Int(a[3]), a[1], a[2], a[2] > 0 ? a[1] / a[2] : missing])
    end
    return rows
end

function series_errors_and_wins(series_rows, tol)
    acc = Dict{Tuple{String,String,Int,String},Vector{Float64}}()
    for r in series_rows
        r[1] == "central" || continue
        a = get!(acc, (r[6], r[7], r[4], r[2]), [0.0, 0.0]); a[1] += r[11]; a[2] += r[9]
    end
    err_rows = [Any[k[1], k[2], k[3], k[4], a[1], a[2], a[2] > 0 ? a[1] / a[2] : missing] for (k, a) in sort(collect(acc); by = first)]
    wins = Dict(rule => 0 for rule in RULES); ties = 0; win_rows = Vector{Vector{Any}}()
    for key in unique((k[1], k[2], k[3]) for k in keys(acc))
        errs = Dict(rule => acc[(key..., rule)][1] for rule in RULES)
        best = minimum(values(errs))
        winners = sort([rule for rule in RULES if errs[rule] <= best + tol * max(abs(best), 1.0)])
        length(winners) > 1 && (ties += 1)
        for w in winners; wins[w] += 1; end
        push!(win_rows, Any[key[1], key[2], key[3], join(winners, ";"), [errs[rule] for rule in RULES]...])
    end
    return err_rows, win_rows, wins, ties
end

"""Final forecasts at the plan origins, at origin prices and at 2017 prices (par. 6.6)."""
function final_forecasts(d::F1Data, cls, f1cfg, shares, benchmarks, chosen)
    ycfg = f1cfg["years"]; rcfg = f1cfg["rules"]; base = ycfg["plan_price_year"]
    byid = Dict(u.id => u for u in d.units)
    rows = Vector{Vector{Any}}(); unit_rows = Vector{Vector{Any}}()
    for r in (ycfg["final_origin"], ycfg["update_origin"]), h in ycfg["horizons"]
        fc = Dict(rule => Dict{String,Float64}() for rule in RULES)
        fc17 = Dict(rule => Dict{String,Float64}() for rule in RULES)
        for u in d.units
            res = unit_forecasts(d, u, r, h, rcfg, "central")
            conv = r == base ? 1.0 : price_ratio(d, u, r, base, "central")    # P_2017 / P_2018, 2018 weights
            for rule in RULES
                x = res[rule]
                c17 = x.forecast == 0 ? 0.0 : (ismissing(conv) ? error("no conversion weights for $(u.id)") : x.forecast * conv)
                fc[rule][u.id] = x.forecast; fc17[rule][u.id] = c17
                push!(unit_rows, Any[rule, rule == chosen, r, h, r + h, u.id, x.forecast, c17, x.raw, x.fallback, x.s_method,
                                     r == base ? 1.0 : conv])
            end
        end
        for rule in RULES
            g0 = assemble_groups(cls, d.units, fc[rule], shares, benchmarks, r, f1cfg)
            g17 = assemble_groups(cls, d.units, fc17[rule], shares, benchmarks, r, f1cfg)
            for k in sort(collect(keys(g0)))
                push!(rows, Any[rule, rule == chosen, r, h, r + h, k[1], k[2], g0[k], g17[k], last_benchmark(benchmarks, r)])
            end
        end
    end
    return rows, unit_rows
end

"""Anomalous last-year jump flags (par. 4: flagged, not corrected), preregistered criterion."""
function jump_flags(d::F1Data, f1cfg)
    jc = f1cfg["jump_flag"]; rows = Vector{Vector{Any}}()
    for r in jc["origins"], u in d.units
        _, v = history_at(d, u, r, "central")
        nref = jc["reference_rates"]
        if length(v) < nref + 2 || any(x -> x <= 0, v[end-nref-1:end])
            push!(rows, Any[r, u.id, join(u.groups, ";"), missing, missing, missing, missing, "not_applicable_zero_or_short"]); continue
        end
        rates = [v[i] / v[i-1] - 1 for i in length(v)-nref:length(v)-1]
        x = v[end] / v[end-1] - 1
        m = median_of(rates); mad = median_of(abs.(rates .- m))
        scale = max(1.4826 * mad, jc["floor"])
        z = (x - m) / scale
        push!(rows, Any[r, u.id, join(u.groups, ";"), x, m, scale, z, abs(z) > jc["k"] ? "FLAGGED" : "not_flagged"])
    end
    return rows
end
