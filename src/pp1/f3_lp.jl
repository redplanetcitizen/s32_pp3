# Annual plan LP of par. 6 (V1-V9, lexicographic L1-L3) and the biennial variant of par. 10.
# Information wall (par. 8): this file reads no file. It sees only a PlanInstance: forecasts,
# coefficients and declared limits. The evaluator is a separate module (phase F6).

using JuMP
import HiGHS

struct PlanInstance
    kind::Symbol                     # :toy or :real
    label::String
    year::Int
    products::Vector{String}
    industries::Vector{String}
    jstar::Vector{String}            # industries with active capacity
    components::Vector{String}
    B::Matrix{Float64}               # products x industries (maintenance removed in J* columns)
    D::Matrix{Float64}               # industries x products
    chat::Matrix{Float64}            # products x components, forecast of the plan year
    fexo::Vector{Float64}
    ell::Vector{Float64}             # hours per unit of industry output
    ubar::Vector{Float64}            # over jstar
    C::Vector{Float64}               # opening capacity, over jstar
    d::Vector{Float64}
    kappa::Vector{Float64}
    m::Matrix{Float64}               # products x jstar, maintenance per unit of active capacity
    pi_::Matrix{Float64}             # products x jstar, investment composition
    xfix::Vector{Float64}            # terminal requirements (T2), over jstar
    xcons::Vector{Float64}           # (T3), over jstar
    H::Union{Missing,Float64}        # V7 (scheda L12)
    sbar::Union{Missing,Vector{Float64}}   # V8 import share caps (scheda L13)
    Best::Union{Missing,Float64}     # V8 foreign balance (scheda L13)
    provenance::Vector{Dict{String,Any}}
end

struct MissingPlanInput <: Exception
    cards::Vector{String}
end
Base.showerror(io::IO, e::MissingPlanInput) =
    print(io, "plan instance not evaluable: inputs of open cards missing ($(join(e.cards, ", "))); no value is filled")

missing_inputs(inst) = vcat(ismissing(inst.H) ? ["L12"] : String[],
                            (ismissing(inst.sbar) || ismissing(inst.Best)) ? ["L13"] : String[])

eps_keep(z, cfg) = max(cfg["epsilon_absolute"], cfg["epsilon_relative"] * abs(z))

"""Register of every solve: toy solves count against the approved budget; real solves are refused."""
const SOLVE_REGISTER = Vector{Dict{String,Any}}()

function guarded_optimize!(model, inst_kind::Symbol, label::String, f3cfg)
    if inst_kind == :real
        f3cfg["real_data"]["solve_authorized"] === true || error("solve on real data refused: not authorized before F6 ($label)")
    end
    if inst_kind == :toy
        n = count(r -> r["kind"] == "toy", SOLVE_REGISTER)
        n < f3cfg["toy_budget"]["max_solves"] || error("toy solve budget exhausted ($(n)): approval required for $label")
    end
    set_time_limit_sec(model, f3cfg["toy_budget"]["time_limit_seconds"])
    t = @elapsed optimize!(model)
    push!(SOLVE_REGISTER, Dict{String,Any}("kind" => string(inst_kind), "label" => label,
        "termination" => string(termination_status(model)), "primal" => string(primal_status(model)),
        "dual" => string(dual_status(model)), "seconds" => t))
    return model
end

"""
Build the LP of one plan year at lexicographic `level` (1, 2, 3). `anchors` holds the optimal values
of the previous levels (:z1, :z2). `strict = false` builds without the constraints whose inputs are
missing, for structural audits only; such a model cannot be solved.
"""
function build_plan(inst::PlanInstance, level::Int, lpcfg; anchors = Dict{Symbol,Float64}(), strict::Bool = true,
                    normalize_v9::Bool = false,
                    presolve::Bool = true,
                    terminal::Symbol = :lambda,     # :full = variant "terminale pieno" (par. 10), V6 without lambda
                    l3::Symbol = :hours)            # :imports = variant "L3 alternativo" (par. 10)
    miss = missing_inputs(inst)
    strict && !isempty(miss) && throw(MissingPlanInput(miss))
    model = Model(HiGHS.Optimizer); set_silent(model)
    presolve || set_attribute(model, "presolve", "off")
    P, I, K = length(inst.products), length(inst.industries), length(inst.components)
    js = [findfirst(==(j), inst.industries) for j in inst.jstar]; nJ = length(js)
    @variable(model, x[1:I] >= 0)
    @variable(model, q[1:P] >= 0)
    @variable(model, c[1:P, 1:K] >= 0)
    @variable(model, 0 <= lam <= 1)
    @variable(model, A[1:nJ] >= 0)
    @variable(model, S[1:nJ] >= 0)
    @variable(model, J[1:nJ] >= 0)
    @variable(model, Cn[1:nJ] >= 0)
    Mkeys = [(p, j) for p in 1:P, j in 1:nJ if inst.m[p, j] > 0]
    @variable(model, M[Mkeys] >= 0)
    imp = ismissing(inst.sbar) ? Int[] : [p for p in 1:P if inst.sbar[p] > 0]
    @variable(model, mi[imp] >= 0)
    mexpr(p) = p in imp ? mi[p] : 0.0
    Msum(p) = sum((M[(p, j)] for j in 1:nJ if (p, j) in Mkeys); init = 0.0)
    cons = Dict{String,Vector{Tuple{String,ConstraintRef}}}()
    cons["V1"] = [(inst.products[p], @constraint(model, q[p] + mexpr(p) - sum(inst.B[p, i] * x[i] for i in 1:I) -
                   sum(c[p, k] for k in 1:K) - sum(inst.pi_[p, j] * J[j] for j in 1:nJ) - Msum(p) == inst.fexo[p])) for p in 1:P]
    cons["V2"] = [(inst.industries[i], @constraint(model, x[i] - sum(inst.D[i, p] * q[p] for p in 1:P) == 0)) for i in 1:I]
    cons["V3a"] = [(inst.jstar[j], @constraint(model, A[j] + S[j] == inst.C[j])) for j in 1:nJ]
    cons["V3b"] = [(inst.jstar[j], @constraint(model, x[js[j]] - inst.ubar[j] * A[j] <= 0)) for j in 1:nJ]
    cons["V4"] = [("$(inst.products[k[1]])|$(inst.jstar[k[2]])", @constraint(model, M[k] - inst.m[k[1], k[2]] * A[k[2]] == 0)) for k in Mkeys]
    cons["V5"] = [(inst.jstar[j], @constraint(model, Cn[j] - (1 - inst.d[j]) * A[j] - J[j] / inst.kappa[j] == 0)) for j in 1:nJ]
    terminal in (:lambda, :full) || error("unknown terminal $terminal")
    cons["V6"] = terminal == :lambda ?
        [(inst.jstar[j], @constraint(model, inst.ubar[j] * Cn[j] - inst.xcons[j] * lam >= inst.xfix[j])) for j in 1:nJ] :
        [(inst.jstar[j], @constraint(model, inst.ubar[j] * Cn[j] >= inst.xfix[j] + inst.xcons[j])) for j in 1:nJ]
    if !ismissing(inst.H)
        cons["V7"] = [("", @constraint(model, sum(inst.ell[i] * x[i] for i in 1:I) <= inst.H))]
    end
    if !ismissing(inst.sbar) && !ismissing(inst.Best)
        cons["V8cap"] = [(inst.products[p], @constraint(model, mi[p] - inst.sbar[p] * (q[p] + mi[p]) <= 0)) for p in imp]
        cons["V8bal"] = [("", @constraint(model, sum(mi[p] for p in imp; init = 0.0) <= inst.Best))]
    end
    pos = [(p, k) for p in 1:P, k in 1:K if inst.chat[p, k] > 0]
    for p in 1:P, k in 1:K
        inst.chat[p, k] > 0 || fix(c[p, k], 0.0; force = true)       # par. 4: c-hat = 0 stays in the balances at 0
    end
    # normalize_v9 (proposta di scala, scheda L14): righe V9 divise per c-hat, coefficienti 1/c-hat e 1.
    v9lo(pk) = normalize_v9 ? @constraint(model, c[pk...] / inst.chat[pk...] - lam >= 0) : @constraint(model, c[pk...] - inst.chat[pk...] * lam >= 0)
    v9hi(pk) = normalize_v9 ? @constraint(model, c[pk...] / inst.chat[pk...] <= 1) : @constraint(model, c[pk...] <= inst.chat[pk...])
    cons["V9lo"] = [("$(inst.products[pk[1]])|$(inst.components[pk[2]])", v9lo(pk)) for pk in pos]
    cons["V9hi"] = [("$(inst.products[pk[1]])|$(inst.components[pk[2]])", v9hi(pk)) for pk in pos]
    shares = isempty(pos) ? AffExpr(0.0) : sum(c[pk...] / inst.chat[pk...] for pk in pos)
    hours = sum(inst.ell[i] * x[i] for i in 1:I)
    if level >= 2
        cons["keep_L1"] = [("", @constraint(model, lam >= anchors[:z1] - eps_keep(anchors[:z1], lpcfg)))]
    end
    if level == 3
        cons["keep_L2"] = [("", @constraint(model, shares >= anchors[:z2] - eps_keep(anchors[:z2], lpcfg)))]
    end
    l3 in (:hours, :imports) || error("unknown L3 rule $l3")
    imports = sum((mi[p] for p in imp); init = AffExpr(0.0))
    level == 1 ? @objective(model, Max, lam) : level == 2 ? @objective(model, Max, shares) :
        l3 == :hours ? @objective(model, Min, hours) : @objective(model, Min, imports)
    return model, cons, Dict(:x => x, :q => q, :c => c, :lam => lam, :A => A, :S => S, :J => J, :Cn => Cn,
                             :M => M, :mi => mi, :imp => imp, :hours => hours, :shares => shares, :js => js, :pos => pos,
                             :imports => imports)
end

"""Shadow price as the derivative of the optimal value w.r.t. the right-hand side (par. 6.5)."""
shadow(model, con) = (objective_sense(model) == MAX_SENSE ? -1 : 1) * dual(con)

function dual_table(model, cons, inst)
    rows = Vector{Vector{Any}}()
    for name in ("V1", "V3a", "V3b", "V6", "V7", "V8cap", "V8bal")
        haskey(cons, name) || continue
        for (lab, ref) in cons[name]
            push!(rows, Any[name, lab, dual(ref), shadow(model, ref)])
        end
    end
    return rows
end

"""Residuals of a solved LP (par. 8, on results): primal violation, duality gap, complementarity."""
function residuals(model)
    viol = primal_feasibility_report(model)
    maxviol = isempty(viol) ? 0.0 : maximum(values(viol))
    obj = objective_value(model); dobj = dual_objective_value(model)
    comp = 0.0
    for (F, Sset) in list_of_constraint_types(model)
        F <: AffExpr || continue
        for con in all_constraints(model, F, Sset)
            set = constraint_object(con).set
            rhs = set isa MOI.EqualTo ? set.value : set isa MOI.LessThan ? set.upper : set.lower
            comp = max(comp, abs(dual(con) * (value(con) - rhs)))
        end
    end
    return Dict("max_primal_violation" => maxviol, "objective" => obj, "dual_objective" => dobj,
                "relative_duality_gap" => abs(obj - dobj) / max(1.0, abs(obj)), "max_complementarity" => comp)
end

"""
Verify a Farkas certificate from the dual ray of an infeasible LP: with JuMP's conic convention,
sum_i y_i a_i = 0 over every variable column (bounds included) and sum_i y_i b_i > 0.
"""
function verify_farkas(model; tol = 1e-7)
    dual_status(model) == INFEASIBILITY_CERTIFICATE || return Dict("certificate" => false, "reason" => string(dual_status(model)))
    vars = all_variables(model); col = Dict(v => 0.0 for v in vars); rhs = 0.0; scale = 0.0
    for (F, Sset) in list_of_constraint_types(model)
        for con in all_constraints(model, F, Sset)
            obj = constraint_object(con); y = dual(con)
            b = obj.set isa MOI.EqualTo ? obj.set.value : obj.set isa MOI.LessThan ? obj.set.upper :
                obj.set isa MOI.GreaterThan ? obj.set.lower : error("unexpected set $(typeof(obj.set))")
            rhs += y * b; scale = max(scale, abs(y))
            if obj.func isa VariableRef
                col[obj.func] += y
            else
                for (v, a) in obj.func.terms
                    col[v] += y * a
                end
            end
        end
    end
    maxcol = maximum(abs, values(col))
    return Dict("certificate" => true, "max_abs_At_y" => maxcol, "b_t_y" => rhs, "max_abs_y" => scale,
                "valid" => maxcol <= tol * max(1.0, scale) && rhs > tol * max(1.0, scale))
end

"""Outcome class of par. 9 from the L1 result (provisional tolerance until F5)."""
function outcome_class(status, lam, tol)
    status == INFEASIBLE && return "incompatibilita_dell_istanza"
    status == OPTIMAL || return "fallimento_numerico"
    lam >= 1 - tol && return "previsione_sostenuta"
    lam <= tol && return "nessuna_garanzia_comune"
    return "sostegno_parziale"
end

"""Lexicographic solve L1 -> L2 -> L3 of one instance. Returns per-level results and the plan."""
function solve_lexicographic(inst::PlanInstance, f3cfg; label = inst.label)
    lpcfg = f3cfg["lp"]; anchors = Dict{Symbol,Float64}(); out = Dict{Int,Any}()
    for level in 1:3
        model, cons, v = build_plan(inst, level, lpcfg; anchors)
        guarded_optimize!(model, inst.kind, "$(label)_L$(level)", f3cfg)
        st = termination_status(model)
        if st != OPTIMAL
            out[level] = Dict("status" => st, "model" => model)
            return out
        end
        z = objective_value(model)
        anchors[level == 1 ? :z1 : :z2] = z
        out[level] = Dict("status" => st, "z" => z, "model" => model, "cons" => cons, "v" => v,
                          "duals" => dual_table(model, cons, inst), "residuals" => residuals(model),
                          "lambda" => value(v[:lam]), "J" => value.(v[:J]), "A" => value.(v[:A]), "Cn" => value.(v[:Cn]),
                          "x" => value.(v[:x]), "imports" => Dict(p => value(v[:mi][p]) for p in v[:imp]),
                          "hours" => value(v[:hours]), "shares" => value(v[:shares]))
    end
    return out
end

"""Same instance with a new opening capacity (sequence of years, par. 6.6)."""
with_capacity(inst::PlanInstance, C::Vector{Float64}, year, label) =
    PlanInstance(inst.kind, label, year, inst.products, inst.industries, inst.jstar, inst.components, inst.B, inst.D,
                 inst.chat, inst.fexo, inst.ell, inst.ubar, C, inst.d, inst.kappa, inst.m, inst.pi_, inst.xfix, inst.xcons,
                 inst.H, inst.sbar, inst.Best, inst.provenance)

"""
Biennial variant (par. 10): one lambda for both years, V3-V5 and balances in both years, terminal V6
only at the end of the second year, L2 sums the shares and L3 the hours of the two years.
"""
function build_biennial(i1::PlanInstance, i2::PlanInstance, level::Int, lpcfg; anchors = Dict{Symbol,Float64}(),
                        normalize_v9::Bool = false, presolve::Bool = true)
    model = Model(HiGHS.Optimizer); set_silent(model)
    presolve || set_attribute(model, "presolve", "off")
    cons = Dict{String,Vector{Tuple{String,ConstraintRef}}}()
    addc!(name, t, labs, refs) = append!(get!(cons, name, Tuple{String,ConstraintRef}[]), [("$(t)|$(l)", r) for (l, r) in zip(labs, refs)])
    @variable(model, 0 <= lam <= 1)
    P, I, K = length(i1.products), length(i1.industries), length(i1.components)
    js = [findfirst(==(j), i1.industries) for j in i1.jstar]; nJ = length(js)
    sh = AffExpr(0.0); hr = AffExpr(0.0); Cprev = nothing; vals = Dict{Int,Any}()
    for (t, inst) in enumerate((i1, i2))
        x = @variable(model, [1:I], lower_bound = 0); q = @variable(model, [1:P], lower_bound = 0)
        c = @variable(model, [1:P, 1:K], lower_bound = 0)
        A = @variable(model, [1:nJ], lower_bound = 0); S = @variable(model, [1:nJ], lower_bound = 0)
        J = @variable(model, [1:nJ], lower_bound = 0); Cn = @variable(model, [1:nJ], lower_bound = 0)
        M = Dict((p, j) => @variable(model, lower_bound = 0) for p in 1:P, j in 1:nJ if inst.m[p, j] > 0)
        imp = [p for p in 1:P if inst.sbar[p] > 0]
        mi = Dict(p => @variable(model, lower_bound = 0) for p in imp)
        v1 = @constraint(model, [p = 1:P], q[p] + get(mi, p, 0.0) - sum(inst.B[p, i] * x[i] for i in 1:I) - sum(c[p, k] for k in 1:K) -
                    sum(inst.pi_[p, j] * J[j] for j in 1:nJ) - sum((M[(p, j)] for j in 1:nJ if haskey(M, (p, j))); init = 0.0) == inst.fexo[p])
        addc!("V1", t, inst.products, v1)
        @constraint(model, [i = 1:I], x[i] == sum(inst.D[i, p] * q[p] for p in 1:P))
        cap = t == 1 ? inst.C : Cprev
        v3a = t == 1 ? @constraint(model, [j = 1:nJ], A[j] + S[j] == cap[j]) : @constraint(model, [j = 1:nJ], A[j] + S[j] - cap[j] == 0)
        v3b = @constraint(model, [j = 1:nJ], x[js[j]] - inst.ubar[j] * A[j] <= 0)
        addc!("V3a", t, inst.jstar, v3a); addc!("V3b", t, inst.jstar, v3b)
        @constraint(model, [k in keys(M)], M[k] == inst.m[k[1], k[2]] * A[k[2]])
        @constraint(model, [j = 1:nJ], Cn[j] == (1 - inst.d[j]) * A[j] + J[j] / inst.kappa[j])
        addc!("V7", t, [""], [@constraint(model, sum(inst.ell[i] * x[i] for i in 1:I) <= inst.H)])
        addc!("V8cap", t, inst.products[imp], [@constraint(model, mi[p] - inst.sbar[p] * (q[p] + mi[p]) <= 0) for p in imp])
        addc!("V8bal", t, [""], [@constraint(model, sum(values(mi); init = 0.0) <= inst.Best)])
        for p in 1:P, k in 1:K
            if inst.chat[p, k] > 0
                if normalize_v9
                    @constraint(model, c[p, k] / inst.chat[p, k] - lam >= 0); @constraint(model, c[p, k] / inst.chat[p, k] <= 1)
                else
                    @constraint(model, c[p, k] >= inst.chat[p, k] * lam); @constraint(model, c[p, k] <= inst.chat[p, k])
                end
                add_to_expression!(sh, c[p, k] / inst.chat[p, k])
            else
                fix(c[p, k], 0.0; force = true)
            end
        end
        add_to_expression!(hr, sum(inst.ell[i] * x[i] for i in 1:I))
        t == 2 && addc!("V6", t, inst.jstar, @constraint(model, [j = 1:nJ], inst.ubar[j] * Cn[j] - inst.xcons[j] * lam >= inst.xfix[j]))
        Cprev = Cn; vals[t] = (J = J, A = A, Cn = Cn, x = x, q = q, c = c, mi = mi, imp = imp, S = S)
    end
    level >= 2 && @constraint(model, lam >= anchors[:z1] - eps_keep(anchors[:z1], lpcfg))
    level == 3 && @constraint(model, sh >= anchors[:z2] - eps_keep(anchors[:z2], lpcfg))
    level == 1 ? @objective(model, Max, lam) : level == 2 ? @objective(model, Max, sh) : @objective(model, Min, hr)
    return model, vals, lam, cons, (shares = sh, hours = hr)
end
