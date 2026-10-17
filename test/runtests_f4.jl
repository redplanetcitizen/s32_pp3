# Prove della fase F4 di S32-PP2: screening del 2015 all'origine 2014, solo diagnostico. Nessuna ottimizzazione.

const OUT4 = joinpath(ROOT, "data", "plan", "f4")
f4(f) = read_csv_dicts(joinpath(OUT4, f))

@testset "S32-PP2 F4" begin
    cap = f4("screening_2015_capacity.csv")
    @test length(cap) == 11
    for r in cap
        c = parse(Float64, r["ubar_C"])
        @test isapprox(c, parse(Float64, r["ubar"]) * parse(Float64, r["C_december_2014"]); rtol = 1e-12)
        @test r["flag_a"] == (parse(Float64, r["x_req_a"]) > c ? "superamento" : "entro")
        @test r["flag_b"] == (parse(Float64, r["x_req_b_sbar_star"]) > c ? "superamento" : "entro")
    end
    # La capacita e quella di dicembre 2014 della F0 (raccordo L-03).
    f0 = Dict(r["s32"] => parse(Float64, r["C_december_million"]) for r in read_csv_dicts(joinpath(PLAN, "capacity_opening_december_2014.csv")))
    @test all(r -> isapprox(parse(Float64, r["C_december_2014"]), f0[r["s32"]]; rtol = 1e-12), cap)
    agg = Dict(r["item"] => r for r in f4("screening_2015_aggregates.csv"))
    @test parse(Float64, agg["residuo_massimo_sistema_lettura_a"]["value"]) < 1e-6
    @test parse(Float64, agg["residuo_massimo_sistema_lettura_b"]["value"]) < 1e-6
    H = only(r for r in read_csv_dicts(joinpath(ROOT, "data", "plan", "f2", "labor_supply_H_by_origin.csv")) if r["origin"] == "2014" && r["horizon"] == "1")
    @test agg["H_2015_origine_2014"]["value"] == H["H_forecast_million_hours"]
    # Vincolo temporale: solo righe dell'origine 2014 e previsioni con obiettivo 2015.
    @test all(r -> r["origin"] == "2014", f4("provenance.csv"))
    pr = f4("screening_2015_products.csv")
    fc = [r for r in read_csv_dicts(joinpath(ROOT, "data", "plan", "f1", "forecasts_R0.csv")) if r["origin"] == "2014" && r["target"] == "2015"]
    @test isapprox(sum(parse(Float64, r["chat_2015"]) for r in pr), sum(parse(Float64, r["forecast_origin_prices"]) for r in fc); rtol = 1e-12)
    m = TOML.parsefile(joinpath(ROOT, "receipts", "F4", "manifest_F4.toml"))
    @test m["phase"] == "F4" && m["status"] == "delivered_pending_approval" && m["lp_solves"] == 0
    @test all(o -> sha256_file(joinpath(ROOT, o["path"])) == o["sha256"], m["plan_outputs"])
    @test Set(basename(o["path"]) for o in m["plan_outputs"]) == Set(readdir(OUT4))
    @test isempty(S32PP2.WINDOW_REGISTER)
end
