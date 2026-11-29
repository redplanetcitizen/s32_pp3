# Line S32-PP3-U, phase U1b (amendment of par. 6, 29/11/2026): code of the U chains. Bridge test against the F6 tables of PP3
# (s = 0 against C2, s = 1 against C3, lambda and L2 within 1e-6), the chains of the grid of s, the tables of par. 5, and the guard
# that refuses every solve on real data without the U3 authorization. The engine of PP3 is reused unchanged: pp3_lex! (levels,
# certification, archive), pp3_optimize! with the guard of the F6 (f6_begin_pp3!: authorization, planned id, one attempt, budget),
# harvest_pp3! (tables of a sequence), attribution_pp3 (limiting rows and S). What differs between real data and the toy is in a
# provider: instances, transfer of capacity, references of the bridge and of the evaluator.

const PP3U_PREREG = "config/pp3u/u2_preregistrazione.toml"
const PP3U_AUTH = "config/pp3u/u3_autorizzazione.toml"
const PP3U_HARVEST_TABLES = ["esiti", "certificazioni", "prime10", "attribuzione", "round_L3", "consumo", "settori", "aggregati"]
const PP3U_TABLES = Dict{String,Vector{String}}(
    "prova_ponte" => ["s", "configuration_U", "configuration_reference", "origin", "lambda", "lambda_reference", "lambda_relative_difference",
                      "L2", "L2_reference", "L2_relative_difference", "certified_U", "certified_reference", "result"],
    "lambda_s" => ["s", "variant", "configuration", "origin", "outcome", "complete", "certified_L1", "lambda", "unsupported_share", "L2_objective"],
    "riga_principale" => ["s", "origin", "family", "label", "parameter", "S", "class", "limiting_rows"],
    "cambio_riga" => ["origin", "s_from", "s_to", "row_from", "row_to"],
    "intervallo_lambda_1" => ["origin", "s_low", "s_high", "lambda_low", "lambda_high", "kind"],
    "monotonia" => ["origin", "values", "nondecreasing", "decreases", "detail"],
    "errori" => ["configuration", "origin", "error"])

"""Levels of a chain origin (lexicographic L3, as C2 and C3 of PP3)."""
pp3u_levels(pr) = pr["sequence"]["levels_lex"]

"""
Draft of the preregistration of the line U (par. 3, 4, 5): every section that fixes the plan, the solver, the thresholds and the
certification is copied from the sealed preregistration of the F6 of PP3 (identical to C2 and C3); the grid, the configurations,
the bridge, the order, the budget, the tables and the evaluator are those of the line U. U2 writes it to PP3U_PREREG and seals it.
"""
function pp3u_prereg_draft(repo; cu = TOML.parsefile(joinpath(repo, "config", "pp3u", "u.toml")))
    p6 = TOML.parsefile(joinpath(repo, PP3_PREREG)); pr = Dict{String,Any}()
    for k in ("real_data", "solver", "limits", "tolerances", "lex", "scale", "units", "origins", "iexo", "sequence", "chain", "dependencies",
              "outcomes", "attribution", "l3_informativeness", "archive_rules")
        pr[k] = deepcopy(p6[k])
    end
    grid = Float64.(cu["grid"]["s"]); cc = cu["configuration"]; O = pr["origins"]["years"]
    pr["meta"] = Dict{String,Any}("contratto" => "S32-PP3-U", "fase" => "U2", "base_tag" => cu["meta"]["base_tag"], "base_commit" => cu["meta"]["base_commit"],
                                  "contract_sha256" => sha256_file(joinpath(repo, "contract", "S32_PP3_U_Contratto.md")),
                                  "sezioni_da_PP3" => "real_data, solver, limits, tolerances, lex, scale, units, origins, iexo, sequence, chain, dependencies, outcomes, attribution, l3_informativeness, archive_rules: copiate da $(PP3_PREREG)")
    pr["paths"] = Dict{String,Any}("out" => "data/pp3u/u3", "archive" => "data/pp3u/u3/archivio", "receipt" => "receipts/PP3U/U3",
                                   "register" => "receipts/PP3U/U3/registro_esecuzioni_U3.csv", "authorization" => PP3U_AUTH)
    pr["grid"] = Dict{String,Any}("s" => grid)
    pr["configuration"] = [Dict{String,Any}("id" => pp3u_config_id(s), "W" => cc["W"], "fexo" => cc["fexo"], "j0" => pp3u_label(s), "l3" => cc["l3"],
                                            "pairs" => cc["pairs"]) for s in grid]
    bs = [0.0, 1.0]
    pr["bridge"] = Dict{String,Any}("pairs" => [Dict{String,Any}("s" => 0.0, "reference_configuration" => "C2"), Dict{String,Any}("s" => 1.0, "reference_configuration" => "C3")],
        "reference_outcomes" => "data/pp3/f6/esiti.csv", "reference_certifications" => "data/pp3/f6/certificazioni.csv", "measures" => ["lambda", "L2"],
        "relative_tolerance" => 1e-6, "stop_on_failure" => true,
        "platform_rule" => "un esito certificato in F6 e non certificato in U3 si registra (non_certificata_in_U3), senza cambiare parametri; la prova non e superata")
    pr["order"] = Dict{String,Any}("s" => vcat(bs, [s for s in grid if !(s in bs)]))
    pr["budget"] = Dict{String,Any}("total" => length(grid) * length(O) * length(pr["sequence"]["levels_lex"]), "per_chain" => length(O) * length(pr["sequence"]["levels_lex"]),
                                    "reallocate" => false)
    pr["outputs"] = Dict{String,Any}("lambda_reaches_one_tolerance" => pr["outcomes"]["lambda_classification"], "interpolation" => false,
                                     "monotonicity_assumed" => false, "limiting_row" => "prima riga di classe limitante dell'attribuzione L1 (|S| decrescente)")
    pr["evaluator"] = Dict{String,Any}("production_reference_configuration" => "C2",
        "production_reference_tables" => ["data/pp3/f6/settori.csv", "data/pp3/f6/valutatore_produzione.csv"],
        "production_rule" => "pianificata a prezzi 2017 = pianificata di riferimento x x_U / x_rif (stesso gruppo, origine e anno); osservata dalla tavola F6",
        "capacity_reference" => "data/pp3u/f2/capacita_J0.csv",
        "check_s0_s1" => "senza risoluzioni: con la produzione pianificata di C2 (s = 0) e di C3 (s = 1) delle tavole F6, la regola riproduce pianificata e rapporto piano/osservato della F6 entro la tolleranza (condizione 1 dell'approvazione U1b)",
        "check_relative_tolerance" => 1e-6,
        "table_without_observed_levels" => "la tavola valutatore_produzione di U3 ha la pianificata a prezzi 2017 e il rapporto, senza la osservata e senza la differenza (condizione 3 dell'approvazione U1b)",
        "derivation_declared_in_report" => true)
    pr["report"] = Dict{String,Any}("lambda_plot" => "grafico di lambda(s) nel rapporto U3 con tutti i valori di s e tutte le origini, senza selezione (condizione 4 dell'approvazione U1b)")
    pr["platform"] = Dict{String,Any}("system" => "Ubuntu 24.04", "julia" => "1.12.7", "highs_jll" => "1.15.1+3")
    pr["tables"] = Dict{String,Any}(k => p6["tables"][k] for k in vcat(PP3U_HARVEST_TABLES, ["stato_esecuzioni", "valutatore_produzione", "valutatore_capacita_J0"]))
    for (k, h) in PP3U_TABLES; pr["tables"][k] = h; end
    pr["tables"]["valutatore_produzione"] = PP3U_EVAL_PROD_HEADER
    return pr
end

"""Every planned solve of the line U, in execution order: the chains of the bridge (s = 0, s = 1) first, then the others (par. 4)."""
function planned_runs_pp3u(pr)
    runs = Vector{Dict{String,Any}}(); O = pr["origins"]["years"]; lv = pp3u_levels(pr); bs = [Float64(b["s"]) for b in pr["bridge"]["pairs"]]
    for s in Float64.(pr["order"]["s"]), (k, tau) in enumerate(O), (i, l) in enumerate(lv)
        cid = pp3u_config_id(s)
        dep = i == 1 ? (k == 1 ? (s in bs ? "" : "prova_ponte") : "$(cid).$(O[k - 1]).ultimo_livello") :
              l == "L4" ? "$(cid).$(tau).L3_ultimo_round" : "$(cid).$(tau).$(lv[i - 1])"
        lev, rnd = startswith(l, "L3r") ? ("L3", parse(Int, l[4:end])) : (l, 0)
        push!(runs, Dict{String,Any}("run_id" => "$(cid).$(tau).$(l)", "group" => s in bs ? "prova_ponte" : "catene", "configuration" => cid, "s" => s,
                                     "origin" => tau, "level" => lev, "round" => rnd, "max_solves" => 1, "depends_on" => dep))
    end
    length(unique(r["run_id"] for r in runs)) == length(runs) || error("duplicate run ids")
    length(runs) <= pr["budget"]["total"] || error("planned runs exceed the budget")
    return runs
end
const PP3U_RUNS_HEADER = ["run_id", "group", "configuration", "s", "origin", "level", "round", "max_solves", "depends_on"]

# ------------------------------------------------------------------------------------------------------------
# Files fixed in U2 and their fingerprints.

"""Files that U2 fixes with their SHA-256 (the preregistration and the authorization excluded): code, configuration, documents, manifests."""
function pp3u_fixed_files(repo)
    code = code_files_pp3(repo)                                    # Project.toml, Manifest.toml, src/**.jl, scripts/**.jl
    cfg = ["config/f0.toml", "config/f2.toml", "config/sources.toml", "config/s32_classification.toml"]
    for d in ("config/pp3", "config/pp3/schede", "config/pp3u"), f in readdir(joinpath(repo, d))
        p = "$(d)/$(f)"; isfile(joinpath(repo, p)) && endswith(f, ".toml") && !(p in (PP3U_PREREG, PP3U_AUTH)) && push!(cfg, p)
    end
    docs = ["contract/S32_PP3_U_Contratto.md", "contract/S32_PP3_Contratto.md", "contract/S32_PP3_nota_interpretativa_01.md",
            "receipts/PP3U/U0/approvazione_U0.toml", "receipts/PP3U/U1/approvazione_U1.toml", "receipts/PP3U/U1b/autorizzazione_U1b.toml"]
    mans = vcat(PP3_PHASE_MANIFESTS, ["receipts/PP3/F6/manifest_F6.toml", "receipts/PP3U/U1/manifest_U1.toml"])
    return Dict("code" => sort(code), "configs" => sort(cfg), "documents" => docs, "manifests" => mans)
end

function fingerprints_pp3u(repo, commit)
    F = pp3u_fixed_files(repo)
    fp = Dict{String,Any}("code_commit" => commit, "highs_runtime" => highs_runtime_version(), "highs_jl" => manifest_version(repo, "HiGHS"),
                          "highs_jll" => manifest_version(repo, "HiGHS_jll"), "julia" => string(VERSION))
    for (k, fs) in F; fp[k] = Dict(f => sha256_file(joinpath(repo, f)) for f in fs); end
    return fp
end

"""Fingerprints of the sealed preregistration against the repository and the runtime; the list of differences."""
function check_fingerprints_pp3u(repo, fp)
    bad = String[]
    highs_runtime_version() == fp["highs_runtime"] || push!(bad, "HiGHS $(highs_runtime_version()) invece di $(fp["highs_runtime"])")
    string(VERSION) == fp["julia"] || push!(bad, "Julia $(VERSION) invece di $(fp["julia"])")
    for k in ("code", "configs", "documents", "manifests"), (f, h) in fp[k]
        (isfile(joinpath(repo, f)) && sha256_file(joinpath(repo, f)) == h) || push!(bad, f)
    end
    Set(keys(fp["code"])) == Set(code_files_pp3(repo)) || push!(bad, "insieme dei file di codice")
    return bad
end

"""
Guard of the U3 (amendment, U1b): without config/pp3u/u3_autorizzazione.toml with approvata = true, citing the sealed preregistration
whose fingerprints all hold, it stops before any model is built.
"""
function pp3u_u3_authorization(repo)
    p = joinpath(repo, PP3U_AUTH); isfile(p) || error("U3 non autorizzata: $(PP3U_AUTH) mancante; nessun modello costruito")
    a = TOML.parsefile(p)
    get(a, "approvata", false) === true || error("U3 non autorizzata: approvata diversa da true in $(PP3U_AUTH); nessun modello costruito")
    pre = joinpath(repo, PP3U_PREREG); isfile(pre) || error("U3 rifiutata: $(PP3U_PREREG) mancante")
    sha256_file(pre) == get(a, "preregistration_sha256", "") || error("U3 rifiutata: la preregistrazione differisce da quella autorizzata")
    pr = TOML.parsefile(pre); haskey(pr, "fingerprints") || error("U3 rifiutata: la preregistrazione non e sigillata")
    bad = check_fingerprints_pp3u(repo, pr["fingerprints"])
    isempty(bad) || error("U3 rifiutata: impronte diverse dalla preregistrazione: $(join(bad, ", "))")
    Set(r["run_id"] for r in planned_runs_pp3u(pr)) == Set(r["run_id"] for r in pr["run"]) || error("U3 rifiutata: le esecuzioni pianificate differiscono dall'elenco sigillato")
    return a, pr
end

# ------------------------------------------------------------------------------------------------------------
# Context and provider.

"""
Context of a run of the U chains. kind = :f6 (real data: the guard of the F6 of PP3 with the U3 authorization, planned ids, one
attempt, budget) or :toy (toy register, at most pr["toy_budget"]["max_solves"] solves). provider: instance(s, tau; Cstar, C0open),
next(plan, inst, tau_next), fisher_j0(g, tau), bridge_reference() and production_reference() (read when used), Cref.
"""
function pp3u_ctx(; repo, pr, kind::Symbol, provider, auth = nothing, register, archive)
    planned = planned_runs_pp3u(pr)
    T = Dict{String,Vector{Vector{Any}}}(k => Vector{Vector{Any}}() for k in keys(pr["tables"]))
    ctx = Dict{Symbol,Any}(:repo => repo, :prereg => pr, :kind => kind, :provider => provider, :planned => planned, :planned_ids => Set(r["run_id"] for r in planned),
        :archive => archive, :T => T, :certified => Set{String}(), :complete => Set{Tuple{String,Int}}(), :plans => Dict{Tuple{String,Int},Any}(),
        :outcomes => Dict{Tuple{String,Int},String}(), :chains => Dict{String,Any}(), :errors => Dict{Tuple{String,Int},String}(), :bridge_passed => nothing)
    if kind == :f6
        ctx[:auth] = auth; ctx[:register] = Dict{String,Any}[]; ctx[:register_path] = register
    elseif kind == :toy
        ctx[:register] = register          # path of the toy register (pp3_optimize!, pp3_register_refusal!)
    else
        error("unknown kind $kind")
    end
    return ctx
end

"""Configuration id -> s, from the preregistration."""
pp3u_s_of(pr, cid) = only(Float64(s) for s in pr["grid"]["s"] if pp3u_config_id(s) == cid)

"""Rolling chain of one value of s (par. 4, 6 of PP3): an origin not complete, or an error, stops the chain."""
function run_chain_pp3u!(ctx, s)
    pr = ctx[:prereg]; P = ctx[:provider]; O = pr["origins"]["years"]; cid = pp3u_config_id(s)
    group = s in [Float64(b["s"]) for b in pr["bridge"]["pairs"]] ? "prova_ponte" : "catene"
    Cstar = C0open = nothing; out = Dict{Int,Any}()
    for (k, tau) in enumerate(O)
        inst, o = P.instance(s, tau; Cstar, C0open)
        r = try
            pp3_lex!(inst, o, pr, "$(cid).$(tau)", ctx)
        catch e
            ctx[:errors][(cid, tau)] = sprint(showerror, e); nothing
        end
        r === nothing && break
        harvest_pp3!(ctx, group, cid, tau, inst, o, r)
        out[tau] = Dict{Symbol,Any}(:inst => inst, :options => o, :complete => r["complete"], :Cstar => Cstar, :C0open => C0open)
        r["complete"] && push!(ctx[:complete], (cid, tau))
        release_models!(r, Set{Symbol}())
        r["complete"] || break
        k < length(O) && ((Cstar, C0open) = P.next(ctx[:plans][(cid, tau)], inst, O[k + 1]))
    end
    ctx[:chains][cid] = out
    return out
end

"""Bridge test (par. 4): s = 0 against C2 and s = 1 against C3 of the F6, lambda and L2 within the tolerance, at every origin."""
function bridge_pp3u!(ctx)
    pr = ctx[:prereg]; b = pr["bridge"]; tol = b["relative_tolerance"]; ref = ctx[:provider].bridge_reference(); passed = true
    E = Dict((r[1], r[2]) => r for r in ctx[:T]["esiti"])
    for p in b["pairs"], tau in pr["origins"]["years"]
        s = Float64(p["s"]); cid = pp3u_config_id(s); rc = p["reference_configuration"]; e = get(E, (cid, tau), nothing)
        lam = e === nothing ? missing : e[5]; l2 = e === nothing ? missing : e[7]
        certU = "$(cid).$(tau).L1" in ctx[:certified] && "$(cid).$(tau).L2" in ctx[:certified]
        rf = get(ref, (rc, tau), nothing)
        rl = (rf === nothing || ismissing(lam)) ? missing : reldiff(lam, rf.lambda); r2 = (rf === nothing || ismissing(l2)) ? missing : reldiff(l2, rf.L2)
        certR = rf !== nothing && rf.certified
        ok = certU && certR && !ismissing(rl) && !ismissing(r2) && rl <= tol && r2 <= tol
        res = ok ? "superata" : e === nothing ? "non_eseguita_in_U3" : (certR && !certU) ? "non_certificata_in_U3" : "NON_SUPERATA"
        passed &= ok
        push!(ctx[:T]["prova_ponte"], Any[s, cid, rc, tau, lam, rf === nothing ? missing : rf.lambda, rl, l2, rf === nothing ? missing : rf.L2, r2, certU, certR, res])
    end
    ctx[:bridge_passed] = passed
    return passed
end

"""
Grid intervals where lambda reaches 1 (par. 5), without interpolation and without assuming monotonicity: every pair of adjacent grid
values with lambda below 1 - tol at s_k and at least 1 - tol at s_{k+1} ("intervallo"), every return below ("ricaduta"), pairs with a
missing value ("non_determinabile"); "gia_a_s_minimo" if the first value reaches 1, "mai_entro_s_massimo" if none does.
"""
function pp3u_intervals(vals::Vector, tol)
    v = sort(vals; by = first); rows = Vector{Vector{Any}}()
    reach(x) = !ismissing(x) && x >= 1 - tol
    isempty(v) && return rows
    reach(v[1][2]) && push!(rows, Any[v[1][1], v[1][1], v[1][2], v[1][2], "gia_a_s_minimo"])
    for k in 1:length(v) - 1
        (s0, l0), (s1, l1) = v[k], v[k + 1]
        if ismissing(l0) || ismissing(l1)
            push!(rows, Any[s0, s1, l0, l1, "non_determinabile"])
        elseif !reach(l0) && reach(l1)
            push!(rows, Any[s0, s1, l0, l1, "intervallo"])
        elseif reach(l0) && !reach(l1)
            push!(rows, Any[s0, s1, l0, l1, "ricaduta"])
        end
    end
    any(x -> reach(x[2]), v) || push!(rows, Any[v[1][1], v[end][1], v[1][2], v[end][2], "mai_entro_s_massimo"])
    return rows
end

"""Monotonicity of lambda in s, recorded and not assumed (par. 5): decreases beyond tol x max(1, |lambda|) between adjacent values."""
function pp3u_monotonicity(vals::Vector, tol)
    v = sort([x for x in vals if !ismissing(x[2])]; by = first)
    dec = ["$(v[k][1])->$(v[k + 1][1]): $(v[k][2]) -> $(v[k + 1][2])" for k in 1:length(v) - 1 if v[k + 1][2] < v[k][2] - tol * max(1.0, abs(v[k][2]))]
    nmiss = length(vals) - length(v)
    return (length(v), isempty(dec), length(dec), join(dec, "; ") * (nmiss > 0 ? (isempty(dec) ? "" : "; ") * "$(nmiss) valori mancanti" : ""))
end

"""Tables of par. 5 from the harvested tables: lambda by (s, origin), main limiting row and its changes, intervals, monotonicity."""
function pp3u_outputs!(ctx)
    pr = ctx[:prereg]; T = ctx[:T]; tol = pr["outputs"]["lambda_reaches_one_tolerance"]; O = pr["origins"]["years"]
    grid = sort(Float64.(pr["grid"]["s"])); E = Dict((r[1], r[2]) => r for r in T["esiti"])
    lam = Dict{Tuple{Float64,Int},Any}()
    for s in grid, tau in O
        cid = pp3u_config_id(s); e = get(E, (cid, tau), nothing); certL1 = "$(cid).$(tau).L1" in ctx[:certified]
        l = (e === nothing || !certL1) ? missing : e[5]; lam[(s, tau)] = l
        push!(T["lambda_s"], Any[s, pp3u_label(s), cid, tau, e === nothing ? (haskey(ctx[:errors], (cid, tau)) ? "errore" : "non_eseguita_o_dipendente") : e[3],
                                 e === nothing ? false : e[4], certL1, l, ismissing(l) ? missing : 1 - l, e === nothing ? missing : e[7]])
    end
    key(r) = "$(r[4])|$(r[5])"
    main = Dict{Tuple{Float64,Int},Any}()
    for s in grid, tau in O
        cid = pp3u_config_id(s); rows = [r for r in T["attribuzione"] if r[1] == cid && r[2] == tau && r[3] == "L1"]
        isempty(rows) && (main[(s, tau)] = missing; continue)
        lim = [r for r in rows if r[11] == "limitante"]
        if isempty(lim)
            main[(s, tau)] = "nessuna"; push!(T["riga_principale"], Any[s, tau, "", "", "", missing, "nessuna_riga_limitante", 0])
        else
            r = first(lim); main[(s, tau)] = key(r); push!(T["riga_principale"], Any[s, tau, r[4], r[5], r[6], r[7], r[11], length(lim)])
        end
    end
    for tau in O, k in 1:length(grid) - 1
        a = main[(grid[k], tau)]; b = main[(grid[k + 1], tau)]
        (ismissing(a) || ismissing(b)) && ((ismissing(a) && ismissing(b)) || push!(T["cambio_riga"], Any[tau, grid[k], grid[k + 1], coalesce(a, "non_determinabile"), coalesce(b, "non_determinabile")]); continue)
        a == b || push!(T["cambio_riga"], Any[tau, grid[k], grid[k + 1], a, b])
    end
    for tau in O
        vals = [(s, lam[(s, tau)]) for s in grid]
        for r in pp3u_intervals(vals, tol); push!(T["intervallo_lambda_1"], vcat(Any[tau], r)); end
        n, nd, nd_, det = pp3u_monotonicity(vals, tol); push!(T["monotonia"], Any[tau, n, nd, nd_, det])
    end
    for ((cid, tau), e) in sort(collect(ctx[:errors]); by = first); push!(T["errori"], Any[cid, tau, e]); end
end

"""
Reference of the production evaluator (decision of U1b): planned and observed production of the reference configuration at 2017 prices
from the F6 tables of PP3, and its planned x (settori), by (origin, group). Read only after the plans of the chains are written.
"""
function pp3u_production_reference(settori, valprod, cid_ref)
    xr = Dict((parse(Int, r["origin"]), r["s32"]) => parse(Float64, r["x"]) for r in settori if r["configuration"] == cid_ref && parse(Int, r["year"]) == parse(Int, r["origin"]) + 1)
    vp = Dict((parse(Int, r["origin"]), r["s32"]) => r for r in valprod if r["configuration"] == cid_ref)
    numm(x) = x == "" ? missing : parse(Float64, x)
    return Dict(k => (x = xr[k], planned = numm(v["planned_2017_prices"]), observed = numm(v["observed_2017_prices"]), year = parse(Int, v["year"])) for (k, v) in vp if haskey(xr, k))
end

"""
Production planned (first applied year) against observed at 2017 prices, as PP3, with the price level of the reference configuration.
The rows carry the planned value and the ratio only, without the observed level and the difference (condition 3 of the approval of U1b).
"""
function eval_production_u(plans_x, ref)
    rows = Vector{Vector{Any}}()
    for ((cid, tau, g), x) in sort(collect(plans_x); by = first)
        r = get(ref, (tau, g), nothing)
        r === nothing && (push!(rows, Any[cid, tau, tau + 1, g, missing, missing]); continue)
        p = (ismissing(r.planned) || r.x == 0) ? missing : r.planned * x / r.x; o = r.observed
        push!(rows, Any[cid, tau, r.year, g, p, (ismissing(p) || ismissing(o) || o == 0) ? missing : p / o])
    end
    return rows
end
const PP3U_EVAL_PROD_HEADER = ["configuration", "origin", "year", "s32", "planned_2017_prices", "ratio"]

"""
Check without solves of the production evaluator (condition 1 of the approval of U1b): fed with the planned production of C2 (s = 0)
and of C3 (s = 1) of the F6 tables, the rule reproduces the planned value at 2017 prices and the ratio planned / observed of the F6
table of the same configuration within the tolerance, for every origin and group. Returns the rows and whether it passes.
"""
function pp3u_evaluator_check(repo, pr)
    tol = pr["evaluator"]["check_relative_tolerance"]
    verify_outputs(repo, "receipts/PP3/F6/manifest_F6.toml", "outputs")
    st, vp = (read_csv_dicts(joinpath(repo, f)) for f in pr["evaluator"]["production_reference_tables"])
    ref = pp3u_production_reference(st, vp, pr["evaluator"]["production_reference_configuration"])
    numm(x) = x == "" ? missing : parse(Float64, x)
    d(a, b) = (ismissing(a) && ismissing(b)) ? 0.0 : (ismissing(a) || ismissing(b)) ? Inf : reldiff(a, b)
    rows = Vector{Vector{Any}}(); ok = true
    for p in pr["bridge"]["pairs"]
        s = Float64(p["s"]); rc = p["reference_configuration"]; cid = pp3u_config_id(s)
        plans_x = Dict((cid, parse(Int, r["origin"]), r["s32"]) => parse(Float64, r["x"]) for r in st
                       if r["configuration"] == rc && parse(Int, r["year"]) == parse(Int, r["origin"]) + 1)
        U = Dict((r[2], r[4]) => r for r in eval_production_u(plans_x, ref))
        F = Dict((parse(Int, r["origin"]), r["s32"]) => r for r in vp if r["configuration"] == rc)
        (!isempty(F) && keys(F) == keys(U)) || (ok = false; push!(rows, Any[s, cid, rc, missing, "", missing, missing, Inf, missing, missing, Inf, false]); continue)
        for k in sort(collect(keys(F)))
            u = U[k]; f = F[k]; pf = numm(f["planned_2017_prices"]); rf = numm(f["ratio"])
            dp = d(u[5], pf); dr = d(u[6], rf); okk = dp <= tol && dr <= tol; ok &= okk
            push!(rows, Any[s, cid, rc, k[1], k[2], u[5], pf, dp, u[6], rf, dr, okk])
        end
    end
    return rows, ok
end
const PP3U_EVAL_CHECK_HEADER = ["s", "configuration_U", "configuration_F6", "origin", "s32", "planned_rule", "planned_F6", "planned_relative_difference",
                                "ratio_rule", "ratio_F6", "ratio_relative_difference", "passed"]

"""Evaluator of par. 5: production planned / observed, capacity of J° passed / F2 reference of the same variant (as PP3)."""
function pp3u_evaluator!(ctx)
    pr = ctx[:prereg]; T = ctx[:T]; P = ctx[:provider]; O = pr["origins"]["years"]
    plans_x = Dict{Tuple{String,Int,String},Float64}(); nexts = Dict{Tuple{String,String,Int,String},Float64}()
    for c in pr["configuration"], (tau, e) in get(ctx[:chains], c["id"], Dict())
        haskey(ctx[:plans], (c["id"], tau)) || continue
        plan = ctx[:plans][(c["id"], tau)]; inst = e[:inst]
        for (p, g) in enumerate(inst.base.products); plans_x[(c["id"], tau, g)] = plan["x"][1][p]; end
        if tau < last(O)
            for (k, g) in enumerate(inst.j0); nexts[(c["id"], c["j0"], tau, g)] = plan["Cn0"][1][k] * P.fisher_j0(g, tau + 1); end
        end
    end
    isempty(plans_x) && return
    append!(T["valutatore_produzione"], eval_production_u(plans_x, P.production_reference()))
    append!(T["valutatore_capacita_J0"], eval_capacity_j0(nexts, P.Cref))
end

"""Status of every planned run: termination from the register, or why it did not run."""
function run_statuses_pp3u(ctx)
    pr = ctx[:prereg]; dep = pr["dependencies"]; O = pr["origins"]["years"]
    reg = ctx[:kind] == :f6 ? Dict(e["run_id"] => e["termination"] for e in ctx[:register]) :
          (isfile(ctx[:register]) ? Dict(r["run_id"] => r["outcome"] for r in read_csv_dicts(ctx[:register])) : Dict{String,String}())
    rows = Vector{Vector{Any}}()
    for r in ctx[:planned]
        id = r["run_id"]; cid = r["configuration"]; tau = r["origin"]; k = findfirst(==(tau), O)
        lvname = r["level"] * (r["round"] > 0 ? "r$(r["round"])" : "")
        if haskey(reg, id)
            st = reg[id]; d = id in ctx[:certified] ? "certificata" : "non_certificata"
        elseif ctx[:bridge_passed] === false && r["group"] != "prova_ponte"
            st = dep["not_reached_status"]; d = "prova ponte non superata: U3 fermata"
        elseif any(t -> !((cid, t) in ctx[:complete]), O[1:k - 1])
            st = dep["dependent_status"]; d = "origine precedente della catena non completa"
        elseif haskey(ctx[:errors], (cid, tau))
            st = "interrotta_errore"; d = ctx[:errors][(cid, tau)]
        elseif any(x -> startswith(x, "$(cid).$(tau).") && haskey(reg, x) && !(x in ctx[:certified]), keys(reg))
            st = dep["dependent_status"]; d = "livello precedente non certificato"
        elseif !haskey(ctx[:chains], cid)
            st = dep["not_reached_status"]; d = "catena non eseguita"
        else
            st = "non_necessaria"; d = "regola d'arresto della sequenza (round del L3 o L4 senza righe libere)"
        end
        push!(rows, Any[id, r["group"], cid, tau, lvname, st, d])
    end
    return rows
end

"""
The U chains (par. 4, 5) on a context: chains of the bridge, bridge test, the other chains only if it passes, tables of par. 5,
evaluator, statuses. Returns the context; the caller writes the tables.
"""
function run_pp3u_chains!(ctx)
    run_pp3u_solves!(ctx); pp3u_post!(ctx)
    return ctx
end

"""Solves of the line U: chains of the bridge, bridge test, then the other chains only if it passes (par. 4)."""
function run_pp3u_solves!(ctx)
    pr = ctx[:prereg]; bs = [Float64(b["s"]) for b in pr["bridge"]["pairs"]]
    for s in bs; run_chain_pp3u!(ctx, s); end
    if bridge_pp3u!(ctx) || !pr["bridge"]["stop_on_failure"]
        for s in Float64.(pr["order"]["s"]); s in bs && continue; run_chain_pp3u!(ctx, s); end
    end
    return ctx
end

"""After the solves, no solver call: tables of par. 5, evaluator, statuses of the planned runs."""
function pp3u_post!(ctx)
    pp3u_outputs!(ctx); pp3u_evaluator!(ctx)
    ctx[:T]["stato_esecuzioni"] = run_statuses_pp3u(ctx)
    return ctx
end

"""Writes the tables of the preregistration (only those, with their columns)."""
function pp3u_write_tables(ctx, out)
    mkpath(out)
    for (k, h) in ctx[:prereg]["tables"]; write_csv(joinpath(out, k * ".csv"), h, ctx[:T][k]); end
end

"""Provider of the real data: instances of the F2 of the line U (tables data/pp3u/f2), Fisher factors of PP2 and PP3, F6 references."""
function pp3u_real_provider(repo, pr, X)
    jstar = [g for g in X[:cls].groups if X[:cls].capacity_active[g]]; D = X[:DU]
    instance(s, tau; Cstar = nothing, C0open = nothing) = assemble_pp3(repo, X[:reader], X[:cls], X[:pr2], pr, D, pp3u_config_id(s), tau; Cstar, C0open)
    next(plan, inst, tn) = next_opening_pp3(plan, fisher_factors(X[:reader], jstar, tn), fisher_j0(D, inst.j0, tn))
    fj(g, tn) = only(fisher_j0(D, [g], tn))
    function bridge_reference()
        verify_outputs(repo, "receipts/PP3/F6/manifest_F6.toml", "outputs")
        es = read_csv_dicts(joinpath(repo, pr["bridge"]["reference_outcomes"])); ce = read_csv_dicts(joinpath(repo, pr["bridge"]["reference_certifications"]))
        cert = Set(r["run_id"] for r in ce if r["certified"] == "true")
        return Dict((r["configuration"], parse(Int, r["origin"])) => (lambda = parse(Float64, r["lambda"]), L2 = parse(Float64, r["L2_objective"]),
                     certified = "$(r["configuration"]).$(r["origin"]).L1" in cert && "$(r["configuration"]).$(r["origin"]).L2" in cert)
                    for r in es if r["lambda"] != "" && r["L2_objective"] != "")
    end
    function production_reference()
        verify_outputs(repo, "receipts/PP3/F6/manifest_F6.toml", "outputs")
        st, vp = (read_csv_dicts(joinpath(repo, f)) for f in pr["evaluator"]["production_reference_tables"])
        return pp3u_production_reference(st, vp, pr["evaluator"]["production_reference_configuration"])
    end
    Cref = Dict((parse(Int, r["origin"]), r["variant"], r["s32"]) => parse(Float64, r["C_reference_tau_plus_1"]) for r in D["cap"])
    return (instance = instance, next = next, fisher_j0 = fj, bridge_reference = bridge_reference, production_reference = production_reference, Cref = Cref)
end

"""
U3 (only with the authorization): guard first, then the chains on real data, tables, register. Without config/pp3u/u3_autorizzazione.toml
approved it stops before any model is built.
"""
function run_pp3u_u3(; repo::AbstractString = REPO_ROOT)
    auth, pr = pp3u_u3_authorization(repo)
    reg = joinpath(repo, pr["paths"]["register"]); isfile(reg) && error("U3 rifiutata: il registro esiste; una nuova esecuzione richiede una nuova autorizzazione")
    cu = TOML.parsefile(joinpath(repo, "config", "pp3u", "u.toml")); X = pp3u_context(repo, cu)
    ctx = pp3u_ctx(; repo, pr, kind = :f6, provider = pp3u_real_provider(repo, pr, X), auth, register = reg, archive = joinpath(repo, pr["paths"]["archive"]))
    mkpath(dirname(reg)); mkpath(ctx[:archive]); started = now(UTC)
    run_pp3u_chains!(ctx); pp3u_write_tables(ctx, joinpath(repo, pr["paths"]["out"]))
    return Dict{String,Any}("started_utc" => string(started), "finished_utc" => string(now(UTC)), "solves" => length(ctx[:register]),
                            "bridge_passed" => ctx[:bridge_passed], "ctx" => ctx)
end
