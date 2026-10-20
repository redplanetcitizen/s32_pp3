# Prove della fase T1 del contratto S32-PP3-T, senza risoluzioni: tavola persistente delle certificazioni per esiti certificati e
# non certificati, stessi esiti della F3 con le soglie di S32-PP2, certify_full uguale a certify, nomi e fattori di unita su un
# modello reale, origine del repository e impronte.

const T1C = TOML.parsefile(joinpath(ROOT, "config", "t1.toml"))
t1(f) = read_csv_dicts(joinpath(ROOT, dirname(T1C["certification"]["table"]), f))

@testset "S32-PP3-T T1" begin
    @test sha256_file(joinpath(ROOT, "contract", "S32_PP3_T_Contratto.md")) == "329c16d75b0d8f20f922ff4d94f74b118a040187b2906f85313b70468448bfe0"
    @test TOML.parsefile(joinpath(ROOT, "config", "origine_S32PP2.toml"))["origine_commit"] == "9505ebf5203abb7bb99edc121351edf7df53fb65"
    cert = read_csv_dicts(joinpath(ROOT, T1C["certification"]["table"]))
    reg = read_csv_dicts(joinpath(ROOT, T1C["toy_budget"]["register"]))
    @test length(reg) == length(cert) == T1C["budget"]["planned_solves"] <= T1C["toy_budget"]["max_solves"] == 20
    @test all(r -> all(k -> haskey(r, k), S32PP2.CERT_HEADER), cert)
    for r in cert
        if r["certified"] == "true"
            @test r["status"] == "OPTIMAL" && r["dual_residual_original"] != "" && r["solver_options"] != ""
            # Il nome della riga o della colonna e vuoto solo quando il residuo massimo e esattamente zero (nessuna riga ha residuo positivo).
            @test (r["primal_row_max"] != "") == (parse(Float64, r["primal_residual_scaled"]) > 0)
            @test r["dual_column_max"] != "" || r["dual_sign_row_max"] != "" || parse(Float64, r["dual_residual_scaled"]) == 0
            @test parse(Float64, r["primal_residual_scaled"]) <= 1e-7 && parse(Float64, r["dual_residual_scaled"]) <= 1e-7
        end
    end
    @test any(r -> r["certified"] == "false" && r["status"] == "INFEASIBLE", cert)
    @test any(r -> r["certified"] == "false" && r["status"] == "ITERATION_LIMIT", cert)
    @test all(r -> r["same_outcome_as_F3"] == "true" && r["certify_full_equals_certify_PP1"] == "true", t1("confronto_con_F3.csv"))
    @test all(r -> r["as_expected"] == "true", t1("prova_scrittore.csv"))
    # Nomi delle righe e fattori di unita su un modello reale, senza risolvere.
    f3 = TOML.parsefile(joinpath(ROOT, "config", "f3.toml")); cls = load_classification(joinpath(ROOT, "config", "s32_classification.toml"))
    inst, o = S32PP2.assemble_window(S32PP2.PlanReader(ROOT), cls, f3, "central", 2014)
    m, cons, v = S32PP2.build_window(inst, :L4, o; anchors = Dict{Symbol,Float64}(:L1 => 0.9, :L2 => 50.0, :L3 => 0.01))
    names = S32PP2.row_names(m, cons); rowf, colf = S32PP2.unit_factors(m, cons, o.scale)
    @test !any(==("riga_senza_nome"), values(names))
    @test all(rowf[r] == 1.0 for (f, rows) in cons if startswith(f, "V9") || startswith(f, "keep_") for (_, r) in rows)
    @test all(rowf[r] == o.scale for (_, r) in cons["V1"]) && colf[v[:lam]] == 1.0 && colf[v[:x][1][1]] == o.scale
    c = S32PP2.certify_full(m, f3["tolerances"]; names, rowf, colf)
    @test c["status"] == "OPTIMIZE_NOT_CALLED" && c["ok"] == false
    mt = TOML.parsefile(joinpath(ROOT, "receipts", "T1", "manifest_T1.toml"))
    @test mt["phase"] == "T1" && mt["real_data_solves"] == 0 && all(x -> sha256_file(joinpath(ROOT, x["path"])) == x["sha256"], mt["outputs"])
end
