# Phase F3 of contract S32-PP3: tests without solve on the real data (every model of the F6 budget built and inventoried against
# the limits of HiGHS, identity tests of C0 against PP2, of the terminal of J° and of the pilot tables), evaluator on the tables of
# PP2, and the toy with hand solutions (at most 40 solves, persistent register). No solve on real data.

"""Context of the F3: configuration, data, sources, classification, archive."""
function pp3_f3_context(repo)
    cfg3 = TOML.parsefile(joinpath(repo, "config", "pp3", "f3.toml"))
    cfg0 = TOML.parsefile(joinpath(repo, "config", "f0.toml")); f2cfg = TOML.parsefile(joinpath(repo, "config", "f2.toml"))
    srcs = verify_sources(cfg0, TOML.parsefile(joinpath(repo, "config", "sources.toml")))
    cls = load_classification(joinpath(repo, "config", "s32_classification.toml"))
    a = IOArchive("BEA_IO_MUI_ZIP", srcpath(srcs, "BEA_IO_MUI_ZIP")); d2s, _ = detail_to_summary(a, IO_DETAIL["use"])
    return Dict{Symbol,Any}(:cfg3 => cfg3, :f2cfg => f2cfg, :srcs => srcs, :cls => cls, :a => a, :d2s => d2s, :pr2 => load_prereg(repo),
                            :reader => PlanReader(repo), :D => pp3_data(repo))
end

"""Inputs of the pilot instance from the F1 and F2 of PP3 and the F2 of PP2."""
function pilot_inputs(repo, X, inst2, tau)
    rd(rel) = read_csv_dicts(joinpath(repo, rel)); cls = X[:cls]; d2s = X[:d2s]; D = X[:D]
    f1c = TOML.parsefile(joinpath(repo, "config", "pp3", "f1.toml"))["components"]
    det = Dict{Tuple{String,String},Float64}()
    for r in rd("data/pp3/f0/detail_2017_utl.csv"); r["table"] == "use" || continue; det[(r["row_code"], r["col_code"])] = r["cell_state"] == "numeric" ? parse(Float64, r["value_million"]) : 0.0; end
    spar(code) = haskey(cls.special_detail, code) ? cls.special_detail[code] : is_final_use(code) ? summary_final_use(code) : get(d2s, code, code)
    idx = Dict(g => i for (i, g) in enumerate(cls.groups)); fterm = zeros(length(cls.groups)); W = inst2.base.W
    for r in D["fexo_C2_C3"]; (r["origin"] == string(tau) && r["horizon"] == string(W + 1)) && (fterm[idx[r["s32"]]] += parse(Float64, r["f_exo_million_origin_prices"])); end
    return Dict("shares" => rd("data/pp3/f2/pilota_quote_utl.csv"), "params" => rd("data/pp3/f2/pilota_parametri.csv"), "detail_use" => det, "spar" => spar,
        "components" => [(c, f1c[c]) for c in ("scorte", "esportazioni", "investimento_pubblico", "abitativo", "IPP_privati")], "prev" => D["prev"],
        "capcap" => rd("data/plan/f2/capacity_and_capital_by_origin.csv"), "pi_J0" => rd("data/pp3/f2/pi_J0.csv"), "fexo_term" => fterm,
        "chat_fc" => rd("data/plan/f1/forecasts_R0.csv"))
end

eia_prices(repo, tau) = Dict(r["sector"] => parse(Float64, r["price_billion_usd_per_TWh"]) for r in read_csv_dicts(joinpath(repo, "data", "pp3", "f2", "pilota_prezzi_eia.csv")) if r["year"] == string(tau))
function e1_map(repo)
    m = Dict{String,String}()
    for x in TOML.parsefile(joinpath(repo, "config", "pp3", "schede", "E1.toml"))["voce"]; x["kind"] == "gruppo_utilizzatore" && (m[x["item"]] = x["eia_sector"]); end
    return m
end

"""Inventory of every model of the F6 budget (decision 4: substitute values for the chain-dependent inputs), without solve."""
function f3_inventory(repo, X)
    cfg3 = X[:cfg3]; D = X[:D]; reader = X[:reader]; cls = X[:cls]; pr2 = X[:pr2]
    rows = Vector{Vector{Any}}(); badrows = Vector{Vector{Any}}()
    function rec!(block, cid, tau, level, units, case, m, c, subst)
        cnt, bad = limits_inventory(m, c, cfg3["limits"])
        id = join(filter(!isempty, [block, cid, string(tau), string(level), units, case]), ".")
        push!(rows, Any[id, block, cid, tau, string(level), units, case, cnt["rows"], cnt["columns"], cnt["nonzeros"], cnt["min_abs"], cnt["max_abs"],
                        cnt["out_of_limits"], subst ? "valori_sostitutivi" : "input_del_piano"])
        for b in bad; push!(badrows, vcat(Any[id], b)); end
    end
    O = cfg3["origins"]["years"]
    # Bridge: C0 at the 5 origins with the opening capacity of the central chain of PP2 (t2_instance rule), L1 and L2.
    for tau in O
        Cs, _ = inventory_openings(repo, reader, cls, cfg3, D, "C0", tau)
        inst, o = assemble_pp3(repo, reader, cls, pr2, cfg3, D, "C0", tau; Cstar = Cs); an = inventory_anchors(D, tau)
        for lv in (:L1, :L2); m, c, _ = build_pp3(inst, lv, o; anchors = an); rec!("ponte", "C0", tau, lv, "miliardi", "", m, c, false); end
    end
    # Chains: 8 configurations x 5 origins x L1, L2, L3 (first round), L4 (all rows free, s of the last round from PP2).
    for conf in cfg3["configuration"], tau in O
        cid = conf["id"]; Cs, C0o = inventory_openings(repo, reader, cls, cfg3, D, cid, tau)
        inst, o = assemble_pp3(repo, reader, cls, pr2, cfg3, D, cid, tau; Cstar = Cs, C0open = C0o); an = inventory_anchors(D, tau)
        for lv in (:L1, :L2, :L3, :L4)
            m, c, _ = build_pp3(inst, lv, o; anchors = an, l3 = L3State(; sK = an[:L3]))
            rec!("catena", cid, tau, lv, "miliardi", "", m, c, tau != first(O) || lv != :L1)
        end
    end
    # Unit comparison: C2 and C3, origins 2017 and 2018, L1 in millions (decision 5).
    for cid in ("C2", "C3"), tau in (2017, 2018)
        Cs, C0o = inventory_openings(repo, reader, cls, cfg3, D, cid, tau)
        inst, o = assemble_pp3(repo, reader, cls, pr2, cfg3, D, cid, tau; Cstar = Cs, C0open = C0o, units = "milioni")
        m, c, _ = build_pp3(inst, :L1, o); rec!("unita", cid, tau, :L1, "milioni", "", m, c, true)
    end
    # Pilot: origins 2017 and 2018, (r) L1-L4, (a) L1, (b) L1-L4.
    pilots = Dict{Int,Any}(); e1 = e1_map(repo)
    for tau in cfg3["pilot"]["origins"]
        Cs, C0o = inventory_openings(repo, reader, cls, cfg3, D, cfg3["pilot"]["base"], tau)
        inst2, o = assemble_pp3(repo, reader, cls, pr2, cfg3, D, cfg3["pilot"]["base"], tau; Cstar = Cs, C0open = C0o)
        pin, T33, tech, cls33 = pilot_instance(repo, X[:a], cls, X[:d2s], X[:f2cfg], inst2, tau, D, pilot_inputs(repo, X, inst2, tau))
        pilots[tau] = (pin = pin, T33 = T33, cls33 = cls33, o = o); an = inventory_anchors(D, tau); pr = eia_prices(repo, tau)
        for case in (:r, :a, :b), lv in (:L1, :L2, :L3, :L4)
            case == :a && lv != :L1 && continue
            m, c, v = build_pp3(pin, lv, o; anchors = an, l3 = L3State(; sK = an[:L3]))
            case == :r || pilot_transform!(m, c, v, case, pr["TOTAL"], pr, e1, o.base.scale)
            rec!("pilota", "C2", tau, lv, "miliardi", string(case), m, c, true)
        end
    end
    return rows, badrows, pilots
end
const INVENTORY_HEADER = ["model_id", "block", "configuration", "origin", "level", "units", "pilot_case", "rows", "columns", "nonzeros", "min_abs_coefficient",
                          "max_abs_coefficient", "out_of_limits", "inputs"]

"""Identity of C0 with the model of PP2 (build_window, same opening capacity): rows, bounds and objective, every origin and level."""
function f3_identity_c0(repo, X)
    cfg3 = X[:cfg3]; D = X[:D]; reader = X[:reader]; cls = X[:cls]; pr2 = X[:pr2]; rows = Vector{Vector{Any}}()
    for tau in cfg3["origins"]["years"]
        Cs, _ = inventory_openings(repo, reader, cls, cfg3, D, "C0", tau)
        inst, o = assemble_pp3(repo, reader, cls, pr2, cfg3, D, "C0", tau; Cstar = Cs)
        base, o2 = assemble_window(reader, cls, pr2, "central", tau; C = inst.base.C); an = inventory_anchors(D, tau)
        for lv in (:L1, :L2, :L3, :L4)
            m1, c1, _ = build_pp3(inst, lv, o; anchors = an); m2, c2, _ = build_window(base, lv, o2; anchors = an)
            k(z) = JuMP.name(z); r1 = canonical_rows(m1, k); r2 = canonical_rows(m2, k)
            dmax = 0.0; same = length(r1) == length(r2)
            for (x, y) in zip(r1, r2)
                (x[1] == y[1] && length(x[3]) == length(y[3]) && all(p -> p[1][1] == p[2][1], zip(x[3], y[3]))) || (same = false; break)
                dmax = max(dmax, abs(x[2] - y[2]) / max(1.0, abs(y[2])), maximum((abs(p[1][2] - p[2][2]) / max(1.0, abs(p[2][2])) for p in zip(x[3], y[3])); init = 0.0))
            end
            push!(rows, Any[tau, string(lv), length(r1), length(r2), same, dmax, canonical_bounds(m1, k) == canonical_bounds(m2, k),
                            canonical_objective(m1, k) == canonical_objective(m2, k)])
        end
    end
    return rows
end

"""
Identity of the terminal of J° (note n. 1, par. 5): with x_hat = x_exo + sum_k G_k C_k + lambda x_cons (F2 parts, lambda = 1),
(I - D B^d) x_hat = D (1 - s) (f^exo(W+1) + sum_k (m_k + pi_k d_k kappa_k) C_k + c_hat(W+1)); G = 0 for GOV and HSG; the vectors of the
instance are the rows of x_hat.
"""
function f3_identity_terminal(repo, X)
    cfg3 = X[:cfg3]; D = X[:D]; reader = X[:reader]; cls = X[:cls]; pr2 = X[:pr2]
    G = cls.groups; n = length(G); idx = Dict(g => i for (i, g) in enumerate(G)); num(x) = parse(Float64, x)
    rd(rel) = read_csv_dicts(joinpath(repo, rel))
    mats = Dict{Tuple{Int,String},Matrix{Float64}}()
    for r in rd("data/plan/f2/matrices_by_origin.csv")
        r["matrix"] in ("Bd", "D") || continue
        M = get!(mats, (parse(Int, r["origin"]), r["matrix"]), zeros(n, n)); M[idx[r["row"]], idx[r["col"]]] = num(r["value"])
    end
    v2 = Dict((parse(Int, r["origin"]), r["s32"]) => r for r in rd("data/plan/f2/s32_vectors_by_origin.csv"))
    mm = Dict{Tuple{Int,String},Vector{Float64}}()
    for r in rd("data/plan/f2/maintenance_m_by_origin.csv"); v = get!(mm, (parse(Int, r["origin"]), r["s32_industry"]), zeros(n)); v[idx[r["maintenance_group"]]] += num(r["m"]); end
    pis = Dict{Tuple{Int,String},Vector{Float64}}()
    for r in rd("data/plan/f2/investment_pi_by_origin.csv"); v = get!(pis, (parse(Int, r["origin"]), r["s32_industry"]), zeros(n)); v[idx[r["product"]]] = num(r["pi"]); end
    for r in D["pi"]; v = get!(pis, (parse(Int, r["origin"]), r["s32_industry"]), zeros(n)); v[idx[r["product"]]] = num(r["pi"]); end
    kdp = Dict((parse(Int, r["origin"]), r["s32"]) => r for r in rd("data/plan/f2/kappa_d_pairs_by_origin.csv") if r["configuration"] == "central")
    fc = rd("data/plan/f1/forecasts_R0.csv"); rows = Vector{Vector{Any}}()
    for cid in ("C0", "C1", "C2", "C3", "C2_w1", "C3_w1"), tau in cfg3["origins"]["years"]
        conf = only(x for x in cfg3["configuration"] if x["id"] == cid); W = conf["W"]; v = conf["j0"]
        Cs, C0o = inventory_openings(repo, reader, cls, cfg3, D, cid, tau)
        inst, o = assemble_pp3(repo, reader, cls, pr2, cfg3, D, cid, tau; Cstar = Cs, C0open = C0o)
        jstar = inst.base.jstar; j0 = inst.j0; Ks = vcat(jstar, j0)
        Cref = merge(Dict(j => inst.base.C[k] for (k, j) in enumerate(jstar)), Dict(g => inst.C0[k] for (k, g) in enumerate(j0)))
        tp = [r for r in D["term"] if r["origin"] == string(tau) && r["fexo_set"] == conf["fexo"] && r["W"] == string(W)]
        part(p, g; k = "") = num(only(r["value"] for r in tp if r["part"] == p && r["s32"] == g && r["capacity_sector_k"] == k))
        xhat = [part("x_exo", g) + sum(part("G_k", g; k = kk) * Cref[kk] for kk in Ks) + part("x_cons", g) for g in G]
        fset = conf["fexo"]; frows = fset == "C0" ? D["fexo_C0"] : fset == "C1" ? D["fexo_C1"] : D["fexo_C2_C3"]
        fcol = fset == "C0" ? "f_exo_million" : "f_exo_million_origin_prices"
        f = zeros(n); for r in frows; (r["origin"] == string(tau) && r["horizon"] == string(W + 1)) && (f[idx[r["s32"]]] += num(r[fcol])); end
        ch = zeros(n); for r in fc; (r["origin"] == string(tau) && r["horizon"] == string(W + 1)) && (ch[idx[r["s32"]]] += num(r["forecast_origin_prices"])); end
        repl = zeros(n)
        for k in jstar; repl .+= (mm[(tau, k)] .+ pis[(tau, k)] .* (num(kdp[(tau, k)]["d"]) * num(kdp[(tau, k)]["kappa0"]))) .* Cref[k]; end
        for (kk, g) in enumerate(j0)
            g in keys(cfg3["iexo"]) && continue
            repl .+= pis[(tau, g)] .* (inst.d0[kk] * inst.kappa0[kk]) .* Cref[g]
        end
        s = [num(v2[(tau, g)]["import_share_s"]) for g in G]; Dm = mats[(tau, "D")]; Bd = mats[(tau, "Bd")]
        lhs = (Matrix{Float64}(I, n, n) .- Dm * Bd) * xhat; rhs = Dm * ((1 .- s) .* (f .+ repl .+ ch))
        res = maximum(abs.(lhs .- rhs) ./ max.(1.0, abs.(rhs)))
        gz = all(r -> num(r["value"]) == 0, (r for r in tp if r["part"] == "G_k" && r["capacity_sector_k"] in keys(cfg3["iexo"])))
        inst_ok = all(k -> isapprox(inst.base.xfix[k] + inst.base.xcons[k], xhat[idx[jstar[k]]]; rtol = 1e-12), eachindex(jstar)) &&
                  all(k -> isapprox(inst.xfix0[k] + inst.xcons0[k], xhat[idx[j0[k]]]; rtol = 1e-12), eachindex(j0))
        push!(rows, Any[cid, tau, W, conf["fexo"], length(Ks), res, gz, inst_ok])
    end
    return rows
end
const TERM_HEADER = ["configuration", "origin", "W", "fexo_set", "capacity_sectors", "max_relative_residual", "G_zero_GOV_HSG", "instance_rows_equal_x_hat"]

# ------------------------------------------------------------------------------------------------------------
# Toy.

function toy_pp3(c)
    P = length(c["products"]); nJ = length(c["jstar"]); n0 = length(c["j0"]); W = c["W"]
    mat(v, r, k) = (M = zeros(r, k); for i in 1:r, j in 1:k; M[i, j] = v[i][j]; end; M)
    b = WindowInstance(; kind = :toy, label = c["id"], origin = 0, W, products = c["products"], jstar = c["jstar"], components = ["households"],
        B = zeros(P, P), D = Matrix{Float64}(I, P, P), fexo = Float64.(c["fexo"][1]), ell = zeros(P), ubar = Float64.(c["ubar"]), d = Float64.(c["d"]),
        dF = Float64.(c["dF"]), kappa = Float64.(c["kappa"]), m = zeros(P, nJ), pi_ = mat(c["pi"], P, nJ), chat = [reshape(Float64.(v), P, 1) for v in c["chat"]],
        H = Float64.(c["H"]), sbar = zeros(P), Best = 0.0, supply_ref = zeros(P), C = Float64.(c["C"]), KA = Float64.(c["C"]), KF = zeros(nJ),
        xfix = Float64.(c["xfix"]), xcons = Float64.(c["xcons"]))
    return PP3Instance(; base = b, fexo_t = [Float64.(v) for v in c["fexo"]], j0 = c["j0"], ubar0 = Float64.(c["ubar0"]), d0 = Float64.(c["d0"]),
        kappa0 = Float64.(c["kappa0"]), pi0 = mat(c["pi0"], P, n0), endog0 = Bool.(c["endog0"]), C0 = Float64.(c["C0"]),
        Iexo = [Float64.(v) for v in c["Iexo"]], xfix0 = Float64.(c["xfix0"]), xcons0 = Float64.(c["xcons0"]))
end
toy_options_pp3(cfg3) = PP3Options(; base = WindowOptions(; mode = :pp2, phi = 0.5, scale = 1.0, normalize_v9 = true, presolve = false,
    lex = Dict{String,Any}("epsilon_absolute" => cfg3["tolerances"]["epsilon_absolute"], "epsilon_relative" => cfg3["tolerances"]["epsilon_relative"])), l3 = :lex)

"""The toy of the F3 (at most 40 solves, once): hand solutions, perturbation, Farkas with IPX, refusal by the limits."""
function f3_toy(repo, X, out)
    cfg3 = X[:cfg3]; toy = TOML.parsefile(joinpath(repo, "config", "pp3", "f3_toy.toml"))
    reg = joinpath(repo, cfg3["paths"]["toy_register"]); isfile(reg) && error("toy register of the F3 exists: a new run needs the approval of the committente")
    toy["budget"]["planned_solves"] <= cfg3["toy_budget"]["max_solves"] || error("toy budget")
    mkpath(dirname(reg)); ctx = Dict{Symbol,Any}(:kind => :toy, :register => reg, :archive => joinpath(out, "archivio_giocattolo"))
    o = toy_options_pp3(cfg3); res = Vector{Vector{Any}}(); certs = Vector{Vector{Any}}(); ranks = Vector{Vector{Any}}()
    near(a, b; abs_ = false) = abs_ ? abs(a - b) <= 1e-9 : abs(a - b) <= 1e-6 * max(1.0, abs(b))
    function keep!(levels)
        append!(certs, pp3_cert_rows(levels))
        for r in levels; haskey(r, "ranking") || continue; for kk in RANKING_KINDS, (i, (nm, fam, vs, vo)) in enumerate(r["ranking"][kk]); push!(ranks, Any[r["run_id"], kk, i, nm, fam, vs, vo]); end; end
    end
    # TJ1: J°, L3 in two rounds, L4 skipped
    c1 = only(c for c in toy["case"] if startswith(c["id"], "TJ1")); h = c1["hand"]
    r = pp3_lex!(toy_pp3(c1), o, cfg3, c1["id"], ctx); keep!(r["levels"])
    zs = Dict(string(x["level"]) * (x["level"] == :L3 ? "r$(x["round"])" : "") => get(x, "z", missing) for x in r["levels"])
    J0v = value(last(x for x in r["levels"] if x["level"] == :L3)["v"][:J0][1][1])
    for (k, abs_) in (("L1", false), ("L2", false), ("L3r1", true), ("L3r2", false))
        push!(res, Any[c1["id"], k, get(zs, k, missing), h[k], !ismissing(get(zs, k, missing)) && near(zs[k], h[k]; abs_)])
    end
    push!(res, Any[c1["id"], "round", length(r["l3_rounds"]), h["rounds"], length(r["l3_rounds"]) == h["rounds"]])
    push!(res, Any[c1["id"], "L4", get(r, "L4", "eseguito"), h["L4"], get(r, "L4", "eseguito") == h["L4"]])
    push!(res, Any[c1["id"], "J0", J0v, h["J0"], near(J0v, h["J0"])])
    push!(res, Any[c1["id"], "l3_stop", r["l3_stop"], "nessuna_riga_libera", r["l3_stop"] == "nessuna_riga_libera"])
    push!(res, Any[c1["id"], "informativita_round_1", r["l3_informativeness"]["class"], "registrata", true])
    # TJ2: exogenous group (J = 0, I^exo), two years; L1, L2 and a perturbation of the duals sample
    c2 = only(c for c in toy["case"] if startswith(c["id"], "TJ2")); h2 = c2["hand"]; inst2 = toy_pp3(c2)
    lv = Dict{Symbol,Any}(); an = Dict{Symbol,Float64}()
    for L in (:L1, :L2)
        x = pp3_level!(inst2, o, L, an, L3State(), cfg3, "$(c2["id"]).$(L)", ctx); keep!([x]); lv[L] = x; x["ok"] && (an[L] = x["z"])
        push!(res, Any[c2["id"], string(L), get(x, "z", missing), h2[string(L)], x["ok"] && near(x["z"], h2[string(L)])])
    end
    pt = c2["perturb"]
    attr = attribution_pp3(lv[:L1]["model"], lv[:L1]["cons"], lv[:L1]["v"], o)
    Spred = sum((a[4] for a in attr if a[1] == "V3o" && a[2] == "1|$(pt["key"])"); init = 0.0)
    xp = pp3_level!(perturbed_pp3(inst2, pt["parameter"], pt["key"], pt["theta"]), o, :L1, Dict{Symbol,Float64}(), L3State(), cfg3, "$(c2["id"]).pert.L1", ctx); keep!([xp])
    push!(res, Any[c2["id"], "L1_pert_C_G", get(xp, "z", missing), h2["L1_pert_C_G"], xp["ok"] && near(xp["z"], h2["L1_pert_C_G"])])
    dz = xp["ok"] ? xp["z"] - lv[:L1]["z"] : missing
    push!(res, Any[c2["id"], "S_previsto_per_theta_contro_dz", ismissing(dz) ? missing : Spred * pt["theta"], dz,
                   !ismissing(dz) && abs(Spred * pt["theta"] - dz) <= 1e-3 * abs(dz) + 1e-7])
    # Farkas with IPX on T8 of the F3 of PP2
    t8 = TOML.parsefile(joinpath(repo, "config", "f3_toy.toml")); cm = t8["common"]; case8 = only(c for c in t8["case"] if c["id"] == toy["farkas"]["case"])
    w8 = toy_window(cm, case8); o8 = toy_options(cm, case8)
    i8 = PP3Instance(; base = w8, fexo_t = [w8.fexo for _ in 1:w8.W])
    x8 = pp3_level!(i8, PP3Options(; base = o8, l3 = :lex), :L1, Dict{Symbol,Float64}(), L3State(), cfg3, "T8_inammissibile.L1", ctx); keep!([x8])
    fk = x8["farkas"]
    push!(res, Any["T8_inammissibile", "stato", x8["outcome"], "inammissibile", x8["outcome"] == "inammissibile"])
    push!(res, Any["T8_inammissibile", "certificato_di_Farkas_restituito", fk === nothing ? false : fk["returned"], "registrato", true])
    push!(res, Any["T8_inammissibile", "certificato_di_Farkas_valido", fk === nothing ? missing : fk["valid"], "registrato", true])
    # refusal by the limits (no solve; counts as a consumed run)
    cr = deepcopy(only(c for c in toy["case"] if c["id"] == toy["refusal"]["case"])); cr["pi0"] = toy["refusal"]["pi0_override"]; cr["id"] = cr["id"] * "_rifiuto"
    xr = pp3_level!(toy_pp3(cr), o, :L1, Dict{Symbol,Float64}(), L3State(), cfg3, "$(cr["id"]).L1", ctx)
    push!(res, Any[cr["id"], "esito", xr["outcome"], "rifiutato", xr["outcome"] == "rifiutato"])
    append!(certs, pp3_cert_rows([xr]))
    write_csv(joinpath(out, "giocattolo_esiti.csv"), ["case", "item", "result", "hand_or_expected", "matches"], res)
    write_csv(joinpath(out, "giocattolo_certificazioni.csv"), PP3_CERT_HEADER, certs)
    write_csv(joinpath(out, "giocattolo_prime10.csv"), ["run_id", "kind", "rank", "name", "family", "value_scaled", "value_original"], ranks)
    write_csv(joinpath(out, "giocattolo_round_L3.csv"), ["round", "s", "free_before", "fixed_now", "free_after", "ymax", "stop"],
              [Any[x["round"], x["s"], x["free_before"], x["fixed_now"], get(x, "free_after", missing), x["ymax"], get(x, "stop", "")] for x in r["l3_rounds"]])
    return res, length(read_csv_dicts(reg))
end
