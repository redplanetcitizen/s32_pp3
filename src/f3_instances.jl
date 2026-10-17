# Instances of the window LP. Real instances of S32-PP2 read only the approved F1 and F2 packages of the plan area,
# rows of their own origin (par. 3); bridge instances read the approved inputs of S32-PP1 at commit b1260fb, checked
# against the fingerprints of its F5 manifest (par. 7). No solve here.

const PLAN_F3_ALLOWLIST = [
    "data/plan/f1/forecasts_R0.csv",
    "data/plan/f2/matrices_by_origin.csv", "data/plan/f2/s32_vectors_by_origin.csv", "data/plan/f2/maintenance_m_by_origin.csv",
    "data/plan/f2/investment_pi_by_origin.csv", "data/plan/f2/kappa_d_pairs_by_origin.csv", "data/plan/f2/capacity_and_capital_by_origin.csv",
    "data/plan/f2/terminal_parts_by_origin.csv", "data/plan/f2/import_caps_by_origin.csv", "data/plan/f2/import_budget_B_est_by_origin.csv",
    "data/plan/f2/labor_supply_H_by_origin.csv", "data/plan/f2/capacity_price_factors_by_origin.csv"]

"""Reader of the plan packages: allowlist, fingerprints against the F1/F2 manifests, provenance of each file."""
struct PlanReader
    repo::String
    cache::Dict{String,Vector{Dict{String,String}}}
    sha::Dict{String,String}
end
function PlanReader(repo)
    m1 = verify_outputs(repo, "receipts/F1/manifest_F1.toml", "plan_outputs")
    m2 = verify_outputs(repo, "receipts/F2/manifest_F2.toml", "plan_outputs")
    sha = Dict(replace(o["path"], "\\" => "/") => o["sha256"] for m in (m1, m2) for o in m["plan_outputs"])
    return PlanReader(repo, Dict{String,Vector{Dict{String,String}}}(), sha)
end
function plan_rows(r::PlanReader, rel, prov)
    rel in PLAN_F3_ALLOWLIST || error("plan loader: $rel is not an allowed plan input (information wall)")
    haskey(r.cache, rel) || (r.cache[rel] = read_csv_dicts(joinpath(r.repo, rel)))
    any(p -> p["file"] == rel, prov) || push!(prov, Dict{String,Any}("file" => rel, "sha256" => r.sha[rel]))
    return r.cache[rel]
end

"""Configuration of par. 7 from config/f3.toml: window, options and the (kappa, d) row of F2 it uses."""
function window_config(f3cfg, id)
    c = only(x for x in f3cfg["configuration"] if x["id"] == id)
    o = WindowOptions(; mode = Symbol(c["mode"]), phi = c["phi"], rho = c["rho"], priority = c["priority"],
                      scale = f3cfg["scale"]["money_divisor"], normalize_v9 = f3cfg["scale"]["normalize_v9"],
                      presolve = f3cfg["solver"]["highs_options"]["presolve"] != "off",
                      lex = Dict{String,Any}("epsilon_absolute" => f3cfg["tolerances"]["epsilon_absolute"],
                                             "epsilon_relative" => f3cfg["tolerances"]["epsilon_relative"]))
    return c, o
end

"""
Real instance of origin tau for configuration `id`. Opening capacity: the raccordo of December 2014 at the first origin,
otherwise `C` (and K^A, K^F) from the chain, already converted to the prices of tau. Only rows of origin tau are read.
"""
function assemble_window(reader::PlanReader, cls, f3cfg, id, tau; C = nothing, KA = nothing, KF = nothing)
    c, o = window_config(f3cfg, id); W = c["W"]; prov = Dict{String,Any}[]
    rd(rel) = [r for r in plan_rows(reader, rel, prov) if r["origin"] == string(tau)]
    num(s) = parse(Float64, s)
    G = cls.groups; n = length(G); idx = Dict(g => i for (i, g) in enumerate(G))
    jstar = [g for g in G if cls.capacity_active[g]]; nJ = length(jstar); jx = Dict(j => k for (k, j) in enumerate(jstar))
    B = zeros(n, n); D = zeros(n, n)
    for r in rd("data/plan/f2/matrices_by_origin.csv")
        r["matrix"] == "B" && (B[idx[r["row"]], idx[r["col"]]] = num(r["value"]))
        r["matrix"] == "D" && (D[idx[r["row"]], idx[r["col"]]] = num(r["value"]))
    end
    vec_ = Dict(r["s32"] => r for r in rd("data/plan/f2/s32_vectors_by_origin.csv"))
    fexo = [num(vec_[g]["f_exo"]) for g in G]
    ell = [num(vec_[g]["labor_intensity_l"]) / 1000 for g in G]          # thousand hours per million $ -> million hours per million $
    ubar = [num(vec_[j]["ubar"]) for j in jstar]
    pairs = Dict(r["s32"] => r for r in rd("data/plan/f2/kappa_d_pairs_by_origin.csv") if r["configuration"] == c["pairs"])
    d = [num(pairs[j]["d"]) for j in jstar]; dF = [num(pairs[j]["dF"]) for j in jstar]; kappa = [num(pairs[j]["kappa0"]) for j in jstar]
    all(j -> num(pairs[j]["phi"]) == o.phi && num(pairs[j]["reactivation_rho_years"]) == o.rho, jstar) || error("$id: phi or rho differ from F2")
    m = zeros(n, nJ); pi_ = zeros(n, nJ)
    for r in rd("data/plan/f2/maintenance_m_by_origin.csv"); m[idx[r["maintenance_group"]], jx[r["s32_industry"]]] = num(r["m"]); end
    for r in rd("data/plan/f2/investment_pi_by_origin.csv"); pi_[idx[r["product"]], jx[r["s32_industry"]]] = num(r["pi"]); end
    comps = ["households", "government"]
    fc = [r for r in plan_rows(reader, "data/plan/f1/forecasts_R0.csv", prov) if r["origin"] == string(tau)]
    chat = [zeros(n, 2) for _ in 1:W]
    for r in fc
        h = parse(Int, r["horizon"]); h <= W || continue
        parse(Int, r["target"]) == tau + h || error("forecast target")
        chat[h][idx[r["s32"]], r["component"] == "households" ? 1 : 2] += num(r["forecast_origin_prices"])
    end
    Hr = Dict(parse(Int, r["horizon"]) => num(r["H_forecast_million_hours"]) for r in rd("data/plan/f2/labor_supply_H_by_origin.csv"))
    H = [Hr[t] for t in 1:W]
    caps = Dict(r["s32"] => r for r in rd("data/plan/f2/import_caps_by_origin.csv"))
    sbar = [num(caps[g]["sbar_star"]) for g in G]; supply_ref = [num(caps[g]["L3_L4_reference"]) for g in G]
    Best = num(only(r["million_usd"] for r in rd("data/plan/f2/import_budget_B_est_by_origin.csv") if r["item"] == "B_est_sum_m_p"))
    tp = rd("data/plan/f2/terminal_parts_by_origin.csv")
    xexo = [num(only(r["value"] for r in tp if r["part"] == "x_exo" && r["s32"] == j)) for j in jstar]
    Gk = zeros(nJ, nJ)
    for r in tp
        (r["part"] == "G_k" && haskey(jx, r["s32"])) || continue
        Gk[jx[r["s32"]], jx[r["capacity_sector_k"]]] = num(r["value"])
    end
    xcons = [num(only(r["value"] for r in tp if r["part"] == "x_cons" && r["W"] == string(W) && r["s32"] == j)) for j in jstar]
    if C === nothing
        tau == first(f3cfg["origins"]["years"]) || error("$id $tau: opening capacity from the chain required (par. 6)")
        capr = Dict(r["s32"] => r for r in rd("data/plan/f2/capacity_and_capital_by_origin.csv"))
        C = [num(capr[j]["C_opening_tau_plus_1"]) for j in jstar]
    end
    KA === nothing && (KA = copy(C)); KF === nothing && (KF = zeros(nJ))
    xfix = xfix_from_parts(xexo, Gk, C)
    prio = Set{Tuple{String,String}}(); xcP = Float64[]; xcR = Float64[]
    if c["priority"]
        # Variant priority (card P1, approved 17 October 2026): groups P with all their components; x_cons(T+1) split into the
        # parts of P and R with the closure of origin tau (L, D, s of F2), checked against the x_cons of F2.
        cards = Dict(k["id"] => k for k in load_gaps(joinpath(reader.repo, "config", "schede")))
        (haskey(cards, "P1") && cards["P1"]["approvazione"]["approvata"] === true) ||
            error("$id $tau: the groups P of card P1 are not approved; configuration not evaluable (par. 10)")
        Pg = Set(cards["P1"]["gruppi_P"]); prio = Set((g, k) for g in Pg for k in comps)
        Lm = zeros(n, n)
        for r in rd("data/plan/f2/matrices_by_origin.csv"); r["matrix"] == "L" && (Lm[idx[r["row"]], idx[r["col"]]] = num(r["value"])); end
        s_imp = [num(vec_[g]["import_share_s"]) for g in G]
        cP = zeros(n); cR = zeros(n)
        for r in fc
            parse(Int, r["horizon"]) == W + 1 || continue
            v = num(r["forecast_origin_prices"]); (r["s32"], r["component"]) in prio ? (cP[idx[r["s32"]]] += v) : (cR[idx[r["s32"]]] += v)
        end
        js = [idx[j] for j in jstar]
        xcP = (Lm * D * ((1 .- s_imp) .* cP))[js]; xcR = (Lm * D * ((1 .- s_imp) .* cR))[js]
        all(isapprox.(xcP .+ xcR, xcons; rtol = 1e-9)) || error("$id $tau: x_cons_P + x_cons_R differs from x_cons of F2")
    end
    for p in prov; p["origin"] = tau; p["latest_information_year"] = tau; end
    return WindowInstance(; kind = :real, label = "$(id)_$(tau)", origin = tau, W, products = G, jstar, components = comps, B, D, fexo, ell,
                          ubar, d, dF, kappa, m, pi_, chat, H, sbar, Best, supply_ref, C, KA, KF, xfix, xcons, xcons_P = xcP, xcons_R = xcR,
                          priority = prio, provenance = prov), o
end

# ------------------------------------------------------------------------------------------------------------
# Bridge test (par. 7): the approved inputs of S32-PP1 with their fingerprints, central configuration of its F6.

const PP1_BRIDGE_FILES = ["data/derived/f1/final_forecasts.csv", "data/derived/f2/s32_matrices_2017.csv", "data/derived/f2/s32_vectors_2017.csv",
    "data/derived/f2/f_exo_2017.csv", "data/derived/f2/labor_intensity.csv", "data/derived/f2/capacity_and_capital.csv",
    "data/derived/f2/kappa_d_pairs.csv", "data/derived/f2/maintenance_m.csv", "data/derived/f2/investment_pi.csv",
    "data/derived/pre_f5/L12_H_forecast_R0.csv", "data/derived/pre_f5/L13_V8_2017_point.csv", "data/derived/pre_f5/L13_balance_LP_basis.csv"]

"""Approved inputs of S32-PP1 read with git show at the pinned commit; each fingerprint must equal its F5 manifest."""
function pp1_bridge_inputs(pp1repo, commit)
    mf = TOML.parse(read(`git -C $pp1repo show $(commit):receipts/F5/manifest_F5.toml`, String))
    out = Dict{String,Vector{Dict{String,String}}}(); prov = Dict{String,Any}[]
    for f in PP1_BRIDGE_FILES
        txt = read(`git -C $pp1repo show $(commit):$(f)`, String)
        h = bytes2hex(sha256(txt))
        h == mf["inputs"][f] || error("bridge input $f differs from the F5 manifest of S32-PP1")
        tmp = tempname() * ".csv"; write(tmp, txt); out[f] = read_csv_dicts(tmp); rm(tmp)
        push!(prov, Dict{String,Any}("file" => "s32_pp1@$(commit[1:7]):$(f)", "sha256" => h))
    end
    return out, prov
end

"""
PlanInstance of S32-PP1 (central configuration of its F6: R0, kappa factor 1, terminal lambda, B_est L13), as assembled
by assemble_real of S32-PP1 for the annual years 2018 and 2019 (src/f6_engine.jl at b1260fb); C of 2019 from the chain.
"""
function pp1_bridge_instance(inp, prov, cls, year; C = nothing)
    num(s) = parse(Float64, s); origin = year - 1
    G = cls.groups; n = length(G); idx = Dict(g => i for (i, g) in enumerate(G))
    jstar = [g for g in G if cls.capacity_active[g]]; js = [idx[j] for j in jstar]
    mats = inp["data/derived/f2/s32_matrices_2017.csv"]
    mat(name) = (M = zeros(n, n); for r in mats; r["matrix"] == name && (M[idx[r["row"]], idx[r["column"]]] = num(r["value"])); end; M)
    B = mat("B"); Bd = mat("B_d"); D = mat("D")
    vecs = Dict(r["s32"] => r for r in inp["data/derived/f2/s32_vectors_2017.csv"])
    s_imp = [num(vecs[g]["import_share_s"]) for g in G]
    fexo = zeros(n); for r in inp["data/derived/f2/f_exo_2017.csv"]; fexo[idx[r["s32"]]] = num(r["f_exo"]); end
    ell = zeros(n); seen = Set{String}()
    for r in inp["data/derived/f2/labor_intensity.csv"]
        r["s32"] in seen && continue
        push!(seen, r["s32"]); ell[idx[r["s32"]]] = num(r["hours_million_2017"]) / num(r["x_2017"])
    end
    cap = Dict(r["s32"] => r for r in inp["data/derived/f2/capacity_and_capital.csv"])
    pairs = Dict(r["s32"] => r for r in inp["data/derived/f2/kappa_d_pairs.csv"] if num(r["kappa_factor"]) == 1.0)
    ubar = [num(cap[j]["ubar"]) for j in jstar]
    C18 = [num(cap[j]["C_opening_2018"]) for j in jstar]
    Cop = year == 2018 ? C18 : (C === nothing ? error("bridge $year: opening capacity of the 2018 plan required") : C)
    kappa = [num(pairs[j]["kappa"]) for j in jstar]; d = [num(pairs[j]["d"]) for j in jstar]
    m = zeros(n, length(jstar)); pi_ = zeros(n, length(jstar)); jx = Dict(j => k for (k, j) in enumerate(jstar))
    for r in inp["data/derived/f2/maintenance_m.csv"]; m[idx[r["maintenance_group"]], jx[r["s32_industry"]]] = num(r["m"]); end
    for r in inp["data/derived/f2/investment_pi.csv"]; pi_[idx[r["product"]], jx[r["s32_industry"]]] = num(r["pi"]); end
    comps = ["households", "government"]; chat = zeros(n, 2); cnext = zeros(n)
    fin = [r for r in inp["data/derived/f1/final_forecasts.csv"] if r["rule"] == "R0" && parse(Int, r["origin"]) == origin]
    all(r -> r["chosen"] == "true", fin) || error("R0 is not the chosen rule of F1 of S32-PP1")
    for r in fin
        k = r["component"] == "households" ? 1 : 2; t = parse(Int, r["target"])
        t == year && (chat[idx[r["s32"]], k] += num(r["forecast_2017_prices"]))
        t == year + 1 && (cnext[idx[r["s32"]]] += num(r["forecast_2017_prices"]))
    end
    xfix, xcons = terminal_requirements(D, Bd, s_imp, fexo, m, pi_, d, kappa, Cop, cnext, js)
    r = only(r for r in inp["data/derived/pre_f5/L12_H_forecast_R0.csv"] if parse(Int, r["target"]) == year)
    parse(Int, r["origin"]) <= origin || error("temporal wall: H origin after $origin")
    H = num(r["H_forecast"])
    v8 = Dict(r["s32"] => r for r in inp["data/derived/pre_f5/L13_V8_2017_point.csv"])
    sbar = [num(v8[g]["sbar_proposed_max_with_2017"]) for g in G]
    Best = num(only(r for r in inp["data/derived/pre_f5/L13_balance_LP_basis.csv"] if r["item"] == "B_est_LP_basis_sum_m_p_2017")["million_usd"])
    return PlanInstance(:real, "bridge_central_$(year)", year, G, G, jstar, comps, B, D, chat, fexo, ell, ubar, Cop, d, kappa,
                        m, pi_, xfix, xcons, H, sbar, Best, prov)
end

"""The same instance as a one-year window in mode pp1 (the representation used by the new code)."""
window_from_pp1(pi::PlanInstance; kind = :bridge) = WindowInstance(; kind, label = pi.label, origin = pi.year - 1, W = 1,
    products = pi.products, jstar = pi.jstar, components = pi.components, B = pi.B, D = pi.D, fexo = pi.fexo, ell = pi.ell,
    ubar = pi.ubar, d = pi.d, dF = pi.d, kappa = pi.kappa, m = pi.m, pi_ = pi.pi_, chat = [pi.chat], H = [pi.H], sbar = pi.sbar,
    Best = pi.Best, supply_ref = zeros(length(pi.products)), C = pi.C, KA = pi.C, KF = zeros(length(pi.C)), xfix = pi.xfix,
    xcons = pi.xcons, provenance = pi.provenance)

# ------------------------------------------------------------------------------------------------------------
# Structural comparison without solve: rows of two models in canonical form over mapped variables.

"""Canonical rows of a model: (set kind, rhs, sorted (variable key, coefficient)) with zero coefficients dropped."""
function canonical_rows(model, key::Function)
    rows = Vector{Tuple{String,Float64,Vector{Tuple{String,Float64}}}}()
    for (F, S) in list_of_constraint_types(model), con in all_constraints(model, F, S)
        o = constraint_object(con)
        kind = o.set isa MOI.EqualTo ? "==" : o.set isa MOI.LessThan ? "<=" : o.set isa MOI.GreaterThan ? ">=" : string(typeof(o.set))
        terms = o.func isa VariableRef ? [(key(o.func), 1.0)] : [(key(v), a) for (v, a) in o.func.terms if a != 0]
        push!(rows, (kind, set_rhs(o.set) - (o.func isa VariableRef ? 0.0 : o.func.constant), sort(terms)))
    end
    return sort(rows)
end

"""Variable keys of build_plan (S32-PP1) and of build_window in mode pp1 with W = 1, mapped to common names."""
function pp1_keys(v)
    k = Dict{VariableRef,String}()
    k[v[:lam]] = "lam"
    for (i, z) in enumerate(v[:x]); k[z] = "x$i"; end
    for (i, z) in enumerate(v[:q]); k[z] = "q$i"; end
    for i in axes(v[:c], 1), j in axes(v[:c], 2); k[v[:c][i, j]] = "c$(i)_$(j)"; end
    for (nm, s) in ((:A, "A"), (:S, "S"), (:J, "J"), (:Cn, "Cn")), (i, z) in enumerate(v[nm]); k[z] = "$(s)$(i)"; end
    for kk in axes(v[:M], 1); k[v[:M][kk]] = "M$(kk[1])_$(kk[2])"; end
    for p in v[:imp]; k[v[:mi][p]] = "m$p"; end
    return k
end
function window_pp1_keys(v)
    k = Dict{VariableRef,String}()
    k[v[:lam]] = "lam"
    for (i, z) in enumerate(v[:x][1]); k[z] = "x$i"; end
    for (i, z) in enumerate(v[:q][1]); k[z] = "q$i"; end
    for i in axes(v[:c][1], 1), j in axes(v[:c][1], 2); k[v[:c][1][i, j]] = "c$(i)_$(j)"; end
    for (nm, s) in ((:A, "A"), (:F, "S"), (:J, "J"), (:Cn, "Cn")), (i, z) in enumerate(v[nm][1]); k[z] = "$(s)$(i)"; end
    for (kk, z) in v[:M][1]; k[z] = "M$(kk[1])_$(kk[2])"; end
    for p in v[:imp]; k[v[:mi][1][p]] = "m$p"; end
    return k
end

"""Variable bounds and fixings in canonical form (same keys)."""
function canonical_bounds(model, key)
    b = Tuple{String,String,Float64}[]
    for z in all_variables(model)
        has_lower_bound(z) && push!(b, (key(z), "lb", lower_bound(z)))
        has_upper_bound(z) && push!(b, (key(z), "ub", upper_bound(z)))
        is_fixed(z) && push!(b, (key(z), "fix", fix_value(z)))
    end
    return sort(b)
end
canonical_objective(model, key) = (objective_sense(model), objective_function(model) isa VariableRef ? [(key(objective_function(model)), 1.0)] :
                                   sort([(key(z), a) for (z, a) in objective_function(model).terms if a != 0]))

"""Fisher conversion factors (L-01) into the prices of origin tau, over jstar (F2: capacity_price_factors_by_origin.csv)."""
function fisher_factors(reader::PlanReader, jstar, tau)
    prov = Dict{String,Any}[]
    f = Dict(r["s32"] => parse(Float64, r["fisher"]) for r in plan_rows(reader, "data/plan/f2/capacity_price_factors_by_origin.csv", prov)
             if r["origin"] == string(tau))
    return [f[j] for j in jstar]
end

"""
Rolling chain of one configuration on real data (par. 6, 8): each origin starts from the capacity left by the first
year of the previous plan (last level), converted with the Fisher factors; an origin that does not end certified makes
the following ones non valutabili per dipendenza. Before F6 the guard refuses the first solve.
"""
function run_chain_real(reader::PlanReader, cls, f3cfg, id; register_path = nothing)
    O = f3cfg["origins"]["years"]; out = Dict{Int,Any}(); C = KA = KF = nothing
    jstar = [g for g in cls.groups if cls.capacity_active[g]]
    for (k, tau) in enumerate(O)
        inst, o = assemble_window(reader, cls, f3cfg, id, tau; C, KA, KF)
        r = solve_window(inst, o, f3cfg; register_path)
        out[tau] = r
        if !r[:complete]
            for t in O[k + 1:end]; out[t] = Dict{Symbol,Any}(:outcome => "non_valutabile_per_dipendenza", :complete => false); end
            break
        end
        k < length(O) && ((C, KA, KF) = next_opening(r[last(levels_of(o))]["plan"], fisher_factors(reader, jstar, O[k + 1])))
    end
    return out
end
