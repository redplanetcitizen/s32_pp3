# Toy economy of F3 (S32-PP2): instances from config/f3_toy.toml, the hand point of every case (checked without solving
# against each level model) and the toy run under the persistent register (at most 40 solves in F3).

"""Toy instance of a case; `C`, `KA`, `KF` override the opening stocks (chain)."""
function toy_window(cm, case; C = nothing, KA = nothing, KF = nothing)
    W = case["W"]; Cv = C === nothing ? get(case, "C", get(case, "KA", 0.0) + get(case, "KF", 0.0)) : C
    KAv = KA === nothing ? get(case, "KA", Cv) : KA; KFv = KF === nothing ? get(case, "KF", 0.0) : KF
    return WindowInstance(; kind = :toy, label = "toy_" * case["id"], origin = 0, W, products = ["g"], jstar = ["g"], components = ["h"],
        B = zeros(1, 1), D = ones(1, 1), fexo = [Float64(case["fexo"])], ell = [Float64(cm["ell"])], ubar = [Float64(cm["ubar"])],
        d = [Float64(cm["d"])], dF = [Float64(cm["dF"])], kappa = [Float64(cm["kappa"])], m = fill(Float64(cm["m"]), 1, 1),
        pi_ = fill(Float64(cm["pi"]), 1, 1), chat = [fill(Float64(v), 1, 1) for v in case["chat"]], H = Float64.(case["H"]),
        sbar = [Float64(case["sbar"])], Best = Float64(case["Best"]), supply_ref = [Float64(case["supply_ref"])],
        C = [Float64(Cv)], KA = [Float64(KAv)], KF = [Float64(KFv)], xfix = [Float64(case["xfix"])], xcons = [Float64(case["xcons"])])
end

toy_options(cm, case) = WindowOptions(; mode = Symbol(case["mode"]), phi = Float64(cm["phi"]), rho = Float64(get(case, "rho", 0.0)),
                                      scale = 1.0, normalize_v9 = true, presolve = false)

"""
Point of the hand solution in the variables of a level model (single good): from c, A, F (S), J, imports and R per year,
the balances give M, q = x, C(t+1) and the stocks; lambda and s are the hand optima.
"""
function toy_hand_point(cm, case, inst, v, level)
    pl = case["plan"]; W = case["W"]; pt = Dict{VariableRef,Float64}()
    pp1 = case["mode"] == "pp1"; rho = Float64(get(case, "rho", 0.0)); phi = cm["phi"]; m = cm["m"]
    lam = case["L1"]; v[:lam] === nothing || (pt[v[:lam]] = lam)
    KA = inst.KA[1]; KF = inst.KF[1]; Cprev = inst.C[1]
    for t in 1:W
        A = pl["A"][t]; F = pl["F"][t]; J = pl["J"][t]; c = pl["c"][t]
        mi = haskey(pl, "m") ? pl["m"][t] : 0.0; R = haskey(pl, "R") ? pl["R"][t] : 0.0
        M = pp1 ? m * A : m * (A + phi * F + rho * R)
        q = c + J + M + inst.fexo[1] - mi
        pt[v[:x][t][1]] = q; pt[v[:q][t][1]] = q; pt[v[:c][t][1, 1]] = c
        pt[v[:A][t][1]] = A; pt[v[:F][t][1]] = F; pt[v[:J][t][1]] = J
        for (k, z) in v[:M][t]; pt[z] = M; end
        for (p, z) in v[:mi][t]; pt[z] = mi; end
        if haskey(v, :KAn)
            Dm = (t == 1 ? KA : pt[v[:KAn][t - 1][1]]) + R - A          # A = K^A - D + R
            pt[v[:Dm][t][1]] = Dm; pt[v[:R][t][1]] = R
            pt[v[:KAn][t][1]] = (1 - cm["d"]) * A + J; pt[v[:KFn][t][1]] = (1 - cm["dF"]) * F
            pt[v[:Cn][t][1]] = pt[v[:KAn][t][1]] + pt[v[:KFn][t][1]]
        else
            pt[v[:Cn][t][1]] = pp1 ? (1 - cm["d"]) * A + J : (1 - cm["d"]) * A + (1 - cm["dF"]) * F + J
        end
    end
    v[:s] === nothing || (pt[v[:s]] = haskey(case, "L3") ? case["L3"] : 0.0)
    return pt
end

"""Anchors of the hand optima for the levels before `level`."""
toy_anchors(case, o, level) = Dict{Symbol,Float64}(l => case[string(l)] for l in levels_of(o)[1:findfirst(==(level), levels_of(o)) - 1])

"""
No-solve check of a hand solution: at every level the hand point satisfies all rows (anchors at the hand optima) and the
level objective at the point equals the hand value. Returns rows [case, level, max violation, objective at point, hand].
"""
function toy_hand_checks(cm, cases; chain = Dict{String,Any}())
    out = Vector{Vector{Any}}()
    for case in cases
        haskey(case, "plan") || continue
        C = haskey(case, "from") ? only(x for x in cases if x["id"] == case["from"])["plan"]["Cn"][1] * case["factor"] : nothing
        inst = toy_window(cm, case; C); o = toy_options(cm, case)
        for level in levels_of(o)
            model, _, v = build_window(inst, level, o; anchors = toy_anchors(case, o, level))
            pt = toy_hand_point(cm, case, inst, v, level)
            for z in all_variables(model); haskey(pt, z) || (pt[z] = 0.0); end
            rep = primal_feasibility_report(model, pt; atol = 1e-9)
            obj = value(z -> pt[z], objective_function(model))
            push!(out, Any[case["id"], string(level), isempty(rep) ? 0.0 : maximum(values(rep)), obj, case[string(level)]])
        end
    end
    return out
end

"""
Toy run of F3: every case in order (chains from the plan of the last level of the case they follow), the perturbations
of the duals sample, under the persistent register. Refuses to start if the register already holds solves, or if the
planned solves would exceed the budget. Writes data/toy/f3.
"""
function run_toy_f3(; repo::AbstractString = REPO_ROOT)
    f3cfg = TOML.parsefile(joinpath(repo, "config", "f3.toml")); toy = TOML.parsefile(joinpath(repo, "config", "f3_toy.toml"))
    cm = toy["common"]; reg = joinpath(repo, f3cfg["toy_budget"]["register"]); mkpath(dirname(reg))
    isfile(reg) && error("toy register already holds $(length(read_csv_dicts(reg))) solves: a new toy run needs the approval of the committente")
    toy["budget"]["planned_solves"] <= f3cfg["toy_budget"]["max_solves"] || error("planned toy solves above the budget")
    head, dirty = git_state(repo)
    isempty(dirty) || error("toy run refused: uncommitted code changes ($(join(dirty, ", ")))")
    outdir = joinpath(repo, "data", "toy", "f3"); rm(outdir; force = true, recursive = true); mkpath(outdir)
    write(joinpath(outdir, "toy_run_commit.txt"), head * "
")
    tol = cm["tolerance"]; res = Dict{String,Any}()
    lrows = Vector{Vector{Any}}(); prows = Vector{Vector{Any}}(); arows = Vector{Vector{Any}}(); orows = Vector{Vector{Any}}(); drows = Vector{Vector{Any}}()
    for case in toy["case"]
        id = case["id"]; o = toy_options(cm, case)
        C = KA = KF = nothing
        if haskey(case, "from")
            prev = res[case["from"]]
            prev[:complete] || error("$id: the case it follows is not complete")
            C, KA, KF = next_opening(prev[last(levels_of(toy_options(cm, only(x for x in toy["case"] if x["id"] == case["from"]))))]["plan"], [case["factor"]])
            C = C[1]; KA = KA[1]; KF = KF[1]
        end
        inst = toy_window(cm, case; C, KA, KF)
        out = solve_window(inst, o, f3cfg; label = id, register_path = reg)
        res[id] = out
        push!(orows, Any[id, out[:outcome], get(case, "outcome", "—"), haskey(out[first(levels_of(o))], "farkas") ? out[first(levels_of(o))]["farkas"]["valid"] : missing,
                         inst.C[1]])
        for level in levels_of(o)
            haskey(out, level) || continue
            r = out[level]; z = get(r, "z", missing); hand = get(case, string(level), missing)
            ok = ismissing(z) || ismissing(hand) ? missing : abs(z - hand) <= tol
            push!(lrows, Any[id, string(level), r["cert"]["status"], r["cert"]["ok"], z, hand, ismissing(ok) ? missing : z - hand, tol, ok,
                             get(r["cert"], "primal_residual_scaled", missing), get(r["cert"], "dual_residual_scaled", missing), get(r["cert"], "relative_gap", missing)])
        end
        if out[:complete] && haskey(case, "plan")
            pl = out[last(levels_of(o))]["plan"]; hp = case["plan"]
            for (k, hv) in hp
                if k == "hours"
                    push!(prows, Any[id, "", k, pl["hours"], hv, pl["hours"] - hv, abs(pl["hours"] - hv) <= tol])
                elseif k == "R"
                    continue
                else
                    for t in 1:case["W"]
                        val = k == "m" ? pl["m"][t][1] : k == "c" ? pl["c"][t][1, 1] : pl[k][t][1]
                        push!(prows, Any[id, t, k, val, hv[t], val - hv[t], abs(val - hv[t]) <= tol])
                    end
                end
            end
        end
        if haskey(case, "attribution") && haskey(out[:L1], "attribution")
            at = out[:L1]["attribution"]
            for h in case["attribution"]
                r = only(x for x in at if x[1] == h["family"])
                push!(arows, Any[id, h["family"], r[2], r[3], r[4], h["S"], r[4] - h["S"], r[8], h["class"], abs(r[4] - h["S"]) <= tol && r[8] == h["class"]])
            end
        end
    end
    for p in toy["perturbation"]
        case = only(x for x in toy["case"] if x["id"] == p["case"]); o = toy_options(cm, case); base = res[p["case"]]
        level = Symbol(p["level"]); br = base[level]
        S = level_sensitivity(br["model"], br["cons"], br["v"], p["parameter"], p["key"])
        theta = 1e-3
        C = haskey(case, "from") ? nothing : nothing
        inst = perturbed_instance(toy_window(cm, case), p["parameter"], p["key"], theta)
        anchors = Dict{Symbol,Float64}(l => base[l]["z"] for l in levels_of(o)[1:findfirst(==(level), levels_of(o)) - 1])
        model, _, _, cert = solve_level_once(inst, o, level, anchors, f3cfg, p["id"]; register_path = reg)
        znew = cert["ok"] ? objective_value(model) : missing; dz = ismissing(znew) ? missing : znew - br["z"]
        push!(drows, Any[p["id"], p["case"], p["level"], p["parameter"], br["z"], znew, dz, S, S * theta, p["predicted_change"], p["new_value"],
                         cert["ok"] && abs(dz - S * theta) <= tol && abs(S * theta - p["predicted_change"]) <= tol && abs(znew - p["new_value"]) <= tol])
    end
    orows2 = Vector{Vector{Any}}()
    for mo in toy["optima"]
        case = only(x for x in toy["case"] if x["id"] == mo["case"]); o = toy_options(cm, case); base = res[mo["case"]]
        prev = only(x for x in toy["case"] if x["id"] == case["from"])
        C, KA, KF = next_opening(res[case["from"]][last(levels_of(toy_options(cm, prev)))]["plan"], [case["factor"]])
        inst = toy_window(cm, case; C = C[1], KA = KA[1], KF = KF[1])
        lo, hi, st = j_range_window(inst, o, base, 1, f3cfg, mo["id"]; register_path = reg)
        push!(orows2, Any[mo["id"], mo["case"], mo["sector"], lo, hi, mo["J_min"], mo["J_max"], join(st, ";"),
                          abs(lo - mo["J_min"]) <= tol && abs(hi - mo["J_max"]) <= tol])
    end
    W(f, h, r) = write_csv(joinpath(outdir, f), h, r)
    W("toy_multiple_optima.csv", ["id", "case", "sector", "J_min", "J_max", "J_min_hand", "J_max_hand", "statuses", "matches_hand"], orows2)
    W("toy_levels.csv", ["case", "level", "status", "certified", "objective", "hand", "difference", "tolerance", "matches_hand",
                         "primal_residual_scaled", "dual_residual_scaled", "relative_gap"], lrows)
    W("toy_plans.csv", ["case", "year", "quantity", "value", "hand", "difference", "matches_hand"], prows)
    W("toy_attribution.csv", ["case", "family", "label", "parameter", "S", "S_hand", "difference", "class", "class_hand", "matches_hand"], arows)
    W("toy_outcomes.csv", ["case", "outcome", "outcome_hand", "farkas_valid", "opening_capacity"], orows)
    W("toy_perturbations.csv", ["id", "case", "level", "parameter", "z_base", "z_perturbed", "observed_change", "S", "predicted_S_theta",
                                "predicted_hand", "new_value_hand", "conforms"], drows)
    W("toy_hand_checks.csv", ["case", "level", "max_violation_at_hand_point", "objective_at_hand_point", "hand"], toy_hand_checks(cm, toy["case"]))
    return Dict("levels" => lrows, "plans" => prows, "attribution" => arows, "outcomes" => orows, "perturbations" => drows, "optima" => orows2,
                "solves" => length(read_csv_dicts(reg)))
end
