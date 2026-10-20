# Prove del motore della T2 senza risoluzioni: preregistrazione citata, istanze ricostruite, fattori della scala estrema,
# trasformazione e ritorno esatti con fattori potenze di 2, certificazione di un punto coerente fra modello trasformato e
# modello come scritto, controllo d'identita applicabile a tutte le righe richieste.

using S32PP2: JuMP
@testset "S32-PP3-T T2 motore" begin
    p = S32PP2.t2_prereg(ROOT)
    @test sha256_file(joinpath(ROOT, "config", "t2_preregistrazione.toml")) == S32PP2.T2_PREREG_SHA256
    @test S32PP2.verify_t2_inputs(ROOT, p)
    inst, o = S32PP2.t2_instance(ROOT, p, 2017, "miliardi"); instm, om = S32PP2.t2_instance(ROOT, p, 2017, "milioni")
    @test o.scale == 1000.0 && o.normalize_v9 && om.scale == 1.0 && !om.normalize_v9 && inst.KA == inst.C && all(iszero, inst.KF)
    mo, conso, vo = S32PP2.build_window(instm, :L1, om); ms, conss, vs = S32PP2.build_window(instm, :L1, om)
    ra, rs, va, vsl = S32PP2.align(mo, conso, ms, conss)
    @test length(ra) == length(rs) && all(JuMP.name.(va) .== JuMP.name.(vsl))
    # scala estrema: fattori fissi dalla regola preregistrata
    e = p["extreme_scale"]["exponents"]
    rwa, cw = S32PP2.physical_factors(mo, conso, vo, e)
    @test all(f -> 1e-3 <= f <= 1e3, values(cw)) && all(f -> 1e-3 <= f <= 1e3, values(rwa))
    @test cw[vo[:x][1][3]] == 10.0^e[instm.products[3]] && cw[vo[:A][2][1]] == 10.0^e[instm.jstar[1]] && cw[vo[:lam]] == 1.0
    @test rwa[last(first(conso["V1"]))] == 1 / 10.0^e[S32PP2.row_group("V1", first(first(conso["V1"])))] && all(rwa[r] == 1.0 for (_, r) in conso["V7"])
    # R1: potenze di 2, trasformazione e ritorno esatti
    r1, c1 = S32PP2.geometric_factors(mo; passes = 10)
    @test all(f -> f == 2.0^round(log2(f)), values(r1)) && all(f -> f == 2.0^round(log2(f)), values(c1))
    smap = Dict(zip(ra, rs)); vmap = Dict(zip(va, vsl))
    S32PP2.scale_model!(ms, Dict(smap[k] => f for (k, f) in r1), Dict(vmap[z] => f for (z, f) in c1))
    x = Dict(z => 1.0 + k / 7 for (k, z) in enumerate(va)); xt = Dict(vmap[z] => x[z] / c1[z] for z in va)
    act(m, pt, con) = (f = JuMP.constraint_object(con).func; f isa JuMP.VariableRef ? pt[f] : JuMP.value(z -> pt[z], f))
    R = S32PP2.full_row_factors(mo, r1, c1)
    @test all(act(ms, xt, smap[c]) == R[c] * act(mo, x, c) for c in ra)
    @test all(S32PP2.set_rhs(JuMP.constraint_object(smap[c]).set) == R[c] * S32PP2.set_rhs(JuMP.constraint_object(c).set) for c in ra)
    spread(m) = (a = [abs(v) for c in S32PP2.model_rows(m) if !(JuMP.constraint_object(c).func isa JuMP.VariableRef)
                      for (_, v) in JuMP.constraint_object(c).func.terms if v != 0]; log10(maximum(a) / minimum(a)))
    @test spread(ms) <= spread(mo)
    # certificazione di un punto: residui nelle unita originali uguali fra modello trasformato e modello come scritto
    y = Dict(c => (k % 3 - 1) * 0.5 for (k, c) in enumerate(ra)); yt = Dict(smap[c] => y[c] / R[c] for c in ra)
    tol = p["tolerances"]
    rowf, colf = S32PP2.unit_factors(mo, conso, om.scale); nm = S32PP2.row_names(mo, conso)
    a1, _ = S32PP2.certify_core(mo, tol; names = nm, rowf, colf, act = c -> act(mo, x, c), dl = c -> y[c], hv = true, hd = true,
                                status = JuMP.OPTIMAL, pstatus = "", dstatus = "", zp = 0.0, zd = 0.0)
    nms = S32PP2.row_names(ms, conss)
    a2, _ = S32PP2.certify_core(ms, tol; names = nms, rowf = Dict(smap[c] => rowf[c] / R[c] for c in ra), colf = Dict(vmap[z] => colf[z] * c1[z] for z in va),
                                act = c -> act(ms, xt, c), dl = c -> yt[c], hv = true, hd = true, status = JuMP.OPTIMAL, pstatus = "", dstatus = "", zp = 0.0, zd = 0.0)
    @test a1["primal_residual_original"] == a2["primal_residual_original"] && a1["primal_row_max"] != ""
    @test isapprox(a1["dual_residual_original"], a2["dual_residual_original"]; rtol = 1e-12)
    # controllo d'identita: si applica a tutte le righe richieste delle due istanze (201 righe per origine)
    rows = S32PP2.identity_check_t2(ROOT, p)
    @test length(rows) == 2 * (22 + 11 + 54 + 2 + 56 + 56)
    # Dopo l'esecuzione il codice della ricevuta cambia l'impronta: il guardiano rifiuta una nuova esecuzione. L'impronta
    # autorizzata si controlla sui file di codice del commit dell'esecuzione, con la stessa regola di code_files_f5.
    reg = joinpath(ROOT, "receipts", "T2", "registro_esecuzioni_T2.csv")
    if isfile(reg)
        rc = strip(read(joinpath(ROOT, "data", "plan", "t2", "run_commit.txt"), String))
        files = split(readchomp(`git -C $ROOT ls-tree -r --name-only $rc`), '
')
        dirs = ("src", "src/pp1", "src/pp1_extracts", "src/vendor/s15", "scripts", "evaluator")
        cf = sort([f for f in files if f in ("Project.toml", "Manifest.toml") || (endswith(f, ".jl") && dirname(f) in dirs)])
        fp = bytes2hex(S32PP2.sha256(join(["$(f) $(bytes2hex(S32PP2.sha256(read(`git -C $ROOT show $(rc):$(f)`))))" for f in cf], "
")))
        @test fp == TOML.parsefile(joinpath(ROOT, "config", "t2_autorizzazione.toml"))["code_fingerprint"]
        @test_throws ErrorException S32PP2.run_t2(; repo = ROOT)
    else
        @test S32PP2.t2_authorization(ROOT) === nothing
    end
end

# Uscite della T2 (dopo l'esecuzione): budget, ordine, controllo d'identita superato prima della prima ottimizzazione,
# verifica incrociata di certify_core, rimedio migliore dal criterio, impronte del manifest.
@testset "S32-PP3-T T2 uscite" begin
    p = S32PP2.t2_prereg(ROOT); d = joinpath(ROOT, "data", "plan", "t2")
    reg = read_csv_dicts(joinpath(ROOT, "receipts", "T2", "registro_esecuzioni_T2.csv"))
    @test length(reg) == p["budget"]["total"] == 18 && [r["run_id"] for r in reg] == [x["id"] for x in p["run"]]
    @test all(r -> r["termination"] != "IN_CORSO" && !startswith(r["termination"], "ERRORE"), reg)
    I = read_csv_dicts(joinpath(d, "controllo_identita.csv"))
    @test length(I) == 402 && all(r -> r["rhs_ok"] == "true" && r["coefficients_ok"] == "true", I)
    E = read_csv_dicts(joinpath(d, "esecuzioni.csv"))
    @test length(E) == 18 && all(r -> r["certify_core_equals_certify_full"] == (r["remedy"] == "R1" ? "" : "true"), E)
    @test all(r -> r["reproduced"] == "true", read_csv_dicts(joinpath(d, "riproduzione_diagnosi.csv")))
    best = TOML.parsefile(joinpath(ROOT, "receipts", "T2", "rimedio_migliore.toml"))["rimedio_migliore"]
    @test best == first(read_csv_dicts(joinpath(d, "rimedio_migliore.csv")))["remedy"] && all(r -> r["remedy"] == best, filter(r -> r["block"] == "scala_estrema", E))
    C = read_csv_dicts(joinpath(d, "certificazioni.csv"))
    @test length(C) == 20 && count(r -> endswith(r["run_id"], "#denaro"), C) == 2
    m = TOML.parsefile(joinpath(ROOT, "receipts", "T2", "manifest_T2.toml"))
    @test m["solves"] == 18 && m["preregistration_sha256"] == S32PP2.T2_PREREG_SHA256 && all(x -> sha256_file(joinpath(ROOT, x["path"])) == x["sha256"], m["outputs"])
    a = TOML.parsefile(joinpath(ROOT, "config", "t2_autorizzazione.toml"))
    @test a["condizione_a"]["applicazione_confermata"] === true && haskey(a, "condizione_b")
    @test occursin("Condizione b", read(joinpath(ROOT, "receipts", "T2", "ricevuta_T2.md"), String))
end
