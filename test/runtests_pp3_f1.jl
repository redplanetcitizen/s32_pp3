# Prove della fase F1 del contratto S32-PP3, senza ottimizzazioni: c-cappello riusato, tre insiemi di f^exo completi e con
# impronta, C1 - C2 uguale all'investimento E+S previsto dei gruppi privati di J°, controlli superati, scheda dell'indice approvata.

@testset "S32-PP3 F1" begin
    P1 = TOML.parsefile(joinpath(ROOT, "config", "pp3", "f1.toml")); out = joinpath(ROOT, P1["paths"]["out"])
    m = TOML.parsefile(joinpath(ROOT, P1["paths"]["receipt"], "manifest_F1.toml"))
    @test m["optimizations"] == 0 && all(o -> sha256_file(joinpath(ROOT, o["path"])) == o["sha256"], m["outputs"])
    @test Set(basename(o["path"]) for o in m["outputs"]) == Set(readdir(out))
    @test all(s -> m["fexo_sets"][s] == sha256_file(joinpath(out, "fexo_$(s).csv")), ("C0", "C1", "C2_C3"))
    rd(f) = read_csv_dicts(joinpath(out, f))
    @test all(r -> r["passed"] == "true", rd("controlli.csv"))
    @test all(r -> r["equal"] == "true", rd("chat_riuso.csv")) && all(r -> r["equal"] == "true", rd("input_PP2.csv"))
    c1 = rd("fexo_C1.csv"); c2 = rd("fexo_C2_C3.csv"); c0 = rd("fexo_C0.csv")
    n = length(P1["years"]["origins"]) * length(P1["years"]["horizons"]) * 32
    @test length(c0) == length(c1) == length(c2) == n
    @test all(r -> r["f_exo_million_origin_prices"] != "", c1) && all(r -> r["f_exo_million_origin_prices"] != "", c2)
    @test all(((x, y),) -> isapprox(parse(Float64, x["f_exo_million_origin_prices"]) - parse(Float64, y["f_exo_million_origin_prices"]),
                                    parse(Float64, x["of_which_investment_ES_J0_private"]); rtol = 1e-12, atol = 1e-6), zip(c1, c2))
    v2 = Dict((r["origin"], r["s32"]) => parse(Float64, r["f_exo"]) for r in read_csv_dicts(joinpath(ROOT, "data", "plan", "f2", "s32_vectors_by_origin.csv")))
    @test all(r -> isapprox(parse(Float64, r["f_exo_million"]), v2[(r["origin"], r["s32"])]; rtol = 1e-12, atol = 1e-6), c0)
    hist = rd("serie_prezzi_origine.csv")
    @test all(r -> parse(Int, r["year"]) <= parse(Int, r["origin"]), hist)
    @test all(r -> parse(Int, r["target"]) <= P1["evaluation"]["last_target"], rd("valutazione_a_posteriori.csv"))
    card = TOML.parsefile(joinpath(ROOT, "config", "pp3", "schede", "L-PP3-F1-DEFL.toml"))
    @test card["approvazione"]["approvata"] === true
    @test Set(r["s32_key"] for r in rd("deflatori.csv") if startswith(r["index"], "produzione_lorda")) == Set(["SPLIT_23", "ITS"])
end
