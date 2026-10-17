# Ricevuta della F6 di S32-PP2: legge le tavole scritte dall'esecuzione (data/plan/f6) e dal valutatore (data/evaluation/f6),
# scrive manifest, impronte, registro e ricevuta. Non esegue ottimizzazioni e non cambia alcun risultato; sta fuori dalle
# cartelle dell'impronta del codice. julia --project=. receipts/F6/compila_ricevuta_F6.jl
using S32PP2, TOML, JSON
const R0 = S32PP2.REPO_ROOT
const P6 = joinpath(R0, "data", "plan", "f6"); const E6 = joinpath(R0, "data", "evaluation", "f6"); const RD = joinpath(R0, "receipts", "F6")
rd(dir, f) = isfile(joinpath(dir, f)) ? S32PP2.read_csv_dicts(joinpath(dir, f)) : Dict{String,String}[]
num(s) = s == "" ? missing : parse(Float64, s)
f(x; d = 6) = ismissing(x) ? "—" : replace(string(round(x; sigdigits = d)), "." => ",")
ex = JSON.parsefile(joinpath(P6, "esecuzione.json"))
reg = rd(P6, "run_register.csv"); st = rd(P6, "run_statuses.csv"); br = rd(P6, "bridge.csv"); lv = rd(P6, "levels.csv")
oc = rd(P6, "outcomes.csv"); l3 = rd(P6, "l3.csv"); at = rd(P6, "attribution.csv"); neg = rd(P6, "negative_capacity_S.csv")
rep = rd(P6, "reports.csv"); agg = rd(P6, "plan_aggregates.csv"); sc = rd(P6, "scale_test.csv"); du = rd(P6, "duals_sample.csv")
mo = rd(P6, "multiple_optima.csv")
io = IOBuffer(); p(x...) = println(io, x...)
p("# Ricevuta della fase F6 — esecuzione (contratto S32-PP2)")
p()
p("Esecuzione delle ottimizzazioni preregistrate (preregistrazione f6d3d2d, manifest ac39eae4…3b90, codice 167d0cb4…8049), autorizzata il 17 ottobre 2026. ",
  "**Stato: consegnata, in attesa dell'esame del committente; il rapporto finale si redige dopo.**  ")
p("Commit dell'esecuzione `$(ex["git_head_at_execution"][1:12])` · inizio $(ex["started_utc"][1:19]) UTC · fine $(ex["finished_utc"][1:19]) UTC · Julia $(ex["julia"]).")
p()
p("## 1. Prova ponte")
p()
p("| Anno | λ | atteso | L2 | atteso | L3 (miliardi di ore) | atteso | Esito |")
p("|---|---|---|---|---|---|---|---|")
for r in br; p("| $(r["year"]) | $(f(num(r["lambda"]); d = 10)) | $(r["lambda_expected"]) | $(f(num(r["L2"]); d = 10)) | $(f(num(r["L2_expected"]); d = 10)) | $(f(num(r["L3_billion_hours"]); d = 10)) | $(f(num(r["L3_expected"]); d = 10)) | $(r["result"]) |"); end
p()
p(ex["bridge_passed"] ? "Prova ponte **superata**: la F6 è proseguita." : "Prova ponte **NON superata**: la F6 si è fermata come prescritto (par. 7); nessun'altra esecuzione.")
p()
p("## 2. Budget e stati delle esecuzioni")
p()
nt = length(reg); tout = count(r -> r["termination"] != "OPTIMAL", reg)
p("Ottimizzazioni eseguite: **$(nt) su $(ex["budget"])**, un tentativo ciascuna, nessun rilancio; terminazioni diverse da OPTIMAL: $(tout)",
  tout > 0 ? " (" * join(["$(r["run_id"]) $(r["termination"])" for r in reg if r["termination"] != "OPTIMAL"], "; ") * ")" : "", ". ",
  "Tempo totale di risoluzione: $(f(sum(num(r["seconds"]) for r in reg if r["seconds"] != ""); d = 4)) s; massimo $(f(maximum(num(r["seconds"]) for r in reg if r["seconds"] != ""); d = 3)) s.")
p()
p("| Gruppo | certificata | inammissibile | fallimento numerico | non valutabile per dipendenza | non eseguita | totale |")
p("|---|---|---|---|---|---|---|")
for g in unique(r["group"] for r in st)
    rs = [r for r in st if r["group"] == g]; c(s) = count(r -> r["status"] == s, rs)
    p("| $g | $(c("certificata")) | $(c("inammissibile")) | $(c("fallimento_numerico")) | $(c("non_valutabile_per_dipendenza")) | $(c("non_eseguita")) | $(length(rs)) |")
end
p()
p("Esito per esecuzione in `data/plan/f6/run_statuses.csv`; registro in `run_register.csv`.")
p()
p("## 3. Esiti, λ e obiettivi per livello")
p()
p("Esito dalla soluzione L1 (L1a in `priority`), tolleranza su λ 10⁻⁶. Obiettivi: L1 = λ (L1a = λ_P, L1b = λ_R), L2 = somma delle quote c/ĉ, L3 = s* (ore minime in miliardi in `logic_pp1`), L4 = media dei margini.")
p()
p("| Configurazione | Origine | Esito | L1 / L1a | L1b | L2 | L3 | L4 |")
p("|---|---|---|---|---|---|---|---|")
for r in oc
    z(l) = (x = [y for y in lv if y["configuration"] == r["configuration"] && y["origin"] == r["origin"] && y["level"] == l]; isempty(x) ? missing : num(x[1]["objective"]))
    l1 = r["configuration"] == "priority" ? z("L1a") : z("L1")
    p("| $(r["configuration"]) | $(r["origin"]) | $(r["outcome"]) | $(f(l1; d = 8)) | $(f(z("L1b"); d = 8)) | $(f(z("L2"); d = 8)) | $(f(z("L3"); d = 6)) | $(f(z("L4"); d = 6)) |")
end
p()
p("In `priority` l'esito si classifica sulla soluzione L1a (λ_P), come preregistrato: alle origini 2017 e 2018 λ_P = 1 e l'esito è «previsione sostenuta», ",
  "mentre λ_R è parziale (sezione 8).")
p()
p("Certificazione: residui massimi scalati fra tutte le soluzioni certificate — primale $(f(maximum(something(num(r["primal_residual_scaled"]), 0.0) for r in lv if r["certified"] == "true"); d = 3)), ",
  "duale $(f(maximum(something(num(r["dual_residual_scaled"]), 0.0) for r in lv if r["certified"] == "true"); d = 3)), gap $(f(maximum(something(num(r["relative_gap"]), 0.0) for r in lv if r["certified"] == "true"); d = 3)).")
p()
p("## 4. Informatività di L3")
p()
p("| Configurazione | Origine | s* | s₀ | Classe | Righe al minimo |")
p("|---|---|---|---|---|---|")
for r in l3
    rows = split(r["rows_at_minimum"], ";"); short = length(rows) > 4 ? join(rows[1:4], "; ") * " … (" * string(length(rows)) * ")" : join(rows, "; ")
    p("| $(r["configuration"]) | $(r["origin"]) | $(f(num(r["s_star"]))) | $(f(num(r["s0_without_epsilon"]); d = 3)) | $(r["classification"]) | $(short) |")
end
p()
p("Con s* ≈ 10⁻¹², s₀ risulta negativo (circa −2·10⁻⁸): la derivata dai prezzi ombra delle righe di ancoraggio è unilaterale in una base degenere (par. 8) ",
  "e l'estrapolazione supera lo zero; la classificazione «non informativo» non dipende da questo, perché anche s* è nullo entro la soglia.")
p()
p("## 5. Vincoli limitanti per λ (L1, L1a in priority)")
p()
p("Attivo se scarto ≤ 10⁻⁷ G_i in unità originali; limitante se anche |S_i| > 10⁻⁶; ordine per |S_i| decrescente, descrittivo. Per ogni esecuzione: numero di vincoli limitanti ",
  "e i 5 con |S_i| maggiore; elenco completo in `data/plan/f6/attribution.csv`. Con λ = 1 il limite è il tetto di λ stesso e nessuna riga ha |S_i| > 10⁻⁶.")
p()
p("| Configurazione | Origine | Limitanti | I 5 con |S_i| maggiore (vincolo riga: S_i) |")
p("|---|---|---|---|")
for r in oc
    lim = sort([x for x in at if x["configuration"] == r["configuration"] && x["origin"] == r["origin"] && x["class"] == "limitante"]; by = x -> -abs(num(x["S"])))
    p("| $(r["configuration"]) | $(r["origin"]) | $(length(lim)) | ", isempty(lim) ? "—" : join(["$(x["family"]) $(x["label"]): $(f(num(x["S"]); d = 4))" for x in lim[1:min(5, end)]], "; "), " |")
end
p()
p("## 6. Settori con S < 0 sulla capacità complessiva (V3a)")
p()
if isempty(neg)
    p("Nessun settore con S < −10⁻⁶ in alcuna origine o configurazione.")
else
    p("| Configurazione | Origine | Settore | S | Classe |"); p("|---|---|---|---|---|")
    for r in neg; p("| $(r["configuration"]) | $(r["origin"]) | $(r["sector"]) | $(f(num(r["S"]))) | $(r["class"]) |"); end
end
p()
p("## 7. Lavoro: scarto e duale di V7")
p()
p("Scarto in milioni di ore; prezzo ombra = derivata dell'obiettivo del livello rispetto al termine noto (in scala). Livello L1 (L1a) e ultimo livello; ore / H del primo anno dall'ultimo livello.")
p()
p("| Configurazione | Origine | Anno | scarto L1 | prezzo ombra L1 | scarto ultimo livello | prezzo ombra ultimo livello | ore / H |")
p("|---|---|---|---|---|---|---|---|")
for r in oc
    cfg = r["configuration"]; o = r["origin"]; first_l = cfg == "priority" ? "L1a" : "L1"; last_l = cfg == "logic_pp1" ? "L3" : "L4"
    v7 = [x for x in rep if x["configuration"] == cfg && x["origin"] == o && x["family"] == "V7"]
    for x in [y for y in v7 if y["level"] == first_l]
        t = x["label"] == "" ? "1" : split(x["label"], "|")[1]
        y2 = [y for y in v7 if y["level"] == last_l && y["label"] == x["label"]]
        a = [y for y in agg if y["configuration"] == cfg && y["origin"] == o && y["year"] == string(parse(Int, o) + parse(Int, t))]
        p("| $cfg | $o | $(parse(Int, o) + parse(Int, t)) | $(f(num(x["slack"]))) | $(f(num(x["shadow_price"]); d = 4)) | ",
          "$(isempty(y2) ? "—" : f(num(y2[1]["slack"]))) | $(isempty(y2) ? "—" : f(num(y2[1]["shadow_price"]); d = 4)) | $(isempty(a) ? "—" : f(num(a[1]["hours_over_H"]); d = 5)) |")
    end
end
p()
p("## 8. λ_P e λ_R (priority) e quote non sostenute")
p()
pr = [r for r in oc if r["configuration"] == "priority"]
if isempty(pr)
    p("Nessuna soluzione di `priority`.")
else
    p("λ_P e λ_R dagli obiettivi di L1a e L1b (gli stessi valori, entro ε, valgono in tutta la finestra). Per confronto, λ comune della centrale.")
    p(); p("| Origine | λ_P | λ_R | quota non sostenuta P | quota non sostenuta R | λ centrale |"); p("|---|---|---|---|---|---|")
    zz(cfg, o, l) = (x = [y for y in lv if y["configuration"] == cfg && y["origin"] == o && y["level"] == l]; isempty(x) ? missing : num(x[1]["objective"]))
    for r in pr
        lP = zz("priority", r["origin"], "L1a"); lR = zz("priority", r["origin"], "L1b")
        p("| $(r["origin"]) | $(f(lP; d = 8)) | $(f(lR; d = 8)) | $(f(1 - lP; d = 4)) | $(f(1 - lR; d = 4)) | $(f(zz("central", r["origin"], "L1"); d = 8)) |")
    end
end
p()
p("## 9. Prove e diagnostiche")
p()
if !isempty(sc)
    p("**Prova di scala** (milioni, V9 non normalizzate): **non superata, fallimento numerico**. Le esecuzioni scale.2017.L1 e scale.2018.L1 sono terminate OPTIMAL ",
      "per HiGHS ma la soluzione non ha superato la certificazione preregistrata (residui scalati, gap e complementarità ≤ 10⁻⁷); per regola sono fallimenti numerici, ",
      "senza rilancio, e i livelli successivi sono non valutabili per dipendenza (6 esecuzioni non eseguite, budget non riallocato). Lacuna dichiarata: il codice ",
      "preregistrato scrive i valori della certificazione solo per le catene, non per la prova di scala, quindi i residui che hanno fatto fallire la certificazione ",
      "non sono nelle tavole e non si possono ricostruire senza risolvere di nuovo.")
    p(); p("| Origine | Livello | centrale | unità originali | differenza | esito | piano |"); p("|---|---|---|---|---|---|---|")
    for r in sc; p("| $(r["origin"]) | $(r["level"]) | $(f(num(r["z_central"]); d = 10)) | $(f(num(r["z_original_units"]); d = 10)) | $(f(num(r["difference"]); d = 3)) | $(r["result"]) | $(r["plan"]) |"); end
    p()
end
if !isempty(du)
    p("**Campione dei duali** (θ = 10⁻³):"); p(); p("| Esecuzione | Riga | S | S·θ | Δz osservato | esito |"); p("|---|---|---|---|---|---|")
    for r in du; p("| $(r["run_id"]) | $(r["key"] == "" ? "—" : r["key"]) | $(f(num(r["S"]))) | $(f(num(r["predicted_S_theta"]))) | $(f(num(r["observed_change"]))) | $(r["result"]) |"); end
    p()
end
if !isempty(mo)
    p("**Ottimi multipli** (J del primo anno, milioni):"); p(); p("| Origine | Settore | J centrale | minimo | massimo | ampiezza relativa | segnale |"); p("|---|---|---|---|---|---|---|")
    for r in mo; p("| $(r["origin"]) | $(r["s32"]) | $(f(num(r["J_central"]))) | $(f(num(r["J_min"]))) | $(f(num(r["J_max"]))) | $(f(num(r["width_relative"]); d = 3)) | $(r["flag"]) |"); end
    p()
end
p("## 10. Valutatore (solo descrittivo)")
p()
wp = rd(E6, "forecast_wape_by_origin_horizon.csv"); act = rd(E6, "applied_consumption_totals.csv"); hr = rd(E6, "applied_hours.csv"); pp = rd(E6, "comparison_S32PP1_2018_2019.csv")
if isempty(wp)
    p("Valutatore non eseguito.")
else
    p("Errore della previsione R0 (WAPE ai prezzi 2017) per origine e orizzonte: ", join(["$(r["origin"])+$(r["horizon"]) $(f(num(r["wape"]); d = 3))" for r in wp], "; "), ".")
    p()
    p("Consumo degli anni applicati, configurazione centrale (milioni ai prezzi 2017): ")
    p(); p("| Anno | previsto | pianificato | osservato | errore della previsione | scarto dal consumo previsto |"); p("|---|---|---|---|---|---|")
    for r in act; r["configuration"] == "central" && p("| $(r["year"]) | $(f(num(r["chat"]); d = 8)) | $(f(num(r["c_planned"]); d = 8)) | $(f(num(r["observed"]); d = 8)) | $(f(num(r["forecast_error"]))) | $(f(num(r["gap_from_forecast"]))) |"); end
    p()
    p("Confronto descrittivo con S32-PP1 (modelli e dati diversi): ", join(["$(r["year"]): λ S32-PP1 $(f(num(r["lambda_S32PP1"]); d = 6)), λ centrale S32-PP2 $(f(num(r["lambda_S32PP2_central"]); d = 6))" for r in pp], "; "), ".")
    p()
    p("Tavole complete in `data/evaluation/f6/`: errore della previsione, consumo, ore, importazioni e capacità degli anni applicati, confronto con S32-PP1.")
end
p()
p("## 11. File")
p()
p("`data/plan/f6/`: ", join(["`$x`" for x in sort(readdir(P6))], ", "), ".  ")
isdir(E6) && p("`data/evaluation/f6/`: ", join(["`$x`" for x in sort(readdir(E6))], ", "), ".  ")
p("`receipts/F6/`: `esegui_F6.jl`, `compila_ricevuta_F6.jl`, `manifest_F6.toml`, `impronte_F6.csv`, `registro_esecuzione_F6.json`, questa ricevuta.")
p()
p("Nessun parametro, limite o file di codice è stato cambiato in base agli esiti. In attesa dell'esame del committente.")
write(joinpath(RD, "ricevuta_F6.md"), String(take!(io)))
files(dir, rel) = isdir(dir) ? [(rel * "/" * x, S32PP2.sha256_file(joinpath(dir, x))) for x in sort(readdir(dir))] : Tuple{String,String}[]
outs = vcat(files(P6, "data/plan/f6"), files(E6, "data/evaluation/f6"))
S32PP2.write_csv(joinpath(RD, "impronte_F6.csv"), ["path", "sha256"], [Any[a, b] for (a, b) in outs])
m = Dict{String,Any}("contract" => "S32-PP2", "phase" => "F6", "status" => "delivered_pending_review", "execution_commit" => ex["git_head_at_execution"],
    "preregistration_manifest_sha256" => "ac39eae4f28ec671a0f08662fec418e29bd1bb822a137e0aa85e12626e663b90",
    "code_fingerprint" => "167d0cb44fe3085195dfcea36aea4deade71ba00eb038dde8c2e8953b27d8049", "optimizations" => length(reg), "budget" => ex["budget"],
    "bridge_passed" => ex["bridge_passed"], "outputs" => [Dict("path" => a, "sha256" => b) for (a, b) in outs])
open(io2 -> TOML.print(io2, m; sorted = true), joinpath(RD, "manifest_F6.toml"), "w")
open(io2 -> JSON.json(io2, merge(ex, Dict("register_entries" => length(reg))); pretty = true), joinpath(RD, "registro_esecuzione_F6.json"), "w")
println("ricevuta F6 scritta")
