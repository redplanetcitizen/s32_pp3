# Italian receipt of F5 (S32-PP2). Pending approval.

function receipt_text_f5(repo, R, ev, head, dirty, msha, cfp, ninputs, ncode)
    io = IOBuffer(); p(x...) = println(io, x...); pr = R["ctx"][:prereg]
    yes(b) = b ? "sì" : "**NO**"
    p("# Ricevuta della fase F5 — preregistrazione (contratto S32-PP2)")
    p()
    p("Preregistrazione delle 206 ottimizzazioni della F6, con configurazioni, dipendenze, tolleranze, impronte di input, codice e valutatore, ",
      "e bozza dell'autorizzazione F6 (non approvata). **Versione ricostruita dopo l'esame del 17 ottobre 2026** (commit della consegna precedente eead3a0, ",
      "manifest a6cb0709…c0ee): regola di L3 approvata con la convenzione di segno, scheda P1 approvata, istanza reale di `priority` scritta e provata senza risoluzioni. ",
      "**Stato: consegnata, in attesa di approvazione. Nessuna ottimizzazione.**  ")
    p("Costruita il $(R["finished_utc"][1:19]) UTC · commit `$(head[1:min(end, 12)])`", isempty(dirty) ? "" : " · codice non committato al momento della build", ".  ")
    p("Impronta della preregistrazione (manifest F5): `$(msha)`. Impronta del codice ($(ncode) file, prove escluse): `$(cfp)`.")
    p()
    p("## 1. File preregistrati")
    p()
    p("- `config/f5_preregistrazione.toml`: valori; le sezioni origini, scala, tolleranze, risolutore e configurazioni coincidono con `config/f3.toml` approvato ",
      "($(count(r -> r[2], R["consistency"])) controlli su $(length(R["consistency"])) uguali).")
    p("- `data/plan/f5/planned_runs.csv`: le $(length(R["runs"])) esecuzioni in ordine, con la dipendenza di ciascuna; ogni dipendenza precede l'esecuzione che ne dipende: $(yes(R["deps_ok"])).")
    p("- `src/f6_engine.jl` (motore della F6) e `evaluator/f6_evaluator.jl` (valutatore, fuori da `src/`, mai caricato dal codice del piano), con il resto del codice nell'impronta.")
    p("- `config/f6_autorizzazione.toml`: bozza con `approvata = false`, che cita l'impronta del manifest F5 e l'impronta del codice; il motore rifiuta ogni ottimizzazione finché non è approvata.")
    p()
    p("## 2. Configurazioni e ordine")
    p()
    p("| Configurazione | Modalità | W | φ | ρ | (κ, d) | Livelli | Schede |")
    p("|---|---|---|---|---|---|---|---|")
    for c in pr["configuration"]
        p("| `$(c["id"])` | $(c["mode"]) | $(c["W"]) | $(c["phi"]) | $(c["rho"]) | $(c["pairs"]) | $(c["levels"]) | $(isempty(c["requires_cards"]) ? "—" : join(c["requires_cards"], ", ")) |")
    end
    p()
    p("Ordine: ", join(pr["order"]["groups"], " → "), ". La prova ponte viene prima di tutto; se non è superata la F6 si ferma (par. 7). ",
      "Catena: l'origine successiva parte da C(t+1) del primo anno dell'ultimo livello, con i fattori Fisher; nella `reactivation` passano K^A e K^F.")
    p()
    p("## 3. Budget")
    p()
    p("| Gruppo | Preregistrate | Contratto |")
    p("|---|---|---|")
    bu = pr["budget"]
    contr = Dict("prova_ponte" => bu["bridge"], "istanze" => bu["pp2_configurations"] + bu["logic_pp1"] + bu["priority"],
                 "prova_di_scala" => bu["scale_test"], "campione_duali" => bu["duals_sample"], "ottimi_multipli" => bu["multiple_optima"])
    for (g, n) in sort(collect(R["budget"]); by = first); p("| $g | $n | $(get(contr, g, "—")) |"); end
    p("| **Totale** | **$(length(R["runs"]))** | **$(bu["total"])** |")
    p()
    p("Le 25 esecuzioni di `priority` sono sbloccate dalla scheda P1 approvata; il budget resta 206. Un tentativo per esecuzione, 60 secondi; ",
      "timeout ed errori consumano il budget. Dipendenze: livello precedente della stessa origine; L1 dall'ultimo livello dell'origine precedente; prova di scala da L4 della centrale della ",
      "stessa origine; campione dei duali da L3 e ottimi multipli da L4 della centrale.")
    p()
    p("## 4. Regole delle esecuzioni")
    p()
    b = pr["bridge"]
    p("- **Prova ponte**: modalità S32-PP1 con gli input approvati di S32-PP1 ($(length(R["bprov"])) file, impronte uguali al suo manifest F5); superata se λ 2018 = $(b["lambda_2018"]) ",
      "e λ 2019 = $(b["lambda_2019"]) entro $(b["lambda_tolerance"]), L2 e L3 entro $(b["objectives_relative_tolerance"]) relativo. L3 è l'obiettivo in scala (miliardi di ore): ",
      "in `config/f3.toml` l'etichetta «million_hours» era errata, il valore no; qui è corretta.")
    st = pr["scale_test"]
    p("- **Prova di scala**: centrale delle origini $(join(st["origins"], " e ")) in milioni con righe V9 non normalizzate, stessa istanza della centrale; λ entro $(st["lambda_absolute"]), ",
      "L2–L4 entro $(st["objective_relative"]) relativo; piani: diagnostica.")
    ds = pr["duals_sample"]
    p("- **Campione dei duali**: centrale, origini $(join(ds["origins"], " e ")), livelli $(join(ds["levels"], " e ")); C_j (|S| massimo fra le righe V3a, aumentato), ",
      "x̂^fix_j (|S| massimo fra le righe V6, ridotto), B^est (aumentato); θ = $(ds["relative_step"]); conforme se |Δz − S θ| ≤ $(ds["conformity_relative"]) |S θ| + ",
      "$(ds["conformity_absolute"]) max(1, |z|).")
    p("- **Ottimi multipli**: minimo e massimo di J del primo anno nei 5 settori con J centrale maggiore, L1–L4 conservati entro ε; segnalati oltre l'1% (1 milione sotto 1 milione).")
    p("- **Esiti, attribuzione, rapporti**: come nella F3 e nel par. 8; per ogni origine e configurazione, la tavola dei settori con S < 0 sulla capacità complessiva V3a (nota di approvazione della F3).")
    p()
    p("## 5. Informatività di L3 (approvata con l'esame della F5)")
    p()
    p("Regola: s0 = s* + Σ_k y_k ε_k, con ε_k l'epsilon della riga di ancoraggio k (keep_L1, keep_L2; keep_L1a, keep_L1b in `priority`) e y_k il suo prezzo ombra nella soluzione L3. ",
      "L3 è **non informativo** se s0 ≤ max(10⁻⁹, 10⁻⁷|s*|): un vincolo di margine è necessariamente attivo per raggiungere λ* e la scelta fra i piani equivalenti è di L4. ",
      "**Convenzione di segno** (dichiarata nella preregistrazione): y_k è la derivata di s* rispetto al termine noto della riga di ancoraggio, z_k − ε_k (funzione `shadow` di S32-PP1, ",
      "−dual per un problema di massimo nella convenzione di JuMP); togliere ε_k alza il termine noto di ε_k, quindi al primo ordine s*(ε = 0) = s* + Σ_k y_k ε_k = s0, con y_k ≤ 0 ",
      "per una riga attiva e s0 ≤ s*. Ogni esecuzione L3 riporta s*, s0, la classificazione e le righe che raggiungono il minimo.")
    p()
    p("| Caso | s* registrato | ds*/da a mano | ε di L1 | s0 | Classe | Attesa | Coincide |")
    p("|---|---|---|---|---|---|---|---|")
    for r in R["ref"]
        p("| $(r[1]) | $(round(r[2]; sigdigits = 6)) | $(round(r[3]; sigdigits = 6)) | $(round(r[4]; sigdigits = 6)) | $(round(r[5]; sigdigits = 4)) | $(r[6]) | $(r[7]) | $(yes(r[8])) |")
    end
    p()
    p("Prova senza risoluzioni: s* dal registro del giocattolo, la derivata dalle forme chiuse della prova aggiuntiva della F3; nella F6 la derivata viene dai prezzi ombra.")
    p()
    p("## 6. Variante priority (scheda P1 approvata)")
    p()
    p("P = EHS, HSG, UTL, GOV con tutte le componenti presenti; R = gli altri gruppi. Verifica chiesta prima di procedere: i quattro gruppi corrispondono alla descrizione.")
    p()
    p("| Gruppo | Codici Summary (denominazione BEA) |")
    p("|---|---|")
    for g in unique(r[1] for r in R["pcomp"])
        p("| $g | ", join(["$(r[2]) $(r[3])" for r in R["pcomp"] if r[1] == g], "; "), " |")
    end
    p()
    p("Componenti presenti: famiglie per i quattro gruppi, pubblico solo per GOV (serie L03); la componente famiglie di GOV sono acquisti delle famiglie di prodotti pubblici. ",
      "Peso di P nel consumo previsto (R0, prezzi dell'origine):")
    p()
    p("| Origine | h = 1 | h = 2 | h = 3 | h = 4 |")
    p("|---|---|---|---|---|")
    for tau in unique(r[1] for r in R["pw"])
        p("| $tau | ", join([replace(string(round(100 * only(r[6] for r in R["pw"] if r[1] == tau && r[2] == h && r[3] == "P"); digits = 1)), "." => ",") * "%" for h in 1:4], " | "), " |")
    end
    p()
    p("Istanza reale (`src/f3_instances.jl`): righe V9 con λ_P per le componenti in P e λ_R per le altre; V6 con λ_P x̂^cons_P + λ_R x̂^cons_R, ",
      "dove x̂^cons_P e x̂^cons_R vengono dalla chiusura T1–T5 dell'origine (L, D, s della F2) applicata alle previsioni R0 dell'anno terminale; livelli L1a, L1b, L2–L4. ",
      "Prove senza risoluzioni a ogni origine (dal 2015 con il segnaposto strutturale della F3):")
    p()
    p("| Origine | Σ x̂^cons_P (J*) | Σ x̂^cons_R (J*) | max scarto P + R contro F2 | righe V9 con λ_P | con λ_R | livelli costruiti |")
    p("|---|---|---|---|---|---|---|")
    for r in R["pchk"]; p("| $(r[1]) | $(fmt_n(r[2])) | $(fmt_n(r[3])) | $(round(r[4]; sigdigits = 2)) | $(r[5]) | $(r[6]) | $(r[7]) |"); end
    p()
    p("## 7. Prove a vuoto, senza ottimizzazioni")
    p()
    built = count(r -> r[4] == "costruito", R["dry"])
    p("- Modelli costruiti senza risolvere: $(built) (prova ponte 2018 L1–L3 e ogni configurazione all'origine 2014, tutti i livelli); ",
      join(["$(r[1]) $(r[4])" for r in R["dry"] if r[4] != "costruito"], "; "), ".")
    p("- Guardiano della F6 senza autorizzazione approvata: $(R["guard"]); nessuna risoluzione registrata.")
    p("- Valutatore su tavole fittizie (c = ĉ, λ = 1, quantità dell'anno d'origine; non un piano) e sull'area osservata: tavole prodotte ",
      join(["`$(f)`" for f in ev["outputs"]], ", "), " in `$(ev["outdir_rel"])`. ",
      isempty(ev["missing_units"]) ? "Nessun dato osservato mancante." : "Dati osservati mancanti (non convertiti in zero): $(join(["$(u) $(y)" for (u, y) in ev["missing_units"]], ", ")).")
    p()
    p("## 8. Impronte")
    p()
    p("$(ninputs) file di input (configurazioni, schede, manifest F0–F4, tavole F1–F2 lette dal motore, area osservata letta dal valutatore), $(ncode) file di codice, ",
      "$(length(R["bprov"])) input di S32-PP1 per la prova ponte e $(length(ev["pp1_fingerprints"])) tavole di S32-PP1 per il confronto del valutatore: ",
      "`receipts/F5/impronte_F5.csv` e `manifest_F5.toml`. Le prove (test/) non entrano nell'impronta del codice: si possono estendere nella F6 senza invalidare l'autorizzazione.")
    p()
    p("## 9. Punti da notare")
    p()
    p("- **Codice approvato modificato in questa revisione**, su richiesta: `src/f3_instances.jl` (assemblaggio di `priority`, prima un errore esplicito), `src/f6_engine.jl` ",
      "(λ_P e λ_R nella tavola degli aggregati), `evaluator/f6_evaluator.jl` (quote non sostenute di P e R). Le uscite della F3 non cambiano.")
    p("- **Prova di scala**: «unità originali» preregistrate come milioni con righe V9 non normalizzate, come la prova di robustezza di S32-PP1.")
    p("- **Valutatore**: consumo ai prezzi 2017 con i deflatori centrali della F1 (piano convertito con il deflatore implicito della previsione dello stesso gruppo); importazioni e ",
      "capacità confrontate alle proprie basi di prezzo (origine contro anno corrente), dichiarato.")
    p("- **Motore della F6**: costruito e verificato a vuoto, mai eseguito; un difetto scoperto nella F6 ferma la fase (par. 12).")
    p()
    p("In attesa di approvazione del committente. Nessuna ottimizzazione eseguita.")
    return String(take!(io))
end
