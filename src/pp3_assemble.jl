# Instances of the window LP of S32-PP3 by configuration and origin (par. 3, 4, 6, 7). J*: the instance of S32-PP2 (assemble_window
# on its approved F1 and F2 packages). f^exo by year and the terminal x_exo of the set of the configuration from the F1 and F2 of
# S32-PP3; J° from the F2 of S32-PP3; I^exo of GOV and HSG as decision 1 of the committente (F3). No solve here.

"""Data of the F1 and F2 of S32-PP3 and of S32-PP2 used by the assembly, read once and checked against their manifests."""
function pp3_data(repo)
    verify_outputs(repo, "receipts/PP3/F1/manifest_F1.toml", "outputs"); verify_outputs(repo, "receipts/PP3/F2/manifest_F2.toml", "outputs")
    rd(rel) = read_csv_dicts(joinpath(repo, rel))
    D = Dict{String,Any}()
    for (k, rel) in (("fexo_C0", "data/pp3/f1/fexo_C0.csv"), ("fexo_C1", "data/pp3/f1/fexo_C1.csv"), ("fexo_C2_C3", "data/pp3/f1/fexo_C2_C3.csv"),
                     ("prev", "data/pp3/f1/previsioni_componenti.csv"), ("fexo_f0", "data/pp3/f0/fexo_componenti_s32.csv"),
                     ("cap", "data/pp3/f2/capacita_J0.csv"), ("kd", "data/pp3/f2/kappa_d_J0.csv"), ("pi", "data/pp3/f2/pi_J0.csv"),
                     ("fis", "data/pp3/f2/fisher_J0.csv"), ("term", "data/pp3/f2/terminale_parti.csv"), ("utl", "data/pp3/f2/utl_g17.csv"),
                     ("levels_pp2", "data/plan/f6/levels.csv"), ("plancap_pp2", "data/plan/f6/plan_capacity.csv"))
        D[k] = rd(rel)
    end
    return D
end

pp2_config_id(c) = c["pairs"] == "dF_half" ? "dF_half" : c["W"] == 1 ? "w1" : "central"

"""E+S share of public investment in the year of origin (decision 1): columns S and E of F06, F07, F10 over the nine columns."""
function es_share_public(D, cfg3, tau)
    ic = cfg3["iexo"]["GOV"]; num(x) = x == "" ? error("f^exo F0 value missing") : parse(Float64, x)
    tot(cols) = sum(num(r["value_million"]) for r in D["fexo_f0"] if parse(Int, r["year"]) == tau && r["column"] in cols && !(r["s32_key"] in SPECIAL_ACCOUNTS))
    return tot(ic["es_columns"]) / tot(ic["all_columns"])
end

"""
Instance of configuration `cid` at origin tau. Opening capacity: Cstar for J* and C0open for J° (from the chain; at the first
origin the raccordo of PP2 for J* and the F2 capacity of 2014 for J° when not given). `units`: "miliardi" or "milioni".
"""
function assemble_pp3(repo, reader, cls, pr2, cfg3, D, cid, tau; Cstar = nothing, C0open = nothing, units = "miliardi")
    c = only(x for x in cfg3["configuration"] if x["id"] == cid)
    base, o2 = assemble_window(reader, cls, pr2, pp2_config_id(c), tau; C = Cstar)
    G = cls.groups; n = length(G); idx = Dict(g => i for (i, g) in enumerate(G)); W = c["W"]
    jstar = base.jstar; j0 = c["j0"] == "none" ? String[] : [g for g in G if !cls.capacity_active[g]]
    num(x) = parse(Float64, x)
    # f^exo per year of the window (F1): horizon t in year t
    fset = c["fexo"]; frows = fset == "C0" ? D["fexo_C0"] : fset == "C1" ? D["fexo_C1"] : D["fexo_C2_C3"]
    fcol = fset == "C0" ? "f_exo_million" : "f_exo_million_origin_prices"
    fv(h) = (v = zeros(n); for r in frows; (r["origin"] == string(tau) && r["horizon"] == string(h)) && (v[idx[r["s32"]]] += num(r[fcol])); end; v)
    fexo_t = [fv(t) for t in 1:W]
    # J° parameters of the variant
    v = c["j0"]; n0 = length(j0)
    kd = Dict(r["s32"] => r for r in D["kd"] if r["origin"] == string(tau) && r["variant"] == (v == "none" ? "prudente" : v))
    ub_utl = num(only(r["ubar"] for r in D["utl"] if r["origin"] == string(tau)))
    ubar0 = [g == "UTL" ? ub_utl : 1.0 for g in j0]
    d0 = [num(kd[g]["d"]) for g in j0]; kappa0 = [num(kd[g]["kappa"]) for g in j0]
    exo = Set(keys(cfg3["iexo"])); endog0 = [!(g in exo) for g in j0]
    pi0 = zeros(n, n0)
    for r in D["pi"]; (r["origin"] == string(tau) && r["s32_industry"] in j0) && (pi0[idx[r["product"]], findfirst(==(r["s32_industry"]), j0)] = num(r["pi"])); end
    if C0open === nothing && n0 > 0
        tau == first(cfg3["origins"]["years"]) || error("$cid $tau: opening capacity of J° from the chain required (par. 6)")
        C0open = [num(only(r["C_opening_end_2014"] for r in D["cap"] if r["origin"] == string(tau) && r["variant"] == v && r["s32"] == g)) for g in j0]
    end
    C0open === nothing && (C0open = Float64[])
    # I^exo of GOV and HSG (decision 1): component forecasts of the F1 summed over products, horizon t; GOV times the E+S share of tau
    es = es_share_public(D, cfg3, tau)
    prev(comp, h) = sum(num(r["forecast_million_origin_prices"]) for r in D["prev"] if r["origin"] == string(tau) && r["horizon"] == string(h) && r["component"] == comp)
    Iexo = [[g == "GOV" ? prev(cfg3["iexo"]["GOV"]["component"], t) * es : g == "HSG" ? prev(cfg3["iexo"]["HSG"]["component"], t) : 0.0 for g in j0] for t in 1:W]
    # Terminal (F2 parts of the set and window; K = J* for C0 and C1, J* and J° for C2 and C3)
    tset = fset == "C2" || fset == "C3" ? fset : fset
    # line S32-PP3-U: its terminal table has one block per variant of J° (column variant); the tables of PP3 have none
    tp = [r for r in D["term"] if r["origin"] == string(tau) && r["fexo_set"] == tset && r["W"] == string(W) && get(r, "variant", v) == v]
    part(p, g; k = "") = num(only(r["value"] for r in tp if r["part"] == p && r["s32"] == g && r["capacity_sector_k"] == k))
    Cref = Dict{String,Float64}(); for (k, j) in enumerate(jstar); Cref[j] = base.C[k]; end; for (k, j) in enumerate(j0); Cref[j] = C0open[k]; end
    Ks = vcat(jstar, j0)
    xfix_of(g) = part("x_exo", g) + sum(part("G_k", g; k = kk) * Cref[kk] for kk in Ks)
    xfix = [xfix_of(j) for j in jstar]; xcons = [part("x_cons", j) for j in jstar]
    xfix0 = [xfix_of(g) for g in j0]; xcons0 = [part("x_cons", g) for g in j0]
    b = WindowInstance(; kind = base.kind, label = "$(cid)_$(tau)", origin = tau, W, products = base.products, jstar, components = base.components,
        B = base.B, D = base.D, fexo = fexo_t[1], ell = base.ell, ubar = base.ubar, d = base.d, dF = base.dF, kappa = base.kappa, m = base.m,
        pi_ = base.pi_, chat = base.chat, H = base.H, sbar = base.sbar, Best = base.Best, supply_ref = base.supply_ref, C = base.C, KA = base.KA,
        KF = base.KF, xfix, xcons, provenance = base.provenance)
    inst = PP3Instance(; base = b, fexo_t, j0, ubar0, d0, kappa0, pi0, endog0, C0 = C0open, Iexo, xfix0, xcons0)
    u = units == "miliardi" ? cfg3["scale"] : cfg3["units"][units]
    wo = WindowOptions(; mode = :pp2, phi = o2.phi, rho = 0.0, priority = false, scale = u["money_divisor"], normalize_v9 = u["normalize_v9"],
                       presolve = false, lex = Dict{String,Any}("epsilon_absolute" => cfg3["tolerances"]["epsilon_absolute"],
                                                               "epsilon_relative" => cfg3["tolerances"]["epsilon_relative"]))
    return inst, PP3Options(; base = wo, l3 = Symbol(c["l3"]), max_rounds = cfg3["lex"]["max_rounds"])
end

"""Capacity passed to the next origin (par. 6): C of the first year of the last level, J* and J°, converted with the Fisher factors."""
function next_opening_pp3(plan, fstar::Vector{Float64}, f0::Vector{Float64})
    return plan["Cn"][1] .* fstar, isempty(f0) ? Float64[] : plan["Cn0"][1] .* f0
end

"""Fisher factors of J° into the prices of tau (F2 of S32-PP3)."""
fisher_j0(D, j0, tau) = [parse(Float64, only(r["fisher"] for r in D["fis"] if r["origin"] == string(tau) && r["s32"] == g)) for g in j0]

"""Plan values in original units of a solved PP3 model, J° included."""
function pp3_values(v, o::PP3Options)
    out = window_values(v, o.base); s = o.base.scale; W = length(v[:x]); n0 = length(v[:pp3].j0)
    out["Cn0"] = [s .* value.(v[:Cn0][t]) for t in 1:W]
    out["J0"] = [[haskey(v[:J0][t], j) ? s * value(v[:J0][t][j]) : 0.0 for j in 1:n0] for t in 1:W]
    return out
end

"""
Substitute values of the inventory of the F6 models without solve (decision 4): J* opening capacity of the central chain of PP2
(rule of t2_instance), J° the F2 reference capacity of the variant for the year of origin (origin tau-1, converted with the Fisher
factors of J°), anchors lambda and L2 of the central configuration of PP2. They are not inputs of the plan.
"""
function inventory_openings(repo, reader, cls, cfg3, D, cid, tau)
    c = only(x for x in cfg3["configuration"] if x["id"] == cid); jstar = [g for g in cls.groups if cls.capacity_active[g]]
    num(x) = parse(Float64, x)
    tau == first(cfg3["origins"]["years"]) && return nothing, nothing
    Cn = Dict(r["s32"] => num(r["C_next"]) for r in D["plancap_pp2"] if r["configuration"] == "central" && r["origin"] == string(tau - 1) && r["year"] == string(tau))
    Cstar = [Cn[j] for j in jstar] .* fisher_factors(reader, jstar, tau)
    c["j0"] == "none" && return Cstar, nothing
    j0 = [g for g in cls.groups if !cls.capacity_active[g]]
    Cr = [num(only(r["C_reference_tau_plus_1"] for r in D["cap"] if r["origin"] == string(tau - 1) && r["variant"] == c["j0"] && r["s32"] == g)) for g in j0]
    return Cstar, Cr .* fisher_j0(D, j0, tau)
end

function inventory_anchors(D, tau)
    lv = Dict(r["level"] => parse(Float64, r["objective"]) for r in D["levels_pp2"] if r["configuration"] == "central" && r["origin"] == string(tau))
    return Dict(:L1 => lv["L1"], :L2 => lv["L2"], :L3 => lv["L3"])
end
