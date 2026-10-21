# Prove della fase F0 del contratto S32-PP3, senza ottimizzazioni: contratto registrato, pacchetto completo e nei suoi anni,
# controlli superati, impronte del manifest, dati mancanti lasciati vuoti con uno stato, input di S32-PP2 invariati.

@testset "S32-PP3 F0" begin
    P3 = TOML.parsefile(joinpath(ROOT, "config", "pp3", "f0.toml")); out = joinpath(ROOT, P3["paths"]["out"])
    @test sha256_file(joinpath(ROOT, "contract", "S32_PP3_Contratto.md")) == P3["meta"]["contract_sha256"] ==
          "1a2a8f93fc939027fba1061eacb1e90a5e7f0f359a6585fcd654fb454a09f9e6"
    m = TOML.parsefile(joinpath(ROOT, P3["paths"]["receipt"], "manifest_F0.toml"))
    @test m["optimizations"] == 0 && all(o -> sha256_file(joinpath(ROOT, o["path"])) == o["sha256"], m["outputs"])
    @test all(o -> o["fonte"] != "" && o["annata"] != "" && o["unita"] != "", m["outputs"])
    @test Set(basename(o["path"]) for o in m["outputs"]) == Set(readdir(out))
    @test all(r -> r["passed"] == "true", read_csv_dicts(joinpath(out, "controlli.csv")))
    rd(f) = read_csv_dicts(joinpath(out, f))
    for f in readdir(out)
        h, rows = read_csv(joinpath(out, f)); k = findfirst(==("year"), h); k === nothing && continue
        @test all(r -> r[k] == "" || parse(Int, r[k]) <= P3["years"]["last"], rows)
    end
    fa = rd("fixed_assets_s32.csv")
    @test length(Set(r["s32"] for r in fa)) == 32 && Set(parse(Int, r["year"]) for r in fa) == Set(P3["years"]["first"]:P3["years"]["last"])
    @test all(r -> (r["net_stock_current_cost_million"] == "") == (r["status"] != "completa"), fa)
    hr = rd("ore_s32.csv")
    @test all(r -> (r["hours_million"] == "") == (r["rule"] == "non_separabile_senza_benchmark_Detail"), hr)
    eia = rd("eia_vendite_ricavi_usa.csv")
    @test length(eia) == 9 * 5 && Set(parse(Int, r["year"]) for r in eia) == Set(2010:2018)
    @test all(r -> r["equal"] == "true", rd("input_PP2.csv"))
    @test length(rd("documenti_progetto.csv")) == 3
    cards = Set(r["card"] for r in rd("schede_aperte.csv"))
    @test all(c -> c in ("P2", "E1") || isfile(joinpath(ROOT, P3["paths"]["cards"], c * ".toml")), cards)
    pp2 = normpath(joinpath(ROOT, P3["pp2"]["repository"]))
    @test readchomp(`git -C $pp2 rev-parse HEAD`) == P3["pp2"]["commit"] && isempty(readchomp(`git -C $pp2 status --porcelain`))
end
