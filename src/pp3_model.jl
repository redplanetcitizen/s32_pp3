# Window LP of S32-PP3 (par. 4, 5; interpretive note n. 1, par. 2). It extends the window LP of S32-PP2 (build_window, unchanged
# for J*) with: f^exo by year of the window (F1); the capacity of J° (x <= u_bar C, C' = (1 - d) C + J / kappa + I^exo / kappa,
# J = 0 for GOV and HSG, maintenance inside B); the terminal V6 for J°; the L3 "max-min lessicografico troncato a cinque round"
# with the rows fixed by their duals, and the L4 on the rows still free. With no J° and the L3 of PP2 (configuration C0) it writes
# the same model as build_window (identity test in F3). Information wall: this file reads no file.

Base.@kwdef struct PP3Instance
    base::WindowInstance                       # J*, B, D, l, c_hat, H, imports, terminal of J*: as S32-PP2
    fexo_t::Vector{Vector{Float64}}            # f^exo per year of the window (F1)
    j0::Vector{String} = String[]              # J° sectors with capacity (empty in C0 and C1)
    ubar0::Vector{Float64} = Float64[]
    d0::Vector{Float64} = Float64[]
    kappa0::Vector{Float64} = Float64[]
    pi0::Matrix{Float64} = zeros(0, 0)         # products x j0 (zero columns where J = 0)
    endog0::Vector{Bool} = Bool[]              # J allowed (false for GOV and HSG)
    C0::Vector{Float64} = Float64[]            # opening capacity of J°
    Iexo::Vector{Vector{Float64}} = Vector{Float64}[]   # per year, over j0 (nonzero only for GOV and HSG)
    xfix0::Vector{Float64} = Float64[]         # terminal x_fix of J° (parts of F2 with C_ref = opening capacity of the window)
    xcons0::Vector{Float64} = Float64[]        # terminal x_cons of J°
    ref_C0::Vector{Float64} = Float64[]        # fixed L3-L4 references when a parameter is perturbed
    ref_xfix0::Vector{Float64} = Float64[]
end

Base.@kwdef struct PP3Options
    base::WindowOptions
    l3::Symbol = :lex                          # :pp2 (single s, configuration C0) or :lex
    max_rounds::Int = 5
end

"""State of the lexicographic L3: rows fixed in earlier rounds (row key => s at fixing), optimum of the last round, round number."""
Base.@kwdef struct L3State
    fixed::Dict{Tuple{String,String},Float64} = Dict{Tuple{String,String},Float64}()
    sK::Float64 = NaN
    round::Int = 1
end

function scaled_pp3(inst::PP3Instance, s::Float64)
    s == 1.0 && return inst
    f(v) = v ./ s
    return PP3Instance(; base = scaled(inst.base, s), fexo_t = [f(v) for v in inst.fexo_t], j0 = inst.j0, ubar0 = inst.ubar0, d0 = inst.d0,
        kappa0 = inst.kappa0, pi0 = inst.pi0, endog0 = inst.endog0, C0 = f(inst.C0), Iexo = [f(v) for v in inst.Iexo], xfix0 = f(inst.xfix0),
        xcons0 = f(inst.xcons0), ref_C0 = f(inst.ref_C0), ref_xfix0 = f(inst.ref_xfix0))
end

function check_pp3(inst::PP3Instance, o::PP3Options)
    check_instance(inst.base, o.base)
    b = inst.base; P = length(b.products); n0 = length(inst.j0)
    length(inst.fexo_t) == b.W && all(v -> length(v) == P, inst.fexo_t) || error("$(b.label): f^exo per year")
    for v in (inst.ubar0, inst.d0, inst.kappa0, inst.C0, inst.xfix0, inst.xcons0, inst.endog0); length(v) == n0 || error("$(b.label): J° vectors"); end
    n0 > 0 && (size(inst.pi0) == (P, n0) && length(inst.Iexo) == b.W && all(v -> length(v) == n0, inst.Iexo)) || n0 == 0 || error("$(b.label): J° pi or I^exo")
    all(0 .<= inst.d0 .< 1) && all(>(0), inst.kappa0) && all(>(0), inst.ubar0) || error("$(b.label): J° parameters out of domain")
    all(isfinite, vcat(reduce(vcat, inst.fexo_t), inst.C0, inst.xfix0, inst.xcons0)) || error("$(b.label): non-finite input")
    o.base.mode == :pp2 && !o.base.priority && o.base.rho == 0 || error("$(b.label): PP3 uses mode pp2, no priority, no reactivation")
    return true
end

"""
Build the window LP of S32-PP3 at `level` (:L1, :L2, :L3, :L4). `anchors` holds the optima of L1, L2 (and L3 in mode :pp2);
`l3` the state of the lexicographic L3 (rows fixed in earlier rounds; for :L4 the optimum of the last round).
"""
function build_pp3(inst0::PP3Instance, level::Symbol, o::PP3Options; anchors = Dict{Symbol,Float64}(), l3 = L3State())
    check_pp3(inst0, o)
    level in (:L1, :L2, :L3, :L4) || error("level $level")
    inst = scaled_pp3(inst0, o.base.scale); b = inst.base
    model = Model(HiGHS.Optimizer); set_silent(model)
    o.base.presolve || set_attribute(model, "presolve", "off")
    P, K, nJ, W = length(b.products), length(b.components), length(b.jstar), b.W
    I = P; js = [findfirst(==(j), b.products) for j in b.jstar]
    n0 = length(inst.j0); j0s = [findfirst(==(j), b.products) for j in inst.j0]
    cons = Dict{String,Vector{Tuple{String,ConstraintRef}}}()
    addc!(name, lab, ref) = push!(get!(cons, name, Tuple{String,ConstraintRef}[]), (lab, ref))
    tl(t, lab) = W == 1 ? lab : "$(t)|$(lab)"
    @variable(model, 0 <= lam <= 1)
    x = [@variable(model, [1:I], lower_bound = 0, base_name = "x$t") for t in 1:W]
    q = [@variable(model, [1:P], lower_bound = 0, base_name = "q$t") for t in 1:W]
    c = [@variable(model, [1:P, 1:K], lower_bound = 0, base_name = "c$t") for t in 1:W]
    A = [@variable(model, [1:nJ], lower_bound = 0, base_name = "A$t") for t in 1:W]
    F = [@variable(model, [1:nJ], lower_bound = 0, base_name = "F$t") for t in 1:W]
    J = [@variable(model, [1:nJ], lower_bound = 0, base_name = "J$t") for t in 1:W]
    Cn = [@variable(model, [1:nJ], lower_bound = 0, base_name = "Cn$t") for t in 1:W]
    Mkeys = [(p, j) for p in 1:P, j in 1:nJ if b.m[p, j] > 0]
    M = [Dict(k => @variable(model, lower_bound = 0, base_name = "M$(t)_$(k[1])_$(k[2])") for k in Mkeys) for t in 1:W]
    imp = [p for p in 1:P if b.sbar[p] > 0]
    mi = [Dict(p => @variable(model, lower_bound = 0, base_name = "m$(t)_$(p)") for p in imp) for t in 1:W]
    # J°: investment (only where endogenous) and capacity left at the end of each year
    J0 = [Dict(j => @variable(model, lower_bound = 0, base_name = "Jo$(t)[$(j)]") for j in 1:n0 if inst.endog0[j]) for t in 1:W]
    Cn0 = [@variable(model, [1:n0], lower_bound = 0, base_name = "Cno$t") for t in 1:W]
    mexpr(t, p) = p in imp ? mi[t][p] : 0.0
    Msum(t, p) = sum((M[t][(p, j)] for j in 1:nJ if (p, j) in Mkeys); init = 0.0)
    inv0(t, p) = sum((inst.pi0[p, j] * J0[t][j] for j in 1:n0 if inst.endog0[j] && inst.pi0[p, j] != 0); init = 0.0)
    shares = AffExpr(0.0); hours = AffExpr(0.0)
    for t in 1:W
        for p in 1:P
            addc!("V1", tl(t, b.products[p]), @constraint(model, q[t][p] + mexpr(t, p) - sum(b.B[p, i] * x[t][i] for i in 1:I) -
                  sum(c[t][p, k] for k in 1:K) - sum(b.pi_[p, j] * J[t][j] for j in 1:nJ) - Msum(t, p) - inv0(t, p) == inst.fexo_t[t][p]))
        end
        for i in 1:I
            addc!("V2", tl(t, b.products[i]), @constraint(model, x[t][i] - sum(b.D[i, p] * q[t][p] for p in 1:P) == 0))
        end
        for j in 1:nJ
            lab = tl(t, b.jstar[j])
            addc!("V3a", lab, t == 1 ? @constraint(model, A[t][j] + F[t][j] == b.C[j]) : @constraint(model, A[t][j] + F[t][j] - Cn[t - 1][j] == 0))
            addc!("V3b", lab, @constraint(model, x[t][js[j]] - b.ubar[j] * A[t][j] <= 0))
        end
        for k in Mkeys
            p, j = k
            addc!("V4", tl(t, "$(b.products[p])|$(b.jstar[j])"), @constraint(model, M[t][k] - b.m[p, j] * A[t][j] - o.base.phi * b.m[p, j] * F[t][j] == 0))
        end
        for j in 1:nJ
            addc!("V5", tl(t, b.jstar[j]), @constraint(model, Cn[t][j] - (1 - b.d[j]) * A[t][j] - (1 - b.dF[j]) * F[t][j] - J[t][j] / b.kappa[j] == 0))
        end
        # J° (par. 4.1): capacity of the year and its dynamics
        for j in 1:n0
            lab = tl(t, inst.j0[j])
            addc!("V3o", lab, t == 1 ? @constraint(model, x[t][j0s[j]] <= inst.ubar0[j] * inst.C0[j]) :
                                       @constraint(model, x[t][j0s[j]] - inst.ubar0[j] * Cn0[t - 1][j] <= 0))
            jterm = inst.endog0[j] ? J0[t][j] / inst.kappa0[j] : 0.0
            addc!("V5o", lab, t == 1 ? @constraint(model, Cn0[t][j] - jterm == (1 - inst.d0[j]) * inst.C0[j] + inst.Iexo[t][j] / inst.kappa0[j]) :
                                       @constraint(model, Cn0[t][j] - (1 - inst.d0[j]) * Cn0[t - 1][j] - jterm == inst.Iexo[t][j] / inst.kappa0[j]))
        end
        hrs_t = sum(b.ell[i] * x[t][i] for i in 1:I)
        addc!("V7", tl(t, ""), @constraint(model, hrs_t <= b.H[t]))
        for p in imp
            addc!("V8cap", tl(t, b.products[p]), @constraint(model, mi[t][p] - b.sbar[p] * (q[t][p] + mi[t][p]) <= 0))
        end
        addc!("V8bal", tl(t, ""), @constraint(model, sum(mi[t][p] for p in imp; init = 0.0) <= b.Best))
        ch = b.chat[t]
        for p in 1:P, k in 1:K
            ch[p, k] > 0 || (fix(c[t][p, k], 0.0; force = true); continue)
            lab = tl(t, "$(b.products[p])|$(b.components[k])")
            addc!("V9lo", lab, o.base.normalize_v9 ? @constraint(model, c[t][p, k] / ch[p, k] - lam >= 0) : @constraint(model, c[t][p, k] - ch[p, k] * lam >= 0))
            addc!("V9hi", lab, o.base.normalize_v9 ? @constraint(model, c[t][p, k] / ch[p, k] <= 1) : @constraint(model, c[t][p, k] <= ch[p, k]))
            add_to_expression!(shares, c[t][p, k] / ch[p, k])
        end
        add_to_expression!(hours, hrs_t)
    end
    for j in 1:nJ
        addc!("V6", b.jstar[j], @constraint(model, b.ubar[j] * Cn[W][j] - b.xcons[j] * lam >= b.xfix[j]))
    end
    for j in 1:n0
        addc!("V6o", inst.j0[j], @constraint(model, inst.ubar0[j] * Cn0[W][j] - inst.xcons0[j] * lam >= inst.xfix0[j]))
    end
    eps(z) = eps_keep(z, o.base.lex)
    keep!(name, expr, z) = addc!(name, "", @constraint(model, expr >= z - eps(z)))
    level in (:L2, :L3, :L4) && keep!("keep_L1", lam, anchors[:L1])
    level in (:L3, :L4) && keep!("keep_L2", shares, anchors[:L2])
    s = nothing; margins = Vector{Tuple{String,String,AffExpr,Float64}}()
    if level in (:L3, :L4)
        lamstar = anchors[:L1]
        rBest = isnan(b.ref_Best) ? b.Best : b.ref_Best
        rC = isempty(b.ref_C) ? b.C : b.ref_C; rxfix = isempty(b.ref_xfix) ? b.xfix : b.ref_xfix
        rC0 = isempty(inst.ref_C0) ? inst.C0 : inst.ref_C0; rxfix0 = isempty(inst.ref_xfix0) ? inst.xfix0 : inst.ref_xfix0
        for t in 1:W
            rBest > 0 && push!(margins, ("importazioni_totale", tl(t, "totale"), b.Best - sum(mi[t][p] for p in imp; init = AffExpr(0.0)), rBest))
            for p in imp
                b.supply_ref[p] > 0 && push!(margins, ("importazioni_prodotto", tl(t, b.products[p]), b.sbar[p] * (q[t][p] + mi[t][p]) - mi[t][p], b.supply_ref[p]))
            end
            for j in 1:nJ
                r = b.ubar[j] * rC[j]
                r > 0 && push!(margins, ("capacita_anno", tl(t, b.jstar[j]), b.ubar[j] * A[t][j] - x[t][js[j]], r))
            end
            for j in 1:n0
                r = inst.ubar0[j] * rC0[j]
                capt = t == 1 ? AffExpr(inst.ubar0[j] * inst.C0[j]) : inst.ubar0[j] * Cn0[t - 1][j]
                r > 0 && push!(margins, ("capacita_anno", tl(t, inst.j0[j]), capt - x[t][j0s[j]], r))
            end
        end
        for j in 1:nJ
            r = rxfix[j] + lamstar * b.xcons[j]
            r > 0 && push!(margins, ("capacita_lasciata", b.jstar[j], b.ubar[j] * Cn[W][j] - b.xfix[j] - b.xcons[j] * lam, r))
        end
        for j in 1:n0
            r = rxfix0[j] + lamstar * inst.xcons0[j]
            r > 0 && push!(margins, ("capacita_lasciata", inst.j0[j], inst.ubar0[j] * Cn0[W][j] - inst.xfix0[j] - inst.xcons0[j] * lam, r))
        end
        if o.l3 == :pp2
            @variable(model, smin); s = smin
            for (fam, lab, e, r) in margins; addc!("L3_" * fam, lab, @constraint(model, e - r * smin >= 0)); end
            level == :L4 && keep!("keep_L3", smin, anchors[:L3])
        else
            for (fam, lab, e, r) in margins
                haskey(l3.fixed, (fam, lab)) || continue
                sf = l3.fixed[(fam, lab)]
                addc!("L3fix_" * fam, lab, @constraint(model, e - r * (sf - eps(sf)) >= 0))
            end
            if level == :L3
                @variable(model, smin); s = smin
                for (fam, lab, e, r) in margins
                    haskey(l3.fixed, (fam, lab)) && continue
                    addc!("L3_" * fam, lab, @constraint(model, e - r * smin >= 0))
                end
            else
                for (fam, lab, e, r) in margins
                    haskey(l3.fixed, (fam, lab)) && continue
                    addc!("L3free_" * fam, lab, @constraint(model, e - r * (l3.sK - eps(l3.sK)) >= 0))
                end
            end
        end
    end
    # L4: mean margin with the weights of PP2 (equal per family and per row); in mode :lex only over the free rows, with the
    # weights renormalized over the families that still have free rows (note n. 1, par. 2).
    mean_margin = AffExpr(0.0)
    if level == :L4
        mrows = o.l3 == :pp2 ? margins : [m for m in margins if !haskey(l3.fixed, (m[1], m[2]))]
        isempty(mrows) && error("$(b.label): L4 with no free rows must not be built (note n. 1, par. 2)")
        fams = unique(first.(mrows))
        for f in fams
            rows = [m for m in mrows if m[1] == f]
            for (_, _, e, r) in rows; add_to_expression!(mean_margin, e / (r * length(rows) * length(fams))); end
        end
    end
    imports = sum((mi[t][p] for t in 1:W for p in imp); init = AffExpr(0.0))
    obj = level == :L1 ? lam : level == :L2 ? shares : level == :L3 ? s : mean_margin
    @objective(model, Max, obj)
    v = Dict{Symbol,Any}(:lam => lam, :lamP => nothing, :lamR => nothing, :x => x, :q => q, :c => c, :A => A, :F => F, :J => J, :Cn => Cn,
                         :M => M, :mi => mi, :imp => imp, :hours => hours, :shares => shares, :s => s, :mean_margin => mean_margin,
                         :imports => imports, :js => js, :margins => margins, :inst => b, :pp3 => inst, :J0 => J0, :Cn0 => Cn0, :j0s => j0s)
    return model, cons, v
end

"""Free margin rows of a lexicographic L3 state, as row keys."""
free_rows(margins, l3::L3State) = [(m[1], m[2]) for m in margins if !haskey(l3.fixed, (m[1], m[2]))]

"""
Rows to fix after a round (note n. 1, par. 2): |y_i| / max_h |y_h| > threshold over the free rows of the round. `y` maps row
key => dual. Returns (rows to fix, maximum |y|); with a zero maximum no row is fixed (dual_identification_failed).
"""
function rows_to_fix(y::Dict{Tuple{String,String},Float64}, threshold)
    ymax = maximum(abs.(values(y)); init = 0.0)
    ymax == 0 && return Tuple{String,String}[], 0.0
    return sort([k for (k, v) in y if abs(v) / ymax > threshold]), ymax
end
