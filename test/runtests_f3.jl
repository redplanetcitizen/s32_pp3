# Prove della fase F3 di S32-PP2, senza alcuna risoluzione: prova ponte strutturale, costruzione di ogni configurazione,
# vincolo temporale, identita, unita e scale, rifiuto del risolutore sui dati reali, codice copiato da S32-PP1, soluzioni a
# mano del giocattolo (punto a mano su ogni livello) e risultati registrati del giocattolo contro le soluzioni a mano.

const OUT3 = joinpath(ROOT, "data", "plan", "f3")
const TOY3 = joinpath(ROOT, "data", "toy", "f3")
const F3C = TOML.parsefile(joinpath(ROOT, "config", "f3.toml"))
const TOYC = TOML.parsefile(joinpath(ROOT, "config", "f3_toy.toml"))
f3(f) = read_csv_dicts(joinpath(OUT3, f))
toy3(f) = read_csv_dicts(joinpath(TOY3, f))

@testset "S32-PP2 F3" begin

@testset "Codice copiato da S32-PP1 ed estratti" begin
    p = TOML.parsefile(joinpath(ROOT, "config", "provenienza_S32PP1.toml"))
    for f in p["file"]
        startswith(f["modifica"], "estratto") || continue
        lines = readlines(joinpath(ROOT, f["destinazione"]); keep = true)
        body = join(lines[f["intestazione_righe"] + 1:end])
        @test bytes2hex(S32PP2.sha256(body)) == f["sha256_origine"]
        @test length(lines) - f["intestazione_righe"] == f["righe"][2] - f["righe"][1] + 1
    end
    @test any(f -> f["destinazione"] == "src/pp1/f3_lp.jl" && f["modifica"] == "nessuna", p["file"])
end

@testset "Prova ponte strutturale (par. 7)" begin
    b = f3("bridge_structure.csv")
    @test length(b) == 6
    @test all(r -> r["rows_identical"] == "true" && r["bounds_identical"] == "true" && r["objective_identical"] == "true", b)
    @test all(r -> r["variables_pp1"] == r["variables_new"] && r["rows_pp1"] == r["rows_new"], b)
    @test length(f3("bridge_inputs.csv")) == 12
end

@testset "Istanze reali senza risoluzione" begin
    a = f3("instance_audit.csv")
    ids = [c["id"] for c in F3C["configuration"]]
    for c in F3C["configuration"], t in F3C["origins"]["years"]
        rows = [r for r in a if r["configuration"] == c["id"] && r["origin"] == string(t)]
        if c["priority"]
            @test only(rows)["opening_capacity"] == "non_valutabile_scheda_P1"
        else
            @test length(rows) == c["levels"]
            @test all(r -> r["opening_capacity"] == (t == 2014 ? "capacita_raccordo_2014" : "segnaposto_strutturale"), rows)
        end
    end
    # Righe per anno e finestra: V7 e V8bal una per anno, V6 una per settore, L3-L4 solo nei livelli 3 e 4 di pp2.
    @test all(r -> occursin("L3_", r["families"]) == (r["level"] in ("L3", "L4") && r["configuration"] != "logic_pp1"), (r for r in a if r["level"] != ""))
    @test all(r -> !occursin("V3r", r["families"]) || r["configuration"] == "reactivation", (r for r in a if r["level"] != ""))
    s = f3("scale_identity.csv")
    @test all(r -> parse(Float64, r["max_relative_coefficient_difference"]) <= 1e-12 && parse(Float64, r["max_relative_rhs_difference_after_division"]) <= 1e-12, s)
    w = f3("temporal_wall.csv")
    @test all(r -> r["only_rows_of_origin"] == "true", w)
    @test all(r -> parse(Int, r["years_of_H"]) == parse(Int, r["W"]) && parse(Int, r["terminal_year"]) == parse(Int, r["origin"]) + parse(Int, r["W"]) + 1, w)
    @test all(r -> !occursin("observed", r["files"]), w)
    i = f3("identities.csv")
    @test all(r -> r["tolerance"] == "" || parse(Float64, r["max_relative_residual"]) <= parse(Float64, r["tolerance"]), i)
    @test all(r -> r["guard"] == "rifiutata" && r["optimizer"] == "risolutore_non_chiamato", f3("solve_refusal.csv"))
    # Il segnaposto strutturale non legge la capacita osservata dopo il 2014.
    ph = f3("structural_placeholder_capacity.csv")
    @test length(ph) == 5 * 11
end

@testset "Giocattolo: soluzioni a mano senza risolvere" begin
    for r in S32PP2.toy_hand_checks(TOYC["common"], TOYC["case"])
        @test r[3] <= 1e-9
        @test abs(r[4] - r[5]) <= 1e-12
    end
    @test TOYC["budget"]["planned_solves"] <= F3C["toy_budget"]["max_solves"] == 40
end

@testset "Giocattolo: risultati registrati contro le soluzioni a mano" begin
    reg = read_csv_dicts(joinpath(ROOT, F3C["toy_budget"]["register"]))
    @test length(reg) == TOYC["budget"]["planned_solves"] <= 40
    @test [parse(Int, r["n"]) for r in reg] == collect(1:length(reg))
    lv = toy3("toy_levels.csv")
    @test all(r -> r["certified"] == "true" || r["case"] == "T8_inammissibile", lv)
    @test all(r -> r["matches_hand"] == "true", (r for r in lv if r["hand"] != ""))
    @test all(r -> r["matches_hand"] == "true", toy3("toy_plans.csv"))
    # Attribuzione: S con il criterio preregistrato; classe contro l'attesa corretta con l'approvazione F3 (V6 di T1:
    # riga_piccola invece di non_attivo, errore della soluzione a mano; l'attesa originale resta in toy_attribution.csv).
    att = Dict(h["family"] => h for h in only(c for c in TOYC["case"] if c["id"] == "T1_ferma")["attribution"])
    for r in toy3("toy_attribution.csv")
        @test abs(parse(Float64, r["S"]) - att[r["family"]]["S"]) <= 1e-6 && r["class"] == att[r["family"]]["class"]
        @test r["class_hand"] == get(att[r["family"]], "class_original", att[r["family"]]["class"])
    end
    @test all(r -> r["conforms"] == "true", toy3("toy_perturbations.csv"))
    @test all(r -> r["matches_hand"] == "true", toy3("toy_multiple_optima.csv"))
    oc = Dict(r["case"] => r for r in toy3("toy_outcomes.csv"))
    @test oc["T8_inammissibile"]["outcome"] == "inammissibile" && oc["T8_inammissibile"]["farkas_valid"] == "true"
    @test oc["T1_ferma"]["outcome"] == "sostegno_parziale" && oc["T3_catena_ferma"]["outcome"] == "previsione_sostenuta"
    # Catena: l'origine successiva parte dalla capacita lasciata dal primo anno, convertita con il fattore.
    pl = Dict((r["case"], r["year"], r["quantity"]) => parse(Float64, r["value"]) for r in toy3("toy_plans.csv"))
    @test isapprox(parse(Float64, oc["T3_catena_ferma"]["opening_capacity"]), 1.1 * pl[("T1_ferma", "1", "Cn")]; rtol = 1e-12)
    @test isapprox(parse(Float64, oc["T4_catena_dismissione"]["opening_capacity"]), 1.1 * pl[("T2_dismissione", "1", "Cn")]; rtol = 1e-12)
    @test isapprox(parse(Float64, oc["T6b_catena_finestra_2"]["opening_capacity"]), 1.1 * pl[("T6_finestra_2", "1", "Cn")]; rtol = 1e-12)
end

@testset "Ricevuta F3" begin
    m = TOML.parsefile(joinpath(ROOT, "receipts", "F3", "manifest_F3.toml"))
    @test m["phase"] == "F3" && m["status"] == "delivered_pending_approval" && m["real_data_solves"] == 0
    @test m["toy_solves"] == TOYC["budget"]["planned_solves"] <= 40
    for o in vcat(m["plan_outputs"], m["toy_outputs"])
        @test sha256_file(joinpath(ROOT, o["path"])) == o["sha256"]
    end
    @test Set(basename(o["path"]) for o in m["plan_outputs"]) == Set(readdir(OUT3))
    @test Set(basename(o["path"]) for o in m["toy_outputs"]) == Set(readdir(TOY3))
end


@testset "Variante priority e conduttore della catena (senza risoluzione)" begin
    cm = TOYC["common"]; case = only(c for c in TOYC["case"] if c["id"] == "T1_ferma")
    base = S32PP2.toy_window(cm, case)
    inst = S32PP2.WindowInstance(; (f => getfield(base, f) for f in fieldnames(S32PP2.WindowInstance) if !(f in (:priority, :xcons_P, :xcons_R)))...,
                                 priority = Set([("g", "h")]), xcons_P = [5.0], xcons_R = [0.0])
    o = S32PP2.WindowOptions(; priority = true, scale = 1.0)
    @test S32PP2.levels_of(o) == [:L1a, :L1b, :L2, :L3, :L4]
    anchors = Dict{Symbol,Float64}(:L1a => 0.9, :L1b => 0.5, :L2 => 0.9, :L3 => 0.0)
    for l in S32PP2.levels_of(o)
        model, cons, v = S32PP2.build_window(inst, l, o; anchors)
        @test v[:lam] === nothing && v[:lamP] !== nothing
        @test S32PP2.JuMP.num_variables(model) > 0
    end
    # Il conduttore della catena sui dati reali si ferma al guardiano prima di chiamare il risolutore.
    cls = load_classification(joinpath(ROOT, "config", "s32_classification.toml"))
    @test_throws "refused" S32PP2.run_chain_real(S32PP2.PlanReader(ROOT), cls, F3C, "central")
end

@testset "Prova aggiuntiva: soluzioni a mano con la stessa epsilon (approvazione F3)" begin
    rows = S32PP2.toy_eps_check(ROOT)
    @test length(rows) == 89 && all(r -> r[8], rows)
    f = joinpath(ROOT, "data", "toy", "f3_eps", "toy_hand_eps_check.csv")
    @test all(r -> r["passes_1e-9"] == "true", read_csv_dicts(f)) && length(read_csv_dicts(f)) == 89
    ap = joinpath(ROOT, "receipts", "F3", "approvazione_F3.toml")
    isfile(ap) && @test sha256_file(f) == TOML.parsefile(ap)["prova_aggiuntiva"]["sha256_file"]
end

end
