# Prove della fase U1b della linea S32-PP3-U senza risoluzioni: bozza della preregistrazione (sezioni di PP3 invariate), esecuzioni
# pianificate, guardiano (nessuna risoluzione sui dati reali senza autorizzazione U3), intervalli e monotonia senza ipotesi, tavole del
# par. 5 su un contesto sintetico, istanza del giocattolo a s = 0 uguale a C2 del giocattolo di PP3; poi, se la prova e stata
# eseguita, i suoi esiti contro le soluzioni a mano. Il risolutore e bloccato per tutto il file: ogni chiamata e un errore.
#   julia --project=. test/runtests_pp3u_u1b.jl

using Test, JuMP, HiGHS
include(joinpath(@__DIR__, "giocattolo_u1b.jl"))
const CALLS_U1B = Ref(0)
const BASEU = joinpath(REPOU, "receipts", "PP3U", "U1b", "giocattolo")
JuMP.optimize!(m::JuMP.GenericModel; kw...) = (CALLS_U1B[] += 1; error("risoluzione tentata in una prova senza risoluzioni"))
HiGHS.Highs_run(p) = (CALLS_U1B[] += 1; error("Highs_run tentata in una prova senza risoluzioni"))

@testset "S32-PP3-U U1b" begin

@testset "Emendamento e autorizzazione U1b" begin
    a = TOML.parsefile(joinpath(REPOU, "receipts", "PP3U", "U1b", "autorizzazione_U1b.toml"))
    @test a["fasi_del_par_6"] == ["U0", "U1", "U1b", "U2", "U3"] && occursin("U1b è autorizzata", replace(a["testo"], "\n" => " "))
    @test SU.sha256_file(joinpath(REPOU, "contract", "S32_PP3_U_Contratto.md")) == a["contract_sha256"]
end

@testset "Bozza della preregistrazione" begin
    pr = SU.pp3u_prereg_draft(REPOU); p6 = TOML.parsefile(joinpath(REPOU, SU.PP3_PREREG))
    for k in ("real_data", "solver", "limits", "tolerances", "lex", "scale", "units", "origins", "iexo", "sequence", "chain", "dependencies", "outcomes", "attribution")
        @test pr[k] == p6[k]
    end
    @test pr["real_data"]["solve_authorized"] === false
    @test pr["grid"]["s"] == [k / 10 for k in 0:10] && length(pr["configuration"]) == 11
    C2 = only(c for c in p6["configuration"] if c["id"] == "C2")
    @test all(c -> c["W"] == C2["W"] && c["fexo"] == C2["fexo"] && c["l3"] == C2["l3"] && c["pairs"] == C2["pairs"], pr["configuration"])
    @test [(p["s"], p["reference_configuration"]) for p in pr["bridge"]["pairs"]] == [(0.0, "C2"), (1.0, "C3")] && pr["bridge"]["relative_tolerance"] == 1e-6
    @test pr["budget"]["total"] == 440 && pr["budget"]["per_chain"] == 40 && pr["order"]["s"][1:2] == [0.0, 1.0]
    @test pr["platform"] == Dict("system" => "Ubuntu 24.04", "julia" => "1.12.7", "highs_jll" => "1.15.1+3")
    @test pr["outputs"]["monotonicity_assumed"] === false && pr["outputs"]["interpolation"] === false
    for k in ("esiti", "certificazioni", "attribuzione", "settori", "valutatore_capacita_J0"); @test pr["tables"][k] == p6["tables"][k]; end
    # condizione 3 dell'approvazione U1b (U2): tavola del valutatore senza livelli osservati
    @test pr["tables"]["valutatore_produzione"] == ["configuration", "origin", "year", "s32", "planned_2017_prices", "ratio"]
end

@testset "Esecuzioni pianificate" begin
    pr = SU.pp3u_prereg_draft(REPOU); runs = SU.planned_runs_pp3u(pr)
    @test length(runs) == 440 && allunique(r["run_id"] for r in runs)
    @test all(r -> r["group"] == "prova_ponte", runs[1:80]) && Set(r["s"] for r in runs[1:80]) == Set([0.0, 1.0])
    @test all(r -> r["group"] == "catene", runs[81:end])
    for s in pr["grid"]["s"]; @test count(r -> r["s"] == s, runs) == 40; end
    @test only(r for r in runs if r["run_id"] == "U_s0.3.2014.L1")["depends_on"] == "prova_ponte"
    @test only(r for r in runs if r["run_id"] == "U_s0.0.2014.L1")["depends_on"] == ""
    @test only(r for r in runs if r["run_id"] == "U_s0.3.2016.L1")["depends_on"] == "U_s0.3.2015.ultimo_livello"
    @test only(r for r in runs if r["run_id"] == "U_s0.3.2016.L4")["depends_on"] == "U_s0.3.2016.L3_ultimo_round"
end

@testset "Guardiano: nessuna risoluzione sui dati reali senza U3" begin
    # prima della U2 l'autorizzazione non esiste; dalla U2 esiste come bozza con approvata = false: in entrambi i casi si ferma
    @test !isfile(joinpath(REPOU, SU.PP3U_AUTH)) || TOML.parsefile(joinpath(REPOU, SU.PP3U_AUTH))["approvata"] === false
    e = try SU.run_pp3u_u3(); "nessun errore" catch x; sprint(showerror, x) end
    @test occursin("U3 non autorizzata", e) && occursin("nessun modello costruito", e)
    @test !isdir(joinpath(REPOU, "data", "pp3u", "u3")) && !isdir(joinpath(REPOU, "receipts", "PP3U", "U3"))
    # contesto dei dati reali senza autorizzazione: il guardiano della F6 rifiuta prima del risolutore (istanza del giocattolo)
    pr = SU.pp3u_prereg_draft(REPOU); tmp = mktempdir()
    ctx = SU.pp3u_ctx(; repo = REPOU, pr, kind = :f6, provider = nothing, auth = nothing, register = joinpath(tmp, "registro.csv"), archive = joinpath(tmp, "archivio"))
    inst = toy_instance_u(0.0); o = toy_options_u(pr)
    e2 = try SU.pp3_level!(inst, o, :L1, Dict{Symbol,Float64}(), SU.L3State(), pr, "U_s0.0.2014.L1", ctx); "nessun errore" catch x; sprint(showerror, x) end
    @test occursin("refused", e2) && !isfile(joinpath(tmp, "registro.csv")) && isempty(ctx[:register])
    # tipo diverso da :toy e :f6: il guardiano della F3 (solve_authorized = false) rifiuta
    m, _, _ = SU.build_pp3(inst, :L1, o; anchors = Dict{Symbol,Float64}(), l3 = SU.L3State())
    e3 = try SU.pp3_optimize!(m, "x", pr; kind = :reale); "nessun errore" catch x; sprint(showerror, x) end
    @test occursin("refused", e3)
    @test CALLS_U1B[] == 0
end

@testset "Intervalli e monotonia senza ipotesi" begin
    tol = 1e-6; I(v) = [(r[1], r[2], r[5]) for r in SU.pp3u_intervals(v, tol)]
    @test I([(0.0, 0.5), (0.5, 0.9), (1.0, 1.0)]) == [(0.5, 1.0, "intervallo")]
    @test I([(0.0, 1.0), (0.5, 1.0)]) == [(0.0, 0.0, "gia_a_s_minimo")]
    @test I([(0.0, 0.5), (1.0, 0.9)]) == [(0.0, 1.0, "mai_entro_s_massimo")]
    @test I([(0.0, 0.5), (0.3, 1.0), (0.6, 0.8), (1.0, 1.0)]) == [(0.0, 0.3, "intervallo"), (0.3, 0.6, "ricaduta"), (0.6, 1.0, "intervallo")]
    @test I([(0.0, 0.5), (0.5, missing), (1.0, 1.0)]) == [(0.0, 0.5, "non_determinabile"), (0.5, 1.0, "non_determinabile")]
    @test I([(1.0, 1.0 - 5e-7), (0.0, 0.2)]) == [(0.0, 1.0, "intervallo")]            # entro 1e-6 e ordine per s
    @test SU.pp3u_monotonicity([(0.0, 0.5), (0.5, 0.7), (1.0, 1.0)], tol)[2] === true
    m = SU.pp3u_monotonicity([(0.0, 0.5), (0.3, 1.0), (0.6, 0.8), (1.0, missing)], tol)
    @test m[1] == 3 && m[2] === false && m[3] == 1 && occursin("1 valori mancanti", m[4])
end

@testset "Tavole del par. 5 su un contesto sintetico" begin
    tmp = mktempdir(); pr = toy_prereg_u(tmp); P = toy_provider_u(pr)
    ctx = SU.pp3u_ctx(; repo = REPOU, pr, kind = :toy, provider = P, register = joinpath(tmp, "registro.csv"), archive = joinpath(tmp, "archivio"))
    lam = Dict((0.0, 1) => 0.8, (0.3, 1) => 1.0, (0.6, 1) => 0.85, (1.0, 1) => 1.0, (0.0, 2) => 1.0, (1.0, 2) => 1.0, (0.3, 2) => 1.0)
    for ((s, tau), l) in lam
        cid = SU.pp3u_config_id(s)
        push!(ctx[:T]["esiti"], Any[cid, tau, l >= 1 - 1e-6 ? "previsione_sostenuta" : "sostegno_parziale", true, l, 1 - l, 1 + l, 2, "nessuna_riga_libera", "x"])
        push!(ctx[:certified], "$(cid).$(tau).L1", "$(cid).$(tau).L2"); push!(ctx[:complete], (cid, tau))
        push!(ctx[:T]["attribuzione"], Any[cid, tau, "L1", "V3o", s < 1 ? "B" : "A", "C_apertura", 0.5, 8.0, 0.0, 0.1, l < 1 ? "limitante" : "non_attivo"])
        inst = toy_instance_u(s); ctx[:chains][cid] = get(ctx[:chains], cid, Dict{Int,Any}()); ctx[:chains][cid][tau] = Dict{Symbol,Any}(:inst => inst)
        ctx[:plans][(cid, tau)] = Dict("x" => [[12.0, 8.0]], "Cn0" => [[11.2]], "lambda" => l)
    end
    # s = 0.6, origine 2: catena interrotta da un errore (contesto sintetico)
    ctx[:errors][("U_s0.6", 2)] = "errore sintetico"
    @test SU.bridge_pp3u!(ctx) === true
    pb = ctx[:T]["prova_ponte"]; @test length(pb) == 4 && all(r -> r[end] == "superata", pb)
    SU.pp3u_post!(ctx); T = ctx[:T]
    @test length(T["lambda_s"]) == 8 && count(r -> ismissing(r[8]), T["lambda_s"]) == 1
    iv = [(r[1], r[2], r[3], r[6]) for r in T["intervallo_lambda_1"]]
    @test (1, 0.0, 0.3, "intervallo") in iv && (1, 0.3, 0.6, "ricaduta") in iv && (1, 0.6, 1.0, "intervallo") in iv
    @test (2, 0.0, 0.0, "gia_a_s_minimo") in iv && (2, 0.3, 0.6, "non_determinabile") in iv
    mo = Dict(r[1] => r for r in T["monotonia"]); @test mo[1][3] === false && mo[1][4] == 1 && mo[2][3] === true
    @test [(r[1], r[2], r[3], r[4], r[5]) for r in T["cambio_riga"]] == [(1, 0.0, 0.3, "V3o|B", "nessuna"), (1, 0.3, 0.6, "nessuna", "V3o|B"), (1, 0.6, 1.0, "V3o|B", "nessuna"), (2, 0.3, 0.6, "nessuna", "non_determinabile"),
                                                                             (2, 0.6, 1.0, "non_determinabile", "nessuna")]
    @test length(T["valutatore_produzione"]) == 14 && length(T["valutatore_capacita_J0"]) == 4
    st = Dict(r[1] => r[6] for r in T["stato_esecuzioni"])
    @test st["U_s0.6.2.L1"] == "interrotta_errore" && st["U_s0.3.1.L1"] == "non_necessaria" && length(st) == 64
    @test only(r for r in T["errori"])[3] == "errore sintetico"
    # ponte non superato: lambda diverso, e certificazione mancante in U a riferimento certificato
    ctx2 = SU.pp3u_ctx(; repo = REPOU, pr, kind = :toy, provider = P, register = joinpath(tmp, "r2.csv"), archive = tmp)
    push!(ctx2[:T]["esiti"], Any["U_s0.0", 1, "sostegno_parziale", true, 0.81, 0.19, 1.81, 2, "", ""]); push!(ctx2[:certified], "U_s0.0.1.L1", "U_s0.0.1.L2")
    push!(ctx2[:T]["esiti"], Any["U_s1.0", 1, "previsione_sostenuta", true, 1.0, 0.0, 2.0, 2, "", ""]); push!(ctx2[:certified], "U_s1.0.1.L1")
    @test SU.bridge_pp3u!(ctx2) === false
    res = Dict((r[1], r[4]) => r[end] for r in ctx2[:T]["prova_ponte"])
    @test res[(0.0, 1)] == "NON_SUPERATA" && res[(1.0, 1)] == "non_certificata_in_U3" && res[(0.0, 2)] == "non_eseguita_in_U3"
    SU.pp3u_post!(ctx2)
    @test all(r -> r[6] == "non_eseguita", (r for r in ctx2[:T]["stato_esecuzioni"] if r[2] == "catene"))
    @test CALLS_U1B[] == 0
end

@testset "Giocattolo: s = 0 e la catena C2 del giocattolo di PP3" begin
    old = TOML.parsefile(joinpath(REPOU, "test", "f6_giocattolo.toml"))["base"]; i0 = toy_instance_u(0.0)
    @test i0.C0 == [old["C0"]] && i0.kappa0 == [old["kappa0"]] && isapprox(i0.d0[1], old["d0"]; rtol = 1e-12) && i0.xcons0 == [old["xcons0"]]
    @test i0.base.C == [old["C"]] && i0.base.chat[1][:, 1] == old["chat_households"]
    for s in Float64.(TOYU["grid"]["s"])
        f = toy_f2(s); @test isapprox(f.kappa, 1 - 0.3s; rtol = 1e-14) && isapprox(f.d, 0.1; rtol = 1e-12) && isapprox(f.Crif, 8 / (1 - 0.3s); rtol = 1e-14)
        pr = toy_prereg_u(mktempdir()); m, cons, _ = SU.build_pp3(toy_instance_u(s), :L1, toy_options_u(pr); anchors = Dict{Symbol,Float64}(), l3 = SU.L3State())
        @test isempty(SU.limits_inventory(m, cons, pr["limits"])[2])
    end
    @test CALLS_U1B[] == 0
end

@testset "File da fissare in U2" begin
    F = SU.pp3u_fixed_files(REPOU)
    @test "src/pp3u_run.jl" in F["code"] && "src/pp3u.jl" in F["code"] && "Manifest.toml" in F["code"] && !any(f -> startswith(f, "test/"), F["code"])
    @test "config/pp3u/u.toml" in F["configs"] && !(SU.PP3U_PREREG in F["configs"]) && "receipts/PP3U/U1b/autorizzazione_U1b.toml" in F["documents"]
    @test "receipts/PP3U/U1/manifest_U1.toml" in F["manifests"] && "receipts/PP3/F6/manifest_F6.toml" in F["manifests"]
    @test all(f -> isfile(joinpath(REPOU, f)), vcat(values(F)...))
end

# Esiti della prova sul giocattolo (se eseguita): contro le soluzioni a mano di test/u1b_giocattolo.toml.
if isdir(joinpath(BASEU, "tavole"))
@testset "Prova sul giocattolo contro le soluzioni a mano" begin
    rd(f) = SU.read_csv_dicts(joinpath(BASEU, "tavole", f)); ex = TOYU["expected"]; tol = ex["relative_tolerance"]
    reg = SU.read_csv_dicts(joinpath(BASEU, "registro_risoluzioni_giocattolo_U1b.csv"))
    @test length(reg) <= TOYU["budget"]["max_solves"]
    ls = Dict((r["s"], r["origin"]) => r for r in rd("lambda_s.csv"))
    for (k, v) in ex["lambda"]
        s, o = split(k, "|"); r = ls[(SU.fmtcell(parse(Float64, s)), o)]
        @test r["certified_L1"] == "true" && SU.reldiff(parse(Float64, r["lambda"]), v) <= tol
        @test SU.reldiff(parse(Float64, r["L2_objective"]), ex["L2"][k]) <= tol
    end
    @test all(r -> r["result"] == ex["bridge"], rd("prova_ponte.csv"))
    iv = rd("intervallo_lambda_1.csv")
    @test [(r["s_low"], r["s_high"], r["kind"]) for r in iv if r["origin"] == "1"] == [("0.6", "1", "intervallo")]
    @test [r["kind"] for r in iv if r["origin"] == "2"] == ["gia_a_s_minimo"]
    @test all(r -> r["nondecreasing"] == "true", rd("monotonia.csv"))
    rp = Dict((r["s"], r["origin"]) => r for r in rd("riga_principale.csv"))
    for s in ex["limiting_row_origin_1"]["s"]
        r = rp[(SU.fmtcell(s), "1")]; @test r["family"] == "V3o" && r["label"] == "B" && r["class"] == "limitante"
    end
    vp = Dict((r["origin"], r["s32"]) => r for r in rd("valutatore_produzione.csv") if r["configuration"] == "U_s0.0")
    for (k, v) in ex["production_ratio_s0"]
        o, g = split(k, "|"); @test SU.reldiff(parse(Float64, vp[(o, g)]["ratio"]), v) <= tol
    end
    @test isempty(rd("errori.csv"))
end
end

end
