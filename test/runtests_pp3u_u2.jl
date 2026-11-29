# Prove della fase U2 della linea S32-PP3-U, senza risoluzioni (risolutore bloccato): condizioni (1) e (3) dell'approvazione U1b,
# preregistrazione sigillata (griglia, 440 esecuzioni, un tentativo, 60 secondi, piattaforma, impronte dei 130 file), bozza
# dell'autorizzazione U3 non approvata e guardiano che si ferma.   julia --project=. test/runtests_pp3u_u2.jl

using Test, TOML, JuMP, HiGHS, S32PP2
const SU2 = S32PP2
const R2 = SU2.REPO_ROOT
const CALLS_U2 = Ref(0)
JuMP.optimize!(m::JuMP.GenericModel; kw...) = (CALLS_U2[] += 1; error("risoluzione tentata in una prova senza risoluzioni"))
HiGHS.Highs_run(p) = (CALLS_U2[] += 1; error("Highs_run tentata in una prova senza risoluzioni"))

@testset "S32-PP3-U U2" begin

@testset "Avvio e manifest" begin
    a = TOML.parsefile(joinpath(R2, "receipts", "PP3U", "U2", "avvio_U2.toml"))
    @test a["fase"] == "U2" && occursin("Avvio la fase U2", a["testo"])
    m = TOML.parsefile(joinpath(R2, "receipts", "PP3U", "U2", "manifest_U2.toml"))
    @test m["real_data_solves"] == 0 && m["toy_solves"] == 0 && m["fingerprinted_files"] == 130 && m["planned_runs"] == 440
    @test all(o -> SU2.sha256_file(joinpath(R2, o["path"])) == o["sha256"], m["outputs"])
end

@testset "Condizione (1): valutatore contro la F6 a s = 0 e s = 1" begin
    rows = SU2.read_csv_dicts(joinpath(R2, "data", "pp3u", "u2", "controllo_valutatore.csv"))
    @test length(rows) == 320 && all(r -> r["passed"] == "true", rows)
    @test count(r -> r["configuration_F6"] == "C2" && r["s"] == "0", rows) == 160 && count(r -> r["configuration_F6"] == "C3" && r["s"] == "1", rows) == 160
    @test all(r -> parse(Float64, r["ratio_relative_difference"]) <= 1e-6 && parse(Float64, r["planned_relative_difference"]) <= 1e-6, rows)
    pr = TOML.parsefile(joinpath(R2, SU2.PP3U_PREREG)); rr, ok = SU2.pp3u_evaluator_check(R2, pr)     # ripetuto ora, dalla preregistrazione
    @test ok && length(rr) == 320
end

@testset "Condizione (3): tavola del valutatore senza livelli osservati" begin
    pr = TOML.parsefile(joinpath(R2, SU2.PP3U_PREREG)); h = pr["tables"]["valutatore_produzione"]
    @test h == ["configuration", "origin", "year", "s32", "planned_2017_prices", "ratio"]
    @test !any(c -> occursin("observed", c) || c == "difference", h)
    ref = Dict((2014, "AGR") => (x = 2.0, planned = 4.0, observed = 5.0, year = 2015))
    r = only(SU2.eval_production_u(Dict(("U_s0.5", 2014, "AGR") => 3.0), ref))
    @test length(r) == length(h) && r[5] == 6.0 && r[6] == 6.0 / 5.0
end

@testset "Preregistrazione sigillata" begin
    pr = TOML.parsefile(joinpath(R2, SU2.PP3U_PREREG)); p6 = TOML.parsefile(joinpath(R2, SU2.PP3_PREREG))
    @test pr["grid"]["s"] == [k / 10 for k in 0:10] && pr["budget"]["total"] == 440
    @test pr["solver"]["attempts"] == 1 && pr["solver"]["time_limit_seconds"] == 60.0 && pr["solver"] == p6["solver"]
    @test pr["platform"] == Dict("system" => "Ubuntu 24.04", "julia" => "1.12.7", "highs_jll" => "1.15.1+3")
    @test pr["real_data"]["solve_authorized"] === false && pr["bridge"]["stop_on_failure"] === true && pr["bridge"]["relative_tolerance"] == 1e-6
    @test occursin("tutti i valori di s e tutte le origini", pr["report"]["lambda_plot"])
    @test length(pr["run"]) == 440 && Set(r["run_id"] for r in pr["run"]) == Set(r["run_id"] for r in SU2.planned_runs_pp3u(pr))
    fp = pr["fingerprints"]; @test sum(length(fp[k]) for k in ("code", "configs", "documents", "manifests")) == 130
    u1b = SU2.read_csv_dicts(joinpath(R2, "receipts", "PP3U", "U1b", "impronte_da_fissare_U2.csv"))
    @test Set(r["path"] for r in u1b if r["kind"] != "prova_fuori_impronta") == Set(vcat([collect(keys(fp[k])) for k in ("code", "configs", "documents", "manifests")]...))
    @test isempty(SU2.check_fingerprints_pp3u(R2, fp))
    @test fp["julia"] == "1.12.7" && fp["highs_runtime"] == "1.15.1" && fp["highs_jll"] == "1.15.1+3"
end

@testset "Bozza dell'autorizzazione U3 e guardiano" begin
    a = TOML.parsefile(joinpath(R2, SU2.PP3U_AUTH))
    @test a["approvata"] === false && a["preregistration_sha256"] == SU2.sha256_file(joinpath(R2, SU2.PP3U_PREREG))
    e = try SU2.pp3u_u3_authorization(R2); "nessun errore" catch x; sprint(showerror, x) end
    @test occursin("approvata diversa da true", e) && occursin("nessun modello costruito", e)
    e2 = try SU2.run_pp3u_u3(); "nessun errore" catch x; sprint(showerror, x) end
    @test occursin("U3 non autorizzata", e2)
    @test !isdir(joinpath(R2, "data", "pp3u", "u3")) && !isdir(joinpath(R2, "receipts", "PP3U", "U3"))
    @test CALLS_U2[] == 0
end

end
