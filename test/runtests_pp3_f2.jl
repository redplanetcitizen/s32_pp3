# Prove della fase F2 del contratto S32-PP3, senza ottimizzazioni: parametri completi per origine e variante, domini della nota
# n. 1 (par. 3), riproduzione dei parametri di J* di PP2 con lo stesso metodo, terminale per tutti gli insiemi, pilota e scheda E1.

@testset "S32-PP3 F2" begin
    P2c = TOML.parsefile(joinpath(ROOT, "config", "pp3", "f2.toml")); out = joinpath(ROOT, P2c["paths"]["out"])
    m = TOML.parsefile(joinpath(ROOT, P2c["paths"]["receipt"], "manifest_F2.toml"))
    @test m["optimizations"] == 0 && all(o -> sha256_file(joinpath(ROOT, o["path"])) == o["sha256"], m["outputs"])
    @test Set(basename(o["path"]) for o in m["outputs"]) == Set(readdir(out))
    rd(f) = read_csv_dicts(joinpath(out, f))
    @test all(r -> r["passed"] == "true", rd("controlli.csv"))
    kd = rd("kappa_d_J0.csv"); O = P2c["years"]["origins"]
    @test length(kd) == length(O) * 2 * 21 && Set(r["variant"] for r in kd) == Set(P2c["variants"]["names"])
    P3open = Set(r["object"] for r in rd("schede_aperte.csv") if r["card"] == "P3")
    for r in kd
        ok = (k = parse(Float64, r["kappa"]); d = parse(Float64, r["d"]); isfinite(k) && k > 0 && 0 <= d < 1)
        @test ok == (r["domain"] == "in_dominio")
    end
    cap = rd("capacita_J0.csv")
    @test all(r -> parse(Float64, r["C_reference_tau_plus_1"]) > 0 && parse(Float64, r["C_in_service_tau"]) > 0, cap)
    @test count(r -> r["C_opening_end_2014"] != "", cap) == 2 * 21
    utl = [r for r in cap if r["s32"] == "UTL"]
    @test all(o -> length(unique(r["C_reference_tau_plus_1"] for r in utl if r["origin"] == string(o))) == 1, O)
    pi = rd("pi_J0.csv")
    for o in O, j in unique(r["s32_industry"] for r in pi)
        v = [parse(Float64, r["pi"]) for r in pi if r["origin"] == string(o) && r["s32_industry"] == j]
        @test all(>=(0), v) && abs(sum(v) - 1) <= 1e-9
    end
    @test !any(r -> r["s32_industry"] in ("GOV", "HSG"), pi)
    fis = rd("fisher_J0.csv")
    @test length(fis) == (length(O) - 1) * 21 && all(r -> parse(Float64, r["fisher"]) > 0, fis)
    tp = rd("terminale_parti.csv")
    @test Set(r["fexo_set"] for r in tp) == Set(["C0", "C1", "C2", "C3"]) && Set(r["W"] for r in tp) == Set(["1", "2"])
    @test all(r -> parse(Float64, r["value"]) == 0, (r for r in tp if r["part"] == "G_k" && r["capacity_sector_k"] in ("GOV", "HSG")))
    @test !any(r -> r["part"] == "G_k" && r["fexo_set"] in ("C0", "C1") && !(r["capacity_sector_k"] in ("MIN", "MET", "FAB", "MAC", "ELC", "ELT", "MOT", "OTR", "NMM", "CHE", "PLR")), tp)
    qs = rd("pilota_quote_utl.csv")
    @test all(r -> r["share"] != "" && 0 <= parse(Float64, r["share"]) <= 1, qs)
    pp = rd("pilota_parametri.csv")
    @test length(pp) == 4 && all(o -> isapprox(sum(parse(Float64, r["output_share_of_UTL"]) for r in pp if r["origin"] == string(o)), 1; atol = 1e-12), P2c["years"]["pilot_origins"])
    @test length(rd("concordanza_E1_proposta.csv")) >= 33
    @test "E1" in Set(r["card"] for r in rd("schede_aperte.csv"))
end
