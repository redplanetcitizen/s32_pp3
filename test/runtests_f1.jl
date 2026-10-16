# Prove della fase F1 di S32-PP2: previsioni R0 per origine e orizzonte, regole ereditate invariate, condizione (b),
# quote dei codici suddivisi, vincolo temporale, valutazione descrittiva. Nessuna ottimizzazione.

using S32PP2: F1Data, Unit, unit_forecasts, history_at

const OUT1 = joinpath(ROOT, "data", "plan", "f1")
const F1C = TOML.parsefile(joinpath(ROOT, "config", "f1.toml"))

@testset "S32-PP2 F1" begin

@testset "Previsioni R0 per origine e orizzonte" begin
    fc = read_csv_dicts(joinpath(OUT1, "forecasts_R0.csv"))
    @test length(fc) == length(F1C["years"]["origins"]) * length(F1C["years"]["horizons"]) * 33
    @test all(r -> r["rule"] == "R0" && parse(Int, r["target"]) == parse(Int, r["origin"]) + parse(Int, r["horizon"]), fc)
    @test all(r -> r["prices"] == "prezzi_" * r["origin"], fc)
    @test Set(parse(Int, r["horizon"]) for r in fc) == Set(1:4)
    @test all(r -> r["split_benchmark"] == (parse(Int, r["origin"]) >= 2017 ? "2017" : "2012"), fc)
    @test all(r -> parse(Float64, r["forecast_origin_prices"]) >= 0, fc)
    # Raccordo con S32-PP1: origini 2017 e 2018, orizzonti 1 e 2, stessi valori ai prezzi dell'origine.
    pp1txt = read(`git -C $(joinpath(ROOT, "..", "s32_pp1")) show b1260fb:data/derived/f1/final_forecasts.csv`, String)
    tmp = tempname() * ".csv"; write(tmp, pp1txt)
    h, rows = S32PP2.read_csv(tmp)
    ix(c) = findfirst(==(c), h)
    pp1 = Dict((r[ix("origin")], r[ix("horizon")], r[ix("s32")], r[ix("component")]) => parse(Float64, r[ix("forecast_origin_prices")])
               for r in rows if r[ix("rule")] == "R0")
    pp2 = Dict((r["origin"], r["horizon"], r["s32"], r["component"]) => parse(Float64, r["forecast_origin_prices"]) for r in fc)
    @test length(pp1) == 132 && all(k -> pp2[k] == pp1[k], keys(pp1))
    @test all(r -> r["R0_branch"] == "mediana_g3_g5_g10", read_csv_dicts(joinpath(OUT1, "forecasts_R0_units.csv")))
end

@testset "Vincolo temporale del codice di previsione" begin
    # Unita sintetica: la previsione all'origine r non cambia se si alterano gli anni dopo r.
    ys = 1997:2018; u = Unit("X", "government", ["X"], ["X"])
    nom = Dict(("X", y) => 100.0 + 3 * (y - 1997) + (y % 3) for y in ys)
    gp = Dict(y => 1.0 + 0.02 * (y - 1997) for y in ys)
    mk(n) = F1Data(ys, [u], n, Dict{Tuple{String,Int},Dict{Int,Float64}}(), Dict{Tuple{Int,Int},Float64}(), gp,
                   Dict{Tuple{String,Int},Float64}(), Dict{Tuple{String,Int},Float64}())
    d1 = mk(nom); nom2 = copy(nom)
    for y in 2015:2018; nom2[("X", y)] *= 7; end
    d2 = mk(nom2)
    for h in 1:4
        @test unit_forecasts(d1, u, 2014, h, F1C["rules"], "central"; rules = ["R0"])["R0"].forecast ==
              unit_forecasts(d2, u, 2014, h, F1C["rules"], "central"; rules = ["R0"])["R0"].forecast
    end
    @test last(first(history_at(d1, u, 2014, "central"))) == 2014
    rl = read_csv_dicts(joinpath(OUT1, "read_log.csv"))
    @test maximum(parse(Int, r["sheet"]) for r in rl if occursin(r"^\d{4}$", r["sheet"])) <= 2018
end

@testset "Scheda P2 applicata come approvata" begin
    @test all(r -> r["children_all_blank"] == "true", read_csv_dicts(joinpath(OUT1, "condition_b_benchmarks.csv")))
    @test all(r -> r["children_blank_in_every_benchmark"] == "true", read_csv_dicts(joinpath(OUT1, "condition_b_strict_reading.csv")))
    sh = read_csv_dicts(joinpath(OUT1, "split_shares.csv"))
    for k in unique((r["benchmark"], r["parent"]) for r in sh)
        rs = filter(r -> (r["benchmark"], r["parent"]) == k, sh)
        all(r -> r["status"] == "quota", rs) && @test isapprox(sum(parse(Float64, r["share"]) for r in rs), 1.0; atol = 1e-12)
        all(r -> r["status"] == "padre_nullo", rs) && @test all(r -> r["share"] == "", rs)
    end
    nom = read_csv_dicts(joinpath(OUT1, "nominal_by_unit.csv"))
    f0c = Dict((r["year"], r["s32"], r["component"]) => r for r in read_csv_dicts(joinpath(ROOT, "data", "plan", "f0", "consumption_s32.csv")))
    units = Dict(r["unit"] => split(r["f0_row"], "|") for r in read_csv_dicts(joinpath(OUT1, "forecast_units.csv")))
    @test all(r -> parse(Float64, r["value_million_usd"]) == parse(Float64, f0c[(r["year"], units[r["unit"]]...)]["value_under_P2_proposal"]), nom)
end

@testset "Valutazione a posteriori (descrittiva)" begin
    ev = read_csv_dicts(joinpath(OUT1, "evaluation_series.csv"))
    @test all(r -> parse(Int, r["target"]) <= 2018 && parse(Int, r["origin"]) >= 2007, ev)
    @test Set(r["rule"] for r in ev) == Set(["R0", "P"])
    w = read_csv_dicts(joinpath(OUT1, "evaluation_wape.csv"))
    for r in w
        sel = filter(x -> x["rule"] == r["rule"] && x["horizon"] == r["horizon"], ev)
        @test isapprox(parse(Float64, r["wape"]), sum(parse(Float64, x["abs_error"]) for x in sel) / sum(parse(Float64, x["observed_same_base"]) for x in sel); rtol = 1e-12)
    end
    cut = read_csv_dicts(joinpath(OUT1, "evaluation_wape_by_origin_cutoff.csv"))
    @test all(r -> parse(Int, r["n_origins"]) == length(2007:(parse(Int, r["origin_cutoff"]) - parse(Int, r["horizon"]))), cut)
    m = TOML.parsefile(joinpath(ROOT, "receipts", "F1", "manifest_F1.toml"))
    @test m["phase"] == "F1" && m["lp_solves"] == 0 && m["rule"] == "R0" && m["rule_reselected"] == false && m["max_year_read"] <= 2018
    for o in m["plan_outputs"]; @test sha256_file(joinpath(ROOT, o["path"])) == o["sha256"]; end
    @test Set(basename(o["path"]) for o in m["plan_outputs"]) == Set(readdir(OUT1))
end

end
