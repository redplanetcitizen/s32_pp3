# Prove della fase F2 di S32-PP2: parametri per origine con provenienza, vincolo temporale per origine, raccordo della
# capacita 2014 con la F0, identita delle coppie (kappa, d), tetti d'importazione, parti terminali, scheda P2-c, impronte.
# Nessuna ottimizzazione.

const OUT2 = joinpath(ROOT, "data", "plan", "f2")
const F2C = TOML.parsefile(joinpath(ROOT, "config", "f2.toml"))
f2(f) = read_csv_dicts(joinpath(OUT2, f))
num(s) = parse(Float64, s)

@testset "S32-PP2 F2" begin

O = F2C["origins"]["years"]; Ws = F2C["origins"]["windows"]
cls = load_classification(joinpath(ROOT, "config", "s32_classification.toml"))
J = [g for g in cls.groups if cls.capacity_active[g]]

@testset "Vincolo temporale per origine" begin
    for r in f2("provenance_by_origin.csv")
        ys = [parse(Int, m.match) for m in eachmatch(r"\d{4}", r["years_read"])]
        @test !isempty(ys) && maximum(ys) <= parse(Int, r["origin"])
    end
    @test Set(parse(Int, r["origin"]) for r in f2("provenance_by_origin.csv")) == Set(O)
    rl = f2("read_log.csv")
    @test maximum(parse(Int, r["sheet"]) for r in rl if occursin(r"^\d{4}$", r["sheet"])) <= maximum(O)
    @test all(r -> !occursin("observed", r["purpose"]), rl)
    # s_bar(tau) usa solo anni <= tau; il benchmark delle suddivisioni e l'ultimo <= origine.
    @test all(r -> parse(Int, r["year_of_sbar"]) <= parse(Int, r["origin"]), f2("import_caps_by_origin.csv"))
    @test all(r -> parse(Int, r["benchmark"]) <= parse(Int, r["year"]), f2("split_log.csv"))
    @test all(r -> parse(Int, r["ubar_peak_year"]) <= parse(Int, r["origin"]), f2("capacity_and_capital_by_origin.csv"))
end

@testset "Capacita, kappa e d" begin
    cap = f2("capacity_and_capital_by_origin.csv")
    @test length(cap) == length(O) * 11
    f0 = Dict(r["s32"] => num(r["C_december_million"]) for r in read_csv_dicts(joinpath(PLAN, "capacity_opening_december_2014.csv")))
    for r in cap
        Cs, Co, K, Jv, k, d = num.((r["C_in_service_tau"], r["C_opening_tau_plus_1"], r["K_ES_end_tau"], r["J_ES"], r["kappa0"], r["d"]))
        @test isapprox(k, K / Co; rtol = 1e-12)
        @test isapprox(Co, (1 - d) * Cs + Jv / k; rtol = 1e-10)          # V5 senza capacita ferma alla transizione di tau
        @test 0 <= d < 1 && r["d_domain"] == "in_dominio"
        r["origin"] == "2014" && @test isapprox(Co, f0[r["s32"]]; rtol = 1e-12)
    end
    pairs = f2("kappa_d_pairs_by_origin.csv")
    @test length(pairs) == length(O) * 11 * 4
    for r in pairs
        d, dF = num(r["d"]), num(r["dF"])
        @test dF == (r["configuration"] == "dF_half" ? d * 0.5 : d)
        @test num(r["phi"]) == (r["configuration"] == "phi025" ? 0.25 : 0.5)
        @test num(r["reactivation_rho_years"]) == (r["configuration"] == "reactivation" ? 1.0 : 0.0)
    end
    fis = f2("capacity_price_factors_by_origin.csv")
    @test length(fis) == (length(O) - 1) * 11
    @test all(r -> parse(Int, r["to_year"]) == parse(Int, r["origin"]) && parse(Int, r["from_year"]) == parse(Int, r["origin"]) - 1, fis)
    @test all(r -> isapprox(num(r["fisher"]), sqrt(num(r["laspeyres"]) * num(r["paasche"])); rtol = 1e-12), fis)
end

@testset "Importazioni: B_est e s_bar*" begin
    vec = f2("s32_vectors_by_origin.csv"); caps = f2("import_caps_by_origin.csv")
    best = Dict(r["origin"] => num(r["million_usd"]) for r in f2("import_budget_B_est_by_origin.csv") if r["item"] == "B_est_sum_m_p")
    for t in O
        @test isapprox(best[string(t)], sum(num(r["imports_m"]) for r in vec if r["origin"] == string(t)); rtol = 1e-12)
    end
    for r in caps
        @test num(r["sbar_star"]) == max(num(r["sbar"]), num(r["share_tau"]))
        @test isapprox(num(r["L3_L4_reference"]), num(r["sbar_star"]) * num(r["supply_tau"]); rtol = 1e-12)
    end
    # Storia delle quote contro i totali pubblicati della F0 dove il totale e numerico.
    pub = Dict((r["year"], r["item"], r["s32"]) => r for r in read_csv_dicts(joinpath(PLAN, "published_totals.csv")))
    for r in f2("import_share_history.csv")
        p = pub[(r["year"], "imports_m", r["s32_key"])]
        p["status"] == "pubblicato" && @test num(r["imports_m"]) == num(p["value_million_usd"])
        @test num(r["commodity_output_q"]) == num(pub[(r["year"], "commodity_output_q", r["s32_key"])]["value_million_usd"])
        @test (p["status"] != "pubblicato") == (parse(Int, r["n_rows_zero_P2_b"]) > 0)
    end
end

@testset "Scheda P2-c e tavole d'origine" begin
    lg = f2("p2_log.csv")
    pc = [r for r in lg if startswith(r["rule"], "P2_c")]
    @test all(r -> r["year"] == "2014", pc)
    tot = only(r for r in pc if r["rule"] == "P2_c_lettura_1")
    q = Dict(split(r["row_or_cell"], "|")[2] => num(r["value"]) for r in pc if r["rule"] == "P2_c_quota")
    @test Set(keys(q)) == Set(["GFGN", "F040"])
    @test isapprox(sum(values(q)), num(tot["value"]); rtol = 1e-12)
    @test isapprox(q["GFGN"], 0.20; atol = 0.01) && isapprox(q["F040"], 52.80; atol = 0.01)
    @test Set(r["method"] for r in f2("split_log.csv")) ⊆ Set(["blocco_benchmark", "marginale_benchmark", "F050_coerente_con_le_celle"])
    mx = f2("matrices_by_origin.csv")
    @test length(mx) == length(O) * 5 * 32^2
    @test all(r -> num(r["value"]) >= 0, (r for r in mx if r["matrix"] in ("B", "D", "L")))
    # B^d negativo solo nelle celle registrate nella scheda L-04 (in attesa di decisione).
    l04 = only(c for c in load_gaps(joinpath(ROOT, "config", "schede")) if c["id"] == "L-04")
    neg = Set((parse(Int, r["origin"]), r["row"], r["col"]) for r in mx if r["matrix"] == "Bd" && num(r["value"]) < 0)
    @test neg == Set((c["origine"], c["riga"], c["colonna"]) for c in l04["celle"])
    diag = f2("closure_diagnostics_by_origin.csv")
    @test all(r -> num(r["value"]) < 1, (r for r in diag if r["item"] == "spectral_radius_DBd"))
end

@testset "Parti terminali e riferimenti di L3-L4" begin
    tr = f2("terminal_parts_by_origin.csv")
    @test all(r -> r["sign"] == "non_negativo", tr)
    for t in O, w in Ws
        rows = [r for r in tr if r["origin"] == string(t) && r["part"] == "x_cons" && r["W"] == string(w)]
        @test length(rows) == 32 && all(r -> parse(Int, r["terminal_year"]) == t + w + 1, rows)
    end
    # x_fix 2014 = x_exo + sum_k G_k C_k(dicembre 2014).
    C = Dict(r["s32"] => num(r["C_opening_tau_plus_1"]) for r in f2("capacity_and_capital_by_origin.csv") if r["origin"] == "2014")
    t0 = string(first(O))
    for g in cls.groups
        xe = num(only(r["value"] for r in tr if r["origin"] == t0 && r["part"] == "x_exo" && r["s32"] == g))
        gk = sum(num(r["value"]) * C[r["capacity_sector_k"]] for r in tr if r["origin"] == t0 && r["part"] == "G_k" && r["s32"] == g)
        xf = num(only(r["value"] for r in tr if r["origin"] == t0 && startswith(r["part"], "x_fix") && r["s32"] == g))
        @test isapprox(xf, xe + gk; rtol = 1e-10)
    end
    @test !any(r -> r["origin"] != t0 && startswith(r["part"], "x_fix"), tr)
    refs = f2("L3_L4_references_by_origin.csv")
    @test Set(r["family"] for r in refs) == Set(["importazioni_totale", "importazioni_prodotto", "capacita_anno", "capacita_lasciata"])
    @test all(r -> r["status"] in ("fisso", "riferimento_nullo_fuori_da_L3_L4") ? !isempty(r["reference"]) : isempty(r["reference"]), refs)
    @test all(r -> r["status"] != "riferimento_nullo_fuori_da_L3_L4" || num(r["reference"]) == 0, refs)
    @test !any(r -> occursin("ore", r["family"]) || occursin("lavoro", r["family"]), refs)
end

@testset "Controllo all'origine 2017 con S32-PP1" begin
    chk = f2("check_origin_2017_vs_S32PP1.csv")
    @test all(r -> abs(num(r["relative_difference"])) <= 1e-12, (r for r in chk if r["parameter"] in ("ubar", "d")))
    # Stesse ore; l differisce solo per la produzione x (Make Summary 2017 qui, Detail 2017 in S32-PP1).
    @test all(r -> abs(num(r["relative_difference"])) <= 1e-9, (r for r in chk if r["parameter"] == "hours"))
    @test all(r -> abs(num(r["relative_difference"])) <= 1e-4, (r for r in chk if r["parameter"] == "l"))
end

@testset "Offerta di lavoro H per origine" begin
    H = f2("labor_supply_H_by_origin.csv")
    @test length(H) == length(O) * 3
    f0H = Dict(parse(Int, r["year"]) => num(r["H_million_hours"]) for r in read_csv_dicts(joinpath(PLAN, "labor_supply_H.csv")))
    for r in H
        t = parse(Int, r["origin"]); h = parse(Int, r["horizon"]); n = parse(Int, r["n_observations"])
        @test n == t - 2011 + 1 && parse(Int, r["year"]) == t + h && num(r["H_origin"]) == f0H[t]
        if t in (2014, 2015)
            @test r["R0_branch"] == "persistence" && num(r["H_forecast_million_hours"]) == f0H[t]
        else
            @test r["R0_branch"] == "mean_D3_D5"
            d3 = (f0H[t] - f0H[t - 3]) / 3; d5 = (f0H[t] - f0H[t - 5]) / 5
            @test isapprox(num(r["H_forecast_million_hours"]), f0H[t] + h * (d3 + d5) / 2; rtol = 1e-12)
        end
    end
    @test Set(r["horizon"] for r in H) == Set(["1", "2", "3"])
end

@testset "Diagnostica L-04" begin
    D = f2("L04_diagnostic_xhat.csv")
    l04 = only(c for c in load_gaps(joinpath(ROOT, "config", "schede")) if c["id"] == "L-04")
    @test l04["approvazione"]["approvata"] === true
    @test Set(parse(Int, r["origin"]) for r in D) == Set(c["origine"] for c in l04["celle"])
    for t in Set(c["origine"] for c in l04["celle"]), w in Ws
        @test count(r -> r["origin"] == string(t) && r["W"] == string(w) && r["part"] in ("x_cons", "x_hat_lambda_1"), D) == 2
    end
    # Riportata, non adottata: le matrici d'uscita conservano le celle negative (prova sopra) e nessun parametro cita L-04 come regola.
    @test !any(r -> occursin("L-04", r["card_or_rule"]), f2("provenance_by_origin.csv"))
end

@testset "Ricevuta F2" begin
    m = TOML.parsefile(joinpath(ROOT, "receipts", "F2", "manifest_F2.toml"))
    @test m["phase"] == "F2" && m["status"] == "delivered_pending_approval" && m["lp_solves"] == 0 && m["max_year_read"] <= maximum(O)
    for o in m["plan_outputs"]
        @test sha256_file(joinpath(ROOT, o["path"])) == o["sha256"]
    end
    @test Set(basename(o["path"]) for o in m["plan_outputs"]) == Set(readdir(OUT2))
    @test isfile(joinpath(ROOT, "receipts", "F2", "ricevuta_F2.md")) && isfile(joinpath(ROOT, "receipts", "F2", "integrazione_ricevuta_F2.md"))
    @test m["integrates"]["base_commit"] == "7eb77af"
end

end
