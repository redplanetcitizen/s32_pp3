# F6 executor of contract S32-PP3 (par. 7, 8, 9), written and fingerprinted in F5 with config/pp3/f6_preregistrazione.toml. It runs the
# preregistered solves in order: bridge test (a failure stops the F6), the eight rolling chains, the unit comparison, the pilot, the
# duals sample and the multiple optima; certification, outcomes by L1, dependencies, archive by outcome, the tables of the
# preregistration and the evaluator. Its first statement checks config/pp3/f6_autorizzazione.toml: without approvata = true it stops
# before any model is built. The solves go through pp3_level! (src/pp3_engine.jl) with the guard f6_begin_pp3!.

const PP3_PREREG = "config/pp3/f6_preregistrazione.toml"
const PP3_AUTH = "config/pp3/f6_autorizzazione.toml"
const PP3_SEAL = "# ===== SIGILLO DELLA F5: sotto questa riga, elenco delle esecuzioni e impronte generati dalla F5 ====="
const PP3_F6_TABLE_NAMES = ["esiti", "certificazioni", "prime10", "stato_esecuzioni", "consumo", "settori", "aggregati", "attribuzione", "round_L3",
    "prova_ponte", "confronto_unita", "pilota_esiti", "pilota_a", "pilota_b", "pilota_b_piano", "campione_duali", "ottimi_multipli",
    "inversioni_C2_C3", "valutatore_produzione", "valutatore_capacita_J0", "valutatore_investimento", "valutatore_C0_PP2"]
# Width of the rows that the executor writes in each table (checked in F5 against the columns of the preregistration).
const PP3_F6_TABLE_WIDTHS = Dict("esiti" => 10, "certificazioni" => 3 + length(PP3_CERT_HEADER), "prime10" => 7, "stato_esecuzioni" => 7, "consumo" => 12,
    "settori" => 14, "aggregati" => 13, "attribuzione" => 11, "round_L3" => 12, "prova_ponte" => 8, "confronto_unita" => 6, "pilota_esiti" => 9,
    "pilota_a" => 5, "pilota_b" => 5, "pilota_b_piano" => 13, "campione_duali" => 12, "ottimi_multipli" => 10, "inversioni_C2_C3" => 7,
    "valutatore_produzione" => length(EVAL_PROD_HEADER), "valutatore_capacita_J0" => length(EVAL_CAP_HEADER),
    "valutatore_investimento" => length(EVAL_PROD_HEADER), "valutatore_C0_PP2" => length(EVAL_C0_HEADER))

# ------------------------------------------------------------------------------------------------------------
# Planned runs (instruction 1): every solve that the F6 may execute, with its dependency, in execution order.

"""Levels of a chain origin: L1, L2, L3, L4 for the L3 of PP2 (C0); L1, L2, L3r1..L3r5, L4 for the lexicographic L3."""
pp3_levels(pr, c) = c["l3"] == "pp2" ? pr["sequence"]["levels_pp2"] : pr["sequence"]["levels_lex"]

function planned_runs_pp3(pr)
    runs = Vector{Dict{String,Any}}()
    lvl(l) = startswith(l, "L3r") ? ("L3", parse(Int, l[4:end])) : (l, 0)
    function add(id, group, cfg, origin, lev, units, dep, what)
        l, k = lvl(lev)
        push!(runs, Dict{String,Any}("run_id" => id, "group" => group, "configuration" => cfg, "origin" => origin, "level" => l, "round" => k,
                                     "units" => units, "max_solves" => 1, "depends_on" => dep, "what" => what))
    end
    O = pr["origins"]["years"]
    for tau in O, (i, l) in enumerate(pr["bridge"]["levels"])
        add("ponte.$(tau).$(l)", "prova_ponte", pr["bridge"]["configuration"], tau, l, "miliardi", i == 1 ? "" : "ponte.$(tau).$(pr["bridge"]["levels"][i - 1])",
            "C0 con la capacita d'apertura della catena centrale di PP2")
    end
    l4dep(id0, lv) = "L3r1" in lv ? "$(id0).L3_ultimo_round" : "$(id0).L3"
    seq(id0, lv, first_dep) = [(l, i == 1 ? first_dep : (l == "L4" ? l4dep(id0, lv) : "$(id0).$(lv[i - 1])")) for (i, l) in enumerate(lv)]
    for cid in pr["order"]["groups"]
        any(c -> c["id"] == cid, pr["configuration"]) || continue
        c = only(x for x in pr["configuration"] if x["id"] == cid); lv = pp3_levels(pr, c)
        for (k, tau) in enumerate(O)
            fd = k == 1 ? "prova_ponte" : "$(cid).$(O[k - 1]).ultimo_livello"
            for (l, dep) in seq("$(cid).$(tau)", lv, fd)
                add("$(cid).$(tau).$(l)", "catene", cid, tau, l, "miliardi", dep, "livello della catena")
            end
        end
    end
    u = pr["unit_comparison"]
    for cid in u["configurations"], tau in u["origins"]
        add("unita.$(cid).$(tau).$(u["level"])", "confronto_unita", cid, tau, u["level"], u["units"], "$(cid).$(tau).$(u["level"])",
            "stessa istanza in milioni, righe V9 non normalizzate")
    end
    pl = pr["pilot"]; lvb = only(x for x in pr["configuration"] if x["id"] == pl["base"])
    for tau in pl["origins"]
        for (l, dep) in seq("pilota.$(tau).r", pp3_levels(pr, lvb), "$(pl["base"]).$(tau).ultimo_livello")
            add("pilota.$(tau).r.$(l)", "pilota", pl["base"], tau, l, "miliardi", dep, "(r) riferimento diviso in dollari, 33 gruppi")
        end
        add("pilota.$(tau).a.L1", "pilota", pl["base"], tau, "L1", "miliardi; elettricita in TWh", "pilota.$(tau).r.L1", "(a) prezzo unico")
        for (l, dep) in seq("pilota.$(tau).b", pp3_levels(pr, lvb), "$(pl["base"]).$(tau).ultimo_livello")
            add("pilota.$(tau).b.$(l)", "pilota", pl["base"], tau, l, "miliardi; elettricita in TWh", dep, "(b) prezzi differenziati (scheda E1)")
        end
    end
    ds = pr["duals_sample"]
    for tau in ds["origins"], l in ds["levels"], par in ds["parameters"]
        add("duali.$(tau).$(l).$(par)", "campione_duali", ds["configuration"], tau, l, "miliardi", "$(ds["configuration"]).$(tau).$(l)",
            "perturbazione unilaterale di $(par), theta = $(ds["relative_step"])")
    end
    mo = pr["multiple_optima"]
    for tau in mo["origins"], k in 1:mo["sectors"], sense in ("min", "max")
        add("ottimi.$(tau).S$(k).$(sense)", "ottimi_multipli", mo["configuration"], tau, "ottimi", "miliardi", "$(mo["configuration"]).$(tau).ultimo_livello",
            "$(sense) di J del primo anno nel settore $(k) per J")
    end
    length(unique(r["run_id"] for r in runs)) == length(runs) || error("duplicate run ids")
    return runs
end
const PP3_RUNS_HEADER = ["run_id", "group", "configuration", "origin", "level", "round", "units", "max_solves", "depends_on", "what"]

"""Maximum solves by group of the planned runs, against the budget of the preregistration."""
function planned_budget_pp3(pr, runs)
    rows = Vector{Vector{Any}}()
    for g in ("prova_ponte", "catene", "confronto_unita", "pilota", "campione_duali", "ottimi_multipli")
        n = sum(r["max_solves"] for r in runs if r["group"] == g); push!(rows, Any[g, n, pr["budget"][g], n <= pr["budget"][g]])
    end
    n = sum(r["max_solves"] for r in runs); push!(rows, Any["totale", n, pr["budget"]["total"], n <= pr["budget"]["total"]])
    return rows
end

# ------------------------------------------------------------------------------------------------------------
# Fingerprints (instruction 5) and authorization (instruction 6).

"""Code files fixed by the preregistration: Project, Manifest, every .jl under src and scripts (tests excluded)."""
function code_files_pp3(repo)
    fs = ["Project.toml", "Manifest.toml"]
    for d in ("src", "scripts"), (root, _, files) in walkdir(joinpath(repo, d)), f in files
        endswith(f, ".jl") && push!(fs, replace(relpath(joinpath(root, f), repo), '\\' => '/'))
    end
    return sort(fs)
end

"""Configuration files fixed by the preregistration (the preregistration and the authorization excluded)."""
function config_files_pp3(repo)
    fs = ["config/f0.toml", "config/f2.toml", "config/sources.toml", "config/s32_classification.toml"]
    for d in ("config/pp3", "config/pp3/schede"), f in readdir(joinpath(repo, d))
        p = "$(d)/$(f)"; isfile(joinpath(repo, p)) && endswith(f, ".toml") && !(p in (PP3_PREREG, PP3_AUTH)) && push!(fs, p)
    end
    return sort(fs)
end

const PP3_PHASE_MANIFESTS = ["receipts/PP3/F0/manifest_F0.toml", "receipts/PP3/F1/manifest_F1.toml", "receipts/PP3/F2/manifest_F2.toml",
                             "receipts/PP3/F3/manifest_F3.toml", "receipts/PP3/F4/manifest_F4.toml"]

highs_runtime_version() = "$(HiGHS.Highs_versionMajor()).$(HiGHS.Highs_versionMinor()).$(HiGHS.Highs_versionPatch())"

function manifest_version(repo, pkg)
    m = TOML.parsefile(joinpath(repo, "Manifest.toml")); return only(m["deps"][pkg])["version"]
end

function fingerprints_pp3(repo, commit)
    Dict{String,Any}("code_commit" => commit, "manifest_toml_sha256" => sha256_file(joinpath(repo, "Manifest.toml")),
        "highs_runtime" => highs_runtime_version(), "highs_jl" => manifest_version(repo, "HiGHS"), "highs_jll" => manifest_version(repo, "HiGHS_jll"),
        "julia" => string(VERSION), "contract_sha256" => sha256_file(joinpath(repo, "contract", "S32_PP3_Contratto.md")),
        "note_sha256" => sha256_file(joinpath(repo, "contract", "S32_PP3_nota_interpretativa_01.md")),
        "phase_manifests" => Dict(f => sha256_file(joinpath(repo, f)) for f in PP3_PHASE_MANIFESTS),
        "configs" => Dict(f => sha256_file(joinpath(repo, f)) for f in config_files_pp3(repo)),
        "code" => Dict(f => sha256_file(joinpath(repo, f)) for f in code_files_pp3(repo)))
end

"""Every fingerprint of the sealed preregistration against the repository and the runtime; the list of differences."""
function check_fingerprints_pp3(repo, fp)
    bad = String[]
    sha256_file(joinpath(repo, "Manifest.toml")) == fp["manifest_toml_sha256"] || push!(bad, "Manifest.toml")
    highs_runtime_version() == fp["highs_runtime"] || push!(bad, "HiGHS $(highs_runtime_version()) invece di $(fp["highs_runtime"])")
    sha256_file(joinpath(repo, "contract", "S32_PP3_Contratto.md")) == fp["contract_sha256"] || push!(bad, "contratto")
    sha256_file(joinpath(repo, "contract", "S32_PP3_nota_interpretativa_01.md")) == fp["note_sha256"] || push!(bad, "nota n. 1")
    for k in ("phase_manifests", "configs", "code"), (f, h) in fp[k]
        (isfile(joinpath(repo, f)) && sha256_file(joinpath(repo, f)) == h) || push!(bad, f)
    end
    Set(keys(fp["code"])) == Set(code_files_pp3(repo)) || push!(bad, "insieme dei file di codice")
    return bad
end

"""
Authorization of the F6 (instruction 6). With approvata different from true it stops: it is the first statement of the executor, so no
model is built. Then the authorization must cite the sealed preregistration, and every fingerprint of the seal must hold.
"""
function pp3_f6_authorization(repo)
    p = joinpath(repo, PP3_AUTH); isfile(p) || error("F6 non autorizzata: $(PP3_AUTH) mancante")
    a = TOML.parsefile(p)
    get(a, "approvata", false) === true || error("F6 non autorizzata: approvata = false in $(PP3_AUTH); nessun modello costruito")
    pre = joinpath(repo, PP3_PREREG)
    sha256_file(pre) == a["preregistration_sha256"] || error("F6 refused: the preregistration differs from the one authorized")
    pr = TOML.parsefile(pre); haskey(pr, "fingerprints") || error("F6 refused: the preregistration is not sealed")
    bad = check_fingerprints_pp3(repo, pr["fingerprints"])
    isempty(bad) || error("F6 refused: fingerprints differ from the preregistration: $(join(bad, ", "))")
    return a, pr
end

# ------------------------------------------------------------------------------------------------------------
# Guard of every solve (called by pp3_optimize! and by the refusal in pp3_level!): planned id, one attempt, budget; persistent register.

function f6_write_register(ctx)
    write_csv(ctx[:register_path], ["n", "run_id", "utc", "termination", "seconds"],
              [Any[i, e["run_id"], e["utc"], e["termination"], e["seconds"]] for (i, e) in enumerate(ctx[:register])])
end

function f6_begin_pp3!(ctx, run_id)
    ctx[:auth] === nothing && error("solve on real data refused: F6 not authorized ($run_id)")
    run_id in ctx[:planned_ids] || error("run $run_id is not preregistered")
    any(e -> e["run_id"] == run_id, ctx[:register]) && error("run $run_id: a second attempt is refused (par. 9)")
    length(ctx[:register]) < ctx[:prereg]["budget"]["total"] || error("F6 budget exhausted: approval required for $run_id")
    push!(ctx[:register], Dict{String,Any}("run_id" => run_id, "utc" => string(now(UTC)), "termination" => "IN_CORSO", "seconds" => missing))
    f6_write_register(ctx)                    # registered before the solver starts: errors and timeouts consume the budget
end

function f6_end_pp3!(ctx, run_id, termination, seconds)
    e = only(x for x in ctx[:register] if x["run_id"] == run_id); e["termination"] = termination; e["seconds"] = seconds
    f6_write_register(ctx)
end

# ------------------------------------------------------------------------------------------------------------
# Results of one sequence: outcome by L1, tables, and release of the models that are not needed later.

"""Outcome of a sequence from its L1 (par. 8): refused, Farkas rule for infeasibility, classes of lambda."""
function outcome_pp3(r1, tol)
    r1["outcome"] == "rifiutato" && return "rifiutato"
    c = r1["cert"]; return window_outcome(c, get(r1, "z", NaN), tol; farkas = get(r1, "farkas", nothing))
end

lex_summary(r) = (length(r["l3_rounds"]), get(r, "l3_stop", ""), get(r, "L4", any(x -> x["level"] == :L4, r["levels"]) ? "eseguito" : ""))

"""Plan values of the last certified level of a sequence (millions), or nothing."""
function last_plan_pp3(r, o)
    ok = [x for x in r["levels"] if get(x, "ok", false)]
    isempty(ok) && return nothing, nothing
    x = last(ok); return pp3_values(x["v"], o), x
end

"""Tables of one sequence of a chain (or of the pilot): certifications, first 10, outcomes, plan, attribution, rounds of the L3."""
function harvest_pp3!(ctx, group, cid, tau, inst::PP3Instance, o::PP3Options, r; full = true)
    T = ctx[:T]; pr = ctx[:prereg]; b = inst.base; G = b.products
    for x in r["levels"]
        for c in pp3_cert_rows([x]); push!(T["certificazioni"], vcat(Any[group, cid, tau], c)); end
        if haskey(x, "ranking")
            for kk in RANKING_KINDS, (i, (nm, fam, vs, vo)) in enumerate(x["ranking"][kk]); push!(T["prime10"], Any[x["run_id"], kk, i, nm, fam, vs, vo]); end
        end
        get(x, "ok", false) && push!(ctx[:certified], x["run_id"])
    end
    full || return
    r1 = first(r["levels"]); out = outcome_pp3(r1, pr["outcomes"]["lambda_classification"])
    lam = get(r1, "z", missing); l2 = length(r["levels"]) >= 2 ? get(r["levels"][2], "z", missing) : missing
    nr, stop, l4 = lex_summary(r)
    push!(T["esiti"], Any[cid, tau, out, r["complete"], lam, ismissing(lam) ? missing : 1 - lam, l2, nr, stop, l4])
    ctx[:outcomes][(cid, tau)] = out
    if get(r1, "ok", false)
        at = attribution_pp3(r1["model"], r1["cons"], r1["v"], o; tol_active = pr["attribution"]["active_relative"],
                             tol_S = pr["attribution"]["sensitivity_nonzero"], small = pr["attribution"]["small_row_million"])
        for a in at; push!(T["attribuzione"], vcat(Any[cid, tau, "L1"], a)); end
    end
    inf = get(r, "l3_informativeness", Dict{String,Any}())
    for (i, q) in enumerate(r["l3_rounds"])
        push!(T["round_L3"], Any[cid, tau, q["round"], q["s"], q["free_before"], q["fixed_now"], get(q, "free_after", missing), q["ymax"], get(q, "stop", ""),
                                 i == 1 ? get(inf, "s_star", missing) : missing, i == 1 ? get(inf, "s0", missing) : missing, i == 1 ? get(inf, "class", "") : ""])
    end
    plan, xl = last_plan_pp3(r, o)
    plan === nothing && return
    ctx[:plans][(cid, tau)] = plan
    W = b.W; n0 = length(inst.j0); jx = Dict(j => k for (k, j) in enumerate(b.jstar)); ox = Dict(j => k for (k, j) in enumerate(inst.j0))
    for t in 1:W
        for (p, g) in enumerate(G)
            push!(T["consumo"], Any[cid, tau, tau + t, g, plan["c"][t][p, 1], b.chat[t][p, 1], plan["c"][t][p, 2], b.chat[t][p, 2],
                                   b.chat[t][p, 1] - plan["c"][t][p, 1], b.chat[t][p, 2] - plan["c"][t][p, 2], plan["lambda"], 1 - plan["lambda"]])
            xg = plan["x"][t][p]; hrs = b.ell[p] * xg
            if haskey(jx, g)
                k = jx[g]
                cl_ = t == W ? b.ubar[k] * plan["Cn"][t][k] : missing; req = t == W ? b.xfix[k] + b.xcons[k] * plan["lambda"] : missing
                push!(T["settori"], Any[cid, tau, tau + t, g, "J*", xg, hrs, plan["A"][t][k], plan["F"][t][k], plan["J"][t][k], 0.0, plan["Cn"][t][k], cl_, req])
            elseif haskey(ox, g)
                k = ox[g]
                cl_ = t == W ? inst.ubar0[k] * plan["Cn0"][t][k] : missing; req = t == W ? inst.xfix0[k] + inst.xcons0[k] * plan["lambda"] : missing
                push!(T["settori"], Any[cid, tau, tau + t, g, "J°", xg, hrs, missing, missing, plan["J0"][t][k], inst.Iexo[t][k], plan["Cn0"][t][k], cl_, req])
            else
                push!(T["settori"], Any[cid, tau, tau + t, g, "senza_capacita", xg, hrs, missing, missing, missing, missing, missing, missing, missing])
            end
        end
        hours = sum(b.ell .* plan["x"][t]); inv = sum(plan["J"][t]) + sum(plan["J0"][t]; init = 0.0)
        push!(T["aggregati"], Any[cid, tau, tau + t, string(xl["level"]) * (xl["level"] == :L3 && xl["round"] > 0 ? "r$(xl["round"])" : ""), plan["lambda"],
                                  1 - plan["lambda"], l2, hours, b.H[t], hours / b.H[t], inv, sum(values(plan["m"][t]); init = 0.0), b.Best])
    end
end

"""Releases the models of a sequence except the levels listed in `keep` (they are needed by the duals sample)."""
function release_models!(r, keep)
    for x in r["levels"]
        (x["level"] in keep) && continue
        for k in ("model", "cons", "v"); delete!(x, k); end
    end
end

# ------------------------------------------------------------------------------------------------------------
# Groups of runs.

"""Bridge test (par. 7): C0 at the 5 origins with the opening capacity of the central chain of PP2, L1 and L2, against PP2."""
function run_bridge_pp3!(ctx)
    pr = ctx[:prereg]; X = ctx[:X]; b = pr["bridge"]; tol = b["relative_tolerance"]; rows = Vector{Vector{Any}}(); passed = true
    for tau in pr["origins"]["years"]
        Cs, C0o = inventory_openings(ctx[:repo], X[:reader], X[:cls], pr, X[:D], b["configuration"], tau)
        inst, o = assemble_pp3(ctx[:repo], X[:reader], X[:cls], X[:pr2], pr, X[:D], b["configuration"], tau; Cstar = Cs, C0open = C0o)
        ref = inventory_anchors(X[:D], tau); an = Dict{Symbol,Float64}(); z = Dict{String,Any}(); levels = Dict{String,Any}[]
        for l in b["levels"]
            lv = Symbol(l)
            x = pp3_level!(inst, o, lv, an, L3State(), pr, "ponte.$(tau).$(l)", ctx); push!(levels, x)
            x["ok"] || break
            an[lv] = x["z"]; z[l] = x["z"]
        end
        harvest_pp3!(ctx, "prova_ponte", "C0", tau, inst, o, Dict{String,Any}("levels" => levels); full = false)
        for x in levels; for k in ("model", "cons", "v"); delete!(x, k); end; end
        rl = haskey(z, "L1") ? abs(z["L1"] - ref[:L1]) / abs(ref[:L1]) : missing; r2 = haskey(z, "L2") ? abs(z["L2"] - ref[:L2]) / abs(ref[:L2]) : missing
        ok = !ismissing(rl) && !ismissing(r2) && rl <= tol && r2 <= tol
        passed &= ok
        push!(ctx[:T]["prova_ponte"], Any[tau, get(z, "L1", missing), ref[:L1], rl, get(z, "L2", missing), ref[:L2], r2, ok ? "superata" : "NON_SUPERATA"])
    end
    ctx[:bridge_passed] = passed
    return passed
end

"""Rolling chain of one configuration (par. 6), origins in increasing order; an origin not complete stops the chain."""
function run_chain_f6_pp3!(ctx, cid)
    pr = ctx[:prereg]; X = ctx[:X]; O = pr["origins"]["years"]; Cstar = C0open = nothing; out = Dict{Int,Any}()
    jstar = [g for g in X[:cls].groups if X[:cls].capacity_active[g]]
    keep = cid == pr["duals_sample"]["configuration"] ? Set(Symbol.(pr["duals_sample"]["levels"])) : Set{Symbol}()
    for (k, tau) in enumerate(O)
        inst, o = assemble_pp3(ctx[:repo], X[:reader], X[:cls], X[:pr2], pr, X[:D], cid, tau; Cstar, C0open)
        r = pp3_lex!(inst, o, pr, "$(cid).$(tau)", ctx)
        harvest_pp3!(ctx, "catene", cid, tau, inst, o, r)
        out[tau] = Dict{Symbol,Any}(:inst => inst, :options => o, :result => r, :Cstar => Cstar, :C0open => C0open)
        r["complete"] && push!(ctx[:complete], (cid, tau))
        tau in pr["duals_sample"]["origins"] || release_models!(r, Set{Symbol}())
        tau in pr["duals_sample"]["origins"] && release_models!(r, keep)
        r["complete"] || break
        if k < length(O)
            plan = ctx[:plans][(cid, tau)]
            Cstar, C0open = next_opening_pp3(plan, fisher_factors(X[:reader], jstar, O[k + 1]), fisher_j0(X[:D], inst.j0, O[k + 1]))
        end
    end
    ctx[:chains][cid] = out
    return out
end

"""Unit comparison (par. 7): the same instance in millions, L1, against the L1 of the chain in billions."""
function run_units_pp3!(ctx)
    pr = ctx[:prereg]; X = ctx[:X]; u = pr["unit_comparison"]
    for cid in u["configurations"], tau in u["origins"]
        ch = get(ctx[:chains], cid, Dict()); haskey(ch, tau) || continue
        "$(cid).$(tau).L1" in ctx[:certified] || continue
        e = ch[tau]
        inst, o = assemble_pp3(ctx[:repo], X[:reader], X[:cls], X[:pr2], pr, X[:D], cid, tau; Cstar = e[:Cstar], C0open = e[:C0open], units = u["units"])
        x = pp3_level!(inst, o, Symbol(u["level"]), Dict{Symbol,Float64}(), L3State(), pr, "unita.$(cid).$(tau).$(u["level"])", ctx)
        harvest_pp3!(ctx, "confronto_unita", cid, tau, inst, o, Dict{String,Any}("levels" => [x]); full = false)
        lb = first(e[:result]["levels"])["z"]; lm = get(x, "z", missing)
        rd = ismissing(lm) ? missing : abs(lm - lb) / abs(lb)
        push!(ctx[:T]["confronto_unita"], Any[cid, tau, lb, lm, rd, ismissing(rd) ? "non_valutabile" : rd <= u["relative_tolerance"] ? "coincide" : "non_coincide"])
    end
end

"""Factors from the model unit of the pilot to millions for the variables of ELE scaled by pilot_transform! (TWh)."""
function pilot_factor(case, pbar, psec)
    pb = pbar * 1000; ph = case == :b ? psec["RESIDENTIAL"] * 1000 : pb; pg = case == :b ? psec["COMMERCIAL"] * 1000 : pb
    return (x = pb, c_households = ph, c_government = pg)
end

"""Pilot (par. 7): (r), (a), (b) on the 33-group instance of the C2 chain at the origin; tables of (a) and (b)."""
function run_pilot_pp3!(ctx)
    pr = ctx[:prereg]; X = ctx[:X]; pl = pr["pilot"]; repo = ctx[:repo]; T = ctx[:T]
    e1ok = TOML.parsefile(joinpath(repo, "config", "pp3", "schede", "$(pr["pilot_runs"]["card_b"]).toml"))["approvazione"]["approvata"] === true
    e1 = e1_map(repo)
    for tau in pl["origins"]
        (pl["base"], tau) in ctx[:complete] || continue
        e = ctx[:chains][pl["base"]][tau]; inst2 = e[:inst]; o = e[:options]
        pin, T33, _, cls33 = pilot_instance(repo, X[:a], X[:cls], X[:d2s], X[:f2cfg], inst2, tau, X[:D], pilot_inputs(repo, X, inst2, tau))
        prices = eia_prices(repo, tau); pbar = prices["TOTAL"]
        res = Dict{Symbol,Any}()
        for case in (:r, :a, :b)
            case == :b && !e1ok && (ctx[:blocked]["pilota.$(tau).b"] = pr["pilot_runs"]["card_b"]; continue)
            tf = case == :r ? nothing : (m, c, v) -> pilot_transform!(m, c, v, case, pbar, prices, e1, o.base.scale)
            if case == :a
                "pilota.$(tau).r.L1" in ctx[:certified] || continue
                x = pp3_level!(pin, o, :L1, Dict{Symbol,Float64}(), L3State(), pr, "pilota.$(tau).a.L1", ctx; transform = tf)
                r = Dict{String,Any}("levels" => [x], "l3_rounds" => Dict{String,Any}[], "complete" => x["ok"])
            else
                r = pp3_lex!(pin, o, pr, "pilota.$(tau).$(case)", ctx; transform = tf)
            end
            harvest_pp3!(ctx, "pilota", "pilota_$(case)", tau, pin, o, r; full = false)
            r1 = first(r["levels"]); nr, stop, l4 = lex_summary(r)
            push!(T["pilota_esiti"], Any[tau, string(case), outcome_pp3(r1, pr["outcomes"]["lambda_classification"]), r["complete"], get(r1, "z", missing),
                                          length(r["levels"]) >= 2 ? get(r["levels"][2], "z", missing) : missing, nr, stop, l4])
            plan, _ = last_plan_pp3(r, o); res[case] = (r = r, plan = plan, lam = get(r1, "z", missing))
            release_models!(r, Set{Symbol}())
        end
        if haskey(res, :r) && haskey(res, :a)
            lr = res[:r].lam; la = res[:a].lam; d = ismissing(la) || ismissing(lr) ? missing : abs(la - lr) / abs(lr)
            push!(T["pilota_a"], Any[tau, lr, la, d, ismissing(d) ? "non_valutabile" : d <= pr["pilot_runs"]["relative_tolerance_a"] ? "coincide" : "non_coincide"])
        end
        if haskey(res, :b)
            gap = pilot_closing_gap(T33, cls33, pbar, prices, e1)["gap_TWh"]
            lr = get(res, :r, (lam = missing,)).lam; lb = res[:b].lam
            push!(T["pilota_b"], Any[tau, gap, lr, lb, ismissing(lr) || ismissing(lb) ? missing : lb - lr])
            pr_ = get(res, :r, (plan = nothing,)).plan; pb_ = res[:b].plan
            if pr_ !== nothing && pb_ !== nothing
                f = pilot_factor(:b, pbar, prices); sc = o.base.scale; G = pin.base.products; ie = findfirst(==("ELE"), G); j0 = pin.j0; jsx = Dict(j => k for (k, j) in enumerate(pin.base.jstar))
                for t in 1:pin.base.W, (p, g) in enumerate(G)
                    xb = p == ie ? pb_["x"][t][p] / sc * f.x : pb_["x"][t][p]           # ELE: TWh in the model, back to millions
                    cb = p == ie ? pb_["c"][t][p, 1] / sc * f.c_households + pb_["c"][t][p, 2] / sc * f.c_government : pb_["c"][t][p, 1] + pb_["c"][t][p, 2]
                    cr = pr_["c"][t][p, 1] + pr_["c"][t][p, 2]
                    Jv(pl_) = haskey(jsx, g) ? pl_["J"][t][jsx[g]] : (k = findfirst(==(g), j0); k === nothing ? missing : pl_["J0"][t][k])
                    jr = Jv(pr_); jb = Jv(pb_)
                    push!(T["pilota_b_piano"], Any[tau, tau + t, g, pr_["x"][t][p], xb, xb - pr_["x"][t][p], cr, cb, cb - cr, jr, jb,
                                                     ismissing(jr) || ismissing(jb) ? missing : jb - jr, p == ie ? pb_["x"][t][p] / sc : missing])
                end
            end
        end
    end
end

"""Sensitivity S of the duals sample on a solved level: J* rows as PP2 (level_sensitivity), J° with the canonical form of the F3."""
function sensitivity_pp3(model, cons, v, par, key)
    par == "B_est" && return level_sensitivity(model, cons, v, par, key)
    inst = v[:pp3]; b = v[:inst]
    key in b.jstar && return level_sensitivity(model, cons, v, par, key)
    j = findfirst(==(key), inst.j0); W = length(v[:x]); lab = W == 1 ? key : "1|$(key)"
    if par == "C_apertura"
        r3 = only(r for (l, r) in cons["V3o"] if l == lab); r5 = only(r for (l, r) in cons["V5o"] if l == lab)
        return shadow(model, r3) * inst.ubar0[j] * inst.C0[j] + shadow(model, r5) * (1 - inst.d0[j]) * inst.C0[j]
    end
    return shadow(model, only(r for (l, r) in cons["V6o"] if l == key)) * (-inst.xfix0[j])
end

"""Sector of the duals sample: largest |S| over J* and J° (ties alphabetical), or "" for B_est."""
function duals_target_pp3(model, cons, v, par)
    par == "B_est" && return ""
    keys_ = vcat(v[:inst].jstar, v[:pp3].j0)
    S = [(abs(sensitivity_pp3(model, cons, v, par, j)), j) for j in keys_]; m = maximum(first.(S))
    return first(sort([j for (s, j) in S if s == m]))
end

"""Duals sample (par. 8) on C2, origins and levels of the preregistration."""
function run_duals_pp3!(ctx)
    pr = ctx[:prereg]; ds = pr["duals_sample"]; theta = ds["relative_step"]; T = ctx[:T]
    for tau in ds["origins"], l in ds["levels"], par in ds["parameters"]
        id = "duali.$(tau).$(l).$(par)"; base = "$(ds["configuration"]).$(tau).$(l)"
        base in ctx[:certified] || continue
        e = ctx[:chains][ds["configuration"]][tau]; r = e[:result]; br = only(x for x in r["levels"] if x["run_id"] == base)
        key = duals_target_pp3(br["model"], br["cons"], br["v"], par); S = sensitivity_pp3(br["model"], br["cons"], br["v"], par, key)
        pinst = perturbed_pp3(e[:inst], par, key, theta)
        anchors = Dict{Symbol,Float64}(); l == "L2" && (anchors[:L1] = first(r["levels"])["z"])
        x = pp3_level!(pinst, e[:options], Symbol(l), anchors, L3State(), pr, id, ctx)
        harvest_pp3!(ctx, "campione_duali", ds["configuration"], tau, pinst, e[:options], Dict{String,Any}("levels" => [x]); full = false)
        z0 = br["z"]
        if x["ok"]
            dz = x["z"] - z0; pred = S * theta
            okc = abs(dz - pred) <= ds["conformity_relative"] * abs(pred) + ds["conformity_absolute"] * max(1.0, abs(z0))
            push!(T["campione_duali"], Any[id, tau, l, par, key, S, pred, z0, x["z"], dz, okc ? "conforme" : "diagnostica_non_conclusa", x["cert"]["status"]])
        else
            push!(T["campione_duali"], Any[id, tau, l, par, key, S, S * theta, z0, missing, missing, "diagnostica_non_conclusa",
                                           haskey(x, "cert") ? x["cert"]["status"] : x["outcome"]])
        end
        for k in ("model", "cons", "v"); delete!(x, k); end
    end
end

"""
Multiple optima (par. 8) on C2: min and max of J of the first year in the 5 sectors with the largest J of the last level; anchors L1, L2,
the rows fixed in the rounds of the L3 and the L4 within epsilon (with no L4, every row is fixed and kept within epsilon).
"""
function run_optima_pp3!(ctx)
    pr = ctx[:prereg]; mo = pr["multiple_optima"]; T = ctx[:T]
    for tau in mo["origins"]
        (mo["configuration"], tau) in ctx[:complete] || continue
        e = ctx[:chains][mo["configuration"]][tau]; inst = e[:inst]; o = e[:options]; r = e[:result]; plan = ctx[:plans][(mo["configuration"], tau)]
        cand = vcat([(plan["J"][1][k], j) for (k, j) in enumerate(inst.base.jstar)],
                    [(plan["J0"][1][k], j) for (k, j) in enumerate(inst.j0) if inst.endog0[k]])
        order = sort(cand; by = c -> (-c[1], c[2]))[1:mo["sectors"]]
        lv = r["levels"]; anchors = Dict{Symbol,Float64}(:L1 => lv[1]["z"], :L2 => lv[2]["z"])
        l3s = [x for x in lv if x["level"] == :L3]; anchors[:L3] = last(l3s)["z"]
        l4 = [x for x in lv if x["level"] == :L4]
        for (k, (Jc, key)) in enumerate(order)
            lohi = Any[]; st = String[]
            for sense in (:min, :max)
                id = "ottimi.$(tau).S$(k).$(sense)"
                if isempty(l4)
                    model, cons, v = build_pp3(inst, :L3, o; anchors, l3 = L3State(; fixed = r["fixed"], round = 0))
                    js = findfirst(==(key), inst.base.jstar); target = js !== nothing ? v[:J][1][js] : v[:J0][1][findfirst(==(key), inst.j0)]
                    sense == :min ? @objective(model, Min, target) : @objective(model, Max, target)
                else
                    model, cons, v = multiple_optima_model(inst, o, anchors, L3State(; fixed = r["fixed"], sK = anchors[:L3], round = 0), only(l4)["z"], key, sense)
                end
                x = pp3_solve_built!(model, cons, v, o, pr, id, ctx)
                harvest_pp3!(ctx, "ottimi_multipli", mo["configuration"], tau, inst, o, Dict{String,Any}("levels" => [x]); full = false)
                push!(lohi, x["ok"] ? o.base.scale * x["z"] : missing); push!(st, haskey(x, "cert") ? x["cert"]["status"] : x["outcome"])
            end
            w = any(ismissing, lohi) ? missing : lohi[2] - lohi[1]
            flag = ismissing(w) ? "non_concluso" : Jc < mo["flag_absolute_million"] ? (w > mo["flag_absolute_million"] ? "segnalato" : "entro") :
                   (w / Jc > mo["flag_relative"] ? "segnalato" : "entro")
            push!(T["ottimi_multipli"], Any[tau, k, key, Jc, lohi[1], lohi[2], w, ismissing(w) || Jc <= 0 ? missing : w / Jc, flag, join(st, ";")])
        end
    end
end

"""Solve of an already built model under the same steps as pp3_level!: limits, guard, certification from a.x, archive."""
function pp3_solve_built!(model, cons, v, o::PP3Options, cfg, run_id, ctx)
    counts, bad = limits_inventory(model, cons, cfg["limits"])
    res = Dict{String,Any}("run_id" => run_id, "level" => :ottimi, "round" => 0, "counts" => counts)
    if !isempty(bad)
        f6_begin_pp3!(ctx, run_id); f6_end_pp3!(ctx, run_id, "RIFIUTATO_LIMITI", missing)
        pp3_archive(joinpath(ctx[:archive], run_id * ".json"), run_id, "rifiutato"; inventory = bad, reason = "valori fuori dai limiti di HiGHS 1.15.1")
        res["outcome"] = "rifiutato"; res["ok"] = false; return res
    end
    res["seconds"] = pp3_optimize!(model, run_id, cfg; kind = :f6, register = ctx)
    cert, rk = certify_ax(model, cons, o.base.scale, cfg["tolerances"]); out = outcome_of(model)
    pp3_archive(joinpath(ctx[:archive], run_id * ".json"), run_id, out; model, cons, farkas = nothing)
    res["outcome"] = out; res["cert"] = cert; res["ranking"] = rk; res["ok"] = cert["ok"]
    cert["ok"] && (res["z"] = objective_value(model))
    return res
end

# ------------------------------------------------------------------------------------------------------------
# Statuses, inversions, evaluator.

"""Status of every planned run: termination from the register, or why it did not run."""
function run_statuses_pp3(ctx)
    rows = Vector{Vector{Any}}(); reg = Dict(e["run_id"] => e for e in ctx[:register]); st = Dict{String,String}()
    function ok_dep(d)
        d == "" && return true
        d == "prova_ponte" && return ctx[:bridge_passed] === true
        if endswith(d, ".ultimo_livello")
            p = split(d, "."); return (String(p[1]), parse(Int, p[2])) in ctx[:complete]
        end
        if endswith(d, ".L3_ultimo_round")             # the last executed round of the lexicographic L3 must be certified
            pre = d[1:end - length("_ultimo_round")] * "r"; ex = [e["run_id"] for e in ctx[:register] if startswith(e["run_id"], pre)]
            return !isempty(ex) && last(sort(ex)) in ctx[:certified]
        end
        return d in ctx[:certified]
    end
    for r in ctx[:planned]
        id = r["run_id"]
        if haskey(reg, id)
            s = reg[id]["termination"]; d = id in ctx[:certified] ? "certificata" : "non_certificata"
        elseif ctx[:bridge_passed] === false && r["group"] != "prova_ponte"
            s = ctx[:prereg]["dependencies"]["not_reached_status"]; d = "prova ponte non superata: F6 fermata"
        elseif any(k -> startswith(id, k), keys(ctx[:blocked]))
            s = ctx[:prereg]["dependencies"]["blocked_status"]; d = "scheda $(ctx[:blocked][first(k for k in keys(ctx[:blocked]) if startswith(id, k))])"
        elseif !ok_dep(r["depends_on"])
            s = ctx[:prereg]["dependencies"]["dependent_status"]; d = r["depends_on"]
        else
            s = "non_necessaria"; d = "regola d'arresto della sequenza (round del L3 o L4 senza righe libere)"
        end
        push!(rows, Any[id, r["group"], r["configuration"], r["origin"], r["level"] * (r["round"] > 0 ? "r$(r["round"])" : ""), s, d])
    end
    return rows
end

"""Inversions between the prudent and the broad variant (note n. 1, par. 7): lambda by origin, first-year consumption by group."""
function inversions_pp3!(ctx)
    pr = ctx[:prereg]; tol = pr["inversions"]["relative_tolerance"]; T = ctx[:T]
    for (p, a) in pr["inversions"]["pairs"], tau in pr["origins"]["years"]
        (haskey(ctx[:plans], (p, tau)) && haskey(ctx[:plans], (a, tau))) || continue
        P = ctx[:plans][(p, tau)]; A = ctx[:plans][(a, tau)]
        inv(vp, va) = vp - va > tol * max(abs(vp), 1e-12)
        push!(T["inversioni_C2_C3"], Any["$(p)/$(a)", tau, "lambda", "", P["lambda"], A["lambda"], inv(P["lambda"], A["lambda"])])
        G = ctx[:chains][p][tau][:inst].base.products
        for (k, g) in enumerate(G)
            cp = P["c"][1][k, 1] + P["c"][1][k, 2]; ca = A["c"][1][k, 1] + A["c"][1][k, 2]
            push!(T["inversioni_C2_C3"], Any["$(p)/$(a)", tau, "consumo_primo_anno", g, cp, ca, inv(cp, ca)])
        end
    end
end

"""Inputs of the evaluator (decision 2 of the F3): price levels, observed output 2015-2019, Fixed Assets prices and nominal investment."""
function evaluator_inputs_pp3(repo, X)
    cls = X[:cls]; rd(rel) = read_csv_dicts(joinpath(repo, rel)); num(x) = parse(Float64, x)
    imp_rule_rows = Set((r["year"], r["code"]) for r in X[:f2cfg]["p2c"]["rows"]); years = 2014:2019
    gor = rd("data/plan/f0/go_price_index_summary.csv")
    Pq = Dict{Tuple{String,Int},Any}((r["summary_code"], parse(Int, r["year"])) => num0(r["price_index_2017_100"]) for r in gor)
    GOq = Dict{Tuple{String,Int},Any}((r["summary_code"], parse(Int, r["year"])) => num0(r["gross_output_million"]) for r in gor)
    for (k, v) in gdpbi_series(srcpath(X[:srcs], "GDPBI_T18_GO_PRICE"), 2019:2019); Pq[k] = v; end
    for (k, v) in gdpbi_series(srcpath(X[:srcs], "GDPBI_T15_GO"), 2019:2019; to_millions = true); GOq[k] = v; end
    assigned = Dict{Tuple{String,Int},Dict{String,Float64}}()
    for r in rd("data/pp3/f2/produzione_assegnata_figli.csv")
        get!(assigned, (r["parent"], parse(Int, r["year"])), Dict{String,Float64}())[r["s32"]] = parse(Float64, r["assigned_output_million"])
    end
    benchof(y) = maximum(b for b in X[:f2cfg]["origins"]["benchmark"] if b <= y)
    for p in keys(cls.split_detail); assigned[(p, 2019)] = assigned_output(X[:a], cls, X[:d2s], 2019, benchof(2019), imp_rule_rows, p); end
    xobs = Dict{Tuple{Int,String},Float64}()
    for y in 2015:2019, (g, v) in observed_output(X[:a], cls, X[:d2s], y, benchof(y), imp_rule_rows); xobs[(y, g)] = v; end
    Pgo = go_price_levels(cls, Pq, GOq, assigned, years)
    mp = TOML.parsefile(joinpath(repo, "config", "pp3", "mappatura_fa.toml"))
    root = TOML.parsefile(joinpath(repo, "config", "pp3", "f0.toml"))["paths"]["archive_root"]
    Pinv, nominv = fa_investment_price(root, "bea/2026-09-23", mp, cls, years)
    capcap = Dict((parse(Int, r["origin"]), r["s32"]) => r for r in rd("data/plan/f2/capacity_and_capital_by_origin.csv"))
    Cref = Dict((parse(Int, r["origin"]), r["variant"], r["s32"]) => num(r["C_reference_tau_plus_1"]) for r in X[:D]["cap"])
    return (xobs = xobs, Pgo = Pgo, Pinv = Pinv, nominv = nominv, capcap = capcap, Cref = Cref)
end

"""Evaluator (par. 8; note n. 1, par. 6): production, capacity of J°, investment, C0 against the central chain of PP2."""
function evaluator_pp3!(ctx)
    pr = ctx[:prereg]; X = ctx[:X]; T = ctx[:T]; E = evaluator_inputs_pp3(ctx[:repo], X); num(x) = parse(Float64, x)
    plans_x = Dict{Tuple{String,Int,String},Float64}(); plans_J = Dict{Tuple{String,Int,String},Float64}(); shares = Dict{Tuple{Int,String},Tuple{Float64,Float64}}()
    nexts = Dict{Tuple{String,String,Int,String},Float64}()
    for cid in pr["evaluator"]["configurations"], (tau, e) in get(ctx[:chains], cid, Dict())
        haskey(ctx[:plans], (cid, tau)) || continue
        plan = ctx[:plans][(cid, tau)]; inst = e[:inst]; G = inst.base.products; c = only(x for x in pr["configuration"] if x["id"] == cid)
        for (p, g) in enumerate(G); plans_x[(cid, tau, g)] = plan["x"][1][p]; end
        for (k, j) in enumerate(inst.base.jstar)
            plans_J[(cid, tau, j)] = plan["J"][1][k]; r = E.capcap[(tau, j)]
            shares[(tau, j)] = (num(r["J_E"]) / num(r["J_ES"]), num(r["J_S"]) / num(r["J_ES"]))
        end
        for (k, g) in enumerate(inst.j0)
            plans_J[(cid, tau, g)] = inst.endog0[k] ? plan["J0"][1][k] : inst.Iexo[1][k]
            if g != "HSG"
                nE = get(E.nominv, (g, "E", tau), NaN); nS = get(E.nominv, (g, "S", tau), NaN); shares[(tau, g)] = (nE / (nE + nS), nS / (nE + nS))
            end
            if tau < last(pr["origins"]["years"])
                nexts[(cid, c["j0"], tau, g)] = plan["Cn0"][1][k] * only(fisher_j0(X[:D], [g], tau + 1))
            end
        end
    end
    append!(T["valutatore_produzione"], eval_production(plans_x, E.xobs, E.Pgo))
    append!(T["valutatore_investimento"], eval_investment(plans_J, shares, E.Pinv, E.nominv))
    append!(T["valutatore_capacita_J0"], eval_capacity_j0(nexts, E.Cref))
    c0cap = Dict{String,String}[]; c0imp = Dict{String,String}[]
    for (tau, e) in get(ctx[:chains], "C0", Dict())
        haskey(ctx[:plans], ("C0", tau)) || continue
        plan = ctx[:plans][("C0", tau)]; inst = e[:inst]
        for t in 1:inst.base.W
            for (k, j) in enumerate(inst.base.jstar)
                push!(c0cap, Dict("origin" => string(tau), "year" => string(tau + t), "s32" => j, "C_next" => string(plan["Cn"][t][k]), "J" => string(plan["J"][t][k])))
            end
            for (p, g) in enumerate(inst.base.products)
                push!(c0imp, Dict("origin" => string(tau), "year" => string(tau + t), "s32" => g, "imports_m" => string(get(plan["m"][t], p, 0.0))))
            end
        end
    end
    rdp(rel) = read_csv_dicts(joinpath(ctx[:repo], rel))
    append!(T["valutatore_C0_PP2"], eval_c0_vs_pp2(c0cap, c0imp, rdp("data/plan/f6/plan_capacity.csv"), rdp("data/plan/f6/plan_imports.csv")))
end

# ------------------------------------------------------------------------------------------------------------
# The F6 run (only after the authorization).

function f6_context_pp3(repo, auth, pr)
    planned = planned_runs_pp3(pr)
    Set(r["run_id"] for r in planned) == Set(r["run_id"] for r in pr["run"]) || error("F6 refused: the planned runs differ from the sealed list")
    T = Dict{String,Vector{Vector{Any}}}(k => Vector{Vector{Any}}() for k in PP3_F6_TABLE_NAMES)
    return Dict{Symbol,Any}(:repo => repo, :prereg => pr, :auth => auth, :kind => :f6, :planned => planned, :planned_ids => Set(r["run_id"] for r in planned),
        :register => Dict{String,Any}[], :register_path => joinpath(repo, pr["paths"]["register"]), :archive => joinpath(repo, pr["paths"]["archive"]),
        :X => pp3_f3_context(repo), :T => T, :certified => Set{String}(), :complete => Set{Tuple{String,Int}}(), :plans => Dict{Tuple{String,Int},Any}(),
        :outcomes => Dict{Tuple{String,Int},String}(), :chains => Dict{String,Any}(), :blocked => Dict{String,String}(), :bridge_passed => nothing)
end

"""
The F6 (instruction 2): authorization first (it stops before any model is built), then the preregistered order. A failed bridge test
stops the F6. Writes the persistent register during the run and the tables of the preregistration at the end.
"""
function run_pp3_f6(; repo::AbstractString = REPO_ROOT)
    auth, pr = pp3_f6_authorization(repo)
    isfile(joinpath(repo, pr["paths"]["register"])) && error("F6 refused: the register exists; a new run needs a new authorization")
    ctx = f6_context_pp3(repo, auth, pr); started = now(UTC); mkpath(dirname(ctx[:register_path])); mkpath(ctx[:archive])
    if run_bridge_pp3!(ctx)
        for g in pr["order"]["groups"]
            any(c -> c["id"] == g, pr["configuration"]) && run_chain_f6_pp3!(ctx, g)
        end
        run_units_pp3!(ctx); run_pilot_pp3!(ctx); run_duals_pp3!(ctx); run_optima_pp3!(ctx)
        inversions_pp3!(ctx); evaluator_pp3!(ctx)
    end
    ctx[:T]["stato_esecuzioni"] = run_statuses_pp3(ctx)
    out = joinpath(repo, pr["paths"]["out"]); mkpath(out)
    for (k, rows) in ctx[:T]; write_csv(joinpath(out, k * ".csv"), pr["tables"][k], rows); end
    return Dict{String,Any}("started_utc" => string(started), "finished_utc" => string(now(UTC)), "solves" => length(ctx[:register]),
                            "bridge_passed" => ctx[:bridge_passed], "ctx" => ctx)
end
