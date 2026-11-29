# F1 of S32-PP2 (par. 3 and 9): R0 forecasts by origin 2014-2018 and horizon 1-4, at origin prices, and the ex post
# evaluation of horizons 3 and 4 with the WAPE of S32-PP1, descriptive only (R0 is not reselected). No optimization.
# Reused unchanged from S32-PP1: forecast units, PCE bridge weights and price indices (pp1/f1_data.jl), deflators,
# R0 and group assembly (pp1/f1_forecast.jl, pp1/f1_rules.jl). New here: the nominal series read from the F0 package
# of S32-PP2 under card P2 as approved, condition (b) of L02 in the benchmark years, and the split shares (P2 (d)).

"""Split parents feeding group g: identical to parents_of in consumption.jl of S32-PP1 (not copied)."""
parents_of(cls, g) = sort([p for p in keys(cls.split_detail) if g in split_groups(cls, p)])

"""Verify a derived package against the output fingerprints of its manifest."""
function verify_outputs(repo, manifest_rel, key)
    m = TOML.parsefile(joinpath(repo, manifest_rel))
    # manifests written on Windows carry backslashes: "/" is valid on both systems
    bad = [o["path"] for o in m[key] if sha256_file(joinpath(repo, replace(o["path"], "\\" => "/"))) != o["sha256"]]
    isempty(bad) || error("$manifest_rel: outputs differ from the manifest: $(join(bad, ", "))")
    return m
end

"""Row of consumption_s32.csv (F0) that carries a forecast unit, with its component."""
function unit_row(u::Unit, f1cfg)
    u.component == "government" && return (f1cfg["series"]["government_group"], "government")
    u.id == f1cfg["series"]["pbsr_whole_unit"] && return ("PBSR", "households")
    startswith(u.id, "P") && length(u.codes) == 1 && u.id == "P" * u.codes[1] && return (SPLIT_PREFIX * u.codes[1], "households")
    return (u.id, "households")
end

"""
Condition (b) of L02 (card P2, approved): in the benchmark years every "..." Summary cell of the consumption columns must
have its Detail children all blank. The S32-PP1 reading (children blank in every benchmark, for "..." cells of any year)
is reported as well.
"""
function condition_b(a::IOArchive, cls, f1cfg, d2s)
    io = f1cfg["io"]; cols = vcat([f1cfg["series"]["households_column"]], f1cfg["series"]["government_columns"])
    rows = Vector{Vector{Any}}(); blank_in = Dict{Tuple{String,String},Vector{Bool}}()
    detail = Dict{Int,Any}()
    for b in f1cfg["years"]["benchmark"]
        su = io_sheet(a, io["use_summary"], string(b); purpose = "plan_f1_condition_b")
        de = io_sheet(a, io["use_detail"], string(b); purpose = "plan_f1_condition_b")
        detail[b] = de
        for p in su.rowcodes, c in cols
            kids = [d for d in de.rowcodes if get(d2s, d, nothing) == p]
            ks = [classify_cell(cell(de, d, c * "00")) for d in kids]
            any(k -> k[1] == :other, ks) && error("unexpected token in Detail $b $p $c")
            allblank = !isempty(kids) && all(k -> k[1] == :blank, ks)
            push!(get!(blank_in, (p, c), Bool[]), allblank)
            k = classify_cell(cell(su, p, c))[1]
            k == :dots && push!(rows, Any[b, p, c, length(kids), count(k -> k[1] == :numeric, ks), allblank])
        end
    end
    pp1 = Dict(k => length(v) == length(f1cfg["years"]["benchmark"]) && all(v) for (k, v) in blank_in)
    # Stricter reading of S32-PP1: every "..." consumption cell of any year against the children of all benchmarks.
    strict = Vector{Vector{Any}}()
    for y in f1cfg["years"]["first"]:f1cfg["years"]["last_read"]
        su = io_sheet(a, io["use_summary"], string(y); purpose = "plan_f1_condition_b")
        for p in su.rowcodes, c in cols
            classify_cell(cell(su, p, c))[1] == :dots && push!(strict, Any[y, p, c, get(pp1, (p, c), false)])
        end
    end
    return rows, pp1, detail, strict
end

"""Split shares of the benchmark Detail tables (P2 (d), rule L04-L06 of S32-PP1): (benchmark, parent, component, group)."""
function split_shares(cls, f1cfg, detail, d2s)
    shares = Dict{Tuple{Int,String,String,String},Union{Missing,Float64}}(); rows = Vector{Vector{Any}}()
    col = f1cfg["series"]["households_column"]
    for b in f1cfg["years"]["benchmark"], p in sort(collect(keys(cls.split_detail)))
        de = detail[b]
        kids = [d for d in de.rowcodes if get(d2s, d, nothing) == p]
        vals = Dict(g => 0.0 for g in split_groups(cls, p))
        for d in kids
            k, v, _ = classify_cell(cell(de, d, col * "00"))
            k == :dots && error("Detail $b $d $col: \"...\" in a split child, no approved rule")
            k == :numeric && (vals[detail_attribution(cls, d, p)] += v)
        end
        tot = sum(values(vals))
        for g in split_groups(cls, p)
            shares[(b, p, "households", g)] = tot > 0 ? vals[g] / tot : missing
            push!(rows, Any[b, p, "households", g, vals[g], tot, tot > 0 ? vals[g] / tot : missing, tot > 0 ? "quota" : "padre_nullo"])
        end
    end
    return shares, rows
end

function build_f1(; repo::AbstractString = REPO_ROOT)
    empty!(READ_LOG)
    started = now(UTC)
    cfg0 = TOML.parsefile(joinpath(repo, "config", "f0.toml"))
    f1cfg = TOML.parsefile(joinpath(repo, "config", "f1.toml"))
    srcs = verify_sources(cfg0, TOML.parsefile(joinpath(repo, "config", "sources.toml")))
    bad = [s["id"] for s in srcs if !(s["status"] in ("verified", "recorded_no_archive_manifest"))]
    isempty(bad) || error("sources not verified, F1 stopped: $(join(bad, ", "))")
    prov, _ = check_provenance(repo)
    sha256_file(joinpath(repo, f1cfg["rules"]["S"]["vendor_file"])) == f1cfg["rules"]["S"]["sha256"] || error("S15 file changed")
    m0 = verify_outputs(repo, "receipts/F0/manifest_F0.toml", "plan_outputs")
    cards = Dict(c["id"] => c for c in load_gaps(joinpath(repo, "config", "schede")))
    cards["P2"]["approvazione"]["approvata"] === true || error("card P2 not approved: F1 has no nominal series")
    cls = load_classification(joinpath(repo, "config", "s32_classification.toml"))
    ycfg = f1cfg["years"]; years = ycfg["first"]:ycfg["last_read"]
    outdir = joinpath(repo, "data", "plan", "f1"); rm(outdir; force = true, recursive = true); mkpath(outdir)
    W(f, h, r) = write_csv(joinpath(outdir, f), h, r)
    f0plan = joinpath(repo, cfg0["areas"]["plan"])

    # Nominal series by unit: P2 (a) value from F0; (b) checked here in the benchmark years.
    units = forecast_units(cls, f1cfg)
    a = IOArchive(f1cfg["io"]["zip_source"], srcpath(srcs, f1cfg["io"]["zip_source"]))
    d2s, _ = detail_to_summary(a, f1cfg["io"]["use_detail"])
    brows, pp1b, detail, strict = condition_b(a, cls, f1cfg, d2s)
    W("condition_b_strict_reading.csv", ["year", "summary_code", "column", "children_blank_in_every_benchmark"], strict)
    W("condition_b_benchmarks.csv", ["benchmark", "summary_code", "column", "n_detail_children", "n_children_numeric", "children_all_blank"], brows)
    failing_b = [(r[1], r[2], r[3]) for r in brows if r[6] != true]
    cons = Dict((parse(Int, r["year"]), r["s32"], r["component"]) => r for r in read_csv_dicts(joinpath(f0plan, "consumption_s32.csv")))
    nominal = Dict{Tuple{String,Int},Float64}(); nrows = Vector{Vector{Any}}()
    for u in units, y in years
        key = unit_row(u, f1cfg)
        r = get(cons, (y, key...), nothing)
        r === nothing && error("unit $(u.id): no F0 row $(key) in $y")
        v = r["value_under_P2_proposal"]
        isempty(v) && error("unit $(u.id) $y: value missing after P2 (a): no approved rule fills it")
        cols = u.component == "households" ? [f1cfg["series"]["households_column"]] : f1cfg["series"]["government_columns"]
        y in ycfg["benchmark"] && any((y, cc, c) in failing_b for cc in u.codes for c in cols) &&
            error("unit $(u.id) $y: condition (b) of L02 fails")
        nominal[(u.id, y)] = parse(Float64, v)
        push!(nrows, Any[u.id, u.component, y, nominal[(u.id, y)], r["status"]])
    end
    W("nominal_by_unit.csv", ["unit", "component", "year", "value_million_usd", "f0_status"], nrows)
    shares, shrows = split_shares(cls, f1cfg, detail, d2s)
    W("split_shares.csv", ["benchmark", "parent", "component", "s32", "children_value", "parent_value", "share", "status"], shrows)

    # Deflator inputs of S32-PP1 (L08), years <= last origin.
    weights, purchasers, categories = load_bridge(srcpath(srcs, "BEA_PCE_BRIDGE_SUMMARY"), units, years)
    price, tdesc, _ = nipa_index(srcpath(srcs, f1cfg["deflators"]["households_price_table"]), years)
    gp, gdesc, _ = nipa_index(srcpath(srcs, f1cfg["deflators"]["government_price_table"]), years)
    gline = minimum(l for (l, dd) in gdesc if dd == f1cfg["deflators"]["government_price_line_description"])
    gov_price = Dict(y => gp[(gline, y)] for y in years)
    used = Set(l for w in values(weights) for (l, v) in w if v != 0)
    for l in used, y in years; haskey(price, (l, y)) || error("price index missing for NIPA line $l in $y"); end
    d = F1Data(years, units, nominal, weights, price, gov_price, Dict{Tuple{String,Int},Float64}(), Dict{Tuple{String,Int},Float64}())
    chk = [Any[u.id, y, nominal[(u.id, y)], sum(values(weights[(u.id, y)]); init = 0.0)] for u in units if u.component == "households" for y in years]
    W("deflator_weights_vs_use.csv", ["unit", "year", "use_f010_million_usd", "bridge_producers_value_million_usd"], chk)
    W("forecast_units.csv", ["unit", "component", "summary_codes", "s32_groups", "f0_row"],
      [Any[u.id, u.component, join(u.codes, ";"), join(u.groups, ";"), join(unit_row(u, f1cfg), "|")] for u in units])

    # Forecasts R0 by origin and horizon, at origin prices.
    rcfg = f1cfg["rules"]; bench = ycfg["benchmark"]
    frows = Vector{Vector{Any}}(); urows = Vector{Vector{Any}}()
    for r in ycfg["origins"], h in ycfg["horizons"]
        fc = Dict{String,Float64}()
        for u in units
            x = unit_forecasts(d, u, r, h, rcfg, "central"; rules = ["R0"])["R0"]
            fc[u.id] = x.forecast
            push!(urows, Any["R0", r, h, r + h, u.id, u.component, x.forecast, x.raw, x.fallback == "" ? "mediana_g3_g5_g10" : x.fallback])
        end
        g = assemble_groups(cls, units, fc, shares, bench, r, f1cfg)
        for k in sort(collect(keys(g)))
            push!(frows, Any["R0", r, h, r + h, k[1], k[2], g[k], last_benchmark(bench, r), "prezzi_$(r)"])
        end
    end
    W("forecasts_R0.csv", ["rule", "origin", "horizon", "target", "s32", "component", "forecast_origin_prices", "split_benchmark", "prices"], frows)
    W("forecasts_R0_units.csv", ["rule", "origin", "horizon", "target", "unit", "component", "forecast", "raw", "R0_branch"], urows)

    # Ex post evaluation (descriptive): pairs (r, h) with r + h <= last year of the plan area; forecast and observed on
    # the same base (prices of r, shares of the last benchmark <= r), as in S32-PP1.
    evrows = Vector{Vector{Any}}()
    for h in ycfg["horizons"], r in ycfg["validation_origin_first"]:(ycfg["last_read"] - h)
        obs = Dict(u.id => at_prices(d, u, r + h, r, "central") for u in units)
        og = assemble_groups(cls, units, obs, shares, bench, r, f1cfg)
        for rule in ("R0", rcfg["reference"])
            fc = Dict(u.id => unit_forecasts(d, u, r, h, rcfg, "central"; rules = [rule])[rule].forecast for u in units)
            fg = assemble_groups(cls, units, fc, shares, bench, r, f1cfg)
            for k in sort(collect(keys(fg)))
                e = fg[k] - og[k]
                push!(evrows, Any["central", rule, r, h, r + h, k[1], k[2], fg[k], og[k], e, abs(e)])
            end
        end
    end
    W("evaluation_series.csv", ["variant", "rule", "origin", "horizon", "target", "s32", "component", "forecast", "observed_same_base",
                                "error", "abs_error"], evrows)
    wrows = wape_table(evrows, ycfg["horizons"])
    W("evaluation_wape.csv", ["variant", "rule", "horizon", "n", "sum_abs_error", "sum_observed", "wape"], wrows)
    crow = Vector{Vector{Any}}()
    for t in ycfg["origins"], rule in ("R0", rcfg["reference"]), h in ycfg["horizons"]
        sel = [s for s in evrows if s[2] == rule && s[4] == h && s[5] <= t]
        num = sum((s[11] for s in sel); init = 0.0); den = sum((s[9] for s in sel); init = 0.0)
        push!(crow, Any[t, rule, h, length(unique(s[3] for s in sel)), num, den, den > 0 ? num / den : missing])
    end
    W("evaluation_wape_by_origin_cutoff.csv", ["origin_cutoff", "rule", "horizon", "n_origins", "sum_abs_error", "sum_observed", "wape"], crow)

    # Temporal wall.
    rl = [parse(Int, l["sheet"]) for l in READ_LOG if occursin(r"^\d{4}$", l["sheet"])]
    maximum(rl) <= ycfg["last_read"] || error("temporal wall: sheet $(maximum(rl)) read in F1")
    W("read_log.csv", ["source", "entry", "sheet", "purpose"], [Any[l["source"], l["entry"], l["sheet"], l["purpose"]] for l in READ_LOG])
    R = Dict{String,Any}("started_utc" => string(started), "finished_utc" => string(now(UTC)), "sources" => srcs, "prov" => prov,
                         "brows" => brows, "pp1b" => pp1b, "strict" => strict, "nrows" => nrows, "shrows" => shrows, "frows" => frows, "urows" => urows,
                         "evrows" => evrows, "wape" => wrows, "cutoff" => crow, "max_read" => maximum(rl), "f0_manifest" => m0)
    write_receipt_f1(repo, f1cfg, R)
    return R
end
