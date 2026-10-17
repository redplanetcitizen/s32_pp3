# F6 engine of S32-PP2 (par. 6, 7, 8, 9), written and fingerprinted in F5 with config/f5_preregistrazione.toml. It runs the
# 206 preregistered optimizations in order: bridge test, rolling chains of every configuration, scale test, duals sample,
# multiple optima; certification, outcomes, dependencies, attribution, informativeness of L3 and the tables of par. 8.
# No optimization on real data can run until config/f6_autorizzazione.toml is approved and cites the fingerprints of the
# preregistration manifest and of the code. The evaluator (evaluator/f6_evaluator.jl) is separate and not loaded here.

load_prereg(repo) = TOML.parsefile(joinpath(repo, "config", "f5_preregistrazione.toml"))

"""Code files whose fingerprints the preregistration fixes (tests excluded): package, sources, scripts, evaluator."""
function code_files_f5(repo)
    fs = ["Project.toml", "Manifest.toml"]
    for d in ("src", "src/pp1", "src/pp1_extracts", "src/vendor/s15", "scripts", "evaluator")
        isdir(joinpath(repo, d)) || continue
        append!(fs, [d * "/" * f for f in readdir(joinpath(repo, d)) if endswith(f, ".jl")])
    end
    return sort(fs)
end

"""One digest of the code: SHA-256 of the lines 'path sha256' of every code file."""
code_fingerprint_f5(repo) = bytes2hex(sha256(join(["$(f) $(sha256_file(joinpath(repo, f)))" for f in code_files_f5(repo)], "\n")))

prereg_config(prereg, id) = only(c for c in prereg["configuration"] if c["id"] == id)

# ------------------------------------------------------------------------------------------------------------
# Planned runs: the 206 optimizations of the budget, in execution order, with their dependencies.

function planned_runs(prereg)
    runs = Vector{Dict{String,Any}}()
    add(id, group, cfg, origin, level, what, dep) = push!(runs, Dict{String,Any}("run_id" => id, "group" => group, "configuration" => cfg,
        "origin" => origin, "level" => level, "what" => what, "depends_on" => dep))
    O = prereg["origins"]["years"]; b = prereg["bridge"]
    for (k, y) in enumerate(b["years"]), (l, lev) in enumerate(("L1", "L2", "L3"))
        dep = l > 1 ? "bridge.$(y).L$(l - 1)" : (k > 1 ? "bridge.$(b["years"][k - 1]).L3" : "")
        add("bridge.$(y).$(lev)", "prova_ponte", "bridge_pp1", y - 1, lev, "livello lessicografico in modalita S32-PP1", dep)
    end
    for g in prereg["order"]["groups"]
        any(c -> c["id"] == g, prereg["configuration"]) || continue
        c = prereg_config(prereg, g)
        lv = c["mode"] == "pp1" ? ["L1", "L2", "L3"] : c["priority"] ? ["L1a", "L1b", "L2", "L3", "L4"] : ["L1", "L2", "L3", "L4"]
        for (k, tau) in enumerate(O), (l, lev) in enumerate(lv)
            dep = l > 1 ? "$(g).$(tau).$(lv[l - 1])" : (k > 1 ? "$(g).$(O[k - 1]).$(last(lv))" : "")
            add("$(g).$(tau).$(lev)", "istanze", g, tau, lev, "livello lessicografico", dep)
        end
    end
    st = prereg["scale_test"]
    for tau in st["origins"], (l, lev) in enumerate(("L1", "L2", "L3", "L4"))
        dep = l > 1 ? "scale.$(tau).L$(l - 1)" : "$(st["configuration"]).$(tau).L4"
        add("scale.$(tau).$(lev)", "prova_di_scala", st["configuration"], tau, lev, "centrale in unita originali, confronto con $(st["configuration"]).$(tau).$(lev)", dep)
    end
    ds = prereg["duals_sample"]
    for tau in ds["origins"], lev in ds["levels"], par in ds["parameters"]
        add("duals.$(tau).$(lev).$(par)", "campione_duali", ds["configuration"], tau, lev, "perturbazione unilaterale di $(par)", "$(ds["configuration"]).$(tau).L3")
    end
    mo = prereg["multiple_optima"]
    for tau in mo["origins"], k in 1:mo["sectors"], sense in ("min", "max")
        add("optima.$(tau).S$(k).$(sense)", "ottimi_multipli", mo["configuration"], tau, "L4", "$(sense) di J nel settore $(k) per J centrale",
            "$(mo["configuration"]).$(tau).L4")
    end
    bu = prereg["budget"]
    length(runs) == bu["total"] == sum(v for (k, v) in bu if k != "total") || error("planned runs $(length(runs)) differ from the budget $(bu["total"])")
    length(unique(r["run_id"] for r in runs)) == length(runs) || error("duplicate run ids")
    return runs
end
const RUNS_HEADER = ["run_id", "group", "configuration", "origin", "level", "what", "depends_on"]

# ------------------------------------------------------------------------------------------------------------
# Authorization and solve guard: approved authorization, planned id, one attempt, budget, time limit, solver options.

const F6_REGISTER = Vector{Dict{String,Any}}()

"""Inputs fingerprinted in F5 are unchanged (the approval states of the cards are read at run time and excluded)."""
function verify_preregistered_inputs(repo)
    mf = TOML.parsefile(joinpath(repo, "receipts", "F5", "manifest_F5.toml"))
    bad = [f for (f, h) in mf["inputs"] if !startswith(f, "config/schede/") && sha256_file(joinpath(repo, f)) != h]
    isempty(bad) || error("inputs differ from the F5 preregistration: $(join(bad, ", "))")
    return true
end

"""F6 authorization, or nothing. It must be approved and cite the current preregistration manifest and code fingerprints."""
function f6_authorization(repo)
    p = joinpath(repo, "config", "f6_autorizzazione.toml")
    isfile(p) || return nothing
    a = TOML.parsefile(p)
    get(a, "approvata", false) === true || return nothing
    a["preregistration_manifest_sha256"] == sha256_file(joinpath(repo, "receipts", "F5", "manifest_F5.toml")) ||
        error("F6 authorization: preregistration manifest differs")
    a["code_fingerprint"] == code_fingerprint_f5(repo) || error("F6 authorization: code differs from the preregistered code")
    verify_preregistered_inputs(repo)
    return a
end

function f6_optimize!(model, run_id::String, ctx)
    ctx[:auth] === nothing && error("solve on real data refused: F6 not authorized ($run_id)")
    run_id in ctx[:planned_ids] || error("run $run_id is not preregistered")
    any(r -> r["run_id"] == run_id, F6_REGISTER) && error("run $run_id: a second attempt is refused (par. 9)")
    pr = ctx[:prereg]
    length(F6_REGISTER) < pr["budget"]["total"] || error("F6 budget exhausted: approval required for $run_id")
    set_time_limit_sec(model, pr["solver"]["time_limit_seconds"])
    for (k, v) in pr["solver"]["highs_options"]; set_attribute(model, k, v); end
    entry = Dict{String,Any}("run_id" => run_id, "termination" => "IN_CORSO", "utc" => string(now(UTC)))
    push!(F6_REGISTER, entry)                  # registered before the solver starts: errors and timeouts consume the budget
    try
        entry["seconds"] = @elapsed optimize!(model)
    catch e
        entry["termination"] = "ERRORE: " * sprint(showerror, e); rethrow()
    end
    entry["termination"] = string(termination_status(model))
    entry["primal"] = string(primal_status(model)); entry["dual"] = string(dual_status(model))
    return model
end

# ------------------------------------------------------------------------------------------------------------
# One level, one lexicographic sequence.

"""
Informativeness of L3 (preregistration, section l3_informativeness): s0 = s* + sum_k y_k eps_k over the anchor rows keep_*,
y_k their shadow prices in the L3 solution; non informative if s0 <= max(1e-9, 1e-7 |s*|). Rows attaining the minimum.
"""
function l3_informativeness(model, cons, v, z, anchors, o::WindowOptions)
    terms = Tuple{Float64,Float64}[]
    for (name, key) in (("keep_L1", :L1), ("keep_L2", :L2), ("keep_L1a", :L1a), ("keep_L1b", :L1b))
        haskey(cons, name) || continue
        for (_, ref) in cons[name]; push!(terms, (shadow(model, ref), eps_keep(anchors[key], o.lex))); end
    end
    s0, cls_ = l3_class(z, terms)
    tol = max(1e-9, 1e-7 * abs(z))
    rows = [(f, lab, value(e) / r) for (f, lab, e, r) in v[:margins] if value(e) / r <= z + tol]
    return Dict{String,Any}("s_star" => z, "s0" => s0, "class" => cls_, "min_rows" => rows)
end

"""s0 = s* + sum_k y_k eps_k (y_k: derivative of s* w.r.t. the right-hand side of anchor k) and the class of L3."""
function l3_class(s, terms)
    s0 = s + sum((y * e for (y, e) in terms); init = 0.0)
    return s0, s0 <= max(1e-9, 1e-7 * abs(s)) ? "non_informativo" : "informativo"
end

"""Tables of the F6 in `dir` (one CSV per table)."""
function write_f6_tables(dir, T)
    mkpath(dir)
    for (k, rows) in T; write_csv(joinpath(dir, k * ".csv"), F6_HEADERS[k], rows); end
end

"""Solve one level under the F6 guard and certify it; the result carries plan, report, attribution, L3 information."""
function run_level_f6!(ctx, inst, o::WindowOptions, run_id, level, anchors)
    tol = ctx[:prereg]["tolerances"]
    model, cons, v = build_window(inst, level, o; anchors)
    f6_optimize!(model, run_id, ctx)
    cert = certify(model, tol)
    res = Dict{String,Any}("run_id" => run_id, "level" => level, "cert" => cert)
    cert["status"] == string(INFEASIBLE) && (res["farkas"] = verify_farkas(model; tol = tol["farkas"]))
    ctx[:outcome][run_id] = cert["ok"] ? "certificata" : (cert["status"] == string(INFEASIBLE) && get(get(res, "farkas", Dict()), "valid", false)) ?
                            "inammissibile" : "fallimento_numerico"
    if cert["ok"]
        z = objective_value(model)
        res["z"] = z; res["plan"] = window_values(v, o); res["report"] = window_report(model, cons, level, o)
        level in (:L1, :L1a) && (res["attribution"] = attribution(model, cons, v, o; tol_active = tol["active_relative"],
                                     tol_S = tol["sensitivity_nonzero"], small = tol["small_row_million"]))
        level == :L3 && o.mode == :pp2 && (res["l3"] = l3_informativeness(model, cons, v, z, anchors, o))
        res["model"] = model; res["cons"] = cons; res["v"] = v
    end
    ctx[:results][run_id] = res
    return res
end

"""Lexicographic sequence of one instance; a level runs only if the previous one ended certified."""
function run_lex_f6!(ctx, inst, o::WindowOptions, base)
    anchors = Dict{Symbol,Float64}(); out = Dict{Symbol,Any}()
    for level in levels_of(o)
        res = run_level_f6!(ctx, inst, o, "$(base).$(level)", level, copy(anchors))
        out[level] = res
        res["cert"]["ok"] || break
        anchors[level] = res["z"]
    end
    r1 = out[first(levels_of(o))]
    out[:outcome] = window_outcome(r1["cert"], get(r1, "z", NaN), ctx[:prereg]["tolerances"]["lambda_classification"]; farkas = get(r1, "farkas", nothing))
    out[:complete] = all(l -> haskey(out, l) && out[l]["cert"]["ok"], levels_of(o))
    out[:anchors] = anchors; out[:inst] = inst; out[:options] = o
    return out
end

dependency_ok(ctx, dep) = dep == "" || get(ctx[:outcome], dep, "") == "certificata"

# ------------------------------------------------------------------------------------------------------------
# Groups of runs.

"""Bridge test (par. 7). Returns the comparison rows and whether the test passed; a failure stops the F6."""
function run_bridge_f6!(ctx)
    pr = ctx[:prereg]; b = pr["bridge"]; cls = ctx[:cls]
    inp, bprov = pp1_bridge_inputs(normpath(joinpath(ctx[:repo], b["pp1_repository"])), b["pp1_commit"])
    lex = Dict{String,Any}("epsilon_absolute" => pr["tolerances"]["epsilon_absolute"], "epsilon_relative" => pr["tolerances"]["epsilon_relative"])
    o = WindowOptions(; mode = :pp1, scale = pr["scale"]["money_divisor"], normalize_v9 = pr["scale"]["normalize_v9"], presolve = false, lex)
    rows = Vector{Vector{Any}}(); passed = true; C = nothing; out = Dict{Int,Any}()
    for y in b["years"]
        if y != first(b["years"])
            prev = out[y - 1]
            prev[:complete] || (passed = false; break)
            C = prev[:L3]["plan"]["Cn"][1]
        end
        inst = window_from_pp1(pp1_bridge_instance(inp, bprov, cls, y; C); kind = :bridge)
        r = run_lex_f6!(ctx, inst, o, "bridge.$(y)"); out[y] = r
        lam = get(r[:L1], "z", NaN); l2 = haskey(r, :L2) ? get(r[:L2], "z", NaN) : NaN; l3 = haskey(r, :L3) ? get(r[:L3], "z", NaN) : NaN
        el = b["lambda_$(y)"]; e2 = b["L2_$(y)"]; e3 = b["L3_$(y)_billion_hours"]
        ok = abs(lam - el) <= b["lambda_tolerance"] && abs(l2 - e2) <= b["objectives_relative_tolerance"] * abs(e2) &&
             abs(l3 - e3) <= b["objectives_relative_tolerance"] * abs(e3)
        passed &= ok
        push!(rows, Any[y, lam, el, l2, e2, l3, e3, ok ? "superata" : "NON_SUPERATA"])
    end
    return rows, passed, out
end

"""Rolling chain of one configuration (par. 6): origins in order, opening capacity from the previous plan."""
function run_chain_f6!(ctx, id)
    pr = ctx[:prereg]; O = pr["origins"]["years"]; c = prereg_config(pr, id); out = Dict{Int,Any}()
    blocked = [k for k in c["requires_cards"] if !(haskey(ctx[:cards], k) && ctx[:cards][k]["approvazione"]["approvata"] === true)]
    if !isempty(blocked)
        ctx[:blocked][id] = blocked; return out
    end
    C = KA = KF = nothing; jstar = [g for g in ctx[:cls].groups if ctx[:cls].capacity_active[g]]
    for (k, tau) in enumerate(O)
        first_run = "$(id).$(tau).$(c["mode"] == "pp1" ? "L1" : c["priority"] ? "L1a" : "L1")"
        dep = only(r for r in ctx[:planned] if r["run_id"] == first_run)["depends_on"]
        dependency_ok(ctx, dep) || break
        inst, o = assemble_window(ctx[:reader], ctx[:cls], pr, id, tau; C, KA, KF)
        r = run_lex_f6!(ctx, inst, o, "$(id).$(tau)"); out[tau] = r
        r[:complete] || break
        k < length(O) && ((C, KA, KF) = next_opening(r[last(levels_of(o))]["plan"], fisher_factors(ctx[:reader], jstar, O[k + 1])))
    end
    ctx[:chains][id] = out
    return out
end

"""Scale test (par. 7): the central configuration in original units with the opening capacity of the central run."""
function run_scale_f6!(ctx)
    pr = ctx[:prereg]; st = pr["scale_test"]; rows = Vector{Vector{Any}}(); ch = get(ctx[:chains], st["configuration"], Dict())
    for tau in st["origins"]
        haskey(ch, tau) && ch[tau][:complete] || continue
        dep = only(r for r in ctx[:planned] if r["run_id"] == "scale.$(tau).L1")["depends_on"]
        dependency_ok(ctx, dep) || continue
        base = ch[tau]; inst = base[:inst]; o0 = base[:options]
        o = WindowOptions(; mode = o0.mode, phi = o0.phi, rho = o0.rho, priority = o0.priority, scale = st["money_divisor"],
                          normalize_v9 = st["normalize_v9"], presolve = false, lex = o0.lex)
        r = run_lex_f6!(ctx, inst, o, "scale.$(tau)")
        for level in levels_of(o)
            a = base[level]; b2 = get(r, level, Dict{String,Any}())
            if !haskey(b2, "z")
                push!(rows, Any[tau, string(level), a["z"], missing, missing, missing, "non_valutabile", "non_valutabile"]); continue
            end
            dz = level == :L1 ? abs(a["z"] - b2["z"]) : abs(a["z"] - b2["z"]) / max(1.0, abs(a["z"]))
            ok = level == :L1 ? dz <= st["lambda_absolute"] : dz <= st["objective_relative"]
            dp = 0.0
            for k in ("x", "q", "A", "F", "J", "Cn"), t in eachindex(a["plan"][k])
                dp = max(dp, maximum(abs.(a["plan"][k][t] .- b2["plan"][k][t]) ./ max.(1.0, abs.(a["plan"][k][t]))))
            end
            push!(rows, Any[tau, string(level), a["z"], b2["z"], dz, dp, ok ? "superata" : "non_superata",
                            dp <= st["plan_relative"] ? "piano_coincide" : "piano_diverso_compatibile_con_ottimi_multipli"])
        end
    end
    return rows
end

"""Parameter key of the duals sample: sector with the largest |S| on the level (ties alphabetical), or "" for B_est."""
function duals_target(model, cons, v, par)
    par == "B_est" && return ""
    inst = v[:inst]
    S = [(abs(level_sensitivity(model, cons, v, par, j)), j) for j in inst.jstar]
    m = maximum(first.(S))
    return first(sort([j for (s, j) in S if s == m]))
end

"""Duals sample (par. 8) on the base runs of the central configuration."""
function run_duals_f6!(ctx)
    pr = ctx[:prereg]; ds = pr["duals_sample"]; ch = get(ctx[:chains], ds["configuration"], Dict()); rows = Vector{Vector{Any}}()
    theta = ds["relative_step"]
    for tau in ds["origins"], lev in ds["levels"], par in ds["parameters"]
        id = "duals.$(tau).$(lev).$(par)"
        dependency_ok(ctx, "$(ds["configuration"]).$(tau).L3") || continue
        base = ch[tau]; level = Symbol(lev); br = base[level]
        key = duals_target(br["model"], br["cons"], br["v"], par)
        S = level_sensitivity(br["model"], br["cons"], br["v"], par, key)
        inst = perturbed_instance(base[:inst], par, key, theta)
        lv = levels_of(base[:options]); anchors = Dict{Symbol,Float64}(l => base[l]["z"] for l in lv[1:findfirst(==(level), lv) - 1])
        res = run_level_f6!(ctx, inst, base[:options], id, level, anchors)
        z0 = br["z"]
        if res["cert"]["ok"]
            dz = res["z"] - z0; pred = S * theta
            okc = abs(dz - pred) <= ds["conformity_relative"] * abs(pred) + ds["conformity_absolute"] * max(1.0, abs(z0))
            push!(rows, Any[id, tau, lev, par, key, S, pred, z0, res["z"], dz, okc ? "conforme" : "diagnostica_non_conclusa", res["cert"]["status"]])
        else
            push!(rows, Any[id, tau, lev, par, key, S, S * theta, z0, missing, missing, "diagnostica_non_conclusa", res["cert"]["status"]])
        end
    end
    return rows
end

"""Multiple optima (par. 8): minimum and maximum of J of the first year in the 5 sectors with the largest central J."""
function run_optima_f6!(ctx)
    pr = ctx[:prereg]; mo = pr["multiple_optima"]; ch = get(ctx[:chains], mo["configuration"], Dict()); rows = Vector{Vector{Any}}()
    for tau in mo["origins"]
        dependency_ok(ctx, "$(mo["configuration"]).$(tau).L4") || continue
        base = ch[tau]; inst = base[:inst]; o = base[:options]; lv = levels_of(o)
        Jc = base[:L4]["plan"]["J"][1]
        order = sort(collect(eachindex(inst.jstar)); by = j -> (-Jc[j], inst.jstar[j]))[1:mo["sectors"]]
        anchors = Dict{Symbol,Float64}(l => base[l]["z"] for l in lv[1:end - 1]); z4 = base[:L4]["z"]
        for (k, j) in enumerate(order)
            lohi = Float64[]; st = String[]
            for sense in ("min", "max")
                model, cons, v = build_window(inst, :L4, o; anchors)
                @constraint(model, objective_function(model) >= z4 - eps_keep(z4, o.lex))
                @objective(model, sense == "min" ? MIN_SENSE : MAX_SENSE, v[:J][1][j])
                id = "optima.$(tau).S$(k).$(sense)"
                f6_optimize!(model, id, ctx)
                cert = certify(model, pr["tolerances"])
                ctx[:outcome][id] = cert["ok"] ? "certificata" : "fallimento_numerico"
                push!(lohi, cert["ok"] ? o.scale * objective_value(model) : NaN); push!(st, cert["status"])
            end
            w = lohi[2] - lohi[1]; c = Jc[j]
            flag = isnan(w) ? "non_concluso" : c < mo["flag_absolute_million"] ? (w > mo["flag_absolute_million"] ? "segnalato" : "entro") :
                   (w / c > mo["flag_relative"] ? "segnalato" : "entro")
            push!(rows, Any[tau, k, inst.jstar[j], c, lohi[1], lohi[2], w, c > 0 ? w / c : missing, flag, join(st, ";")])
        end
    end
    return rows
end

"""Status of every planned run: executed outcome, blocked by a card, dependent, or not executed."""
function run_statuses(ctx)
    pr = ctx[:prereg]; dep = pr["dependencies"]; st = Dict{String,Tuple{String,String}}()
    for r in ctx[:planned]
        id = r["run_id"]
        if haskey(ctx[:outcome], id)
            st[id] = (ctx[:outcome][id], "")
        elseif any(e -> e["run_id"] == id, F6_REGISTER)
            st[id] = ("fallimento_numerico", "errore durante l'esecuzione")
        elseif haskey(ctx[:blocked], r["configuration"])
            st[id] = (dep["blocked_status"], "scheda: " * join(ctx[:blocked][r["configuration"]], ";"))
        elseif r["depends_on"] != "" && get(st, r["depends_on"], ("", ""))[1] != "certificata"
            st[id] = (dep["dependent_status"], r["depends_on"])
        else
            st[id] = ("non_eseguita", "")
        end
    end
    return st
end

# ------------------------------------------------------------------------------------------------------------
# Tables of par. 8 (original units: millions of dollars at origin prices, millions of hours).

function f6_tables(ctx)
    T = Dict{String,Vector{Vector{Any}}}(k => Vector{Vector{Any}}() for k in ("outcomes", "levels", "reports", "attribution", "negative_capacity_S",
        "l3", "plan_capacity", "plan_consumption", "plan_imports", "plan_aggregates"))
    for (id, ch) in sort(collect(ctx[:chains]); by = first), (tau, r) in sort(collect(ch); by = first)
        inst = r[:inst]; o = r[:options]; lv = levels_of(o)
        push!(T["outcomes"], Any[id, tau, r[:outcome], r[:complete]])
        for level in lv
            haskey(r, level) || continue
            x = r[level]; c = x["cert"]
            push!(T["levels"], Any[id, tau, string(level), x["run_id"], c["status"], c["ok"], get(x, "z", missing), get(c, "primal_residual_scaled", missing),
                                   get(c, "dual_residual_scaled", missing), get(c, "relative_gap", missing), get(c, "complementarity_scaled", missing)])
            haskey(x, "z") || continue
            for rr in x["report"]; push!(T["reports"], vcat(Any[id, tau], rr)); end
            if haskey(x, "attribution")
                for a in x["attribution"]
                    push!(T["attribution"], vcat(Any[id, tau, string(level)], a))
                    (a[1] == ctx[:prereg]["report_negative_capacity_S"]["family"] && a[4] < ctx[:prereg]["report_negative_capacity_S"]["threshold"]) &&
                        push!(T["negative_capacity_S"], Any[id, tau, a[2], a[4], a[8]])
                end
            end
            if haskey(x, "l3")
                l = x["l3"]
                push!(T["l3"], Any[id, tau, l["s_star"], l["s0"], l["class"], join(["$(f):$(lab)" for (f, lab, _) in l["min_rows"]], ";")])
            end
        end
        lastl = last(lv); haskey(r, lastl) && haskey(r[lastl], "plan") || continue
        pl = r[lastl]["plan"]
        for t in 1:inst.W
            for (k, j) in enumerate(inst.jstar)
                push!(T["plan_capacity"], Any[id, tau, tau + t, j, pl["A"][t][k], pl["F"][t][k], pl["J"][t][k], pl["Cn"][t][k]])
            end
            for (p, g) in enumerate(inst.products)
                push!(T["plan_consumption"], Any[id, tau, tau + t, g, pl["c"][t][p, 1], inst.chat[t][p, 1], pl["c"][t][p, 2], inst.chat[t][p, 2],
                                                 inst.chat[t][p, 1] - pl["c"][t][p, 1], inst.chat[t][p, 2] - pl["c"][t][p, 2]])
                push!(T["plan_imports"], Any[id, tau, tau + t, g, get(pl["m"][t], p, 0.0), pl["q"][t][p], pl["x"][t][p]])
            end
            hours = sum(inst.ell .* pl["x"][t])
            push!(T["plan_aggregates"], Any[id, tau, tau + t, string(lastl), pl["lambda"], pl["lambda_P"], pl["lambda_R"], hours, inst.H[t],
                                            hours / inst.H[t], sum(values(pl["m"][t]); init = 0.0), inst.Best, pl["s"]])
        end
    end
    return T
end
const F6_HEADERS = Dict(
    "outcomes" => ["configuration", "origin", "outcome", "complete"],
    "levels" => ["configuration", "origin", "level", "run_id", "status", "certified", "objective", "primal_residual_scaled", "dual_residual_scaled",
                 "relative_gap", "complementarity_scaled"],
    "reports" => vcat(["configuration", "origin"], WREPORT_HEADER),
    "attribution" => vcat(["configuration", "origin", "level"], ATTR_HEADER),
    "negative_capacity_S" => ["configuration", "origin", "sector", "S", "class"],
    "l3" => ["configuration", "origin", "s_star", "s0_without_epsilon", "classification", "rows_at_minimum"],
    "plan_capacity" => ["configuration", "origin", "year", "s32", "A", "F_or_S", "J", "C_next"],
    "plan_consumption" => ["configuration", "origin", "year", "s32", "c_households", "chat_households", "c_government", "chat_government",
                           "gap_from_forecast_households", "gap_from_forecast_government"],
    "plan_imports" => ["configuration", "origin", "year", "s32", "imports_m", "commodity_output_q", "industry_output_x"],
    "plan_aggregates" => ["configuration", "origin", "year", "level", "lambda", "lambda_P", "lambda_R", "hours_million", "H_million",
                          "hours_over_H", "imports_total", "B_est", "s_star"])

# ------------------------------------------------------------------------------------------------------------
# The F6 run (only after authorization).

"""Context of the F6: preregistration, authorization (or nothing), plan reader, planned runs, cards."""
function f6_context(repo)
    pr = load_prereg(repo)
    planned = planned_runs(pr)
    cls = load_classification(joinpath(repo, "config", "s32_classification.toml"))
    cards = Dict(c["id"] => c for c in load_gaps(joinpath(repo, "config", "schede")))
    return Dict{Symbol,Any}(:repo => repo, :prereg => pr, :auth => f6_authorization(repo), :planned => planned,
        :planned_ids => Set(r["run_id"] for r in planned), :reader => PlanReader(repo), :cls => cls, :cards => cards,
        :outcome => Dict{String,String}(), :results => Dict{String,Any}(), :chains => Dict{String,Any}(), :blocked => Dict{String,Vector{String}}())
end

"""Every run in preregistered order. Stops after the bridge test if it fails (par. 7)."""
function run_f6(; repo::AbstractString = REPO_ROOT)
    ctx = f6_context(repo)
    ctx[:auth] === nothing && error("F6 not authorized: config/f6_autorizzazione.toml missing or not approved")
    started = now(UTC)
    brows, passed, _ = run_bridge_f6!(ctx)
    out = Dict{String,Any}("bridge" => brows, "bridge_passed" => passed, "started_utc" => string(started))
    if passed
        for g in ctx[:prereg]["order"]["groups"]
            any(c -> c["id"] == g, ctx[:prereg]["configuration"]) && run_chain_f6!(ctx, g)
        end
        out["scale"] = run_scale_f6!(ctx); out["duals"] = run_duals_f6!(ctx); out["optima"] = run_optima_f6!(ctx)
    end
    out["statuses"] = run_statuses(ctx); out["tables"] = f6_tables(ctx); out["register"] = copy(F6_REGISTER)
    out["finished_utc"] = string(now(UTC)); out["ctx"] = ctx
    return out
end
