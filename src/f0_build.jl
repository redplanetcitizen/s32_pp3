# F0 of S32-PP2 (par. 3 and 9): data for the origins 2014-2018 in the plan area (years <= 2018 only) and observed data
# 2015-2019 for the evaluator in a separate area that the plan code must not read. No optimization, no parameter.
# Stops on an unverified source, a changed S32-PP1 file, an unattributed code, an unexpected cell token, or a plan
# read of a year after the last origin.

"""Files reused from S32-PP1 must match the fingerprints recorded at copy time."""
function check_provenance(repo)
    p = TOML.parsefile(joinpath(repo, "config", "provenienza_S32PP1.toml"))
    rows = Vector{Vector{Any}}()
    for f in p["file"]
        h = sha256_file(joinpath(repo, f["destinazione"]))
        ok = f["modifica"] == "nessuna" ? h == f["sha256_origine"] : true
        ok || error("file reused from S32-PP1 changed: $(f["destinazione"])")
        push!(rows, Any[f["origine"], f["destinazione"], f["sha256_origine"], h, f["modifica"], ok])
    end
    return rows, p["origine_commit"]
end

function build_f0(; repo::AbstractString = REPO_ROOT)
    empty!(READ_LOG)
    started = now(UTC)
    cfg = TOML.parsefile(joinpath(repo, "config", "f0.toml"))
    srcs = verify_sources(cfg, TOML.parsefile(joinpath(repo, "config", "sources.toml")))
    bad = [s["id"] for s in srcs if !(s["status"] in ("verified", "recorded_no_archive_manifest"))]
    isempty(bad) || error("sources not verified, F0 stopped: $(join(bad, ", "))")
    prov, origin_commit = check_provenance(repo)
    cls = load_classification(joinpath(repo, "config", "s32_classification.toml"))
    g17cfg = TOML.parsefile(joinpath(repo, "config", "g17_capacity.toml"))
    ycfg = cfg["years"]; last_plan = ycfg["plan_last"]; obs_years = ycfg["observed"]
    plan = joinpath(repo, cfg["areas"]["plan"]); obs = joinpath(repo, cfg["areas"]["observed"])
    for d in (plan, obs); rm(d; force = true, recursive = true); mkpath(d); end
    WP(f, h, r) = write_csv(joinpath(plan, f), h, r); WO(f, h, r) = write_csv(joinpath(obs, f), h, r)

    # Summary tables, 1997-2019: years <= last origin go to the plan area; 2015-2019 also to the observed area.
    a = IOArchive(cfg["io"]["zip_source"], srcpath(srcs, cfg["io"]["zip_source"]))
    io = cfg["io"]
    P = Dict(k => Vector{Vector{Any}}() for k in ("use", "make", "import", "lines", "totals"))
    O = Dict(k => Vector{Vector{Any}}() for k in ("use", "totals"))
    xs32 = Dict{Int,Dict{String,Float64}}()
    for y in ycfg["series_first"]:maximum(obs_years)
        purpose = y <= last_plan ? "plan" : "observed_only"
        sh = Dict(t => io_sheet(a, io[e], string(y); purpose) for (t, e) in (("use", "use_summary"), ("make", "make_summary"), ("import", "import_summary")))
        agg = Dict{String,Any}()
        for t in ("use", "make", "import")
            lr, holds = line_checks(sh[t], t, y)
            agg[t] = aggregate_table(sh[t], t, y, cls, holds)
            y <= last_plan && (append!(P[t], agg[t]); append!(P["lines"], lr))
        end
        tots = published_totals(sh["use"], sh["make"], sh["import"], y, cls)
        y <= last_plan && append!(P["totals"], tots)
        y in obs_years && (append!(O["use"], agg["use"]); append!(O["totals"], tots))
        xs32[y] = Dict(r[3] => r[4] for r in tots if r[2] == "industry_output_x" && !ismissing(r[4]))
    end
    WP("use_s32.csv", AGG_HEADER, P["use"]); WP("make_s32.csv", AGG_HEADER, P["make"]); WP("import_s32.csv", AGG_HEADER, P["import"])
    WP("line_checks.csv", LINE_HEADER, P["lines"]); WP("published_totals.csv", TOT_HEADER, P["totals"])
    cons_plan = consumption_rows(P["use"], cfg)
    WP("consumption_s32.csv", CONS_HEADER, cons_plan)
    cons_obs = consumption_rows(O["use"], cfg)
    WO("observed_consumption_s32.csv", CONS_HEADER, cons_obs)
    WO("observed_published_totals.csv", TOT_HEADER, O["totals"])

    # Gross-output price indices and nominal gross output (GDP by Industry 18 and 15), years <= last origin.
    pyears = ycfg["series_first"]:last_plan
    Pidx = gdpbi_series(srcpath(srcs, "GDPBI_T18_GO_PRICE"), pyears)
    GO = gdpbi_series(srcpath(srcs, "GDPBI_T15_GO"), pyears; to_millions = true)
    summary_codes = sort(collect(keys(cls.summary_group)) ∪ collect(keys(cls.split_detail)))
    WP("go_price_index_summary.csv", ["summary_code", "s32", "year", "price_index_2017_100", "gross_output_million"],
       [Any[c, s32_of(cls, c), y, get(Pidx, (c, y), missing), get(GO, (c, y), missing)] for c in summary_codes for y in pyears])
    factors = capacity_price_factors(cls, Pidx, GO, ycfg["origins"])
    WP("capacity_price_factors_proposals.csv", ["s32", "from_year", "to_year", "summary_codes", "laspeyres", "paasche", "fisher", "status"], factors)

    # Capacity: December 2014 for the plan (data of 2014 only); December 2015-2019 raccordo for the evaluator.
    cap = g17_monthly(srcpath(srcs, "G17_CAPACITY"), ycfg["capacity_opening"]:maximum(obs_years))
    util = g17_monthly(srcpath(srcs, "G17_UTILIZATION"), ycfg["capacity_opening"]:maximum(obs_years))
    cap14 = december_capacity(cls, g17cfg, cap, util, xs32[ycfg["capacity_opening"]], ycfg["capacity_opening"])
    WP("capacity_opening_december_2014.csv", CAP_HEADER, cap14)
    capobs = vcat([december_capacity(cls, g17cfg, cap, util, xs32[y], y) for y in obs_years]...)
    WO("observed_capacity_raccordo.csv", CAP_HEADER, capobs)

    # Labour supply H: plan 2011-2018, observed 2015-2019.
    hpath = srcpath(srcs, "BLS_CPS_L12")
    Hp = labor_supply_rows(hpath, ycfg["H_first"]:last_plan); Ho = labor_supply_rows(hpath, obs_years)
    WP("labor_supply_H.csv", H_HEADER, Hp); WO("observed_labor_supply_H.csv", H_HEADER, Ho)

    # Coverage of the inputs of F1 and F2 (no value extracted).
    avail = Vector{Vector{Any}}()
    area_of = Dict(x["id"] => get(x, "area", "") for x in TOML.parsefile(joinpath(repo, "config", "sources.toml"))["source"])
    for s in srcs
        area_of[s["id"]] == "availability" || continue
        ys = source_years(s["path"])
        need = collect(ycfg["series_first"]:last_plan)
        st = isempty(ys) ? "verificata_anni_da_leggere_in_F2" : all(y -> y in ys, need) ? "copre_$(ycfg["series_first"])_$(last_plan)" :
             "MANCANO_ANNI: " * join(setdiff(need, ys), ";")
        push!(avail, Any[s["id"], s["used_in_f0"], isempty(ys) ? missing : minimum(ys), isempty(ys) ? missing : maximum(ys), st])
    end
    WP("availability_F1_F2.csv", ["source", "role", "first_year", "last_year", "status"], avail)

    # What each origin may read (par. 3): only years <= origin.
    WP("inputs_by_origin.csv", ["origin", "input", "file", "years", "unit", "sources", "note"], inputs_by_origin(ycfg))

    # Temporal wall of the plan area.
    planreads = [parse(Int, l["sheet"]) for l in READ_LOG if l["purpose"] == "plan" && occursin(r"^\d{4}$", l["sheet"])]
    maximum(planreads) <= last_plan || error("temporal wall: plan read of $(maximum(planreads))")
    for f in readdir(plan)
        endswith(f, ".csv") || continue
        h, rows = read_csv(joinpath(plan, f))
        for col in ("year", "to_year")
            k = findfirst(==(col), h); k === nothing && continue
            maximum(parse(Int, r[k]) for r in rows) <= last_plan || error("temporal wall: $f has a year after $last_plan")
        end
    end
    WP("read_log.csv", ["source", "entry", "sheet", "purpose"], [Any[l["source"], l["entry"], l["sheet"], l["purpose"]] for l in READ_LOG])
    write(joinpath(obs, "LEGGIMI.md"), "# Area dei dati osservati (contratto S32-PP2, par. 9)\n\nDati osservati 2015–2019 per il valutatore. " *
          "Il codice del piano non legge questa cartella: le sue letture sono limitate a `data/plan`, anni non successivi all'origine.\n")
    cards = load_gaps(joinpath(repo, "config", "schede"))
    R = Dict{String,Any}("started_utc" => string(started), "finished_utc" => string(now(UTC)), "sources" => srcs, "provenance" => prov,
                         "origin_commit" => origin_commit, "lines" => P["lines"], "totals" => P["totals"], "use" => P["use"],
                         "make" => P["make"], "import" => P["import"], "cons" => cons_plan, "cons_obs" => cons_obs, "factors" => factors,
                         "cap14" => cap14, "capobs" => capobs, "H" => Hp, "Hobs" => Ho, "avail" => avail, "cards" => cards,
                         "max_plan_read" => maximum(planreads))
    write_receipt_f0(repo, cfg, R)
    return R
end

function inputs_by_origin(ycfg)
    rows = Vector{Vector{Any}}(); f = ycfg["series_first"]
    for t in ycfg["origins"]
        push!(rows, Any[t, "Use, Make, matrice import S32 dell'anno d'origine", "use_s32.csv; make_s32.csv; import_s32.csv", "$t", "milioni di dollari correnti",
                        "BEA_IO_MUI_ZIP", "celle \"...\" e codici suddivisi: scheda P2"])
        push!(rows, Any[t, "Serie dei consumi per prodotto e componente", "consumption_s32.csv", "$f-$t", "milioni di dollari correnti", "BEA_IO_MUI_ZIP", "scheda P2"])
        push!(rows, Any[t, "Importazioni, produzione per prodotto e per industria (s_bar*, B_est)", "published_totals.csv; import_s32.csv", "$f-$t",
                        "milioni di dollari correnti", "BEA_IO_MUI_ZIP", "totali pubblicati; celle: scheda P2"])
        push!(rows, Any[t, "Indici dei prezzi della produzione lorda per industria", "go_price_index_summary.csv", "$f-$t", "indice 2017 = 100",
                        "GDPBI_T18_GO_PRICE; GDPBI_T15_GO", "aggregazione a S32: scheda L-01"])
        push!(rows, Any[t, "Offerta di lavoro H", "labor_supply_H.csv", "$(ycfg["H_first"])-$t", "milioni di ore", "BLS_CPS_L12", "regola L12 di S32-PP1"])
        t == ycfg["capacity_opening"] ?
            push!(rows, Any[t, "Capacita d'apertura (dicembre $t)", "capacity_opening_december_2014.csv", "$t", "milioni di dollari correnti di produzione annua",
                            "G17_CAPACITY; G17_UTILIZATION; BEA_IO_MUI_ZIP", "raccordo di F2 di S32-PP1 con produzione Summary: scheda L-03"]) :
            push!(rows, Any[t, "Fattore di conversione della capacita P($t)/P($(t - 1))", "capacity_price_factors_proposals.csv", "$(t - 1)-$t", "rapporto",
                            "GDPBI_T18_GO_PRICE; GDPBI_T15_GO", "capacita lasciata dal piano precedente (par. 6); formula: scheda L-01"])
    end
    return rows
end
