# Prove della fase F5 del contratto S32-PP3, senza risoluzioni: preregistrazione sigillata e citata dall'autorizzazione, elenco
# delle esecuzioni e budget, ordine e dipendenze, tavole, impronte, rifiuto dell'esecutore della F6 senza autorizzazione approvata.

@testset "S32-PP3 F5" begin
    pre = joinpath(ROOT, "config", "pp3", "f6_preregistrazione.toml"); aut = joinpath(ROOT, "config", "pp3", "f6_autorizzazione.toml")
    m = TOML.parsefile(joinpath(ROOT, "receipts", "PP3", "F5", "manifest_F5.toml"))
    @test m["optimizations"] == 0 && all(o -> sha256_file(joinpath(ROOT, o["path"])) == o["sha256"], m["outputs"])
    pr = TOML.parsefile(pre); a = TOML.parsefile(aut)
    @test sha256_file(pre) == m["preregistration_sha256"] == a["preregistration_sha256"]
    @test occursin(S32PP2.PP3_SEAL, read(pre, String)) && haskey(pr, "fingerprints") && a["code_commit"] == pr["fingerprints"]["code_commit"]
    rd(f) = read_csv_dicts(joinpath(ROOT, "data", "pp3", "f5", f))
    @test all(r -> r["passed"] == "true", rd("controlli.csv"))
    # runs: the sealed list is the one the code generates; budget within the contract
    runs = S32PP2.planned_runs_pp3(pr)
    @test [r["run_id"] for r in runs] == [r["run_id"] for r in pr["run"]] && length(runs) == length(rd("esecuzioni_preregistrate.csv"))
    n(g) = count(r -> r["group"] == g, runs)
    @test n("prova_ponte") == 10 && n("confronto_unita") == 4 && n("pilota") == 34 && n("campione_duali") == 12 && n("ottimi_multipli") == 20
    @test n("catene") == 5 * 4 + 7 * 5 * 8 && length(runs) <= pr["budget"]["total"] == 400
    @test all(r -> r["max_solves"] == 1, runs) && length(unique(r["run_id"] for r in runs)) == length(runs)
    bad, bf, c01, aft = S32PP2.order_checks_pp3(pr, runs); @test isempty(bad) && bf && c01 && aft
    # tables: names and widths of the executor
    @test Set(keys(pr["tables"])) == Set(S32PP2.PP3_F6_TABLE_NAMES)
    @test all(k -> length(pr["tables"][k]) == S32PP2.PP3_F6_TABLE_WIDTHS[k], S32PP2.PP3_F6_TABLE_NAMES)
    # fingerprints of the seal (the code only while the authorization is a draft)
    fp = pr["fingerprints"]; badfp = S32PP2.check_fingerprints_pp3(ROOT, fp)
    @test a["stato"] != "bozza" || isempty(badfp)
    @test isempty([x for x in badfp if !(x in keys(fp["code"])) && x != "insieme dei file di codice"])
    # authorization: draft, and the executor stops before building any model
    @test a["approvata"] === false
    @test_throws ErrorException S32PP2.run_pp3_f6(; repo = ROOT)
    msg = try S32PP2.run_pp3_f6(; repo = ROOT); "" catch e; sprint(showerror, e) end
    @test occursin("approvata = false", msg) && !isdir(joinpath(ROOT, pr["paths"]["out"]))
    @test isfile(joinpath(ROOT, "receipts", "PP3", "F5", "ricevuta_F5.md"))
end
