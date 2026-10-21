# Prove della fase F4 del contratto S32-PP3, senza ottimizzazioni: riproduzione della verifica preliminare, ricalcolo con gli input
# di PP3, tavole complete, confronto per input, impronte della ricevuta.

@testset "S32-PP3 F4" begin
    P4c = TOML.parsefile(joinpath(ROOT, "config", "pp3", "f4.toml")); out = joinpath(ROOT, P4c["paths"]["out"])
    m = TOML.parsefile(joinpath(ROOT, P4c["paths"]["receipt"], "manifest_F4.toml"))
    @test m["optimizations"] == 0 && all(o -> sha256_file(joinpath(ROOT, o["path"])) == o["sha256"], m["outputs"])
    @test Set(basename(o["path"]) for o in m["outputs"]) == Set(readdir(out))
    @test all(i -> sha256_file(joinpath(ROOT, i["path"])) == i["sha256"], (i for i in m["inputs"] if !startswith(i["path"], "s32_pp3_preliminari")))
    rd(f) = read_csv_dicts(joinpath(out, f)); num(x) = parse(Float64, x)
    @test all(r -> r["passed"] == "true", rd("controlli.csv"))
    rep = rd("passo0_riproduzione.csv")
    @test all(r -> r["reproduced"] == "true", rep) && count(r -> r["check"] == "valore_di_controllo", rep) == length(P4c["reproduction"]["control"])
    rows = rd("lambda_per_gruppo.csv"); O = P4c["origins"]["years"]
    @test length(rows) == 32 * length(O) * 2 * 2
    for r in rows
        ub = num(r["u_bar"]); C = num(r["C"]); a = num(r["a_consumption"]); b = num(r["b_fixed"])
        @test isapprox(num(r["lambda_max_i"]), (ub * C - b) / a; rtol = 1e-12) && isapprox(num(r["x_req"]), a + b; rtol = 1e-12)
        @test r["importable"] == string(num(r["import_share_s"]) > 0 && num(r["sbar_star"]) > num(r["import_share_s"]))
    end
    # J° and UTL do not depend on the capacity of J*; J* does not depend on the variant
    L = Dict((r["origin"], r["s32"], r["variant"], r["jstar_capacity"]) => num(r["lambda_max_i"]) for r in rows)
    @test all(r -> r["class"] == "J*" || L[(r["origin"], r["s32"], r["variant"], "raccordo")] == L[(r["origin"], r["s32"], r["variant"], "catena")], rows)
    @test all(r -> r["class"] != "J*" || L[(r["origin"], r["s32"], "prudente", r["jstar_capacity"])] == L[(r["origin"], r["s32"], "ampia", r["jstar_capacity"])], rows)
    mins = rd("minimi_lambda.csv"); @test length(mins) == length(O) * 2 * 2
    for x in mins
        sub = [r for r in rows if r["origin"] == x["origin"] && r["variant"] == x["variant"] && r["jstar_capacity"] == x["jstar_capacity"]]
        @test num(x["min_all_groups"]) == minimum(num(r["lambda_max_i"]) for r in sub)
        @test num(x["min_non_importable"]) == minimum(num(r["lambda_max_i"]) for r in sub if r["importable"] == "false")
    end
    comp = rd("confronto_preliminare.csv"); @test length(comp) == length(mins) * 2
    @test all(r -> isapprox(num(r["difference"]), num(r["min_PP3"]) - num(r["min_preliminary"]); atol = 1e-12), comp)
    @test all(r -> isapprox(num(r["difference"]), num(r["effect_capacita"]) + num(r["effect_u_bar"]) + num(r["effect_f_exo"]) + num(r["interaction"]); atol = 1e-12), comp)
    @test isfile(joinpath(ROOT, P4c["paths"]["receipt"], "ricevuta_F4.md"))
end
