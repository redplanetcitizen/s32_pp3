# Window plan LP of S32-PP2 (par. 4, 5, 6, 7, 8): active and idle capacity A and F (no free decommissioning), V1-V9 in
# every year t = tau+1 ... tau+W, terminal V6 at the end of the window, lexicographic L1-L4 (L3 = minimum normalized
# margin of the resource rows of par. 5, L4 = mean margin with equal weights per family and per row).
# Mode :pp1 rebuilds the rule of S32-PP1 (free decommissioning S, L3 = minimum hours, no L4) for the bridge test and the
# logic_pp1 configuration; with W = 1 it writes the same rows as build_plan of S32-PP1 (src/pp1/f3_lp.jl).
# Information wall: this file reads no file. It sees only a WindowInstance.

using JuMP
import HiGHS

Base.@kwdef struct WindowInstance
    kind::Symbol                          # :toy, :real or :bridge
    label::String
    origin::Int
    W::Int
    products::Vector{String}
    jstar::Vector{String}
    components::Vector{String}
    B::Matrix{Float64}                    # products x industries (maintenance rows removed in J* columns)
    D::Matrix{Float64}                    # industries x products
    fexo::Vector{Float64}
    ell::Vector{Float64}                  # hours per unit of industry output
    ubar::Vector{Float64}                 # over jstar
    d::Vector{Float64}
    dF::Vector{Float64}
    kappa::Vector{Float64}
    m::Matrix{Float64}                    # products x jstar, maintenance per unit of active capacity
    pi_::Matrix{Float64}                  # products x jstar
    chat::Vector{Matrix{Float64}}         # per year of the window: products x components
    H::Vector{Float64}                    # per year
    sbar::Vector{Float64}                 # s_bar*_p
    Best::Float64
    supply_ref::Vector{Float64}           # L3-L4 reference of the import row of p: s_bar*_p x supply of p in tau
    C::Vector{Float64}                    # opening capacity of tau+1, over jstar
    KA::Vector{Float64}                   # opening active stock (variant reactivation)
    KF::Vector{Float64}                   # opening idle stock (variant reactivation)
    xfix::Vector{Float64}                 # terminal x_fix(T+1) over jstar, computed before the solve with C
    xcons::Vector{Float64}                # terminal x_cons(T+1) over jstar
    xcons_P::Vector{Float64} = Float64[]  # variant priority: consumption part of the groups P
    xcons_R::Vector{Float64} = Float64[]
    priority::Set{Tuple{String,String}} = Set{Tuple{String,String}}()   # (product, component) in P
    # Fixed references of L3-L4 (par. 5) when they must not follow a perturbed parameter (par. 8); empty: from the inputs.
    ref_Best::Float64 = NaN
    ref_C::Vector{Float64} = Float64[]
    ref_xfix::Vector{Float64} = Float64[]
    provenance::Vector{Dict{String,Any}} = Dict{String,Any}[]
end

"""Options of a configuration (par. 7): mode, phi, rho, priority, scale and V9 normalization."""
Base.@kwdef struct WindowOptions
    mode::Symbol = :pp2                   # :pp2 (A/F, L1-L4) or :pp1 (A/S, L1-L3 with L3 = hours)
    phi::Float64 = 0.5
    rho::Float64 = 0.0                    # > 0: variant reactivation with the two stocks K^A, K^F
    priority::Bool = false
    scale::Float64 = 1.0                  # money divisor (1000: billions)
    normalize_v9::Bool = true
    presolve::Bool = false
    lex::Dict{String,Any} = Dict{String,Any}("epsilon_absolute" => 1e-9, "epsilon_relative" => 1e-7)
end

levels_of(o::WindowOptions) = o.mode == :pp1 ? [:L1, :L2, :L3] : o.priority ? [:L1a, :L1b, :L2, :L3, :L4] : [:L1, :L2, :L3, :L4]

"""Copy with every money level divided by s; coefficients are ratios and do not change (as scaled_instance of S32-PP1)."""
function scaled(inst::WindowInstance, s::Float64)
    s == 1.0 && return inst
    f(v) = v ./ s
    return WindowInstance(; kind = inst.kind, label = inst.label * "_scale_$(s)", origin = inst.origin, W = inst.W, products = inst.products,
        jstar = inst.jstar, components = inst.components, B = inst.B, D = inst.D, fexo = f(inst.fexo), ell = inst.ell, ubar = inst.ubar,
        d = inst.d, dF = inst.dF, kappa = inst.kappa, m = inst.m, pi_ = inst.pi_, chat = [f(c) for c in inst.chat], H = f(inst.H),
        sbar = inst.sbar, Best = inst.Best / s, supply_ref = f(inst.supply_ref), C = f(inst.C), KA = f(inst.KA), KF = f(inst.KF),
        xfix = f(inst.xfix), xcons = f(inst.xcons), xcons_P = f(inst.xcons_P), xcons_R = f(inst.xcons_R), priority = inst.priority,
        ref_Best = inst.ref_Best / s, ref_C = f(inst.ref_C), ref_xfix = f(inst.ref_xfix), provenance = inst.provenance)
end

"""Checks on the instance before any build: dimensions, signs, window length; a missing input stops (par. 3)."""
function check_instance(inst::WindowInstance, o::WindowOptions)
    P = length(inst.products); nJ = length(inst.jstar); K = length(inst.components)
    length(inst.chat) == inst.W == length(inst.H) || error("$(inst.label): window W = $(inst.W) with $(length(inst.chat)) forecasts and $(length(inst.H)) H")
    all(size(c) == (P, K) for c in inst.chat) || error("$(inst.label): forecast dimensions")
    for v in (inst.ubar, inst.d, inst.dF, inst.kappa, inst.C, inst.xfix, inst.xcons)
        length(v) == nJ || error("$(inst.label): capacity vectors must have $(nJ) sectors")
    end
    all(x -> isfinite(x), vcat(inst.fexo, inst.ell, inst.H, inst.sbar, [inst.Best], inst.C, inst.xfix, inst.xcons, vec(inst.B), vec(inst.D))) ||
        error("$(inst.label): non-finite input")
    all(0 .<= inst.d .< 1) && all(0 .<= inst.dF .< 1) || error("$(inst.label): d or d^F out of [0, 1)")
    all(>(0), inst.kappa) && all(>(0), inst.ubar) || error("$(inst.label): kappa and u_bar must be positive")
    o.rho > 0 && (length(inst.KA) == nJ && length(inst.KF) == nJ) || o.rho == 0 || error("$(inst.label): reactivation needs K^A and K^F")
    o.priority && (isempty(inst.priority) || length(inst.xcons_P) != nJ) && error("$(inst.label): priority variant needs the groups P (card P1)")
    o.mode == :pp1 && inst.W != 1 && error("$(inst.label): mode pp1 has W = 1")
    return true
end

"""
Build the window LP at lexicographic `level` (a Symbol of levels_of). `anchors` holds the optima of the previous
levels (:L1, :L1a, :L1b, :L2, :L3). The instance is scaled inside with o.scale.
"""
function build_window(inst0::WindowInstance, level::Symbol, o::WindowOptions; anchors = Dict{Symbol,Float64}())
    check_instance(inst0, o)
    level in levels_of(o) || error("level $level not in $(levels_of(o))")
    inst = scaled(inst0, o.scale)
    model = Model(HiGHS.Optimizer); set_silent(model)
    o.presolve || set_attribute(model, "presolve", "off")
    P, K, nJ, W = length(inst.products), length(inst.components), length(inst.jstar), inst.W
    I = P; js = [findfirst(==(j), inst.products) for j in inst.jstar]
    pp1 = o.mode == :pp1; react = o.rho > 0 && !pp1
    cons = Dict{String,Vector{Tuple{String,ConstraintRef}}}()
    addc!(name, lab, ref) = push!(get!(cons, name, Tuple{String,ConstraintRef}[]), (lab, ref))
    tl(t, lab) = W == 1 ? lab : "$(t)|$(lab)"           # W = 1 keeps the labels of S32-PP1
    if o.priority
        @variable(model, 0 <= lamP <= 1); @variable(model, 0 <= lamR <= 1); lam = nothing
    else
        @variable(model, 0 <= lam <= 1); lamP = lamR = nothing
    end
    x = [@variable(model, [1:I], lower_bound = 0, base_name = "x$t") for t in 1:W]
    q = [@variable(model, [1:P], lower_bound = 0, base_name = "q$t") for t in 1:W]
    c = [@variable(model, [1:P, 1:K], lower_bound = 0, base_name = "c$t") for t in 1:W]
    A = [@variable(model, [1:nJ], lower_bound = 0, base_name = "A$t") for t in 1:W]
    F = [@variable(model, [1:nJ], lower_bound = 0, base_name = (pp1 ? "S$t" : "F$t")) for t in 1:W]
    J = [@variable(model, [1:nJ], lower_bound = 0, base_name = "J$t") for t in 1:W]
    Cn = [@variable(model, [1:nJ], lower_bound = 0, base_name = "Cn$t") for t in 1:W]
    Mkeys = [(p, j) for p in 1:P, j in 1:nJ if inst.m[p, j] > 0]
    M = [Dict(k => @variable(model, lower_bound = 0, base_name = "M$(t)_$(k[1])_$(k[2])") for k in Mkeys) for t in 1:W]
    imp = [p for p in 1:P if inst.sbar[p] > 0]
    mi = [Dict(p => @variable(model, lower_bound = 0, base_name = "m$(t)_$(p)") for p in imp) for t in 1:W]
    if react
        Dm = [@variable(model, [1:nJ], lower_bound = 0, base_name = "Dm$t") for t in 1:W]
        R = [@variable(model, [1:nJ], lower_bound = 0, base_name = "R$t") for t in 1:W]
        KAn = [@variable(model, [1:nJ], lower_bound = 0, base_name = "KAn$t") for t in 1:W]
        KFn = [@variable(model, [1:nJ], lower_bound = 0, base_name = "KFn$t") for t in 1:W]
    end
    mexpr(t, p) = p in imp ? mi[t][p] : 0.0
    Msum(t, p) = sum((M[t][(p, j)] for j in 1:nJ if (p, j) in Mkeys); init = 0.0)
    pos = [(p, k) for p in 1:P, k in 1:K]
    shares = AffExpr(0.0); hours = AffExpr(0.0)
    for t in 1:W
        for p in 1:P
            addc!("V1", tl(t, inst.products[p]), @constraint(model, q[t][p] + mexpr(t, p) - sum(inst.B[p, i] * x[t][i] for i in 1:I) -
                  sum(c[t][p, k] for k in 1:K) - sum(inst.pi_[p, j] * J[t][j] for j in 1:nJ) - Msum(t, p) == inst.fexo[p]))
        end
        for i in 1:I
            addc!("V2", tl(t, inst.products[i]), @constraint(model, x[t][i] - sum(inst.D[i, p] * q[t][p] for p in 1:P) == 0))
        end
        for j in 1:nJ
            lab = tl(t, inst.jstar[j])
            if react
                KAt = t == 1 ? inst.KA[j] : KAn[t - 1][j]; KFt = t == 1 ? inst.KF[j] : KFn[t - 1][j]
                if t == 1
                    addc!("V3a", lab, @constraint(model, A[t][j] + F[t][j] == inst.KA[j] + inst.KF[j]))
                    addc!("V3r_A", lab, @constraint(model, A[t][j] + Dm[t][j] - R[t][j] == inst.KA[j]))      # A = K^A - D + R (par. 7)
                    addc!("V3r_D", lab, @constraint(model, Dm[t][j] <= inst.KA[j]))
                    addc!("V3r_R", lab, @constraint(model, R[t][j] <= inst.KF[j]))
                else
                    addc!("V3a", lab, @constraint(model, A[t][j] + F[t][j] - KAt - KFt == 0))
                    addc!("V3r_A", lab, @constraint(model, A[t][j] + Dm[t][j] - R[t][j] - KAt == 0))
                    addc!("V3r_D", lab, @constraint(model, Dm[t][j] - KAt <= 0))
                    addc!("V3r_R", lab, @constraint(model, R[t][j] - KFt <= 0))
                end
            else
                addc!("V3a", lab, t == 1 ? @constraint(model, A[t][j] + F[t][j] == inst.C[j]) :
                                           @constraint(model, A[t][j] + F[t][j] - Cn[t - 1][j] == 0))
            end
            addc!("V3b", lab, @constraint(model, x[t][js[j]] - inst.ubar[j] * A[t][j] <= 0))
        end
        for k in Mkeys
            p, j = k
            lab = tl(t, "$(inst.products[p])|$(inst.jstar[j])")
            addc!("V4", lab, pp1 ? @constraint(model, M[t][k] - inst.m[p, j] * A[t][j] == 0) :
                  react ? @constraint(model, M[t][k] - inst.m[p, j] * A[t][j] - o.phi * inst.m[p, j] * F[t][j] - o.rho * inst.m[p, j] * R[t][j] == 0) :
                          @constraint(model, M[t][k] - inst.m[p, j] * A[t][j] - o.phi * inst.m[p, j] * F[t][j] == 0))
        end
        for j in 1:nJ
            lab = tl(t, inst.jstar[j])
            if pp1
                addc!("V5", lab, @constraint(model, Cn[t][j] - (1 - inst.d[j]) * A[t][j] - J[t][j] / inst.kappa[j] == 0))
            elseif react
                addc!("V5", lab, @constraint(model, KAn[t][j] - (1 - inst.d[j]) * A[t][j] - J[t][j] / inst.kappa[j] == 0))
                addc!("V5F", lab, @constraint(model, KFn[t][j] - (1 - inst.dF[j]) * F[t][j] == 0))
                addc!("V5C", lab, @constraint(model, Cn[t][j] - KAn[t][j] - KFn[t][j] == 0))
            else
                addc!("V5", lab, @constraint(model, Cn[t][j] - (1 - inst.d[j]) * A[t][j] - (1 - inst.dF[j]) * F[t][j] - J[t][j] / inst.kappa[j] == 0))
            end
        end
        hrs_t = sum(inst.ell[i] * x[t][i] for i in 1:I)
        addc!("V7", tl(t, ""), @constraint(model, hrs_t <= inst.H[t]))
        for p in imp
            addc!("V8cap", tl(t, inst.products[p]), @constraint(model, mi[t][p] - inst.sbar[p] * (q[t][p] + mi[t][p]) <= 0))
        end
        addc!("V8bal", tl(t, ""), @constraint(model, sum(mi[t][p] for p in imp; init = 0.0) <= inst.Best))
        ch = inst.chat[t]
        for p in 1:P, k in 1:K
            ch[p, k] > 0 || (fix(c[t][p, k], 0.0; force = true); continue)
            lv = o.priority ? ((inst.products[p], inst.components[k]) in inst.priority ? lamP : lamR) : lam
            lab = tl(t, "$(inst.products[p])|$(inst.components[k])")
            addc!("V9lo", lab, o.normalize_v9 ? @constraint(model, c[t][p, k] / ch[p, k] - lv >= 0) : @constraint(model, c[t][p, k] - ch[p, k] * lv >= 0))
            addc!("V9hi", lab, o.normalize_v9 ? @constraint(model, c[t][p, k] / ch[p, k] <= 1) : @constraint(model, c[t][p, k] <= ch[p, k]))
            add_to_expression!(shares, c[t][p, k] / ch[p, k])
        end
        add_to_expression!(hours, hrs_t)
    end
    # Terminal V6 at the end of the window (T = tau + W), proportional to lambda.
    for j in 1:nJ
        cterm = o.priority ? inst.xcons_P[j] * lamP + inst.xcons_R[j] * lamR : inst.xcons[j] * lam
        addc!("V6", inst.jstar[j], @constraint(model, inst.ubar[j] * Cn[W][j] - cterm >= inst.xfix[j]))
    end
    eps(z) = eps_keep(z, o.lex)
    keep!(name, expr, z) = addc!(name, "", @constraint(model, expr >= z - eps(z)))
    lv = levels_of(o); li = findfirst(==(level), lv)
    for prev in lv[1:li - 1]
        prev == :L1 && keep!("keep_L1", lam, anchors[:L1])
        prev == :L1a && keep!("keep_L1a", lamP, anchors[:L1a])
        prev == :L1b && keep!("keep_L1b", lamR, anchors[:L1b])
        prev == :L2 && keep!("keep_L2", shares, anchors[:L2])
    end
    s = nothing; margins = Vector{Tuple{String,String,AffExpr,Float64}}()
    if !pp1 && level in (:L3, :L4)
        # Resource rows of par. 5: margin >= s x fixed reference; rows with a zero reference leave L3 and L4.
        lamstar = o.priority ? nothing : anchors[:L1]
        rBest = isnan(inst.ref_Best) ? inst.Best : inst.ref_Best
        rC = isempty(inst.ref_C) ? inst.C : inst.ref_C; rxfix = isempty(inst.ref_xfix) ? inst.xfix : inst.ref_xfix
        for t in 1:W
            rBest > 0 && push!(margins, ("importazioni_totale", tl(t, "totale"), inst.Best - sum(mi[t][p] for p in imp; init = AffExpr(0.0)), rBest))
            for p in imp
                inst.supply_ref[p] > 0 && push!(margins, ("importazioni_prodotto", tl(t, inst.products[p]),
                                                          inst.sbar[p] * (q[t][p] + mi[t][p]) - mi[t][p], inst.supply_ref[p]))
            end
            for j in 1:nJ
                r = inst.ubar[j] * rC[j]
                r > 0 && push!(margins, ("capacita_anno", tl(t, inst.jstar[j]), inst.ubar[j] * A[t][j] - x[t][js[j]], r))
            end
        end
        for j in 1:nJ
            cterm = o.priority ? inst.xcons_P[j] * lamP + inst.xcons_R[j] * lamR : inst.xcons[j] * lam
            r = o.priority ? rxfix[j] + anchors[:L1a] * inst.xcons_P[j] + anchors[:L1b] * inst.xcons_R[j] : rxfix[j] + lamstar * inst.xcons[j]
            r > 0 && push!(margins, ("capacita_lasciata", inst.jstar[j], inst.ubar[j] * Cn[W][j] - inst.xfix[j] - cterm, r))
        end
        @variable(model, smin); s = smin
        for (fam, lab, e, r) in margins
            addc!("L3_" * fam, lab, @constraint(model, e - r * smin >= 0))
        end
        level == :L4 && keep!("keep_L3", smin, anchors[:L3])
    end
    mean_margin = AffExpr(0.0)
    if level == :L4
        fams = unique(first.(margins))
        for f in fams
            rows = [m for m in margins if m[1] == f]
            for (_, _, e, r) in rows; add_to_expression!(mean_margin, e / (r * length(rows) * length(fams))); end
        end
    end
    imports = sum((mi[t][p] for t in 1:W for p in imp); init = AffExpr(0.0))
    obj = level == :L1 ? lam : level == :L1a ? lamP : level == :L1b ? lamR : level == :L2 ? shares :
          level == :L3 ? (pp1 ? hours : s) : mean_margin
    pp1 && level == :L3 ? @objective(model, Min, obj) : @objective(model, Max, obj)
    v = Dict{Symbol,Any}(:lam => lam, :lamP => lamP, :lamR => lamR, :x => x, :q => q, :c => c, :A => A, :F => F, :J => J, :Cn => Cn,
                         :M => M, :mi => mi, :imp => imp, :hours => hours, :shares => shares, :s => s, :mean_margin => mean_margin,
                         :imports => imports, :js => js, :margins => margins, :inst => inst)
    react && (v[:KAn] = KAn; v[:KFn] = KFn; v[:Dm] = Dm; v[:R] = R)
    return model, cons, v
end

# ------------------------------------------------------------------------------------------------------------
# Solve guard: no solve on real data before F6; toy solves count against a persistent register (at most 40 in F3).

const WINDOW_REGISTER = Vector{Dict{String,Any}}()

"""Persistent toy register: every toy solve of the F3 is appended to `path` before the solver starts."""
function window_optimize!(model, kind::Symbol, label::String, f3cfg; register_path = nothing)
    kind == :toy || (f3cfg["real_data"]["solve_authorized"] === true || error("solve on real data refused: not authorized before F6 ($label)"))
    if kind == :toy
        register_path === nothing && error("toy solve without a register ($label)")
        n = isfile(register_path) ? length(read_csv_dicts(register_path)) : 0
        n < f3cfg["toy_budget"]["max_solves"] || error("toy solve budget exhausted ($(n)): approval required for $label")
    end
    so = f3cfg["solver"]
    set_time_limit_sec(model, so["time_limit_seconds"])
    for (k, val) in so["highs_options"]; set_attribute(model, k, val); end
    entry = Dict{String,Any}("label" => label, "kind" => string(kind), "utc" => string(now(UTC)), "termination" => "IN_CORSO")
    if kind == :toy
        n = isfile(register_path) ? length(read_csv_dicts(register_path)) : 0
        rows = isfile(register_path) ? [Any[r["n"], r["label"], r["utc"]] for r in read_csv_dicts(register_path)] : Vector{Any}[]
        push!(rows, Any[n + 1, label, entry["utc"]])
        write_csv(register_path, ["n", "label", "utc"], rows)
    end
    push!(WINDOW_REGISTER, entry)
    entry["seconds"] = @elapsed optimize!(model)
    entry["termination"] = string(termination_status(model))
    entry["primal"] = string(primal_status(model)); entry["dual"] = string(dual_status(model))
    return model
end

# ------------------------------------------------------------------------------------------------------------
# Lexicographic driver, reports, attribution (par. 8).

"""Plan values in original units of a solved window model (money x scale)."""
function window_values(v, o::WindowOptions)
    s = o.scale; W = length(v[:x])
    val(e) = e === nothing ? missing : value(e)
    out = Dict{String,Any}("lambda" => val(v[:lam]), "lambda_P" => val(v[:lamP]), "lambda_R" => val(v[:lamR]),
        "hours" => s * value(v[:hours]), "shares" => value(v[:shares]), "s" => v[:s] === nothing ? missing : value(v[:s]),
        "imports" => s * value(v[:imports]))
    for k in (:x, :q, :A, :F, :J, :Cn); out[string(k)] = [s .* value.(v[k][t]) for t in 1:W]; end
    out["c"] = [s .* value.(v[:c][t]) for t in 1:W]
    out["m"] = [Dict(p => s * value(v[:mi][t][p]) for p in v[:imp]) for t in 1:W]
    haskey(v, :KAn) && (out["KAn"] = [s .* value.(v[:KAn][t]) for t in 1:W]; out["KFn"] = [s .* value.(v[:KFn][t]) for t in 1:W])
    return out
end

"""Rows family, label, activity, rhs, slack (original units), shadow price (derivative of the level objective)."""
function window_report(model, cons, level, o::WindowOptions)
    s = o.scale; rows = Vector{Vector{Any}}()
    for name in sort(collect(keys(cons)))
        for (lab, ref) in cons[name]
            ob = constraint_object(ref); b = set_rhs(ob.set); act = value(ref)
            slack = ob.set isa MOI.LessThan ? b - act : ob.set isa MOI.GreaterThan ? act - b : 0.0
            unit = startswith(name, "keep_") || startswith(name, "V9") || startswith(name, "L3_") ? 1.0 : s
            push!(rows, Any[string(level), name, lab, act * unit, b * unit, slack * unit, shadow(model, ref)])
        end
    end
    return rows
end
const WREPORT_HEADER = ["level", "family", "label", "activity", "rhs", "slack", "shadow_price"]

"""
Attribution of par. 8 on the L1 solution, in original units and independent of the scaling: S_i = shadow x d(rhs)/d(theta)
for a relative relaxation theta of the economic parameter p_i; G_i the reference for the activity test.
"""
function attribution(model, cons, v, o::WindowOptions; tol_active = 1e-7, tol_S = 1e-6, small = 1.0)
    inst = v[:inst]; s = o.scale; rows = Vector{Vector{Any}}()
    W = length(v[:x]); jx = Dict(j => k for (k, j) in enumerate(inst.jstar)); px = Dict(p => k for (k, p) in enumerate(inst.products))
    split_t(lab) = W == 1 ? (1, lab) : (parse(Int, split(lab, "|"; limit = 2)[1]), split(lab, "|"; limit = 2)[2])
    for (name, lab, ref) in ((n, l, r) for n in ("V3a", "V3b", "V6", "V7", "V8cap", "V8bal") if haskey(cons, n) for (l, r) in cons[n])
        sp = shadow(model, ref); ob = constraint_object(ref); b = set_rhs(ob.set); act = value(ref)
        slack = (ob.set isa MOI.LessThan ? b - act : ob.set isa MOI.GreaterThan ? act - b : 0.0) * s
        t, key = name == "V6" ? (W, lab) : split_t(lab)
        if name == "V3a"
            t == 1 || continue                                  # only the opening capacity is a parameter
            j = jx[key]; dr = inst.C[j]; G = inst.C[j] * s; par = "C_apertura"
        elseif name == "V3b"
            j = jx[key]; Ast = value(v[:A][t][j]); dr = inst.ubar[j] * Ast; G = dr * s; par = "u_bar"
        elseif name == "V6"
            j = jx[key]; dr = -inst.xfix[j]; G = inst.xfix[j] * s; par = "x_fix_ridotto"
        elseif name == "V7"
            dr = inst.H[t]; G = inst.H[t] * s; par = "H"
        elseif name == "V8cap"
            p = px[key]; sup = value(v[:q][t][p]) + value(v[:mi][t][p]); dr = inst.sbar[p] * sup; G = dr * s; par = "s_bar*"
        else
            dr = inst.Best; G = inst.Best * s; par = "B_est"
        end
        S = sp * dr
        active = slack <= tol_active * G
        cls_ = G < small ? "riga_piccola" : (active && abs(S) > tol_S ? "limitante" : active ? "attivo_non_limitante" : "non_attivo")
        push!(rows, Any[name, lab, par, S, G, slack, sp, cls_])
    end
    return sort(rows; by = r -> (r[8] != "limitante", -abs(r[4]), r[2]))
end
const ATTR_HEADER = ["family", "label", "parameter", "S", "G_reference", "slack", "shadow_price", "class"]

"""Outcome of par. 8 from the certified L1 result."""
function window_outcome(cert, lam, tol; farkas = nothing)
    cert["status"] == string(INFEASIBLE) && return (farkas !== nothing && farkas["valid"]) ? "inammissibile" : "fallimento_numerico"
    (cert["status"] == string(OPTIMAL) && cert["ok"]) || return "fallimento_numerico"
    lam >= 1 - tol && return "previsione_sostenuta"
    lam <= tol && return "sostegno_nullo"
    return "sostegno_parziale"
end

"""
Lexicographic solve of one window. Stops at the first uncertified level. Returns Dict level => result, with :outcome.
`f3cfg` holds the solver options, the tolerances and the toy budget.
"""
function solve_window(inst::WindowInstance, o::WindowOptions, f3cfg; label = inst.label, register_path = nothing)
    tol = f3cfg["tolerances"]; anchors = Dict{Symbol,Float64}(); out = Dict{Symbol,Any}()
    for level in levels_of(o)
        model, cons, v = build_window(inst, level, o; anchors)
        window_optimize!(model, inst.kind, "$(label)_$(level)", f3cfg; register_path)
        cert = certify(model, tol)
        res = Dict{String,Any}("cert" => cert)
        cert["status"] == string(INFEASIBLE) && (res["farkas"] = verify_farkas(model; tol = tol["farkas"]))
        out[level] = res
        cert["ok"] || break
        z = objective_value(model); anchors[level] = z
        res["z"] = z; res["plan"] = window_values(v, o); res["report"] = window_report(model, cons, level, o)
        level in (:L1, :L1a) && (res["attribution"] = attribution(model, cons, v, o; tol_active = tol["active_relative"], tol_S = tol["sensitivity_nonzero"],
                                                                     small = tol["small_row_million"]))
        res["model"] = model; res["cons"] = cons; res["v"] = v
    end
    first_level = first(levels_of(o))
    r1 = out[first_level]
    out[:outcome] = window_outcome(r1["cert"], haskey(r1, "z") ? r1["z"] : NaN, tol["lambda_classification"]; farkas = get(r1, "farkas", nothing))
    out[:complete] = all(l -> haskey(out, l) && out[l]["cert"]["ok"], levels_of(o))
    out[:anchors] = anchors
    return out
end

"""
Capacity passed to the next origin (par. 6): C left by the first year of the plan (last level), converted to the prices
of the new origin sector by sector; in the variant reactivation both stocks pass.
"""
function next_opening(plan, factors::Vector{Float64})
    C = plan["Cn"][1] .* factors
    KA = haskey(plan, "KAn") ? plan["KAn"][1] .* factors : C
    KF = haskey(plan, "KFn") ? plan["KFn"][1] .* factors : zeros(length(C))
    return C, KA, KF
end

"""x_fix(T+1) of an origin from the closure parts of F2: x_exo + sum_k G_k C_k, C the opening capacity of the window."""
xfix_from_parts(xexo_j::Vector{Float64}, G::Matrix{Float64}, C::Vector{Float64}) = xexo_j .+ G * C

"""
Perturbation run of the duals sample (par. 8): one parameter moved by the relative step theta, previous levels anchored
to their base optima, x_hat fixed. Returns the new instance (parameter in original units).
"""
function perturbed_instance(inst::WindowInstance, param::String, key, theta::Float64)
    C = copy(inst.C); xfix = copy(inst.xfix); Best = inst.Best; H = copy(inst.H); KA = copy(inst.KA)
    if param == "C_apertura"
        j = findfirst(==(key), inst.jstar); C[j] *= (1 + theta); isempty(KA) || (KA[j] *= (1 + theta))
    elseif param == "x_fix_ridotto"
        j = findfirst(==(key), inst.jstar); xfix[j] *= (1 - theta)
    elseif param == "B_est"
        Best *= (1 + theta)
    elseif param == "H"
        H[key] *= (1 + theta)
    else
        error("unknown parameter $param")
    end
    # Only the term with p_i changes: the references of L3-L4 stay at their base values (par. 5 and 8).
    return WindowInstance(; kind = inst.kind, label = inst.label * "_pert_$(param)", origin = inst.origin, W = inst.W, products = inst.products,
        jstar = inst.jstar, components = inst.components, B = inst.B, D = inst.D, fexo = inst.fexo, ell = inst.ell, ubar = inst.ubar,
        d = inst.d, dF = inst.dF, kappa = inst.kappa, m = inst.m, pi_ = inst.pi_, chat = inst.chat, H = H, sbar = inst.sbar, Best = Best,
        supply_ref = inst.supply_ref, C = C, KA = KA, KF = inst.KF, xfix = xfix, xcons = inst.xcons, xcons_P = inst.xcons_P,
        xcons_R = inst.xcons_R, priority = inst.priority, ref_Best = isnan(inst.ref_Best) ? inst.Best : inst.ref_Best,
        ref_C = isempty(inst.ref_C) ? copy(inst.C) : inst.ref_C, ref_xfix = isempty(inst.ref_xfix) ? copy(inst.xfix) : inst.ref_xfix,
        provenance = inst.provenance)
end

"""Rebuild a level with anchors of the base solution and solve it once (duals sample, multiple optima)."""
function solve_level_once(inst, o, level, anchors, f3cfg, label; register_path = nothing, extra! = nothing)
    model, cons, v = build_window(inst, level, o; anchors)
    extra! === nothing || extra!(model, v)
    window_optimize!(model, inst.kind, label, f3cfg; register_path)
    cert = certify(model, f3cfg["tolerances"])
    return model, cons, v, cert
end

"""
First-order prediction S = sum over the rows containing p_i of shadow x d(rhs)/d(theta), on the level of `model` (the
objectives of all levels are dimensionless, so S does not depend on the scaling). Rows: V7 (H of year `key`), V3a of the
first year (C), V6 and the L3 row "capacita_lasciata" (x_fix reduced), V8bal and the L3 rows "importazioni_totale" (B_est).
"""
function level_sensitivity(model, cons, v, param::String, key)
    inst = v[:inst]; W = length(v[:x]); S = 0.0
    rows(name) = get(cons, name, Tuple{String,ConstraintRef}[])
    tlab(t, lab) = W == 1 ? lab : "$(t)|$(lab)"
    if param == "H"
        for (lab, ref) in rows("V7"); lab == tlab(key, "") && (S += shadow(model, ref) * inst.H[key]); end
    elseif param == "C_apertura"
        j = findfirst(==(key), inst.jstar)
        for (lab, ref) in rows("V3a"); lab == tlab(1, key) && (S += shadow(model, ref) * inst.C[j]); end
    elseif param == "x_fix_ridotto"
        j = findfirst(==(key), inst.jstar)
        for n in ("V6", "L3_capacita_lasciata"), (lab, ref) in rows(n); lab == key && (S += shadow(model, ref) * (-inst.xfix[j])); end
    elseif param == "B_est"
        for (lab, ref) in rows("V8bal"); S += shadow(model, ref) * inst.Best; end
        for (lab, ref) in rows("L3_importazioni_totale"); S += shadow(model, ref) * (-inst.Best); end
    else
        error("unknown parameter $param")
    end
    return S
end

"""
Multiple optima (par. 8): minimum and maximum of J of sector j in the first (applied) year, with every level of the base
solution kept within its epsilon (the last level as a constraint). Returns (min, max, statuses).
"""
function j_range_window(inst, o::WindowOptions, base, j, f3cfg, label; register_path = nothing)
    lv = levels_of(o); last_l = last(lv)
    anchors = Dict{Symbol,Float64}(l => base[l]["z"] for l in lv[1:end - 1])
    zl = base[last_l]["z"]; out = Float64[]; st = String[]
    for sense in (MIN_SENSE, MAX_SENSE)
        extra!(model, v) = begin
            obj = objective_function(model)
            if objective_sense(model) == MIN_SENSE
                @constraint(model, obj <= zl + eps_keep(zl, o.lex))
            else
                @constraint(model, obj >= zl - eps_keep(zl, o.lex))
            end
            @objective(model, sense, v[:J][1][j])
        end
        model, _, _, cert = solve_level_once(inst, o, last_l, anchors, f3cfg, "$(label)_$(sense == MIN_SENSE ? "min" : "max")";
                                              register_path, extra!)
        push!(out, cert["ok"] ? o.scale * objective_value(model) : NaN); push!(st, cert["status"])
    end
    return out[1], out[2], st
end
