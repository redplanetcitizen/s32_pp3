# Toy economy of par. 8 (3 sectors, hand solutions in test/toy/soluzioni_a_mano.toml) and the
# diagnostic procedures shared with the real instances: terminal parameters (T1-T5), finite
# differences on the duals and the range of J among multiple optima.

using LinearAlgebra

"""T1-T5: x_fix and x_cons over J* from the closure L = (I - D B^d)^(-1) and the benchmark import shares."""
function terminal_requirements(D, Bd, s_imp, fexo, m, pi_, d, kappa, Cref, cons_next, js)
    n = size(D, 1)
    L = inv(Matrix{Float64}(I, n, n) .- D * Bd)
    ffix = copy(fexo)
    for j in eachindex(js)
        ffix .+= (m[:, j] .+ pi_[:, j] .* (d[j] * kappa[j])) .* Cref[j]
    end
    dom(v) = (1 .- s_imp) .* v
    xfix = L * D * dom(ffix); xcons = L * D * dom(cons_next)
    return xfix[js], xcons[js]
end

function toy_instance(hand, scen, year::Int; C = nothing, H = nothing)
    cm = hand["common"]; P = cm["products"]; n = length(P)
    B = zeros(n, n); D = Matrix{Float64}(I, n, n)
    m = zeros(n, 1); m[3, 1] = cm["mu"]; pi_ = zeros(n, 1); pi_[2, 1] = 1.0
    Cv = [C === nothing ? (year == 1 ? scen["C"] : scen["year2"]["C"]) : C]
    chat = reshape(Float64.(scen["chat"]), n, 1)
    cons_next = [cm["chat_next_1"], 0.0, 0.0]
    xfix, xcons = terminal_requirements(D, B, zeros(n), Float64.(cm["f_exo"]), m, pi_, [cm["d"]], [cm["kappa"]], Cv, cons_next, [1])
    Hv = H === nothing ? Float64(scen["H"][year]) : H
    return PlanInstance(:toy, "toy_$(scen["id"])_y$(year)", year, P, P, cm["jstar"], ["h"], B, D, chat, Float64.(cm["f_exo"]),
                        Float64.(cm["ell"]), [cm["ubar"]], Cv, [cm["d"]], [cm["kappa"]], m, pi_, xfix, xcons, Hv,
                        [0.0, cm["sigma"], 0.0], Float64(scen["B_est"]), Dict{String,Any}[])
end

"""Instance with one right-hand side moved by `delta` (V3a: C, V6: x_fix, V7: H)."""
function perturbed(inst::PlanInstance, con::String, delta)
    C = copy(inst.C); xfix = copy(inst.xfix); H = inst.H
    con == "V3a" ? (C[1] += delta) : con == "V6" ? (xfix[1] += delta) : con == "V7" ? (H += delta) : error("unknown $con")
    return PlanInstance(inst.kind, inst.label * "_fd_$con", inst.year, inst.products, inst.industries, inst.jstar, inst.components,
                        inst.B, inst.D, inst.chat, inst.fexo, inst.ell, inst.ubar, C, inst.d, inst.kappa, inst.m, inst.pi_,
                        xfix, inst.xcons, H, inst.sbar, inst.Best, inst.provenance)
end

"""
Finite difference of the optimal value of `level` for a unilateral relaxation of `con`, with the
previous levels anchored to the base optima (par. 8). Returns d z / d rhs.
"""
function finite_difference(inst, level, base, con, step, f3cfg)
    delta = con == "V6" ? -step : step                   # relaxation: lower x_fix, raise C and H
    pinst = perturbed(inst, con, delta)
    anchors = Dict{Symbol,Float64}()
    level >= 2 && (anchors[:z1] = base[1]["z"]); level == 3 && (anchors[:z2] = base[2]["z"])
    model, _, _ = build_plan(pinst, level, f3cfg["lp"]; anchors)
    guarded_optimize!(model, pinst.kind, "$(pinst.label)_L$(level)", f3cfg)
    termination_status(model) == OPTIMAL || return missing
    return (objective_value(model) - base[level]["z"]) / delta
end

"""Minimum and maximum of J for capacity sector `j` with the three objectives within their tolerances."""
function j_range(inst, base, j, f3cfg)
    out = Float64[]
    for sense in (MIN_SENSE, MAX_SENSE)
        anchors = Dict(:z1 => base[1]["z"], :z2 => base[2]["z"])
        model, _, v = build_plan(inst, 3, f3cfg["lp"]; anchors)
        z3 = base[3]["z"]
        @constraint(model, v[:hours] <= z3 + eps_keep(z3, f3cfg["lp"]))
        @objective(model, sense, v[:J][j])
        guarded_optimize!(model, inst.kind, "$(inst.label)_J_$(sense == MIN_SENSE ? "min" : "max")", f3cfg)
        push!(out, termination_status(model) == OPTIMAL ? objective_value(model) : NaN)
    end
    return out
end
