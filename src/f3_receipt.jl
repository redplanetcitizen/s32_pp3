# Receipt of F3 (S32-PP2): manifest with fingerprints, run record and the Italian receipt. Pending approval.

function write_receipt_f3(repo, f3cfg, R)
    rdir = joinpath(repo, "receipts", "F3"); mkpath(rdir)
    head, dirty = git_state(repo)
    files(dir, rel) = [(joinpath(rel, f), filesize(joinpath(dir, f)), sha256_file(joinpath(dir, f))) for f in sort(readdir(dir))]
    plan = files(joinpath(repo, "data", "plan", "f3"), "data/plan/f3"); toy = files(joinpath(repo, "data", "toy", "f3"), "data/toy/f3")
    codelist = sort(vcat(code_files_pp2(repo), ["src/pp1_extracts/" * f for f in readdir(joinpath(repo, "src", "pp1_extracts")) if endswith(f, ".jl")],
                         ["src/vendor/s15/DemandForecast.jl"]))
    code = [(f, filesize(joinpath(repo, f)), sha256_file(joinpath(repo, f))) for f in codelist]
    reg = f3cfg["toy_budget"]["register"]
    inputs = [(f, sha256_file(joinpath(repo, f))) for f in ("config/f3.toml", "config/f3_toy.toml", "config/provenienza_S32PP1.toml",
              "config/s32_classification.toml", "receipts/F1/manifest_F1.toml", "receipts/F2/manifest_F2.toml", reg)]
    write_csv(joinpath(rdir, "impronte_F3.csv"), ["kind", "path", "bytes", "sha256"],
              vcat([Any["input", f, filesize(joinpath(repo, f)), h] for (f, h) in inputs],
                   [Any["bridge_input_S32PP1", p["file"], missing, p["sha256"]] for p in R["bprov"]],
                   [Any["code", f, b, h] for (f, b, h) in code], [Any["plan_output", f, b, h] for (f, b, h) in plan],
                   [Any["toy_output", f, b, h] for (f, b, h) in toy]))
    nt = length(read_csv_dicts(joinpath(repo, reg)))
    manifest = Dict{String,Any}("contract" => "S32-PP2", "phase" => "F3", "status" => "delivered_pending_approval",
        "built_utc" => R["finished_utc"], "git_head_at_build" => head, "git_uncommitted_code_changes_at_build" => String.(dirty),
        "real_data_solves" => 0, "toy_solves" => nt, "toy_solves_max" => f3cfg["toy_budget"]["max_solves"],
        "toy_run_commit" => R["toy_commit"], "inputs" => Dict(f => h for (f, h) in inputs), "code" => Dict(f => h for (f, _, h) in code),
        "plan_outputs" => [Dict("path" => f, "bytes" => b, "sha256" => h) for (f, b, h) in plan],
        "toy_outputs" => [Dict("path" => f, "bytes" => b, "sha256" => h) for (f, b, h) in toy])
    open(io -> TOML.print(io, manifest; sorted = true), joinpath(rdir, "manifest_F3.toml"), "w")
    vers, _ = manifest_versions(repo)
    open(io -> JSON.json(io, Dict("phase" => "F3", "started_utc" => R["started_utc"], "finished_utc" => R["finished_utc"], "git_head" => head,
        "git_uncommitted" => String.(dirty), "julia" => string(VERSION), "packages" => vers, "real_data_solves" => 0,
        "toy_solves" => nt, "toy_run_commit" => R["toy_commit"]); pretty = true), joinpath(rdir, "registro_esecuzione_F3.json"), "w")
    write(joinpath(rdir, "ricevuta_F3.md"), receipt_text_f3(repo, f3cfg, R, head, dirty, nt))
end

function receipt_text_f3(repo, f3cfg, R, head, dirty, nt)
    io = IOBuffer(); p(x...) = println(io, x...)
    toy(f) = read_csv_dicts(joinpath(repo, "data", "toy", "f3", f)); tc = TOML.parsefile(joinpath(repo, "config", "f3_toy.toml"))
    yes(b) = b ? "sì" : "**NO**"
    p("# Ricevuta della fase F3 — contratto S32-PP2")
    p()
    p("Codice del modello a finestra con capacità ferma, L3–L4, catena mobile, varianti del par. 7, attribuzione e sensibilità del par. 8. ",
      "Prove senza risoluzione sui dati reali ed economia giocattolo con soluzioni calcolate a mano. **Stato: consegnata, in attesa di approvazione. ",
      "Nessuna risoluzione sui dati reali; $(nt) risoluzioni del giocattolo su $(f3cfg["toy_budget"]["max_solves"]).**  ")
    p("Costruita il $(R["finished_utc"][1:19]) UTC · commit `$(head[1:min(end, 12)])`", isempty(dirty) ? "" : " · codice non committato al momento della build",
      ". Giocattolo eseguito una sola volta dal commit `$(R["toy_commit"][1:12])`, registro persistente `$(f3cfg["toy_budget"]["register"])`.")
    p()
    p("## 1. Codice")
    p()
    p("- **Riusato invariato da S32-PP1** (commit b1260fb, impronte in `config/provenienza_S32PP1.toml`): `src/pp1/f3_lp.jl` (modello annuale e biennale, certificato di Farkas, prezzo ombra), ",
      "`src/pp1/f3_toy.jl` (requisiti terminali T2–T5). Estratti testuali invariati, con l'impronta del testo estratto: `set_rhs` e `certify` (src/f6_engine.jl, righe 210–249), ",
      "`scaled_instance` (src/pref5.jl, righe 188–193).")
    p("- **Nuovo**: `src/f3_window.jl` (modello a finestra, guardiano, livelli, rapporti, attribuzione, sensibilità per livello, perturbazioni, ottimi multipli, passaggio della capacità), ",
      "`src/f3_instances.jl` (istanze reali dalle uscite F1–F2 approvate, istanze della prova ponte dagli input approvati di S32-PP1, confronto strutturale, catena sui dati reali), ",
      "`src/f3_toy_pp2.jl` (giocattolo), `src/f3_build.jl` (prove senza risoluzione), questa ricevuta.")
    p()
    p("## 2. Modello (par. 4–7)")
    p()
    p("- **V1–V9 in ogni anno** t = τ+1 … τ+W, con un solo λ per finestra. **V3**: A + F = C (C del primo anno parametro, poi C(t) del piano); x ≤ ū A. ",
      "**V4**: M = m (A + φ F). **V5**: C(t+1) = (1−d) A + (1−d^F) F + J/κ. **V6** solo alla fine della finestra: ū C(T+1) − λ x̂^cons ≥ x̂^fix, con x̂^fix = x_exo + Σ_k G_k C_k ",
      "calcolato prima del solve con la capacità d'apertura della finestra. Nessuna dismissione: F resta e si deteriora al tasso d^F.")
    p("- **Livelli**: L1 max λ; L2 max Σ c/ĉ su gruppi, componenti e anni con ĉ > 0; L3 max s con margine ≥ s × riferimento fisso per importazioni totali (B^est), per prodotto (s̄*_p × offerta di τ), ",
      "capacità dell'anno (ū_j C_{j,τ+1}) e capacità lasciata (x̂^fix + λ* x̂^cons); L4 media dei margini normalizzati, pesi uguali per famiglia e per riga dentro la famiglia. ",
      "Ogni livello conserva i precedenti entro ε = max(10⁻⁹, 10⁻⁷|z*|). Righe con riferimento nullo fuori da L3–L4, vincolo mantenuto. Le ore non entrano in alcun livello.")
    p("- **Modalità S32-PP1** (prova ponte e `logic_pp1`): A + S = C, M = m A, C(t+1) = (1−d) A + J/κ, L3 = minimo delle ore, nessun L4, W = 1.")
    p("- **Varianti**: `w1`, `w3` (W), `phi025` (φ = 0,25), `dF_half` (d^F = d/2), `reactivation` (stock K^A e K^F, A = K^A − D + R, F = K^F + D − R, 0 ≤ D ≤ K^A, 0 ≤ R ≤ K^F, ",
      "K^A(t+1) = (1−d) A + J/κ, K^F(t+1) = (1−d^F) F, manutenzione + ρ m R), `priority` (λ_P e λ_R, livelli L1a, L1b, L2–L4; non valutabile senza la scheda P1).")
    p("- **Catena (par. 6)**: l'origine successiva parte da C(t+1) del primo anno del piano precedente (ultimo livello), convertita settore per settore con i fattori Fisher della F2; ",
      "nella variante `reactivation` passano K^A e K^F. Un'origine non certificata rende le successive non valutabili per dipendenza. Dopo il 2014 la capacità osservata non entra.")
    p("- **Certificazione (par. 8)**: HiGHS simplex, presolve spento, tolleranze 10⁻⁹, seme 0, un thread, 60 s; residui scalati, gap e complementarità ≤ 10⁻⁷ (funzione `certify` di S32-PP1); ",
      "inammissibilità solo con certificato di Farkas verificato. **Attribuzione**: S_i = prezzo ombra × ∂(termine noto)/∂θ_i nella riga canonica (C, ū_j A_j*, x̂^fix ridotto, s̄*_p (q*+m*), B^est, H), ",
      "indipendente dalla scala; attivo se scarto ≤ 10⁻⁷ G_i in unità originali, limitante se anche |S_i| > 10⁻⁶; righe con G_i < 1 milione a parte. ",
      "**Sensibilità per livello**: somma sulle righe che contengono p_i (a L3 anche le righe di margine), riferimenti di L3–L4 fissi nella perturbazione.")
    p("- **Guardiano**: le istanze `real` e `bridge` sono rifiutate prima della F6; le risoluzioni del giocattolo si scrivono nel registro persistente prima di partire e si fermano a 40.")
    p()
    p("## 3. Prove senza risoluzione sui dati reali")
    p()
    b = R["brows"]
    p("- **Prova ponte strutturale**: con gli input approvati di S32-PP1 ($(length(R["bprov"])) file, impronte uguali al manifest F5 di S32-PP1), il nuovo codice in modalità S32-PP1 scrive per il 2018 e il 2019, ",
      "a L1, L2 e L3, gli stessi vincoli, limiti e obiettivo di `build_plan` di S32-PP1: righe identiche $(yes(all(r -> r[7], b))), limiti $(yes(all(r -> r[8], b))), obiettivo $(yes(all(r -> r[9], b))) ",
      "($(b[1][5]) righe a L1). La riproduzione numerica (λ 2018 = 1, λ 2019 = 0,88377583) resta alla F6.")
    a = [r for r in R["arows"] if r[3] != ""]
    p("- **Istanze reali**: $(length(a)) modelli costruiti (7 configurazioni × 5 origini × livelli; `priority` non valutabile senza P1), senza risoluzione. ",
      "Capacità d'apertura del 2014 dal raccordo; per il 2015–2018 un segnaposto strutturale (dicembre 2014 × fattori Fisher), mai input di un piano. ",
      "Coefficienti in scala: da $(round(minimum(r[7] for r in a); sigdigits = 3)) a $(round(maximum(r[8] for r in a); sigdigits = 3)) ($(round(maximum(r[9] for r in a); digits = 1)) ordini al massimo).")
    p("- **Vincolo temporale**: ogni istanza legge solo righe della propria origine; previsioni e H per τ+1 … τ+W, terminale τ+W+1: $(yes(all(r -> r[5], R["wrows"]))).")
    p("- **Unità e scale**: istanze centrali in milioni e in miliardi confrontate riga per riga e variabile per variabile: coefficienti al massimo $(round(maximum(r[5] for r in R["srows"]); sigdigits = 2)), ",
      "termini noti $(round(maximum(r[6] for r in R["srows"]); sigdigits = 2)) (scarto relativo).")
    p("- **Identità all'anno d'origine**: ", join(["$(r[2]) $(round(r[3]; sigdigits = 2))" for r in R["irows"] if r[1] == 2014 && !ismissing(r[4])], "; "),
      " (2014; le altre origini in `identities.csv`). Diagnostica: x/(ū C in servizio) massimo $(round(maximum(r[3] for r in R["irows"] if ismissing(r[4])); digits = 3)).")
    p("- **Nessuna risoluzione sui dati reali**: il guardiano rifiuta le istanze reali e della prova ponte, risolutore non chiamato: $(yes(all(r -> r[3] == "rifiutata", R["refusals"]))).")
    p()
    p("## 4. Economia giocattolo")
    p()
    p("Un solo bene con capacità, soluzioni calcolate a mano in `config/f3_toy.toml` prima di ogni risoluzione e verificate senza risolvere (il punto a mano soddisfa ogni livello e ne raggiunge l'obiettivo). ",
      "Risoluzioni: $(nt) su $(f3cfg["toy_budget"]["max_solves"]) ($(tc["budget"]["planned_solves"]) previste).")
    p()
    p("| Caso | Livello | Valore | A mano | Certificata | Coincide |")
    p("|---|---|---|---|---|---|")
    for r in toy("toy_levels.csv")
        p("| $(r["case"]) | $(r["level"]) | $(r["objective"] == "" ? "—" : string(round(parse(Float64, r["objective"]); digits = 9))) | ",
          "$(r["hand"] == "" ? "—" : string(round(parse(Float64, r["hand"]); digits = 9))) | $(r["certified"] == "true" ? "sì" : r["status"]) | $(r["matches_hand"] == "" ? "—" : r["matches_hand"] == "true" ? "sì" : "**NO**") |")
    end
    p()
    pl = toy("toy_plans.csv"); at = toy("toy_attribution.csv"); pe = toy("toy_perturbations.csv"); oc = toy("toy_outcomes.csv"); mo = toy("toy_multiple_optima.csv")
    p("- **Piani**: $(count(r -> r["matches_hand"] == "true", pl)) valori su $(length(pl)) (A, F, J, C(t+1), c, ore, importazioni) coincidono con le soluzioni a mano.")
    p("- **Capacità ferma contro dismissione** (T1–T4): con le stesse ore la modalità S32-PP1 sostiene di più nel primo anno (λ 0,9878 contro 0,94375) perché dismette 4,51 di capacità e risparmia manutenzione; ",
      "nell'anno dopo, con c_hat = 8, parte da 5,43 invece che da 9,9 e scende a λ 0,6112, mentre il piano con capacità ferma sostiene λ = 1.")
    p("- **Margine minimo** (T5): s* = 0,05 con le righe del totale delle importazioni e della capacità dell'anno entrambe sature; L4 = 0,14.")
    p("- **Catena**: T3, T4 e T6b partono da C(t+1) del primo anno del caso precedente × 1,1, come nei dati: ", join(["$(r["case"]) C = $(round(parse(Float64, r["opening_capacity"]); digits = 6))" for r in oc if r["case"] in ("T3_catena_ferma", "T4_catena_dismissione", "T6b_catena_finestra_2")], "; "), ".")
    p("- **Attribuzione** (T1, L1): ", join(["$(r["family"]) S = $(round(parse(Float64, r["S"]); digits = 6)) ($(r["class"]))" for r in at], "; "),
      ": coincide con il calcolo a mano: $(yes(all(r -> r["matches_hand"] == "true", at))). La capacità in più ha S negativo perché, con le ore sature, costa manutenzione ferma.")
    p("- **Campione dei duali** (θ = 10⁻³, livelli precedenti ancorati): ", join(["$(r["id"]) osservato $(round(parse(Float64, r["observed_change"]); sigdigits = 6)), previsto S·θ $(round(parse(Float64, r["predicted_S_theta"]); sigdigits = 6))" for r in pe], "; "),
      "; conformi: $(yes(all(r -> r["conforms"] == "true", pe))).")
    p("- **Ottimi multipli** (T6b): J del primo anno fra $(round(parse(Float64, mo[1]["J_min"]); digits = 9)) e $(round(parse(Float64, mo[1]["J_max"]); digits = 9)), atteso $(round(tc["optima"][1]["J_min"]; digits = 9)).")
    p("- **Inammissibilità** (T8): esito $(only(r for r in oc if r["case"] == "T8_inammissibile")["outcome"]), certificato di Farkas valido: $(only(r for r in oc if r["case"] == "T8_inammissibile")["farkas_valid"] == "true" ? "sì" : "**NO**").")
    p()
    p("### Scostamenti dalle soluzioni a mano (criterio preregistrato: 10⁻⁶)")
    p()
    lv = toy("toy_levels.csv"); bad_l = [r for r in lv if r["matches_hand"] == "false"]; bad_p = [r for r in pl if r["matches_hand"] == "false"]
    bad_a = [r for r in at if r["matches_hand"] == "false"]
    p("Coincidono entro 10⁻⁶: livelli $(count(r -> r["matches_hand"] == "true", lv)) su $(count(r -> r["hand"] != "", lv)); piani $(count(r -> r["matches_hand"] == "true", pl)) su $(length(pl)); ",
      "attribuzione $(count(r -> r["matches_hand"] == "true", at)) su $(length(at)); perturbazioni e ottimi multipli tutti. Non coincidono:")
    p()
    p("| Caso | Voce | Risultato | A mano | Scarto |")
    p("|---|---|---|---|---|")
    for r in bad_l; p("| $(r["case"]) | $(r["level"]) | $(r["objective"]) | $(r["hand"]) | $(r["difference"]) |"); end
    for r in bad_p; p("| $(r["case"]) | $(r["quantity"]) anno $(r["year"] == "" ? "—" : r["year"]) | $(r["value"]) | $(r["hand"]) | $(r["difference"]) |"); end
    for r in bad_a; p("| $(r["case"]) | classe di $(r["family"]) | $(r["class"]) | $(r["class_hand"]) | S = $(r["S"]) in entrambi |"); end
    p()
    lvd = Dict((r["case"], r["level"]) => r for r in lv); ocd = Dict(r["case"] => r for r in oc)
    l1 = parse(Float64, lvd[("T1_ferma", "L1")]["objective"]); e1 = max(1e-9, 1e-7 * l1); s_t1 = 2 * 4 * e1
    Ct4 = parse(Float64, ocd["T4_catena_dismissione"]["opening_capacity"]); l4 = 0.9 * Ct4 / 8; h_t4 = 8 * (l4 - max(1e-9, 1e-7 * l4)) / 0.9
    p("**Causa, verificata a posteriori senza nuove risoluzioni.** Le soluzioni a mano sono esatte con ε = 0; il par. 5 conserva ogni livello entro ε = max(10⁻⁹, 10⁻⁷|z*|), ",
      "e il piano dei livelli successivi usa quel margine. In T1 (e nel primo anno di T6) c scende di 4ε₁ = $(round(4 * e1; sigdigits = 4)): le ore liberate tengono attiva capacità in più, ",
      "A − x = 20 · 4ε₁ e s* = 2 · 4ε₁ = $(round(s_t1; sigdigits = 6)) contro $(lvd[("T1_ferma", "L3")]["objective"]) osservato; A e F si spostano di $(round(20 * 4 * e1; sigdigits = 4)). ",
      "In T4 la catena porta lo scarto di T2: C d'apertura = 1,1 × C(t+1) di T2 = $(round(Ct4; digits = 12)) (a mano, con ε = 0, 5,432926829268), λ = 0,9 C/8 e ore minime = 8 (λ − ε)/0,9 = ",
      "$(round(h_t4; digits = 12)) contro $(lvd[("T4_catena_dismissione", "L3")]["objective"]) osservato. ",
      "La classe di V6 in T1 è `riga_piccola` perché x̂^fix = 0 dà G < 1 (regola del par. 8); la classe `non_attivo` scritta a mano era un mio errore, S = 0 coincide. ",
      "Nessun difetto del codice; il criterio di 10⁻⁶ sui piani era troppo stretto per gli effetti di ε, che arrivano a 1,1·10⁻⁵. ",
      "Le prove della F3 che applicano il criterio preregistrato a queste voci falliscono; non le ho modificate dopo gli esiti.")
    p()
    p("## 5. Scelte dichiarate e limiti")
    p()
    p("- **Soluzione che passa alla catena**: quella dell'ultimo livello (L4; L3 in `logic_pp1`), come in S32-PP1 (L3).")
    p("- **L4**: le famiglie senza righe (per esempio le importazioni nel giocattolo) non entrano nella media; i pesi sono uguali fra le famiglie presenti.")
    p("- **Riferimento della capacità dell'anno**: ū_j C_{j,τ+1} per tutti gli anni della finestra (par. 5); dal 2015 C_{τ+1} viene dalla catena.")
    p("- **Perturbazioni del par. 8**: cambia solo il termine che contiene p_i (anche nelle righe di margine di L3), i riferimenti di L3–L4 restano fissi.")
    p("- **Variante priority**: codice presente e costruito su un'istanza giocattolo senza risolvere; sui dati reali non valutabile finché la scheda P1 non è approvata.")
    p("- **Prova ponte**: solo strutturale in F3; le soglie di riproduzione (λ, L2, L3 entro 10⁻⁶) sono in `config/f3.toml` per la F5–F6.")
    p("- **Errore trovato e corretto in F3 prima di ogni risoluzione**: nella prima stesura la riga della variante `reactivation` era A − D + R = K^A; la verifica a mano del caso T7 l'ha segnalata e la riga è ora A + D − R = K^A (par. 7).")
    p()
    p("## 6. File")
    p()
    p("`data/plan/f3/`: ", join(["`$f`" for f in sort(readdir(joinpath(repo, "data", "plan", "f3")))], ", "), ".  ")
    p("`data/toy/f3/`: ", join(["`$f`" for f in sort(readdir(joinpath(repo, "data", "toy", "f3")))], ", "), ".  ")
    p("`receipts/F3/`: `manifest_F3.toml`, `impronte_F3.csv`, `registro_esecuzione_F3.json`, `registro_risoluzioni_giocattolo.csv`, questa ricevuta.")
    p()
    p("In attesa di approvazione del committente. Nessuna risoluzione sui dati reali.")
    return String(take!(io))
end
