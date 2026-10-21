# Analyses of S32-PP3 (par. 8): attribution of the capacity of J° in the canonical form of PP2 (S = y . d rhs / d theta; decision 6),
# perturbed instances for the duals sample (3 parameters x L1, L2), multiple optima with the anchors that include the rows fixed in
# the rounds of the L3, and the informativeness of the first round of the L3 (rule s0 of PP2).

"""Attribution of PP2 (J* rows) plus the J° rows: V3o of the first year (C_apertura, rhs u_bar C) and V6o (x_fix_ridotto)."""
function attribution_pp3(model, cons, v, o::PP3Options; tol_active = 1e-7, tol_S = 1e-6, small = 1.0)
    rows = attribution(model, cons, v, o.base; tol_active, tol_S, small)
    inst = v[:pp3]; s = o.base.scale; W = length(v[:x])
    split_t(lab) = W == 1 ? (1, lab) : (parse(Int, split(lab, "|"; limit = 2)[1]), split(lab, "|"; limit = 2)[2])
    jx = Dict(j => k for (k, j) in enumerate(inst.j0))
    for (name, lab, ref) in ((n, l, r) for n in ("V3o", "V6o") if haskey(cons, n) for (l, r) in cons[n])
        sp = shadow(model, ref); ob = constraint_object(ref); b = set_rhs(ob.set); act = value(ref)
        slack = (ob.set isa MOI.LessThan ? b - act : act - b) * s
        if name == "V3o"
            t, key = split_t(lab); t == 1 || continue
            j = jx[key]; dr = inst.ubar0[j] * inst.C0[j]          # rhs u_bar C of the scaled model: y . u_bar C (= y . C for u_bar = 1)
            G = dr * s; par = "C_apertura"
            # C_j also enters the dynamics of the first year (rhs (1 - d) C + I/kappa): the canonical form sums the two rows, so that S
            # is the whole derivative, as the single row V3a of J* in PP2.
            r5 = only(r for (l, r) in cons["V5o"] if l == lab)
            S = sp * dr + shadow(model, r5) * (1 - inst.d0[j]) * inst.C0[j]
        else
            j = jx[lab]; dr = -inst.xfix0[j]; G = inst.xfix0[j] * s; par = "x_fix_ridotto"
            S = sp * dr
        end
        active = slack <= tol_active * G
        cls_ = G < small ? "riga_piccola" : (active && abs(S) > tol_S ? "limitante" : active ? "attivo_non_limitante" : "non_attivo")
        push!(rows, Any[name, lab, par, S, G, slack, sp, cls_])
    end
    return sort(rows; by = r -> (r[8] != "limitante", -abs(r[4]), r[2]))
end

"""
Perturbed instance of the duals sample: parameter C_apertura (J* or J° sector), x_fix_ridotto (J* or J°) or B_est moved by the
relative step theta; the L3-L4 references stay at the base values; x_fix stays as computed before the solve (as PP2).
"""
function perturbed_pp3(inst::PP3Instance, param::String, key::String, theta::Float64)
    b = inst.base; C = copy(b.C); KA = copy(b.KA); xfix = copy(b.xfix); Best = b.Best; C0 = copy(inst.C0); xfix0 = copy(inst.xfix0)
    js = findfirst(==(key), b.jstar); j0 = findfirst(==(key), inst.j0)
    if param == "C_apertura"
        js !== nothing ? (C[js] *= (1 + theta); KA[js] *= (1 + theta)) : j0 !== nothing ? (C0[j0] *= (1 + theta)) : error("unknown sector $key")
    elseif param == "x_fix_ridotto"
        js !== nothing ? (xfix[js] *= (1 - theta)) : j0 !== nothing ? (xfix0[j0] *= (1 - theta)) : error("unknown sector $key")
    elseif param == "B_est"
        Best *= (1 + theta)
    else
        error("unknown parameter $param")
    end
    nb = WindowInstance(; kind = b.kind, label = b.label * "_pert_$(param)_$(key)", origin = b.origin, W = b.W, products = b.products, jstar = b.jstar,
        components = b.components, B = b.B, D = b.D, fexo = b.fexo, ell = b.ell, ubar = b.ubar, d = b.d, dF = b.dF, kappa = b.kappa, m = b.m,
        pi_ = b.pi_, chat = b.chat, H = b.H, sbar = b.sbar, Best, supply_ref = b.supply_ref, C, KA, KF = b.KF, xfix, xcons = b.xcons,
        ref_Best = b.Best, ref_C = b.C, ref_xfix = b.xfix, provenance = b.provenance)
    return PP3Instance(; base = nb, fexo_t = inst.fexo_t, j0 = inst.j0, ubar0 = inst.ubar0, d0 = inst.d0, kappa0 = inst.kappa0, pi0 = inst.pi0,
                       endog0 = inst.endog0, C0, Iexo = inst.Iexo, xfix0, xcons0 = inst.xcons0, ref_C0 = inst.C0, ref_xfix0 = inst.xfix0)
end

"""
Model of the multiple optima (par. 8): the L4 model with its optimum kept within epsilon (keep_L4) and the rows fixed in the rounds of
the L3, objective min or max of J of the first year of sector `key` (J* or J°).
"""
function multiple_optima_model(inst::PP3Instance, o::PP3Options, anchors, l3::L3State, z4, key, sense::Symbol)
    model, cons, v = build_pp3(inst, :L4, o; anchors, l3)
    push!(get!(cons, "keep_L4", Tuple{String,ConstraintRef}[]), ("", @constraint(model, v[:mean_margin] >= z4 - eps_keep(z4, o.base.lex))))
    js = findfirst(==(key), inst.base.jstar); j0 = findfirst(==(key), inst.j0)
    target = js !== nothing ? v[:J][1][js] : (j0 !== nothing && haskey(v[:J0][1], j0)) ? v[:J0][1][j0] : error("no investment variable for $key")
    sense == :min ? @objective(model, Min, target) : @objective(model, Max, target)
    return model, cons, v
end

"""Informativeness of the first round of the lexicographic L3 (rule s0 of PP2): s0 = s* + sum_k y_k eps_k over keep_L1, keep_L2."""
function l3_informativeness_pp3(model, cons, z, anchors, o::PP3Options)
    terms = Tuple{Float64,Float64}[]
    for (name, key) in (("keep_L1", :L1), ("keep_L2", :L2))
        haskey(cons, name) || continue
        for (_, ref) in cons[name]; push!(terms, (shadow(model, ref), eps_keep(anchors[key], o.base.lex))); end
    end
    s0, cls_ = l3_class(z, terms)
    return Dict{String,Any}("s_star" => z, "s0" => s0, "class" => cls_)
end
