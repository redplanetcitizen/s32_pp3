# Prove della fase T2 (punto 1) del contratto S32-PP3-T, senza risoluzioni: elenco delle prime 10 righe e colonne per
# residuo, coerente con la certificazione completa della T1 (primo elemento = massimo e nome di certify_full), budget del
# giocattolo entro il residuo della T1, famiglie di righe e colonne su un modello reale.

const T2C = TOML.parsefile(joinpath(ROOT, "config", "t2_giocattolo.toml"))

@testset "S32-PP3-T T2 prime 10" begin
    tb = T2C["toy_budget"]
    @test S32PP2.row_family("V1|1|MIN") == "V1" && S32PP2.row_family("limite:x1[3]") == "limite" && S32PP2.row_family("V7|2|") == "V7"
    @test S32PP2.column_family("KAn1[2]") == "KAn" && S32PP2.column_family("M1_2_5") == "M" && S32PP2.column_family("lamP") == "lamP" &&
          S32PP2.column_family("c2[3,1]") == "c"
    reg = read_csv_dicts(joinpath(ROOT, tb["register"])); cert = read_csv_dicts(joinpath(ROOT, T2C["certification"]["table"]))
    @test length(read_csv_dicts(joinpath(ROOT, tb["t1_register"]))) + length(reg) <= tb["contract_max_with_t1"] == 20
    @test length(reg) == length(cert) == T2C["budget"]["planned_solves"] <= tb["max_solves"] == 3
    @test all(r -> r["same_certification_as_T1"] == "true", read_csv_dicts(joinpath(ROOT, "data", "toy", "t2", "confronto_con_T1.csv")))
    rk = read_csv_dicts(joinpath(ROOT, T2C["certification"]["ranking"]))
    @test !any(r -> r["kind"] == "errore", rk)
    num(x) = parse(Float64, x)
    for c in cert, (kind, key, val) in (("riga_primale", "primal_row_max", "primal_residual_scaled"),
                                        ("colonna_duale", "dual_column_max", ""), ("riga_segno_duale", "dual_sign_row_max", ""))
        L = [r for r in rk if r["run_id"] == c["run_id"] && r["kind"] == kind]
        @test [parse(Int, r["rank"]) for r in L] == collect(1:length(L)) && length(L) <= T2C["certification"]["top"]
        @test all(r -> num(r["value_scaled"]) > 0, L) && issorted([num(r["value_scaled"]) for r in L]; rev = true)
        @test isempty(L) || length(L) == min(T2C["certification"]["top"], parse(Int, L[1]["positive_count"]))
        if c[key] != ""
            @test !isempty(L) && L[1]["name"] == c[key]
        end
        if val != ""
            @test isempty(L) ? c[key] == "" : num(L[1]["value_scaled"]) == num(c[val])
        end
    end
    @test any(r -> r["kind"] == "riga_primale", rk) && any(r -> r["kind"] == "colonna_duale", rk)
    # Famiglie su un modello reale, senza risolvere.
    f3 = TOML.parsefile(joinpath(ROOT, "config", "f3.toml")); cls = load_classification(joinpath(ROOT, "config", "s32_classification.toml"))
    inst, o = S32PP2.assemble_window(S32PP2.PlanReader(ROOT), cls, f3, "central", 2014)
    m, cons, v = S32PP2.build_window(inst, :L1, o)
    names = S32PP2.row_names(m, cons)
    @test Set(S32PP2.row_family(n) for n in values(names)) ⊆ union(Set(keys(cons)), Set(["limite"]))
    @test Set(S32PP2.column_family(S32PP2.JuMP.name(z)) for z in S32PP2.JuMP.all_variables(m)) ⊆ Set(["lam", "lamP", "lamR", "smin", "x", "q", "c", "A", "F", "S", "J",
                                                                                 "Cn", "M", "m", "Dm", "R", "KAn", "KFn"])
end

# Preregistrazione della T2 (nessuna risoluzione): 18 esecuzioni nell'ordine dei blocchi, al piu tre rimedi, fattori fissi
# della scala estrema dalla regola dichiarata, input di PP2 con le impronte registrate, nessuna autorizzazione presente.
@testset "S32-PP3-T T2 preregistrazione" begin
    p = TOML.parsefile(joinpath(ROOT, "config", "t2_preregistrazione.toml"))
    R = p["run"]; b = p["budget"]
    @test length(R) == b["total"] == 18 && allunique(r["id"] for r in R)
    @test [count(r -> r["block"] == k, R) for k in ("diagnosi", "rimedi", "scala_estrema")] == [b["diagnosis"], b["remedies"], b["extreme_scale"]] == [4, 12, 2]
    @test [r["block"] for r in R] == vcat(fill("diagnosi", 4), fill("rimedi", 12), fill("scala_estrema", 2))
    @test length(p["remedy"]) <= 3 && Set(r["remedy"] for r in R if r["block"] == "rimedi") == Set(x["id"] for x in p["remedy"])
    @test all(x -> haskey(x, "motivazione") && haskey(x, "highs_options"), p["remedy"])
    for x in p["remedy"], o in ("miliardi", "milioni"), t in p["instances"]["origins"]
        @test count(r -> r["remedy"] == x["id"] && r["units"] == o && r["origin"] == t, R) == 1
    end
    cls = load_classification(joinpath(ROOT, "config", "s32_classification.toml")); e = p["extreme_scale"]["exponents"]
    @test length(e) == length(cls.groups) == 32 && all(((k - 1) % 7) - 3 == e[g] for (k, g) in enumerate(cls.groups))
    @test extrema(values(e)) == (-3, 3)
    ins = p["instances"]
    @test sha256_file(joinpath(ROOT, ins["pp2_config"])) == ins["pp2_config_sha256"]
    @test sha256_file(joinpath(ROOT, ins["pp2_inputs_manifest"])) == ins["pp2_inputs_manifest_sha256"]
    @test sha256_file(joinpath(ROOT, ins["opening_capacity"]["source"])) == ins["opening_capacity"]["source_sha256"]
    lv = Dict(r["run_id"] => r for r in read_csv_dicts(joinpath(ROOT, ins["pp2_lambda"]["source"])))
    @test all(parse(Float64, lv["central.$(t).L1"]["objective"]) == ins["pp2_lambda"][string(t)] for t in ins["origins"])
    @test p["tolerances"] == Dict(k => 1e-7 for k in ("primal_residual_scaled", "dual_residual_scaled", "relative_gap", "complementarity_scaled"))
    @test p["solver"]["highs_options"] == TOML.parsefile(joinpath(ROOT, "config", "f5_preregistrazione.toml"))["solver"]["highs_options"]
    # Autorizzazione (scritta dopo l'approvazione del committente): cita la preregistrazione; nessuna ottimizzazione senza registro.
    au = joinpath(ROOT, "config", "t2_autorizzazione.toml")
    @test !isfile(au) || TOML.parsefile(au)["preregistration_sha256"] == sha256_file(joinpath(ROOT, "config", "t2_preregistrazione.toml"))
    @test isfile(joinpath(ROOT, "receipts", "T2", "registro_esecuzioni_T2.csv")) || !isfile(joinpath(ROOT, "data", "plan", "t2", "esecuzioni.csv"))
end
