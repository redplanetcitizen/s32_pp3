# Prova dell'esecutore della F6 sul giocattolo (decisione del committente del 21/10/2026, scostamento dichiarato). Esegue run_pp3_f6
# di src/pp3_f6.jl senza modifiche su un repository giocattolo temporaneo: preregistrazione e autorizzazione del giocattolo, con le
# stesse regole, tavole e opzioni del risolutore della preregistrazione sigillata. Sostituisce, per tipo, solo le funzioni che leggono
# i dati reali (istanze, capacita d'apertura, fattori di Fisher, pilota, prezzi, valutatore): il resto dell'esecutore e quello
# preregistrato. Al piu 31 risoluzioni, contate dal guardiano della F6 nel registro della prova. Il guardiano sui dati reali resta
# attivo. Questo file sta in test/, fuori dall'impronta del codice. julia --project=. test/prova_f6_giocattolo.jl

using S32PP2, TOML, Dates, JSON, LinearAlgebra
const S = S32PP2
const REPO = S.REPO_ROOT
const TOY = TOML.parsefile(joinpath(REPO, "test", "f6_giocattolo.toml"))
const OUT = joinpath(REPO, "data", "pp3", "f5_prova"); const RDIR = joinpath(REPO, "receipts", "PP3", "F5_prova")
const REG_COPY = joinpath(RDIR, "registro_risoluzioni_giocattolo_F6.csv")

# ------------------------------------------------------------------------------------------------------------
# Repository giocattolo: una cartella temporanea che si comporta da percorso, con un tipo proprio per la sostituzione delle letture.
struct ToyRepo <: AbstractString; root::String; end
Base.ncodeunits(r::ToyRepo) = ncodeunits(r.root); Base.codeunit(r::ToyRepo) = UInt8; Base.codeunit(r::ToyRepo, i::Integer) = codeunit(r.root, i)
Base.isvalid(r::ToyRepo, i::Integer) = isvalid(r.root, i); Base.iterate(r::ToyRepo, i::Integer = 1) = iterate(r.root, i); Base.String(r::ToyRepo) = r.root
struct ToyReader end; struct ToyD end; struct ToyArchive end

const B0 = TOY["base"]
function toy_instance(cid; C = nothing, C0 = nothing, names = B0["products"])
    ov = get(TOY["overrides"], cid, Dict{String,Any}()); P = 2
    js = [names[1]]; j0 = [names[2]]
    b = S.WindowInstance(; kind = :toy, label = "giocattolo_$(cid)", origin = 0, W = 1, products = names, jstar = js, components = ["households", "government"],
        B = zeros(P, P), D = Matrix{Float64}(I, P, P), fexo = Float64.(B0["fexo"]), ell = zeros(P), ubar = [B0["ubar"]], d = [B0["d"]], dF = [B0["dF"]],
        kappa = [B0["kappa"]], m = zeros(P, 1), pi_ = reshape(Float64.(B0["pi"]), P, 1),
        chat = [hcat(Float64.(B0["chat_households"]), Float64.(B0["chat_government"]))], H = [B0["H"]], sbar = zeros(P), Best = 0.0,
        supply_ref = zeros(P), C = C === nothing ? [B0["C"]] : copy(C), KA = C === nothing ? [B0["C"]] : copy(C), KF = zeros(1),
        xfix = [B0["xfix"]], xcons = [B0["xcons"]])
    return S.PP3Instance(; base = b, fexo_t = [Float64.(B0["fexo"])], j0, ubar0 = [B0["ubar0"]], d0 = [B0["d0"]], kappa0 = [B0["kappa0"]],
        pi0 = reshape(Float64.(get(ov, "pi0", B0["pi0"])), P, 1), endog0 = [true], C0 = C0 === nothing ? [B0["C0"]] : copy(C0), Iexo = [[0.0]],
        xfix0 = [Float64(get(ov, "xfix0", B0["xfix0"]))], xcons0 = [B0["xcons0"]])
end
function toy_options(pr, units, l3)
    u = TOY["units"][units]
    S.PP3Options(; base = S.WindowOptions(; mode = :pp2, phi = 0.5, scale = u["money_divisor"], normalize_v9 = u["normalize_v9"], presolve = false,
        lex = Dict{String,Any}("epsilon_absolute" => pr["tolerances"]["epsilon_absolute"], "epsilon_relative" => pr["tolerances"]["epsilon_relative"])),
        l3 = l3, max_rounds = pr["lex"]["max_rounds"])
end

# Letture dei dati sostituite per il giocattolo.
S.pp3_f3_context(repo::ToyRepo) = Dict{Symbol,Any}(:reader => ToyReader(), :cls => (groups = B0["products"], capacity_active = Dict("A" => true, "B" => false)),
    :pr2 => nothing, :D => ToyD(), :a => ToyArchive(), :d2s => nothing, :f2cfg => nothing)
S.inventory_openings(repo::ToyRepo, reader, cls, cfg3, D, cid, tau) = (nothing, nothing)
function S.assemble_pp3(repo::ToyRepo, reader, cls, pr2, cfg3, D, cid, tau; Cstar = nothing, C0open = nothing, units = "miliardi")
    l3 = cid == cfg3["bridge"]["configuration"] ? :pp2 : Symbol(only(x for x in cfg3["configuration"] if x["id"] == cid)["l3"])
    return toy_instance(cid; C = Cstar, C0 = C0open), toy_options(cfg3, units, l3)
end
S.inventory_anchors(D::ToyD, tau) = Dict(:L1 => TOY["expected"]["bridge"]["L1"], :L2 => TOY["expected"]["bridge"]["L2"], :L3 => NaN)
S.fisher_factors(reader::ToyReader, jstar, tau) = fill(TOY["fisher"]["jstar"], length(jstar))
S.fisher_j0(D::ToyD, j0, tau) = fill(TOY["fisher"]["j0"], length(j0))
S.pilot_inputs(repo::ToyRepo, X, inst2, tau) = nothing
function S.pilot_instance(repo::ToyRepo, a, cls, d2s, f2cfg, inst2, tau, D, pilot)
    pin = toy_instance("pilota"; names = ["MAN", "ELE"]); pl = TOY["pilot"]
    T33 = (Make = [12.0 0.0; 0.0 pl["make_ele"]], Imp = zeros(2, 2), final_imp = Dict{String,Vector{Float64}}(), U = zeros(2, 2),
           final = Dict("F010" => [8.0, pl["households_ele"]]))
    return pin, T33, nothing, (groups = ["MAN", "ELE"],)
end
S.eia_prices(repo::ToyRepo, tau) = Dict(String(k) => Float64(v) for (k, v) in TOY["pilot"]["prices"])
S.e1_map(repo::ToyRepo) = Dict(String(k) => String(v) for (k, v) in TOY["pilot"]["e1"])
function S.evaluator_inputs_pp3(repo::ToyRepo, X)
    ev = TOY["evaluator"]; ys = 1:3; G = B0["products"]
    xobs = Dict((parse(Int, split(k, "|")[1]), String(split(k, "|")[2])) => Float64(v) for (k, v) in ev["xobs"])
    Pgo = Dict((g, y) => 1.0 for g in G, y in ys); Pinv = Dict((g, ty, y) => 1.0 for g in G, ty in ("E", "S"), y in ys)
    nominv = Dict((String(split(k, "|")[1]), String(split(k, "|")[2]), y) => Float64(v) for (k, v) in ev["nominv"], y in ys)
    capcap = Dict((t, "A") => Dict("J_E" => "0.6", "J_S" => "0.4", "J_ES" => "1.0") for t in 1:2)
    Cref = Dict((2, "prudente", "B") => ev["Cref_B_2"])
    return (xobs = xobs, Pgo = Pgo, Pinv = Pinv, nominv = nominv, capcap = capcap, Cref = Cref)
end

# ------------------------------------------------------------------------------------------------------------
# Repository giocattolo: copie dei file delle impronte, preregistrazione e autorizzazione del giocattolo.
function toy_repository(work)
    root = joinpath(work, "giocattolo"); r = ToyRepo(root)
    for f in vcat(["Project.toml", "Manifest.toml", "contract/S32_PP3_Contratto.md", "contract/S32_PP3_nota_interpretativa_01.md",
                   "config/f0.toml", "config/f2.toml", "config/sources.toml", "config/s32_classification.toml"], S.PP3_PHASE_MANIFESTS)
        mkpath(dirname(joinpath(root, f))); cp(joinpath(REPO, f), joinpath(root, f))
    end
    for d in ("src", "scripts", "config/pp3/schede", "data/plan/f6"); mkpath(joinpath(root, d)); end
    open(io -> TOML.print(io, Dict("id" => "E1", "nota" => "scheda E1 del giocattolo", "approvazione" => Dict("approvata" => true))), joinpath(root, "config/pp3/schede/E1.toml"), "w")
    for f in ("plan_capacity.csv", "plan_imports.csv")
        write(joinpath(root, "data/plan/f6", f), first(eachline(joinpath(REPO, "data/plan/f6", f))) * "\n")
    end
    pr = TOML.parsefile(joinpath(REPO, S.PP3_PREREG)); delete!(pr, "fingerprints"); delete!(pr, "run")
    pr["meta"]["fase"] = "F5_prova_giocattolo"
    pr["paths"] = Dict("out" => "data/f6", "archive" => "data/f6/archivio", "receipt" => "receipts", "register" => "receipts/registro_esecuzioni_F6.csv",
                       "authorization" => S.PP3_AUTH)
    pr["budget"]["total"] = TOY["budget"]["max_solves"]
    pr["origins"]["years"] = [1, 2]
    cfgs(id, l3) = Dict{String,Any}("id" => id, "W" => 1, "fexo" => "C2", "j0" => "prudente", "l3" => l3, "pairs" => "central")
    pr["configuration"] = [cfgs("C2", "lex"), cfgs("TR", "lex"), cfgs("TB", "lex")]
    pr["order"]["groups"] = ["prova_ponte", "C2", "TR", "TB", "confronto_unita", "pilota", "campione_duali", "ottimi_multipli"]
    pr["unit_comparison"]["configurations"] = ["C2"]; pr["unit_comparison"]["origins"] = [2]
    pr["pilot"]["origins"] = [2]; pr["pilot"]["base"] = "C2"
    pr["duals_sample"]["origins"] = TOY["duals"]["origins"]; pr["duals_sample"]["levels"] = TOY["duals"]["levels"]
    pr["duals_sample"]["parameters"] = TOY["duals"]["parameters"]
    pr["multiple_optima"]["origins"] = TOY["optima"]["origins"]; pr["multiple_optima"]["sectors"] = TOY["optima"]["sectors"]
    pr["inversions"]["pairs"] = Vector{Vector{String}}()
    pr["evaluator"]["configurations"] = ["C2"]
    runs = S.planned_runs_pp3(pr)
    pr["fingerprints"] = S.fingerprints_pp3(r, "prova_giocattolo"); pr["run"] = runs
    open(io -> TOML.print(io, pr), joinpath(root, S.PP3_PREREG), "w")
    auth = Dict("contratto" => "S32-PP3", "fase" => "F5_prova_giocattolo", "approvata" => true, "stato" => "giocattolo",
                "preregistration_sha256" => S.sha256_file(joinpath(root, S.PP3_PREREG)), "nota" => "autorizzazione del solo repository giocattolo")
    open(io -> TOML.print(io, auth), joinpath(root, S.PP3_AUTH), "w")
    return r, pr, runs
end

# ------------------------------------------------------------------------------------------------------------
function prova()
    isfile(REG_COPY) && error("la prova e gia stata eseguita: il registro esiste ($(REG_COPY))")
    realauth = TOML.parsefile(joinpath(REPO, S.PP3_AUTH))
    realauth["approvata"] === false || error("l'autorizzazione reale della F6 deve restare approvata = false")
    realout = joinpath(REPO, TOML.parsefile(joinpath(REPO, S.PP3_PREREG))["paths"]["out"])
    isdir(realout) && error("le tavole reali della F6 esistono")
    started = now(UTC); work = mktempdir(); r, pr, runs = toy_repository(work)
    R = S.run_pp3_f6(; repo = r); ctx = R["ctx"]; root = r.root
    # Esiti contro le soluzioni a mano e i valori attesi.
    E = TOY["expected"]; rows = Vector{Vector{Any}}()
    near(a, b; rel = 1e-6) = !ismissing(a) && !ismissing(b) && abs(a - b) <= rel * max(1.0, abs(b))
    nabs(a, b, t) = !ismissing(a) && abs(a - b) <= t
    chk(caso, voce, val, att, ok, crit) = push!(rows, Any[caso, voce, val, att, crit, ok])
    num(x) = x === missing || x == "" ? missing : x isa Number ? x : parse(Float64, x)
    rd(f) = S.read_csv_dicts(joinpath(root, "data/f6", f))
    T = Dict(k => rd(k * ".csv") for k in S.PP3_F6_TABLE_NAMES)
    obj(id) = (x = filter(x -> x["run_id"] == id, T["certificazioni"]); isempty(x) ? missing : num(only(x)["objective"]))
    for (k, e) in (("1", E["bridge"]), ("2", E["bridge"]))
        b = only(x for x in T["prova_ponte"] if x["origin"] == k)
        chk("prova_ponte_$(k)", "L1", num(b["lambda"]), e["L1"], near(num(b["lambda"]), e["L1"]), "1e-6 rel")
        chk("prova_ponte_$(k)", "L2", num(b["L2"]), e["L2"], near(num(b["L2"]), e["L2"]), "1e-6 rel")
        chk("prova_ponte_$(k)", "esito", b["result"], e["result"], b["result"] == e["result"], "uguale")
    end
    for (tau, e) in ((1, E["C2_1"]), (2, E["C2_2"]))
        es = only(x for x in T["esiti"] if x["configuration"] == "C2" && x["origin"] == string(tau)); c = "C2_origine_$(tau)"
        chk(c, "L1", num(es["lambda"]), e["L1"], near(num(es["lambda"]), e["L1"]), "1e-6 rel")
        chk(c, "L2", num(es["L2_objective"]), e["L2"], near(num(es["L2_objective"]), e["L2"]), "1e-6 rel")
        chk(c, "esito", es["outcome"], e["outcome"], es["outcome"] == e["outcome"], "uguale")
        chk(c, "round del L3", num(es["l3_rounds"]), e["rounds"], num(es["l3_rounds"]) == e["rounds"], "uguale")
        chk(c, "L4", es["L4"], e["L4"], es["L4"] == e["L4"], "uguale")
        s1 = obj("C2.$(tau).L3r1"); s2 = obj("C2.$(tau).L3r2")
        chk(c, "L3r1", s1, e["L3r1"], tau == 1 ? nabs(s1, e["L3r1"], 1e-9) : near(s1, e["L3r1"]), tau == 1 ? "1e-9 ass" : "1e-6 rel")
        chk(c, "L3r2", s2, e["L3r2"], near(s2, e["L3r2"]), "1e-6 rel")
        se = only(x for x in T["settori"] if x["configuration"] == "C2" && x["origin"] == string(tau) && x["s32"] == "B")
        chk(c, "J di B (J°)", num(se["J"]), e["J0"], near(num(se["J"]), e["J0"]), "1e-6 rel")
        if tau == 1
            sa = only(x for x in T["settori"] if x["configuration"] == "C2" && x["origin"] == "1" && x["s32"] == "A")
            chk(c, "C lasciata da A (J*)", num(sa["C_next"]), e["C_next_A"], near(num(sa["C_next"]), e["C_next_A"]), "1e-6 rel")
            chk(c, "C lasciata da B (J°)", num(se["C_next"]), e["C_next_B"], near(num(se["C_next"]), e["C_next_B"]), "1e-6 rel")
        else
            o = ctx[:chains]["C2"][2]
            chk(c, "apertura di A con Fisher 0,9", o[:Cstar][1], e["opening_A"], near(o[:Cstar][1], e["opening_A"]), "1e-6 rel")
            chk(c, "apertura di B con Fisher 1,25", o[:C0open][1], e["opening_B"], near(o[:C0open][1], e["opening_B"]), "1e-6 rel")
        end
    end
    st = Dict(x["run_id"] => x for x in T["stato_esecuzioni"]); reg = S.read_csv_dicts(joinpath(root, pr["paths"]["register"]))
    regd = Dict(x["run_id"] => x for x in reg)
    tr = only(x for x in T["esiti"] if x["configuration"] == "TR")
    chk("TR", "esito", tr["outcome"], E["TR"]["outcome"], tr["outcome"] == E["TR"]["outcome"], "uguale")
    chk("TR", "registro", regd["TR.1.L1"]["termination"], E["TR"]["register"], regd["TR.1.L1"]["termination"] == E["TR"]["register"], "uguale")
    chk("TR", "archivio", JSON.parsefile(joinpath(root, "data/f6/archivio/TR.1.L1.json"))["outcome"], "rifiutato",
        JSON.parsefile(joinpath(root, "data/f6/archivio/TR.1.L1.json"))["outcome"] == "rifiutato", "uguale")
    tb = only(x for x in T["esiti"] if x["configuration"] == "TB"); ab = JSON.parsefile(joinpath(root, "data/f6/archivio/TB.1.L1.json"))
    chk("TB", "esito", tb["outcome"], E["TB"]["outcome"], tb["outcome"] == E["TB"]["outcome"], "uguale")
    chk("TB", "archivio", ab["outcome"], E["TB"]["archive"], ab["outcome"] == E["TB"]["archive"], "uguale")
    chk("TB", "raggio di Farkas", string(get(ab, "farkas", "")), "mancante", occursin("mancante", string(get(ab, "farkas", ""))), "segnato come mancante")
    for (c, ids) in (("TR", ["TR.1.L2", "TR.2.L1", "TR.2.L4"]), ("TB", ["TB.1.L2", "TB.2.L1", "TB.2.L3r1"]))
        for id in ids
            chk(c, "stato $(id)", st[id]["status"], "non_valutabile_per_dipendenza", st[id]["status"] == "non_valutabile_per_dipendenza", "uguale")
        end
    end
    u = only(T["confronto_unita"])
    chk("confronto_unita", "lambda in milioni", num(u["lambda_millions"]), E["units"]["lambda"], near(num(u["lambda_millions"]), E["units"]["lambda"]), "1e-6 rel")
    chk("confronto_unita", "esito", u["result"], E["units"]["result"], u["result"] == E["units"]["result"], "uguale")
    for (case, e) in (("r", E["pilot_r"]), ("b", E["pilot_b"]))
        p = only(x for x in T["pilota_esiti"] if x["case"] == case); c = "pilota_$(case)"
        chk(c, "L1", num(p["lambda"]), e["L1"], near(num(p["lambda"]), e["L1"]), "1e-6 rel")
        chk(c, "L2", num(p["L2_objective"]), e["L2"], near(num(p["L2_objective"]), e["L2"]), "1e-6 rel")
        chk(c, "round del L3", num(p["l3_rounds"]), e["rounds"], num(p["l3_rounds"]) == e["rounds"], "uguale")
        chk(c, "L4", p["L4"], "non_eseguito_nessuna_riga_libera", p["L4"] == "non_eseguito_nessuna_riga_libera", "uguale")
        s1 = obj("pilota.2.$(case).L3r1"); s2 = obj("pilota.2.$(case).L3r2")
        chk(c, "L3r1", s1, e["L3r1"], nabs(s1, e["L3r1"], 1e-9), "1e-9 ass"); chk(c, "L3r2", s2, e["L3r2"], near(s2, e["L3r2"]), "1e-6 rel")
    end
    pe = only(x for x in T["pilota_b_piano"] if x["s32"] == "ELE")
    chk("pilota_r", "J di ELE", num(pe["J_r"]), E["pilot_r"]["J0"], near(num(pe["J_r"]), E["pilot_r"]["J0"]), "1e-6 rel")
    chk("pilota_b", "J di ELE", num(pe["J_b"]), E["pilot_b"]["J0"], near(num(pe["J_b"]), E["pilot_b"]["J0"]), "1e-6 rel")
    pa = only(T["pilota_a"])
    chk("pilota_a", "L1", num(pa["lambda_a"]), E["pilot_a"]["L1"], near(num(pa["lambda_a"]), E["pilot_a"]["L1"]), "1e-6 rel")
    chk("pilota_a", "esito", pa["result"], E["pilot_a"]["result"], pa["result"] == E["pilot_a"]["result"], "uguale")
    pb = only(T["pilota_b"]); eb = E["pilot_b"]
    chk("pilota_b", "scarto di chiusura (TWh)", num(pb["closing_gap_TWh"]), eb["closing_gap_TWh"], near(num(pb["closing_gap_TWh"]), eb["closing_gap_TWh"]; rel = 1e-9), "1e-9 rel")
    chk("pilota_b", "lambda (b) - (r)", num(pb["lambda_difference"]), eb["lambda_difference"], nabs(num(pb["lambda_difference"]), eb["lambda_difference"], 1e-6), "1e-6 ass")
    for (col, key) in (("x_difference", "x_ELE_difference"), ("c_difference", "c_ELE_difference"), ("J_difference", "J_ELE_difference"), ("x_ELE_TWh_b", "x_ELE_TWh_b"))
        chk("pilota_b", "$(col) di ELE", num(pe[col]), eb[key], nabs(num(pe[col]), eb[key], 1e-5), "1e-5 ass")
    end
    for (par, e) in E["duals"], lev in ("L1", "L2")
        d = only(x for x in T["campione_duali"] if x["parameter"] == par && x["level"] == lev); c = "duali_$(par)_$(lev)"
        chk(c, "settore", d["sector"], e["sector"], d["sector"] == e["sector"], "uguale")
        chk(c, "S", num(d["S"]), e["S_$(lev)"], nabs(num(d["S"]), e["S_$(lev)"], 1e-6), "1e-6 ass")
        chk(c, "z perturbato", num(d["z_perturbed"]), e["z_$(lev)"], near(num(d["z_perturbed"]), e["z_$(lev)"]), "1e-6 rel")
        chk(c, "esito", d["result"], e["result"], d["result"] == e["result"], "uguale")
    end
    om = only(T["ottimi_multipli"]); eo = E["optima"]
    chk("ottimi_multipli", "settore", om["sector"], eo["sector"], om["sector"] == eo["sector"], "uguale")
    for (col, key) in (("J_base", "J_base"), ("J_min", "J_min"), ("J_max", "J_max"))
        chk("ottimi_multipli", col, num(om[col]), eo[key], nabs(num(om[col]), eo[key], eo["abs_tolerance"]), "$(eo["abs_tolerance"]) ass")
    end
    chk("ottimi_multipli", "segnalazione", om["flag"], eo["flag"], om["flag"] == eo["flag"], "uguale")
    ev = E["evaluator"]
    for (k, v) in ev["production_ratio"]
        t, g = split(k, "|"); x = only(y for y in T["valutatore_produzione"] if y["origin"] == t && y["s32"] == g)
        chk("valutatore", "produzione $(g) origine $(t)", num(x["ratio"]), v, near(num(x["ratio"]), v), "1e-6 rel")
    end
    for (t, v) in ev["investment_ratio_B"]
        x = only(y for y in T["valutatore_investimento"] if y["origin"] == t && y["s32"] == "B")
        chk("valutatore", "investimento B origine $(t)", num(x["ratio"]), v, near(num(x["ratio"]), v), "1e-6 rel")
    end
    x = only(T["valutatore_capacita_J0"])
    chk("valutatore", "capacita di B passata contro riferimento", num(x["ratio"]), ev["capacity_ratio_B_1"], near(num(x["ratio"]), ev["capacity_ratio_B_1"]), "1e-6 rel")
    chk("valutatore", "righe C0 contro PP2", length(T["valutatore_C0_PP2"]), ev["c0_rows"], length(T["valutatore_C0_PP2"]) == ev["c0_rows"], "uguale")
    # Registro, archivio, tavole, stati.
    nsolve = length(reg)
    chk("registro", "risoluzioni registrate", nsolve, TOY["budget"]["planned_solves"], nsolve == TOY["budget"]["planned_solves"] <= TOY["budget"]["max_solves"], "uguale, <= 31")
    chk("registro", "nessuna esecuzione IN_CORSO", count(x -> x["termination"] == "IN_CORSO", reg), 0, !any(x -> x["termination"] == "IN_CORSO", reg), "uguale")
    arch = readdir(joinpath(root, "data/f6/archivio"))
    chk("archivio", "un file per esecuzione registrata", length(arch), nsolve, length(arch) == nsolve && Set(arch) == Set(x["run_id"] * ".json" for x in reg), "uguale")
    outs = Dict(o => count(f -> JSON.parsefile(joinpath(root, "data/f6/archivio", f))["outcome"] == o, arch) for o in ("ottimo", "rifiutato", "inammissibile", "altro"))
    chk("archivio", "esiti", join(["$(k) $(v)" for (k, v) in sort(collect(outs))], "; "), "ottimo 28; rifiutato 1; inammissibile 1; altro 0",
        outs["ottimo"] == 28 && outs["rifiutato"] == 1 && outs["inammissibile"] == 1, "uguale")
    chk("tavole", "22 tavole scritte con le colonne preregistrate", length(T), 22,
        all(k -> first(eachline(joinpath(root, "data/f6", k * ".csv"))) == join(pr["tables"][k], ","), S.PP3_F6_TABLE_NAMES), "uguale")
    chk("stati", "uno per esecuzione preregistrata", length(T["stato_esecuzioni"]), length(runs), length(T["stato_esecuzioni"]) == length(runs), "uguale")
    chk("guardiano", "autorizzazione reale ancora approvata = false", TOML.parsefile(joinpath(REPO, S.PP3_AUTH))["approvata"], false,
        TOML.parsefile(joinpath(REPO, S.PP3_AUTH))["approvata"] === false && !isdir(realout), "uguale")
    # Copie nel repository.
    rm(OUT; force = true, recursive = true); mkpath(OUT); mkpath(RDIR)
    cp(joinpath(root, "data/f6"), joinpath(OUT, "tavole_F6_giocattolo"))
    mkpath(joinpath(OUT, "configurazione_giocattolo"))
    for f in (S.PP3_PREREG, S.PP3_AUTH); cp(joinpath(root, f), joinpath(OUT, "configurazione_giocattolo", basename(f))); end
    cp(joinpath(root, pr["paths"]["register"]), REG_COPY)
    S.write_csv(joinpath(OUT, "esiti_prova.csv"), ["case", "item", "result", "expected", "criterion", "matches"], rows)
    return Dict{String,Any}("rows" => rows, "solves" => nsolve, "statuses" => T["stato_esecuzioni"], "started_utc" => string(started),
                            "finished_utc" => string(now(UTC)), "commit" => S.git_state(REPO)[1], "outs" => outs)
end

function ricevuta(P)
    pre = joinpath(REPO, S.PP3_PREREG); psha = S.sha256_file(pre)
    files = String[]
    for (rt, _, fs) in walkdir(OUT), f in fs; push!(files, replace(relpath(joinpath(rt, f), REPO), '\\' => '/')); end
    push!(files, replace(relpath(REG_COPY, REPO), '\\' => '/'))
    code = ["test/prova_f6_giocattolo.jl", "test/f6_giocattolo.toml"]
    m = Dict{String,Any}("contract" => "S32-PP3", "phase" => "F5_prova_esecutore_F6_giocattolo", "git_head_at_run" => P["commit"], "toy_solves" => P["solves"],
        "toy_solves_max" => TOY["budget"]["max_solves"], "real_data_solves" => 0, "preregistration_sha256" => psha,
        "outputs" => [Dict("path" => f, "sha256" => S.sha256_file(joinpath(REPO, f))) for f in sort(files)],
        "code" => Dict(f => S.sha256_file(joinpath(REPO, f)) for f in code), "started_utc" => P["started_utc"], "finished_utc" => P["finished_utc"])
    open(io -> TOML.print(io, m; sorted = true), joinpath(RDIR, "manifest_prova.toml"), "w")
    rows = P["rows"]; nok = count(r -> r[6] === true, rows)
    st = Dict{String,Int}(); for x in P["statuses"]; st[x["status"]] = get(st, x["status"], 0) + 1; end
    io = IOBuffer(); w(x...) = println(io, x...)
    w("# Ricevuta della prova dell'esecutore della F6 sul giocattolo (contratto S32-PP3)")
    w()
    w("**Scostamento dichiarato**, decisione del committente del 21/10/2026 fuori dalle fasi scritte: provare con risoluzioni il codice nuovo ",
      "dell'esecutore della F6 prima della F6. Solo istanze del giocattolo; nessun dato reale; il guardiano sui dati reali resta attivo ",
      "(`config/pp3/f6_autorizzazione.toml`, `approvata = false`, invariata). Eseguita dal commit `$(P["commit"][1:12])`.")
    w()
    w("**Risoluzioni usate: $(P["solves"]) su $(TOY["budget"]["max_solves"])** (residuo del budget di 40 del giocattolo dopo le 9 della F3), ",
      "una sola esecuzione; registro `$(replace(relpath(REG_COPY, REPO), '\\' => '/'))`. Esiti archiviati: ottimo $(P["outs"]["ottimo"]), ",
      "rifiutato $(P["outs"]["rifiutato"]) (conta come consumato), inammissibile $(P["outs"]["inammissibile"]), altro $(P["outs"]["altro"]).")
    w()
    w("**Confronti con le soluzioni a mano e i valori attesi: $(nok) su $(length(rows))** coincidono. Preregistrazione: nessun difetto, ",
      "nessuna correzione del codice; l'impronta resta `$(psha)`.")
    w()
    w("## 1. Come è fatta la prova")
    w()
    w("- `test/prova_f6_giocattolo.jl` esegue `run_pp3_f6` di `src/pp3_f6.jl` senza modifiche su un repository giocattolo temporaneo, con una ",
      "preregistrazione e un'autorizzazione del giocattolo: stesse regole, tavole, limiti, tolleranze e opzioni del risolutore della ",
      "preregistrazione sigillata; origini 1 e 2; budget 31. Il guardiano della F6 conta le risoluzioni e rifiuta quelle non preregistrate.")
    w("- Sono sostituite, per tipo e solo nel repository giocattolo, le funzioni che leggono i dati reali: istanze e capacità d'apertura, ancoraggi della ",
      "prova ponte, fattori di Fisher, istanza e tavole del pilota, prezzi EIA e scheda E1, ingressi del valutatore. Tutto il resto dell'esecutore è ",
      "quello preregistrato: autorizzazione e impronte, guardiano e registro, livelli e round, catena, rifiuto, esiti, archivio, prova ponte, ",
      "confronto fra unità, pilota (a) e (b), campione dei duali, ottimi multipli, stati, valutatore, scrittura delle tavole.")
    w("- Il codice della prova e i casi (`test/f6_giocattolo.toml`, scritti prima dell'esecuzione) stanno in `test/`, fuori dall'impronta del codice sigillata.")
    w()
    w("## 2. Percorsi coperti")
    w()
    w("| Percorso | Dove | Esito |"); w("|---|---|---|")
    cov = [("catena di 2 origini con passaggio della capacità di J\\* e J° e fattori di Fisher", "C2_origine_1, C2_origine_2"),
           ("L3 a più round e L4 saltato", "C2_origine_1, C2_origine_2, pilota_r, pilota_b"),
           ("modello rifiutato che conta come consumato", "TR"),
           ("origine senza ottimo certificato, successive non valutabili", "TB, TR"),
           ("prova ponte", "prova_ponte_1, prova_ponte_2"), ("confronto fra unità", "confronto_unita"),
           ("trasformazioni (a) e (b) del pilota", "pilota_a, pilota_b"), ("campione dei duali", "duali_"),
           ("ottimi multipli con le righe fissate nei round del L3 (L4 non eseguito)", "ottimi_multipli"),
           ("tavole, registro, archivio per esito, stati", "tavole, registro, archivio, stati"), ("valutatore", "valutatore")]
    for (p, k) in cov
        ks = strip.(split(k, ","))
        sel = [r for r in rows if any(q -> startswith(r[1], q), ks)]
        w("| $p | $(k) | $(count(r -> r[6] === true, sel)) su $(length(sel)) |")
    end
    w()
    w("Non coperti con dati, dichiarato: il confronto C0–PP2 del valutatore (nessuna catena C0 nella prova: tavola vuota, come atteso), le inversioni ",
      "fra C2 e C3 (nessuna coppia), l'esito d'archivio «altro», il ramo degli ottimi multipli con il L4 eseguito, il parametro B_est del campione dei duali.")
    w()
    w("## 3. Confronti")
    w()
    w("| Caso | Voce | Risultato | Atteso | Criterio | Coincide |"); w("|---|---|---|---|---|---|")
    fmt(x) = x isa AbstractFloat ? string(round(x; sigdigits = 10)) : string(x)
    for r in rows; w("| $(r[1]) | $(r[2]) | $(fmt(r[3])) | $(fmt(r[4])) | $(r[5]) | $(r[6] === true ? "sì" : "**no**") |"); end
    w()
    w("## 4. Stati delle esecuzioni preregistrate della prova")
    w()
    for (k, v) in sort(collect(st)); w("- `$k`: $v"); end
    w()
    w("## 5. File")
    w()
    w("- `data/pp3/f5_prova/`: `esiti_prova.csv`, `tavole_F6_giocattolo/` (le 22 tavole e l'archivio per esito), `configurazione_giocattolo/` (preregistrazione e autorizzazione del giocattolo).")
    w("- `receipts/PP3/F5_prova/`: `registro_risoluzioni_giocattolo_F6.csv`, `manifest_prova.toml`, questa ricevuta.")
    w()
    w("La F6 si autorizza con una riga separata del committente. Nessun tag.")
    write(joinpath(RDIR, "ricevuta_prova_F6_giocattolo.md"), String(take!(io)))
end

P = prova()
ricevuta(P)
println("prova: ", count(r -> r[6] === true, P["rows"]), "/", length(P["rows"]), " confronti; risoluzioni ", P["solves"])
