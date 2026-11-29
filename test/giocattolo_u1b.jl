# Giocattolo della fase U1b (S32-PP3-U): istanze, preregistrazione e fornitore del giocattolo per le catene U. Nessuna risoluzione
# qui: lo usano la prova (test/prova_u1b_giocattolo.jl, le risoluzioni) e le prove senza risoluzioni (test/runtests_pp3u_u1b.jl).
# La parte di J° che dipende da u passa dalle funzioni della linea U (u_share, j0_capacity, kappa_d_pair), come sui dati reali.

using S32PP2, TOML, LinearAlgebra
const SU = S32PP2
const REPOU = SU.REPO_ROOT
const TOYU = TOML.parsefile(joinpath(REPOU, "test", "u1b_giocattolo.toml"))
const BU = TOYU["base"]

"""F2 di J° del giocattolo per s (uguale alle due origini): u, capacita di riferimento e in servizio, (kappa, d)."""
function toy_f2(s)
    f = TOYU["f2"]; u = SU.u_share(s, f["u_G17"]); cc = SU.j0_capacity(f["x"], u, f["kq"]); kap, d = SU.kappa_d_pair(f["K"], f["J"], cc.Crif, cc.Cserv)
    return (u = u, Crif = cc.Crif, Cserv = cc.Cserv, kappa = kap, d = d)
end

"""Istanza del giocattolo per s: base della F6 di PP3; J° (B) con kappa0, d0 della F2 per s; apertura di B: C_rif per s alla prima origine."""
function toy_instance_u(s; C = nothing, C0 = nothing)
    P = 2; f = toy_f2(s)
    b = SU.WindowInstance(; kind = :toy, label = "giocattolo_U_$(SU.pp3u_label(s))", origin = 0, W = 1, products = BU["products"], jstar = [BU["products"][1]],
        components = ["households", "government"], B = zeros(P, P), D = Matrix{Float64}(I, P, P), fexo = Float64.(BU["fexo"]), ell = zeros(P),
        ubar = [BU["ubar"]], d = [BU["d"]], dF = [BU["dF"]], kappa = [BU["kappa"]], m = zeros(P, 1), pi_ = reshape(Float64.(BU["pi"]), P, 1),
        chat = [hcat(Float64.(BU["chat_households"]), Float64.(BU["chat_government"]))], H = [BU["H"]], sbar = zeros(P), Best = 0.0,
        supply_ref = zeros(P), C = C === nothing ? [BU["C"]] : copy(C), KA = C === nothing ? [BU["C"]] : copy(C), KF = zeros(1),
        xfix = [BU["xfix"]], xcons = [BU["xcons"]])
    return SU.PP3Instance(; base = b, fexo_t = [Float64.(BU["fexo"])], j0 = [BU["products"][2]], ubar0 = [BU["ubar0"]], d0 = [f.d], kappa0 = [f.kappa],
        pi0 = reshape(Float64.(BU["pi0"]), P, 1), endog0 = [true], C0 = C0 === nothing ? [f.Crif] : copy(C0), Iexo = [[0.0]],
        xfix0 = [BU["xfix0"]], xcons0 = [BU["xcons0"]])
end

toy_options_u(pr) = SU.PP3Options(; base = SU.WindowOptions(; mode = :pp2, phi = 0.5, scale = 1.0, normalize_v9 = true, presolve = false,
    lex = Dict{String,Any}("epsilon_absolute" => pr["tolerances"]["epsilon_absolute"], "epsilon_relative" => pr["tolerances"]["epsilon_relative"])),
    l3 = :lex, max_rounds = pr["lex"]["max_rounds"])

"""Preregistrazione del giocattolo: la bozza della linea U (sezioni di PP3 invariate) con griglia, origini, tetto e percorsi della prova."""
function toy_prereg_u(base)
    pr = SU.pp3u_prereg_draft(REPOU); grid = Float64.(TOYU["grid"]["s"]); cc = TOML.parsefile(joinpath(REPOU, "config", "pp3u", "u.toml"))["configuration"]
    pr["meta"]["fase"] = "U1b_prova_giocattolo"
    pr["origins"]["years"] = [1, 2]; pr["grid"]["s"] = grid
    pr["configuration"] = [Dict{String,Any}("id" => SU.pp3u_config_id(s), "W" => 1, "fexo" => cc["fexo"], "j0" => SU.pp3u_label(s), "l3" => "lex", "pairs" => "central") for s in grid]
    pr["order"]["s"] = vcat([0.0, 1.0], [s for s in grid if !(s in (0.0, 1.0))])
    pr["budget"]["total"] = TOYU["budget"]["planned_max"]; pr["budget"]["per_chain"] = 16
    pr["toy_budget"] = Dict{String,Any}("max_solves" => TOYU["budget"]["max_solves"])
    pr["paths"] = Dict{String,Any}("out" => joinpath(base, "tavole"), "archive" => joinpath(base, "tavole", "archivio"), "register" => joinpath(base, "registro_risoluzioni_giocattolo_U1b.csv"))
    tb = TOYU["bridge"]["reference_tables"]
    pr["bridge"]["reference_outcomes"] = "$(tb)/esiti.csv"; pr["bridge"]["reference_certifications"] = "$(tb)/certificazioni.csv"
    pr["evaluator"]["production_reference_tables"] = ["$(tb)/settori.csv", "$(tb)/valutatore_produzione.csv"]
    return pr
end

"""Fornitore del giocattolo: istanze per s, capacita trasferita con i fattori della prova, riferimenti del ponte e del valutatore."""
function toy_provider_u(pr)
    instance(s, tau; Cstar = nothing, C0open = nothing) = (toy_instance_u(s; C = Cstar, C0 = C0open), toy_options_u(pr))
    next(plan, inst, tn) = SU.next_opening_pp3(plan, [TOYU["fisher"]["jstar"]], [TOYU["fisher"]["j0"]])
    fj(g, tn) = TOYU["fisher"]["j0"]
    function bridge_reference()
        es = SU.read_csv_dicts(joinpath(REPOU, pr["bridge"]["reference_outcomes"])); ce = SU.read_csv_dicts(joinpath(REPOU, pr["bridge"]["reference_certifications"]))
        cert = Set(r["run_id"] for r in ce if r["certified"] == "true")
        ref = Dict{Tuple{String,Int},Any}((r["configuration"], parse(Int, r["origin"])) => (lambda = parse(Float64, r["lambda"]), L2 = parse(Float64, r["L2_objective"]),
                   certified = "$(r["configuration"]).$(r["origin"]).L1" in cert && "$(r["configuration"]).$(r["origin"]).L2" in cert)
                  for r in es if r["configuration"] == "C2" && r["lambda"] != "")
        c3 = TOYU["bridge"]["C3"]
        for (k, tau) in enumerate(pr["origins"]["years"]); ref[("C3", tau)] = (lambda = c3["lambda"][k], L2 = c3["L2"][k], certified = true); end
        return ref
    end
    function production_reference()
        st, vp = (SU.read_csv_dicts(joinpath(REPOU, f)) for f in pr["evaluator"]["production_reference_tables"])
        return SU.pp3u_production_reference(st, vp, pr["evaluator"]["production_reference_configuration"])
    end
    Cref = Dict((tau, SU.pp3u_label(s), "B") => toy_f2(s).Crif for s in Float64.(pr["grid"]["s"]) for tau in pr["origins"]["years"])
    return (instance = instance, next = next, fisher_j0 = fj, bridge_reference = bridge_reference, production_reference = production_reference, Cref = Cref)
end
