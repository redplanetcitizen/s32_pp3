# Prove della fase F3 del contratto S32-PP3: uscite della ricevuta, inventario della F6 senza risoluzione, identità, giocattolo nel
# registro (al massimo 40 esecuzioni), guardiano sui dati reali. Nessuna risoluzione qui.

@testset "S32-PP3 F3" begin
    P3c = TOML.parsefile(joinpath(ROOT, "config", "pp3", "f3.toml")); out = joinpath(ROOT, P3c["paths"]["out"])
    m = TOML.parsefile(joinpath(ROOT, P3c["paths"]["receipt"], "manifest_F3.toml"))
    @test m["real_data_solves"] == 0 && all(o -> sha256_file(joinpath(ROOT, o["path"])) == o["sha256"], m["outputs"])
    @test Set(basename(o["path"]) for o in m["outputs"] if !occursin("archivio_giocattolo", o["path"])) == Set(f for f in readdir(out) if isfile(joinpath(out, f)))
    @test sha256_file(joinpath(ROOT, m["toy_register"]["path"])) == m["toy_register"]["sha256"]
    rd(f) = read_csv_dicts(joinpath(out, f))
    @test all(r -> r["passed"] == "true", rd("controlli.csv"))
    @test P3c["real_data"]["solve_authorized"] === false
    # Inventory: every model of the F6 built, counts by block, limits recorded
    inv = rd("inventario_modelli_F6.csv"); nb(b) = count(r -> r["block"] == b, inv)
    @test nb("catena") == length(P3c["configurations"]) * length(P3c["origins"]["years"]) * 4
    @test nb("ponte") == 2 * length(P3c["origins"]["years"]) && nb("pilota") == (4 + 1 + 4) * length(P3c["pilot"]["origins"]) && nb("unita") >= 1
    @test length(rd("voci_fuori_limite.csv")) == sum(parse(Int, r["out_of_limits"]) for r in inv)
    @test all(r -> r["inputs"] in ("valori_sostitutivi", "input_del_piano"), inv)
    # Identities
    @test all(r -> r["same_structure"] == "true" && parse(Float64, r["max_relative_difference"]) <= 1e-12, rd("identita_C0_PP2.csv"))
    @test all(r -> parse(Float64, r["max_abs_difference_after_collapse"]) <= 1e-6, rd("pilota_identita_tavole.csv"))
    ie = rd("iexo_GOV_HSG.csv")
    @test Set(r["s32"] for r in ie) == Set(["GOV", "HSG"]) && all(r -> parse(Float64, r["I_exo_million_origin_prices"]) >= 0, ie)
    @test all(r -> 0 < parse(Float64, r["ES_share_public_investment_tau"]) < 1, (r for r in ie if r["s32"] == "GOV"))
    # Toy: hand solutions, register within budget, one refusal
    @test all(r -> r["matches"] == "true", rd("giocattolo_esiti.csv"))
    reg = read_csv_dicts(joinpath(ROOT, P3c["paths"]["toy_register"]))
    @test length(reg) == m["toy_solves"] <= P3c["toy_budget"]["max_solves"] && count(r -> r["outcome"] == "RIFIUTATO_LIMITI", reg) == 1
    @test !any(r -> r["outcome"] == "IN_CORSO", reg)
    rounds = rd("giocattolo_round_L3.csv"); @test length(rounds) == 2 && length(rounds) <= P3c["lex"]["max_rounds"]
    # Lexicographic rule on a vector (no solve)
    y = Dict(("V1", "a") => 0.0, ("V1", "b") => 1e-12, ("V2", "c") => 0.5, ("V2", "d") => -2.0)
    rows, ymax = S32PP2.rows_to_fix(y, P3c["lex"]["dual_threshold"]); @test rows == [("V2", "c"), ("V2", "d")] && ymax == 2.0
    @test isempty(S32PP2.rows_to_fix(Dict(("V1", "a") => 0.0), P3c["lex"]["dual_threshold"])[1])
    # Guard: a real solve is refused before HiGHS
    @test_throws ErrorException S32PP2.pp3_optimize!(nothing, "prova_guardiano", P3c; kind = :real)
    @test isfile(joinpath(ROOT, P3c["paths"]["receipt"], "ricevuta_F3.md"))
end
