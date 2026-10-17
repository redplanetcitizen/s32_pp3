# Italian receipt of F5 (S32-PP2). Pending approval.

function receipt_text_f5(repo, R, ev, head, dirty, msha, cfp, ninputs, ncode)
    io = IOBuffer(); p(x...) = println(io, x...); pr = R["ctx"][:prereg]
    yes(b) = b ? "sì" : "**NO**"
    p("# Ricevuta della fase F5 — preregistrazione (contratto S32-PP2)")
    p()
    p("Preregistrazione delle 206 ottimizzazioni della F6, con configurazioni, dipendenze, tolleranze, impronte di input, codice e valutatore, ",
      "e bozza dell'autorizzazione F6 (non approvata). **Stato: consegnata, in attesa di approvazione. Nessuna ottimizzazione.**  ")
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
    p("Le 25 esecuzioni di `priority` sono preregistrate ma bloccate finché la scheda P1 è aperta: non si eseguono e non si riallocano. Un tentativo per esecuzione, 60 secondi; ",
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
    p("## 5. Informatività di L3 (nota di approvazione della F4)")
    p()
    p("Regola preregistrata: s0 = s* + Σ_k y_k ε_k, con y_k il prezzo ombra della riga di ancoraggio k (keep_L1, keep_L2) nella soluzione L3 e ε_k l'epsilon di quella riga. ",
      "L3 è **non informativo** se s0 ≤ max(10⁻⁹, 10⁻⁷|s*|): un vincolo di margine è necessariamente attivo per raggiungere λ* e la scelta fra i piani equivalenti è di L4. ",
      "Ogni esecuzione L3 riporta s*, s0, la classificazione e le righe che raggiungono il minimo. **Da confermare**: è la mia traduzione operativa di «s* ≤ ε». ",
      "Letta alla lettera, con l'ε del par. 5 calcolata su s* (10⁻⁷|s*|), la regola non classificherebbe i casi di riferimento (s* = 7,55·10⁻⁷ contro 7,6·10⁻¹⁴); ",
      "s0 toglie a s* proprio il rilassamento degli ancoraggi.")
    p()
    p("| Caso | s* registrato | ds*/da a mano | ε di L1 | s0 | Classe | Attesa | Coincide |")
    p("|---|---|---|---|---|---|---|---|")
    for r in R["ref"]
        p("| $(r[1]) | $(round(r[2]; sigdigits = 6)) | $(round(r[3]; sigdigits = 6)) | $(round(r[4]; sigdigits = 6)) | $(round(r[5]; sigdigits = 4)) | $(r[6]) | $(r[7]) | $(yes(r[8])) |")
    end
    p()
    p("Prova senza risoluzioni: s* dal registro del giocattolo, la derivata dalle forme chiuse della prova aggiuntiva della F3; nella F6 la derivata viene dai prezzi ombra.")
    p()
    p("## 6. Prove a vuoto, senza ottimizzazioni")
    p()
    built = count(r -> r[4] == "costruito", R["dry"])
    p("- Modelli costruiti senza risolvere: $(built) (prova ponte 2018 L1–L3 e ogni configurazione all'origine 2014, tutti i livelli); ",
      join(["$(r[1]) $(r[4])" for r in R["dry"] if r[4] != "costruito"], "; "), ".")
    p("- Guardiano della F6 senza autorizzazione approvata: $(R["guard"]); nessuna risoluzione registrata.")
    p("- Valutatore su tavole fittizie (c = ĉ, λ = 1, quantità dell'anno d'origine; non un piano) e sull'area osservata: tavole prodotte ",
      join(["`$(f)`" for f in ev["outputs"]], ", "), " in `$(ev["outdir_rel"])`. ",
      isempty(ev["missing_units"]) ? "Nessun dato osservato mancante." : "Dati osservati mancanti (non convertiti in zero): $(join(["$(u) $(y)" for (u, y) in ev["missing_units"]], ", ")).")
    p()
    p("## 7. Impronte")
    p()
    p("$(ninputs) file di input (configurazioni, schede, manifest F0–F4, tavole F1–F2 lette dal motore, area osservata letta dal valutatore), $(ncode) file di codice, ",
      "$(length(R["bprov"])) input di S32-PP1 per la prova ponte e $(length(ev["pp1_fingerprints"])) tavole di S32-PP1 per il confronto del valutatore: ",
      "`receipts/F5/impronte_F5.csv` e `manifest_F5.toml`. Le prove (test/) non entrano nell'impronta del codice: si possono estendere nella F6 senza invalidare l'autorizzazione.")
    p()
    p("## 8. Punti da decidere o da notare")
    p()
    p("- **Regola di informatività di L3**: confermare la traduzione operativa del par. 5.")
    p("- **Scheda P1 aperta**: `priority` resta non valutabile. Il modello a priorità esiste (F3), ma l'assemblaggio dell'istanza reale con λ_P e λ_R (x̂^cons separato per i gruppi P ",
      "e R) non è scritto: se P1 venisse approvata servirebbe un emendamento con nuove impronte prima della F6.")
    p("- **Prova di scala**: «unità originali» preregistrate come milioni con righe V9 non normalizzate, come la prova di robustezza di S32-PP1.")
    p("- **Valutatore**: consumo ai prezzi 2017 con i deflatori centrali della F1 (piano convertito con il deflatore implicito della previsione dello stesso gruppo); importazioni e ",
      "capacità confrontate alle proprie basi di prezzo (origine contro anno corrente), dichiarato.")
    p("- **Motore della F6**: costruito e verificato a vuoto, mai eseguito; un difetto scoperto nella F6 ferma la fase (par. 12).")
    p()
    p("In attesa di approvazione del committente. Nessuna ottimizzazione eseguita.")
    return String(take!(io))
end
