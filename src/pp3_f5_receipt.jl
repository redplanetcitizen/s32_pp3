# Receipt of phase F5 of contract S32-PP3: preregistration of the F6 with its fingerprint, budget, order and dependencies, rules,
# tables, fingerprints, authorization draft and the refusal test. Pending approval; no tag.

const PP3F5_CODE = ["src/pp3_f5.jl", "src/pp3_f5_receipt.jl", "src/pp3_f6.jl", "src/pp3_engine.jl", "src/S32PP2.jl", "scripts/build_pp3_f5.jl",
                    "scripts/run_pp3_f6.jl", "test/runtests_pp3_f5.jl", "test/runtests.jl"]

function write_receipt_pp3_f5(R; repo::AbstractString = REPO_ROOT)
    out = joinpath(repo, "data", "pp3", "f5"); rdir = joinpath(repo, "receipts", "PP3", "F5"); mkpath(rdir)
    pr = TOML.parsefile(joinpath(repo, PP3_PREREG)); au = TOML.parsefile(joinpath(repo, PP3_AUTH)); fp = pr["fingerprints"]
    files = sort(readdir(out))
    outs = vcat([Dict("path" => "data/pp3/f5/$f", "sha256" => sha256_file(joinpath(out, f))) for f in files],
                [Dict("path" => p, "sha256" => sha256_file(joinpath(repo, p))) for p in (PP3_PREREG, PP3_AUTH)])
    m = Dict{String,Any}("contract" => "S32-PP3", "phase" => "F5", "status" => "delivered_pending_approval", "git_head_at_build" => R["commit"],
        "optimizations" => 0, "preregistration_sha256" => R["preregistration_sha256"], "outputs" => outs,
        "code" => Dict(f => sha256_file(joinpath(repo, f)) for f in PP3F5_CODE), "started_utc" => R["started_utc"], "finished_utc" => R["finished_utc"])
    open(io -> TOML.print(io, m; sorted = true), joinpath(rdir, "manifest_F5.toml"), "w")
    write_csv(joinpath(rdir, "impronte_F5.csv"), ["kind", "path", "sha256"],
              vcat([Any["output", o["path"], o["sha256"]] for o in outs], [Any["code", f, sha256_file(joinpath(repo, f))] for f in PP3F5_CODE]))
    C = read_csv_dicts(joinpath(out, "controlli.csv")); runs = R["runs"]; bud = R["budget"]
    io = IOBuffer(); w(x...) = println(io, x...)
    w("# Ricevuta della fase F5 — preregistrazione e autorizzazione della F6 (contratto S32-PP3)")
    w()
    w("**Stato: consegnata, in attesa di approvazione; nessun tag.** Nessuna risoluzione. Costruita dal commit `$(R["commit"][1:12])`.")
    w()
    w("**Impronta della preregistrazione** (`$(PP3_PREREG)`, sigillata): `$(R["preregistration_sha256"])`.")
    w()
    w("L'autorizzazione `$(PP3_AUTH)` cita questa impronta e il commit del codice, con `approvata = false`. La imposta a `true` solo il committente, ",
      "approvando la F5; altrimenti la F6 si rifiuta di partire.")
    w()
    w("## 1. Esecuzioni preregistrate")
    w()
    w("Elenco completo in fondo a `$(PP3_PREREG)` (sezioni `[[run]]`, sotto la riga di sigillo) e in `data/pp3/f5/esecuzioni_preregistrate.csv`: ",
      "per ogni esecuzione identificativo, gruppo, configurazione, origine, livello o round, unità, massimo di risoluzioni (1) e dipendenza.")
    w()
    w("| Gruppo | Massimo preregistrato | Budget | Composizione |"); w("|---|---|---|---|")
    comp = Dict("prova_ponte" => "5 origini × L1, L2", "catene" => "C0: 5 origini × 4 (L1, L2, L3, L4 di PP2); C1–C3 e varianti: 7 × 5 origini × 8 (L1, L2, L3r1–L3r5, L4)",
                "confronto_unita" => "C2 e C3 × 2017, 2018 × L1 in milioni", "pilota" => "2017, 2018 × [(r) 8 + (a) 1 + (b) 8]",
                "campione_duali" => "3 parametri × L1, L2 × 2017, 2018", "ottimi_multipli" => "5 settori × minimo e massimo × 2017, 2018", "totale" => "")
    for b in bud; w("| $(b[1]) | $(b[2]) | $(b[3]) | $(comp[b[1]]) |"); end
    w()
    nc0 = count(r -> r["configuration"] == "C0" && r["group"] == "catene", runs)
    w("**Da approvare — catena C0.** L'istruzione 1 conta le catene «× fino a 8» = 320. La catena C0 usa il L3 e il L4 di PP2 (decisione della F3, ",
      "«C0 usa il L3 e il L4 di PP2; da C1 in poi il L3 lessicografico»): per ogni origine al più 4 risoluzioni, quindi $(nc0) in tutto invece di 40. ",
      "Il massimo preregistrato delle catene è $(only(b[2] for b in bud if b[1] == "catene")) su 320 e il totale $(only(b[2] for b in bud if b[1] == "totale")) su 400; ",
      "le 20 risoluzioni non usate da C0 non si riallocano. Applico l'istruzione come limite massimo («fino a 8»), senza aggiungere round a C0.")
    w()
    w("## 2. Ordine e dipendenze")
    w()
    w("Ordine: ", join(pr["order"]["groups"], " → "), ".")
    w("- La prova ponte va per prima: si eseguono le 5 origini, L1 e L2; se una non è superata o non certificata, la F6 si ferma e le altre esecuzioni restano non eseguite.")
    w("- Ogni catena va per origine crescente; C0 prima di C1. Il L1 di un'origine dopo il 2014 dipende dall'ultimo livello eseguito e certificato dell'origine precedente.")
    w("- Ogni livello dipende dal precedente; il round k del L3 dal round k − 1; il L4 dall'ultimo round eseguito. I round e il L4 non necessari (regola d'arresto) non consumano e non si riallocano.")
    w("- Confronto fra unità: dal L1 della catena della stessa configurazione e origine. Pilota: dalla catena C2 completa all'origine ((a) dal L1 di (r)). ",
      "Campione dei duali: dal livello di base di C2 all'origine. Ottimi multipli: dalla catena C2 completa all'origine.")
    w("- Se un'origine non dà un ottimo certificato, le origini successive e le esecuzioni che ne dipendono sono `non_valutabile_per_dipendenza` e non consumano.")
    w()
    w("## 3. Regole fissate")
    w()
    w("- Risolutore R3: ", join(["`$k = $v`" for (k, v) in sort(collect(pr["solver"]["highs_options"]); by = first)], ", "), "; $(pr["solver"]["time_limit_seconds"]) s; un tentativo.")
    w("- Soglie di certificazione: residui scalati, gap e complementarità ≤ $(pr["tolerances"]["primal_residual_scaled"]); inammissibilità con certificato di Farkas ",
      "verificato, altrimenti «fallimento numerico» (IPX non lo restituisce, limite approvato in F3).")
    w("- Tolleranze relative: prova ponte $(pr["bridge"]["relative_tolerance"]), confronto fra unità $(pr["unit_comparison"]["relative_tolerance"]), pilota (a) $(pr["pilot_runs"]["relative_tolerance_a"]).")
    w("- Controllo dei limiti di HiGHS 1.15.1 prima di ogni risoluzione: un modello rifiutato conta come consumato; archivio per esito (rifiutato, ottimo, inammissibile, altro) con i campi mancanti segnati.")
    w("- Le sezioni dei limiti, delle tolleranze, del L3, della scala, delle unità, delle origini, delle configurazioni, di I^exo e del pilota sono uguali a `config/pp3/f3.toml` approvato (controlli in sezione 6).")
    w("- Letture preregistrate (§7): ", join(pr["readings"]["contract"], "; "), ".")
    w("- Formulazioni (nota n. 1, §7): ", join(pr["readings"]["note"], "; "), ".")
    w()
    w("**Applicazioni dichiarate** (nessuna aggiunge esecuzioni o misure; da approvare con la F5):")
    w("- *Campione dei duali.* I 3 parametri e le 2 origini della F5 di PP2 (C_apertura, x_fix_ridotto, B_est; 2017 e 2018), livelli L1 e L2. Il settore si ",
      "sceglie fra J\\* e J°: per C_apertura di J° la sensibilità somma le righe V3o e V5o del primo anno (forma canonica approvata in F3); per x_fix_ridotto le righe V6 e V6o.")
    w("- *Ottimi multipli.* Come la F5 di PP2 (5 settori con J maggiore, minimo e massimo, 2017 e 2018), fra i settori con investimento endogeno (J\\* e i gruppi ",
      "privati di J°). Ancoraggi: L1, L2, le righe fissate nei round del L3 e il L4 entro ε; se il L4 non si esegue, tutte le righe del L3 sono fissate e conservano il loro valore entro ε.")
    w("- *Pilota.* Le esecuzioni di (r) e (b) dipendono dalla catena C2 completa all'origine, da cui prendono la capacità d'apertura; (a) dal L1 di (r), con cui si confronta.")
    w("- *Inversioni fra C2 e C3* (nota n. 1, §7): per origine λ, per gruppo il consumo pianificato del primo anno; inversione se la variante ampia dà meno della prudente oltre 10⁻⁶ relativo; coppie C2/C3, C2_w1/C3_w1, C2_dFhalf/C3_dFhalf.")
    w("- *Valutatore, investimento di J°.* Diviso in E e S con le quote osservate dei Fixed Assets dell'anno d'origine (per J\\* le quote della F2 di PP2); GOV e HSG con I^exo, esogeno.")
    w()
    w("## 4. Tavole e misure del rapporto")
    w()
    w("Solo queste tavole, con queste colonne (sezione `[tables]`); nessuna misura si aggiunge dopo i risultati. Milioni di dollari ai prezzi dell'origine e milioni di ore; valutatore a prezzi 2017.")
    w()
    w("| Tavola | Colonne |"); w("|---|---|")
    for k in PP3_F6_TABLE_NAMES; w("| `$k` | ", join(pr["tables"][k], ", "), " |"); end
    w()
    w("Le misure richieste: λ, L2, quota non sostenuta (`unsupported_share`) e scarto dal consumo previsto (`gap_from_forecast`) per gruppo in `consumo` ed `esiti`; ",
      "investimento, ore e capacità lasciata in `settori` e `aggregati`; attribuzione in `attribuzione`; valutatore nelle quattro tavole `valutatore_*`; ",
      "tempi di risoluzione nella colonna `seconds` di `certificazioni` e nel registro.")
    w()
    w("## 5. Impronte registrate nella preregistrazione")
    w()
    w("| Voce | Valore |"); w("|---|---|")
    w("| Commit del codice | `$(fp["code_commit"])` |"); w("| Manifest.toml | `$(fp["manifest_toml_sha256"])` |")
    w("| HiGHS | $(fp["highs_runtime"]) (HiGHS.jl $(fp["highs_jl"]), HiGHS_jll $(fp["highs_jll"])); Julia $(fp["julia"]) |")
    w("| Contratto | `$(fp["contract_sha256"])` |"); w("| Nota n. 1 | `$(fp["note_sha256"])` |")
    for (f, h) in sort(collect(fp["phase_manifests"])); w("| `$f` | `$h` |"); end
    w("| Configurazioni | $(length(fp["configs"])) file: ", join(["`$f`" for f in sort(collect(keys(fp["configs"])))], ", "), " |")
    w("| Codice | $(length(fp["code"])) file (`Project.toml`, `Manifest.toml`, `src/`, `scripts/`; prove escluse) |")
    w()
    w("All'avvio l'esecutore verifica, dopo l'autorizzazione, ogni impronta contro il repository e la versione di HiGHS caricata; una differenza lo ferma.")
    w()
    w("## 6. Controlli e prova senza risoluzione")
    w()
    w("| Controllo | Esito | Dettaglio |"); w("|---|---|---|")
    for c in C; w("| $(c["check"]) | $(c["passed"] == "true" ? "superato" : "**NON superato**") | $(c["detail"]) |"); end
    w()
    w("## 7. Codice")
    w()
    w("- `src/pp3_f6.jl` (nuovo): esecutore della F6 (autorizzazione come prima istruzione, guardiano di ogni risoluzione con registro persistente, prova ponte, ",
      "catene, confronto fra unità, pilota, campione dei duali, ottimi multipli, stati, inversioni, valutatore, tavole).")
    w("- `src/pp3_engine.jl` (modificato, dichiarato): `pp3_optimize!` con il ramo `:f6` (guardiano della F6, errori e tempi nel registro); `pp3_level!` e ",
      "`pp3_lex!` con l'argomento `transform` per i casi (a) e (b) del pilota e il rifiuto registrato anche nella F6. Il comportamento del giocattolo e del rifiuto sui dati reali è invariato.")
    w("- `src/pp3_f5.jl`, `src/pp3_f5_receipt.jl`, `scripts/build_pp3_f5.jl`, `scripts/run_pp3_f6.jl`, `config/pp3/f6_preregistrazione.toml`, `test/runtests_pp3_f5.jl` (nuovi); `src/S32PP2.jl`, `test/runtests.jl` (inclusioni).")
    w("- L'esecutore non è stato provato con risoluzioni (la F5 non ne ha): le sue funzioni di livello sono quelle della F3, provate sul giocattolo.")
    w()
    w("## 8. File")
    w()
    w("- `$(PP3_PREREG)` (sigillata), `$(PP3_AUTH)` (bozza, `approvata = false`).")
    w("- `data/pp3/f5/`: ", join(["`$f`" for f in files], ", "), ".")
    w("- `receipts/PP3/F5/`: `manifest_F5.toml`, `impronte_F5.csv`, questa ricevuta.")
    w()
    w("In attesa di approvazione del committente. Nessun tag; la F6 parte solo con l'autorizzazione approvata.")
    write(joinpath(rdir, "ricevuta_F5.md"), String(take!(io)))
    return m
end
