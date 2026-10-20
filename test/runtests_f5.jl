# Prove della fase F5 di S32-PP2: preregistrazione, esecuzioni e dipendenze, budget di 206, coerenza con la F3, prove a
# vuoto, regola di informativita di L3, bozza dell'autorizzazione, impronte. Nessuna ottimizzazione.

const OUT5 = joinpath(ROOT, "data", "plan", "f5")
f5(f) = read_csv_dicts(joinpath(OUT5, f))

@testset "S32-PP2 F5" begin
    pr = S32PP2.load_prereg(ROOT)
    runs = f5("planned_runs.csv")
    @test length(runs) == pr["budget"]["total"] == 206
    cnt(g) = count(r -> r["group"] == g, runs)
    @test cnt("prova_ponte") == 6 && cnt("istanze") == 120 + 15 + 25 && cnt("prova_di_scala") == 8 && cnt("campione_duali") == 12 && cnt("ottimi_multipli") == 20
    pos = Dict(r["run_id"] => k for (k, r) in enumerate(runs))
    @test all(r -> r["depends_on"] == "" || pos[r["depends_on"]] < pos[r["run_id"]], runs)
    @test runs[1]["run_id"] == "bridge.2018.L1" && all(r -> r["group"] == "prova_ponte", runs[1:6])
    @test only(r for r in runs if r["run_id"] == "central.2015.L1")["depends_on"] == "central.2014.L4"
    @test only(r for r in runs if r["run_id"] == "logic_pp1.2015.L1")["depends_on"] == "logic_pp1.2014.L3"
    @test only(r for r in runs if r["run_id"] == "bridge.2019.L1")["depends_on"] == "bridge.2018.L3"
    @test count(r -> r["configuration"] == "priority", runs) == 25
    @test all(r -> r["equal"] == "true", f5("consistency_with_f3.csv"))
    dry = f5("dry_run_models.csv")
    # Scheda P1 approvata (17 ottobre 2026): priority costruita come le altre configurazioni.
    @test all(r -> r["status"] == "costruito", dry) && count(r -> startswith(r["run"], "priority"), dry) == 5
    @test count(r -> r["status"] == "costruito", dry) == 3 + 4 * 6 + 3 + 5
    pg = f5("priority_groups.csv")
    @test Set(r["group"] for r in pg) == Set(["EHS", "HSG", "UTL", "GOV"]) && length(pg) == 12
    pi_ = f5("priority_instances.csv")
    @test length(pi_) == 5 && all(r -> parse(Float64, r["max_relative_difference_P_plus_R_vs_F2"]) <= 1e-12 && r["levels_built"] == "5", pi_)
    @test all(r -> r["V9_rows_lambda_P"] == "10", pi_)
    pw = [r for r in f5("priority_weights.csv") if r["group"] == "P"]
    @test length(pw) == 20 && all(r -> 0.48 <= parse(Float64, r["share_of_forecast_consumption"]) <= 0.50, pw)
    @test all(r -> r["matches"] == "true", f5("l3_reference_test.csv"))
    @test Set(r["case"] for r in f5("l3_reference_test.csv") if r["class"] == "non_informativo") == Set(["T1_ferma", "T6_finestra_2", "T7_riattivazione"])
    # Bozza di autorizzazione: non approvata, cita il manifest F5 e l'impronta del codice attuale.
    a = TOML.parsefile(joinpath(ROOT, "config", "f6_autorizzazione.toml"))
    @test a["approvata"] === false && a["budget"] == 206
    @test a["preregistration_manifest_sha256"] == sha256_file(joinpath(ROOT, "receipts", "F5", "manifest_F5.toml"))
    # In s32_pp3 (contratto S32-PP3-T) il codice estende quello di S32-PP2: l'impronta citata dall'autorizzazione della F6 si
    # controlla sui file di codice del commit d'origine 9505ebf, con la stessa regola di code_files_f5.
    orig = split(readchomp(`git -C $ROOT ls-tree -r --name-only 9505ebf`), '
')
    dirs = ("src", "src/pp1", "src/pp1_extracts", "src/vendor/s15", "scripts", "evaluator")
    ofiles = sort([f for f in orig if f in ("Project.toml", "Manifest.toml") || (endswith(f, ".jl") && dirname(f) in dirs)])
    ofp = bytes2hex(S32PP2.sha256(join(["$(f) $(bytes2hex(S32PP2.sha256(read(`git -C $ROOT show 9505ebf:$(f)`))))" for f in ofiles], "
")))
    @test a["code_fingerprint"] == ofp
    @test S32PP2.f6_authorization(ROOT) === nothing
    m = TOML.parsefile(joinpath(ROOT, "receipts", "F5", "manifest_F5.toml"))
    @test m["phase"] == "F5" && m["lp_solves"] == 0 && m["planned_runs"] == 206 && m["code_fingerprint"] == a["code_fingerprint"]
    for o in vcat(m["plan_outputs"], m["evaluator_dry_run_outputs"]); @test sha256_file(joinpath(ROOT, o["path"])) == o["sha256"]; end
    @test all(f -> sha256_file(joinpath(ROOT, f)) == m["inputs"][f], (f for f in keys(m["inputs"]) if !startswith(f, "config/schede/")))
    @test isempty(S32PP2.F6_REGISTER)
    # Il valutatore e fuori da src/ e nessun file del piano lo carica.
    @test isfile(joinpath(ROOT, "evaluator", "f6_evaluator.jl"))
    srcfiles = [joinpath(d, f) for d in (joinpath(ROOT, "src"), joinpath(ROOT, "src", "pp1"), joinpath(ROOT, "src", "pp1_extracts")) for f in readdir(d) if endswith(f, ".jl")]
    @test !any(f -> occursin(r"include\([^)]*f6_evaluator", read(f, String)), srcfiles)
    @test !isdefined(S32PP2, :evaluate_f6)
    # Prova a vuoto del valutatore: con c = c_hat lo scarto dal consumo previsto e nullo.
    ev = read_csv_dicts(joinpath(ROOT, "data", "evaluation", "f5_prova_a_vuoto", "applied_consumption.csv"))
    @test !isempty(ev) && all(r -> abs(parse(Float64, r["gap_from_forecast"])) <= 1e-9, ev)
    @test !isempty(read_csv_dicts(joinpath(ROOT, "data", "evaluation", "f5_prova_a_vuoto", "forecast_error_by_origin_horizon.csv")))
end
