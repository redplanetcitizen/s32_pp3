# F5 of S32-PP2 (par. 9): preregistration. Planned runs with dependencies from config/f5_preregistrazione.toml, consistency
# with the approved F3 configuration, dry runs without any solve (every first-origin model built, guard refusing), the
# reference test of the informativeness rule of L3 on the toy, fingerprints of inputs, code and evaluator, the manifest and
# the draft of config/f6_autorizzazione.toml (approvata = false). The evaluator dry run on fictitious tables runs from
# scripts/build_f5.jl, outside the plan code. No optimization.

"""Sections that must be equal in the preregistration and in config/f3.toml (approved in F3)."""
function prereg_consistency(pr, f3cfg)
    rows = Vector{Vector{Any}}()
    for k in ("origins", "scale", "tolerances")
        push!(rows, Any[k, pr[k] == f3cfg[k]])
    end
    push!(rows, Any["solver.highs_options", pr["solver"]["highs_options"] == f3cfg["solver"]["highs_options"]])
    push!(rows, Any["solver.time_limit_seconds", pr["solver"]["time_limit_seconds"] == f3cfg["solver"]["time_limit_seconds"]])
    for c in f3cfg["configuration"]
        p = prereg_config(pr, c["id"])
        push!(rows, Any["configuration." * c["id"], all(k -> p[k] == c[k], ("mode", "W", "phi", "rho", "priority", "pairs", "levels"))])
    end
    push!(rows, Any["configurations_same_set", Set(c["id"] for c in pr["configuration"]) == Set(c["id"] for c in f3cfg["configuration"])])
    return rows
end

"""
Reference test of the informativeness rule (approval F4): toy cases T1, T6, T7 (non informative) and T3, T5, T6b
(informative), from the registered s* and the hand derivative of s* with respect to the anchor of L1 (config/f3_toy.toml).
"""
function l3_reference_test(repo)
    lv = read_csv_dicts(joinpath(repo, "data", "toy", "f3", "toy_levels.csv"))
    oc = Dict(r["case"] => parse(Float64, r["opening_capacity"]) for r in read_csv_dicts(joinpath(repo, "data", "toy", "f3", "toy_outcomes.csv")))
    z(c, l) = parse(Float64, only(r["objective"] for r in lv if r["case"] == c && r["level"] == l))
    # ds*/da (a: anchor of lambda; with c = c_hat * a binding): from the closed forms of the hand derivations.
    deriv = Dict("T1_ferma" => -8.0, "T6_finestra_2" => -8.0, "T7_riattivazione" => -8.0 / 9, "T3_catena_ferma" => -8.0 / oc["T3_catena_ferma"],
                 "T5_margine_minimo" => -7.0 / 8, "T6b_catena_finestra_2" => -8.0 / oc["T6b_catena_finestra_2"])
    expect = Dict("T1_ferma" => "non_informativo", "T6_finestra_2" => "non_informativo", "T7_riattivazione" => "non_informativo",
                  "T3_catena_ferma" => "informativo", "T5_margine_minimo" => "informativo", "T6b_catena_finestra_2" => "informativo")
    rows = Vector{Vector{Any}}()
    for c in sort(collect(keys(deriv)))
        s = z(c, "L3"); e = eps_keep(z(c, "L1"), Dict{String,Any}("epsilon_absolute" => 1e-9, "epsilon_relative" => 1e-7))
        s0, cl = l3_class(s, [(deriv[c], e)])
        push!(rows, Any[c, s, deriv[c], e, s0, cl, expect[c], cl == expect[c]])
    end
    return rows
end

"""Fictitious F6 tables for the evaluator dry run: c = c_hat, lambda = 1, quantities of the origin year (no plan, no solve)."""
function fictitious_f6_tables(repo, dir)
    mkpath(dir); num(s) = parse(Float64, s)
    fc = read_csv_dicts(joinpath(repo, "data", "plan", "f1", "forecasts_R0.csv"))
    vecs = read_csv_dicts(joinpath(repo, "data", "plan", "f2", "s32_vectors_by_origin.csv"))
    caps = read_csv_dicts(joinpath(repo, "data", "plan", "f2", "capacity_and_capital_by_origin.csv"))
    Hr = read_csv_dicts(joinpath(repo, "data", "plan", "f2", "labor_supply_H_by_origin.csv"))
    cons = Vector{Vector{Any}}(); agg = Vector{Vector{Any}}(); imp = Vector{Vector{Any}}(); cap = Vector{Vector{Any}}()
    for tau in 2014:2018, h in 1:2
        t = tau + h
        g = Dict{String,Vector{Float64}}()
        for r in fc
            (r["origin"] == string(tau) && r["horizon"] == string(h)) || continue
            v = get!(g, r["s32"], zeros(2)); v[r["component"] == "households" ? 1 : 2] += num(r["forecast_origin_prices"])
        end
        for (s, v) in sort(collect(g); by = first); push!(cons, Any["fittizia", tau, t, s, v[1], v[1], v[2], v[2], 0.0, 0.0]); end
        hours = sum(num(r["labor_intensity_l"]) / 1000 * num(r["industry_output_x"]) for r in vecs if r["origin"] == string(tau))
        H = num(only(r["H_forecast_million_hours"] for r in Hr if r["origin"] == string(tau) && r["horizon"] == string(h)))
        push!(agg, Any["fittizia", tau, t, "L4", 1.0, missing, missing, hours, H, hours / H, missing, missing, missing])
        for r in vecs; r["origin"] == string(tau) && push!(imp, Any["fittizia", tau, t, r["s32"], num(r["imports_m"]), num(r["commodity_output_q"]), num(r["industry_output_x"])]); end
        for r in caps; r["origin"] == string(tau) && push!(cap, Any["fittizia", tau, t, r["s32"], num(r["C_opening_tau_plus_1"]), 0.0, 0.0, num(r["C_opening_tau_plus_1"])]); end
    end
    write_csv(joinpath(dir, "plan_consumption.csv"), F6_HEADERS["plan_consumption"], cons)
    write_csv(joinpath(dir, "plan_aggregates.csv"), F6_HEADERS["plan_aggregates"], agg)
    write_csv(joinpath(dir, "plan_imports.csv"), F6_HEADERS["plan_imports"], imp)
    write_csv(joinpath(dir, "plan_capacity.csv"), F6_HEADERS["plan_capacity"], cap)
    return dir
end

"""
Variant priority (card P1): composition of the groups P by Summary product with the BEA labels, their weight in the forecast
consumption by origin and horizon, and the real instance of every origin built at all five levels without solving (opening
capacity after 2014: the structural placeholder of F3, never a plan input). Returns three tables.
"""
function priority_checks(repo, ctx, pr)
    cls = ctx[:cls]; P = Set(ctx[:cards]["P1"]["gruppi_P"]); num(s) = parse(Float64, s)
    cfg0 = TOML.parsefile(joinpath(repo, "config", "f0.toml"))
    srcs = verify_sources(cfg0, TOML.parsefile(joinpath(repo, "config", "sources.toml")))
    a = IOArchive("BEA_IO_MUI_ZIP", srcpath(srcs, "BEA_IO_MUI_ZIP"))
    u = io_sheet(a, IO_SUMMARY["use"], string(first(pr["origins"]["years"])); purpose = "plan_f5_priority_labels")
    comp = Vector{Vector{Any}}()
    for g in sort(collect(P)), (c, x) in sort(collect(cls.summary_group); by = first)
        x == g && push!(comp, Any[g, c, string(u.m[u.rowindex[c], 2])])
    end
    fc = read_csv_dicts(joinpath(repo, "data", "plan", "f1", "forecasts_R0.csv")); wts = Vector{Vector{Any}}()
    for tau in pr["origins"]["years"], h in 1:4
        rs = [r for r in fc if r["origin"] == string(tau) && r["horizon"] == string(h)]
        tot = sum(num(r["forecast_origin_prices"]) for r in rs)
        for g in sort(collect(P)), k in ("households", "government")
            v = sum((num(r["forecast_origin_prices"]) for r in rs if r["s32"] == g && r["component"] == k); init = 0.0)
            v > 0 && push!(wts, Any[tau, h, g, k, v, v / tot])
        end
        push!(wts, Any[tau, h, "P", "totale", sum((num(r["forecast_origin_prices"]) for r in rs if r["s32"] in P); init = 0.0),
                       sum((num(r["forecast_origin_prices"]) for r in rs if r["s32"] in P); init = 0.0) / tot])
    end
    ph = read_csv_dicts(joinpath(repo, "data", "plan", "f3", "structural_placeholder_capacity.csv"))
    jstar = [g for g in cls.groups if cls.capacity_active[g]]; chk = Vector{Vector{Any}}()
    for tau in pr["origins"]["years"]
        C = tau == first(pr["origins"]["years"]) ? nothing : [num(only(r["C_placeholder"] for r in ph if r["origin"] == string(tau) && r["s32"] == j)) for j in jstar]
        inst, o = assemble_window(ctx[:reader], cls, pr, "priority", tau; C)
        m, cons, v = build_window(inst, :L1a, o)
        nP = count(lab -> (sp = split(lab, "|"); (sp[end - 1], sp[end]) in inst.priority), first.(cons["V9lo"]))
        built = 0
        for l in levels_of(o)
            build_window(inst, l, o; anchors = Dict{Symbol,Float64}(:L1a => 0.9, :L1b => 0.8, :L2 => 50.0, :L3 => 0.01)); built += 1
        end
        push!(chk, Any[tau, sum(inst.xcons_P), sum(inst.xcons_R), maximum(abs.(inst.xcons_P .+ inst.xcons_R .- inst.xcons) ./ inst.xcons),
                       nP, length(cons["V9lo"]) - nP, built, tau == first(pr["origins"]["years"]) ? "capacita_raccordo_2014" : "segnaposto_strutturale"])
    end
    return comp, wts, chk
end

"""Plan side of F5: planned runs, consistency, dry runs without solve, reference test. Writes data/plan/f5."""
function build_f5_plan(; repo::AbstractString = REPO_ROOT)
    started = now(UTC); n0 = (length(F6_REGISTER), length(WINDOW_REGISTER), length(SOLVE_REGISTER))
    pr = load_prereg(repo); f3cfg = TOML.parsefile(joinpath(repo, "config", "f3.toml"))
    outdir = joinpath(repo, "data", "plan", "f5"); rm(outdir; force = true, recursive = true); mkpath(outdir)
    W(f, h, r) = write_csv(joinpath(outdir, f), h, r)
    runs = planned_runs(pr)
    W("planned_runs.csv", RUNS_HEADER, [Any[r[k] for k in RUNS_HEADER] for r in runs])
    ids = [r["run_id"] for r in runs]; pos = Dict(id => k for (k, id) in enumerate(ids))
    deps_ok = all(r -> r["depends_on"] == "" || (haskey(pos, r["depends_on"]) && pos[r["depends_on"]] < pos[r["run_id"]]), runs)
    bud = Dict(g => count(r -> r["group"] == g, runs) for g in unique(r["group"] for r in runs))
    W("budget.csv", ["group", "runs"], [Any[g, n] for (g, n) in sort(collect(bud); by = first)])
    cons = prereg_consistency(pr, f3cfg)
    W("consistency_with_f3.csv", ["section", "equal"], cons)

    # Dry runs: context without authorization, bridge model, every non-blocked configuration at the first origin, guard.
    ctx = f6_context(repo)
    ctx[:auth] === nothing || error("F5 dry run: an approved authorization exists")
    dry = Vector{Vector{Any}}()
    b = pr["bridge"]; inp, bprov = pp1_bridge_inputs(normpath(joinpath(repo, b["pp1_repository"])), b["pp1_commit"])
    lex = Dict{String,Any}("epsilon_absolute" => pr["tolerances"]["epsilon_absolute"], "epsilon_relative" => pr["tolerances"]["epsilon_relative"])
    ob = WindowOptions(; mode = :pp1, scale = pr["scale"]["money_divisor"], normalize_v9 = pr["scale"]["normalize_v9"], presolve = false, lex)
    wb = window_from_pp1(pp1_bridge_instance(inp, bprov, ctx[:cls], first(b["years"])); kind = :bridge)
    for l in levels_of(ob)
        m, _, _ = build_window(wb, l, ob; anchors = Dict{Symbol,Float64}(:L1 => 1.0, :L2 => 28.0))
        push!(dry, Any["bridge.$(first(b["years"])).$(l)", num_variables(m), sum(num_constraints(m, F, S) for (F, S) in list_of_constraint_types(m)), "costruito"])
    end
    for c in pr["configuration"]
        tau = first(pr["origins"]["years"])
        if !isempty(c["requires_cards"]) && !all(k -> haskey(ctx[:cards], k) && ctx[:cards][k]["approvazione"]["approvata"] === true, c["requires_cards"])
            push!(dry, Any["$(c["id"]).$(tau)", missing, missing, "non_valutabile_scheda_" * join(c["requires_cards"], "_")]); continue
        end
        inst, o = assemble_window(ctx[:reader], ctx[:cls], pr, c["id"], tau)
        for l in levels_of(o)
            m, _, _ = build_window(inst, l, o; anchors = Dict{Symbol,Float64}(:L1 => 0.9, :L1a => 0.9, :L1b => 0.8, :L2 => 50.0, :L3 => 0.01))
            push!(dry, Any["$(c["id"]).$(tau).$(l)", num_variables(m), sum(num_constraints(m, F, S) for (F, S) in list_of_constraint_types(m)), "costruito"])
        end
    end
    guard = try
        inst, o = assemble_window(ctx[:reader], ctx[:cls], pr, "central", first(pr["origins"]["years"]))
        m, _, _ = build_window(inst, :L1, o)
        f6_optimize!(m, "central.2014.L1", ctx); "NON_RIFIUTATA"
    catch e
        occursin("refused", sprint(showerror, e)) ? "rifiutata" : rethrow()
    end
    W("dry_run_models.csv", ["run", "variables", "constraints", "status"], dry)
    pcomp, pw, pchk = priority_checks(repo, ctx, pr)
    W("priority_groups.csv", ["group", "summary_code", "bea_label"], pcomp)
    W("priority_weights.csv", ["origin", "horizon", "group", "component", "forecast_origin_prices", "share_of_forecast_consumption"], pw)
    W("priority_instances.csv", ["origin", "x_cons_P_sum_Jstar", "x_cons_R_sum_Jstar", "max_relative_difference_P_plus_R_vs_F2",
                                 "V9_rows_lambda_P", "V9_rows_lambda_R", "levels_built", "opening_capacity"], pchk)
    ref = l3_reference_test(repo)
    W("l3_reference_test.csv", ["case", "s_star", "ds_da", "epsilon_L1", "s0", "class", "expected", "matches"], ref)
    (length(F6_REGISTER), length(WINDOW_REGISTER), length(SOLVE_REGISTER)) == n0 || error("F5 called the optimizer")
    return Dict{String,Any}("started_utc" => string(started), "runs" => runs, "deps_ok" => deps_ok, "budget" => bud, "consistency" => cons,
                            "dry" => dry, "guard" => guard, "ref" => ref, "bprov" => bprov, "ctx" => ctx,
                            "pcomp" => pcomp, "pw" => pw, "pchk" => pchk)
end

"""
Plan-side input files fixed by the preregistration (fingerprints in the manifest; the approval states of the cards are
excluded at run time). The files of the observed area read by the evaluator are fingerprinted by scripts/build_f5.jl.
"""
function prereg_inputs(repo)
    fs = ["config/f5_preregistrazione.toml", "config/f3.toml", "config/f2.toml", "config/f1.toml", "config/f0.toml", "config/f4.toml",
          "config/sources.toml", "config/s32_classification.toml", "config/g17_capacity.toml", "config/provenienza_S32PP1.toml",
          "receipts/F0/manifest_F0.toml", "receipts/F1/manifest_F1.toml", "receipts/F2/manifest_F2.toml", "receipts/F3/manifest_F3.toml",
          "receipts/F4/manifest_F4.toml"]
    append!(fs, PLAN_F3_ALLOWLIST)
    append!(fs, ["data/plan/f1/nominal_by_unit.csv", "data/plan/f1/split_shares.csv", "data/plan/f1/forecasts_R0_units.csv"])
    append!(fs, ["config/schede/" * f for f in sort(readdir(joinpath(repo, "config", "schede")))])
    return unique(fs)
end

"""Manifest, fingerprints, run record, receipt and draft authorization of F5. `ev`: evaluator side from scripts/build_f5.jl."""
function write_receipt_f5(repo, R, ev)
    rdir = joinpath(repo, "receipts", "F5"); mkpath(rdir)
    head, dirty = git_state(repo)
    files(dir, rel) = [(rel * "/" * f, filesize(joinpath(dir, f)), sha256_file(joinpath(dir, f))) for f in sort(readdir(dir))]
    plan = files(joinpath(repo, "data", "plan", "f5"), "data/plan/f5")
    evo = files(joinpath(repo, ev["outdir_rel"]), ev["outdir_rel"])
    inputs = vcat([(f, sha256_file(joinpath(repo, f))) for f in prereg_inputs(repo)], ev["observed_inputs"])
    code = [(f, sha256_file(joinpath(repo, f))) for f in code_files_f5(repo)]; cfp = code_fingerprint_f5(repo)
    write_csv(joinpath(rdir, "impronte_F5.csv"), ["kind", "path", "sha256"],
              vcat([Any["input", f, h] for (f, h) in inputs], [Any["bridge_input_S32PP1", p["file"], p["sha256"]] for p in R["bprov"]],
                   [Any["comparison_S32PP1", f, h] for (f, h) in ev["pp1_fingerprints"]], [Any["code", f, h] for (f, h) in code],
                   [Any["code_fingerprint", "codice (" * string(length(code)) * " file)", cfp]],
                   [Any["plan_output", f, h] for (f, _, h) in plan], [Any["evaluator_dry_run_output", f, h] for (f, _, h) in evo]))
    manifest = Dict{String,Any}("contract" => "S32-PP2", "phase" => "F5", "status" => "delivered_pending_approval", "built_utc" => R["finished_utc"],
        "git_head_at_build" => head, "git_uncommitted_code_changes_at_build" => String.(dirty), "lp_solves" => 0,
        "budget_total" => R["ctx"][:prereg]["budget"]["total"], "planned_runs" => length(R["runs"]),
        "inputs" => Dict(f => h for (f, h) in inputs), "code" => Dict(f => h for (f, h) in code), "code_fingerprint" => cfp,
        "bridge_inputs_S32PP1" => Dict(p["file"] => p["sha256"] for p in R["bprov"]),
        "comparison_files_S32PP1" => Dict(f => h for (f, h) in ev["pp1_fingerprints"]),
        "plan_outputs" => [Dict("path" => f, "bytes" => b, "sha256" => h) for (f, b, h) in plan],
        "evaluator_dry_run_outputs" => [Dict("path" => f, "bytes" => b, "sha256" => h) for (f, b, h) in evo])
    open(io -> TOML.print(io, manifest; sorted = true), joinpath(rdir, "manifest_F5.toml"), "w")
    msha = sha256_file(joinpath(rdir, "manifest_F5.toml"))
    vers, _ = manifest_versions(repo)
    open(io -> JSON.json(io, Dict("phase" => "F5", "started_utc" => R["started_utc"], "finished_utc" => R["finished_utc"], "git_head" => head,
        "git_uncommitted" => String.(dirty), "julia" => string(VERSION), "packages" => vers, "lp_solves" => 0, "code_fingerprint" => cfp,
        "manifest_sha256" => msha); pretty = true), joinpath(rdir, "registro_esecuzione_F5.json"), "w")
    auth = Dict{String,Any}("contratto" => "S32-PP2", "fase" => "F6", "approvata" => false, "committente" => "", "data" => "",
        "preregistration_manifest_sha256" => msha, "code_fingerprint" => cfp, "budget" => R["ctx"][:prereg]["budget"]["total"],
        "tentativi_per_esecuzione" => 1, "limite_secondi" => R["ctx"][:prereg]["solver"]["time_limit_seconds"],
        "nota" => "Bozza della F5: autorizza le 206 ottimizzazioni preregistrate solo se il committente la approva con una riga scritta da lui; " *
                  "il motore verifica l'impronta del manifest F5, l'impronta del codice e gli input preregistrati prima della prima ottimizzazione.")
    open(io -> (println(io, "# Bozza di autorizzazione della F6 (contratto S32-PP2), generata dalla F5: non approvata."); TOML.print(io, auth; sorted = true)),
         joinpath(repo, "config", "f6_autorizzazione.toml"), "w")
    write(joinpath(rdir, "ricevuta_F5.md"), receipt_text_f5(repo, R, ev, head, dirty, msha, cfp, length(inputs), length(code)))
    return msha, cfp
end
