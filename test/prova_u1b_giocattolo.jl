# Prova delle catene U sul giocattolo (fase U1b di S32-PP3-U, autorizzata dal committente il 29/11/2026). Esegue le catene U con il
# codice di src/pp3u_run.jl senza modifiche: prova ponte, catene della griglia del giocattolo, tavole del par. 5, valutatore, stato
# delle esecuzioni. Solo istanze del giocattolo (test/giocattolo_u1b.jl); il guardiano sui dati reali resta chiuso. Al piu 40
# risoluzioni, contate nel registro della prova dal guardiano del giocattolo; un superamento si dichiara e non si rialloca. Si esegue
# una volta sola: se il registro esiste, si ferma.   julia --project=. test/prova_u1b_giocattolo.jl

using Dates, Serialization
include(joinpath(@__DIR__, "giocattolo_u1b.jl"))
const BASEP = joinpath(REPOU, "receipts", "PP3U", "U1b", "giocattolo")

function prova_u1b()
    pr = toy_prereg_u(BASEP); reg = pr["paths"]["register"]; out = pr["paths"]["out"]
    (isfile(reg) || isdir(out)) && error("la prova e gia stata eseguita: $(BASEP) contiene il registro o le tavole")
    isfile(joinpath(REPOU, SU.PP3U_AUTH)) && error("esiste un'autorizzazione U3: la prova del giocattolo non si esegue")
    head, dirty = SU.git_state(REPOU); isempty(dirty) || error("prova rifiutata: modifiche al codice non registrate ($(join(dirty, ", ")))")
    mkpath(BASEP)
    open(io -> TOML.print(io, pr), joinpath(BASEP, "preregistrazione_giocattolo.toml"), "w")     # fissata prima di ogni risoluzione
    runs = SU.planned_runs_pp3u(pr)
    SU.write_csv(joinpath(BASEP, "esecuzioni_pianificate.csv"), SU.PP3U_RUNS_HEADER, [Any[r[k] for k in SU.PP3U_RUNS_HEADER] for r in runs])
    ctx = SU.pp3u_ctx(; repo = REPOU, pr, kind = :toy, provider = toy_provider_u(pr), register = reg, archive = pr["paths"]["archive"])
    started = now(UTC)
    SU.run_pp3u_solves!(ctx)
    try
        SU.pp3u_post!(ctx)
    catch e
        serialize(joinpath(BASEP, "stato_dopo_risoluzioni.jls"), Dict(k => ctx[k] for k in (:T, :plans, :certified, :complete, :errors, :bridge_passed)))
        rethrow()
    end
    SU.pp3u_write_tables(ctx, out)
    nreg = length(SU.read_csv_dicts(reg))
    # esiti contro le soluzioni a mano
    ex = TOYU["expected"]; tol = ex["relative_tolerance"]; T = ctx[:T]; chk = Vector{Vector{Any}}()
    ck!(what, expv, got, ok) = push!(chk, Any[what, string(expv), string(got), ok])
    L = Dict((r[1], r[4]) => r for r in T["lambda_s"])
    for (k, v) in sort(collect(ex["lambda"]); by = first)
        s, o = parse(Float64, split(k, "|")[1]), parse(Int, split(k, "|")[2]); r = L[(s, o)]
        ck!("lambda s=$(s) origine $(o)", v, r[8], r[7] === true && !ismissing(r[8]) && SU.reldiff(r[8], v) <= tol)
        ck!("L2 s=$(s) origine $(o)", ex["L2"][k], r[10], !ismissing(r[10]) && SU.reldiff(r[10], ex["L2"][k]) <= tol)
    end
    for r in T["prova_ponte"]; ck!("prova ponte s=$(r[1]) origine $(r[4])", ex["bridge"], r[end], r[end] == ex["bridge"]); end
    iv1 = [(r[2], r[3], r[6]) for r in T["intervallo_lambda_1"] if r[1] == 1]; e1 = ex["interval_origin_1"]
    ck!("intervallo origine 1", "[$(e1["s_low"]), $(e1["s_high"])] $(e1["kind"])", iv1, iv1 == [(e1["s_low"], e1["s_high"], e1["kind"])])
    iv2 = [r[6] for r in T["intervallo_lambda_1"] if r[1] == 2]
    ck!("intervallo origine 2", ex["interval_origin_2"]["kind"], iv2, iv2 == [ex["interval_origin_2"]["kind"]])
    for r in T["monotonia"]; ck!("monotonia origine $(r[1])", ex["nondecreasing"], r[3], r[3] == ex["nondecreasing"]); end
    for s in ex["limiting_row_origin_1"]["s"]
        r = only(x for x in T["riga_principale"] if x[1] == s && x[2] == 1)
        ck!("riga limitante s=$(s) origine 1", "V3o|B", "$(r[3])|$(r[4])", r[3] == "V3o" && r[4] == "B" && r[7] == "limitante")
    end
    for (k, v) in sort(collect(ex["production_ratio_s0"]); by = first)
        o, g = parse(Int, split(k, "|")[1]), split(k, "|")[2]
        r = only(x for x in T["valutatore_produzione"] if x[1] == "U_s0.0" && x[2] == o && x[4] == g)
        ck!("valutatore produzione s=0 $(k)", v, r[7], !ismissing(r[7]) && SU.reldiff(r[7], v) <= tol)
    end
    ck!("risoluzioni nel tetto", "<= $(TOYU["budget"]["max_solves"])", nreg, nreg <= TOYU["budget"]["max_solves"])
    ck!("nessun errore nelle catene", "nessuno", length(ctx[:errors]), isempty(ctx[:errors]))
    SU.write_csv(joinpath(BASEP, "esiti_prova.csv"), ["check", "expected", "obtained", "passed"], chk)
    np = count(r -> r[4] === true, chk)
    open(joinpath(BASEP, "log_prova.txt"), "w") do io
        println(io, "Prova U1b sul giocattolo. Commit $(head). Inizio $(started), fine $(now(UTC)).")
        println(io, "Risoluzioni nel registro: $(nreg) su un tetto di $(TOYU["budget"]["max_solves"]); pianificate al piu $(length(runs)).")
        println(io, "Prova ponte: $(ctx[:bridge_passed] ? "superata" : "NON superata"). Controlli contro le soluzioni a mano: $(np) su $(length(chk)).")
        println(io, "Julia $(VERSION); HiGHS $(SU.highs_runtime_version()).")
    end
    println("U1b giocattolo: risoluzioni $(nreg)/$(TOYU["budget"]["max_solves"]); ponte $(ctx[:bridge_passed]); controlli $(np)/$(length(chk))")
    return ctx, chk
end

prova_u1b()
