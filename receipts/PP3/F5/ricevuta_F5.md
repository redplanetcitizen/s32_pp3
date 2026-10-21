# Ricevuta della fase F5 — preregistrazione e autorizzazione della F6 (contratto S32-PP3)

**Stato: approvata dal committente il 21/10/2026 (sezione «Approvazione»); tag `s32-pp3-F5`. L'autorizzazione della F6 resta `approvata = false`.** Nessuna risoluzione. Costruita dal commit `dc4d461495a5`.

**Impronta della preregistrazione** (`config/pp3/f6_preregistrazione.toml`, sigillata): `64f5757d26bdc52ca96f86c2b73d97b7414af66460225f2576fb6a8831dc74c7`.

L'autorizzazione `config/pp3/f6_autorizzazione.toml` cita questa impronta e il commit del codice, con `approvata = false`. La imposta a `true` solo il committente, approvando la F5; altrimenti la F6 si rifiuta di partire.

## 1. Esecuzioni preregistrate

Elenco completo in fondo a `config/pp3/f6_preregistrazione.toml` (sezioni `[[run]]`, sotto la riga di sigillo) e in `data/pp3/f5/esecuzioni_preregistrate.csv`: per ogni esecuzione identificativo, gruppo, configurazione, origine, livello o round, unità, massimo di risoluzioni (1) e dipendenza.

| Gruppo | Massimo preregistrato | Budget | Composizione |
|---|---|---|---|
| prova_ponte | 10 | 10 | 5 origini × L1, L2 |
| catene | 300 | 320 | C0: 5 origini × 4 (L1, L2, L3, L4 di PP2); C1–C3 e varianti: 7 × 5 origini × 8 (L1, L2, L3r1–L3r5, L4) |
| confronto_unita | 4 | 4 | C2 e C3 × 2017, 2018 × L1 in milioni |
| pilota | 34 | 34 | 2017, 2018 × [(r) 8 + (a) 1 + (b) 8] |
| campione_duali | 12 | 12 | 3 parametri × L1, L2 × 2017, 2018 |
| ottimi_multipli | 20 | 20 | 5 settori × minimo e massimo × 2017, 2018 |
| totale | 380 | 400 |  |

**Da approvare — catena C0.** L'istruzione 1 conta le catene «× fino a 8» = 320. La catena C0 usa il L3 e il L4 di PP2 (decisione della F3, «C0 usa il L3 e il L4 di PP2; da C1 in poi il L3 lessicografico»): per ogni origine al più 4 risoluzioni, quindi 20 in tutto invece di 40. Il massimo preregistrato delle catene è 300 su 320 e il totale 380 su 400; le 20 risoluzioni non usate da C0 non si riallocano. Applico l'istruzione come limite massimo («fino a 8»), senza aggiungere round a C0.

## 2. Ordine e dipendenze

Ordine: prova_ponte → C0 → C1 → C2 → C3 → C2_w1 → C3_w1 → C2_dFhalf → C3_dFhalf → confronto_unita → pilota → campione_duali → ottimi_multipli.
- La prova ponte va per prima: si eseguono le 5 origini, L1 e L2; se una non è superata o non certificata, la F6 si ferma e le altre esecuzioni restano non eseguite.
- Ogni catena va per origine crescente; C0 prima di C1. Il L1 di un'origine dopo il 2014 dipende dall'ultimo livello eseguito e certificato dell'origine precedente.
- Ogni livello dipende dal precedente; il round k del L3 dal round k − 1; il L4 dall'ultimo round eseguito. I round e il L4 non necessari (regola d'arresto) non consumano e non si riallocano.
- Confronto fra unità: dal L1 della catena della stessa configurazione e origine. Pilota: dalla catena C2 completa all'origine ((a) dal L1 di (r)). Campione dei duali: dal livello di base di C2 all'origine. Ottimi multipli: dalla catena C2 completa all'origine.
- Se un'origine non dà un ottimo certificato, le origini successive e le esecuzioni che ne dipendono sono `non_valutabile_per_dipendenza` e non consumano.

## 3. Regole fissate

- Risolutore R3: `dual_feasibility_tolerance = 1.0e-9`, `ipm_optimality_tolerance = 1.0e-8`, `presolve = off`, `primal_feasibility_tolerance = 1.0e-9`, `random_seed = 0`, `run_crossover = on`, `solver = ipx`, `threads = 1`; 60.0 s; un tentativo.
- Soglie di certificazione: residui scalati, gap e complementarità ≤ 1.0e-7; inammissibilità con certificato di Farkas verificato, altrimenti «fallimento numerico» (IPX non lo restituisce, limite approvato in F3).
- Tolleranze relative: prova ponte 1.0e-6, confronto fra unità 1.0e-6, pilota (a) 1.0e-6.
- Controllo dei limiti di HiGHS 1.15.1 prima di ogni risoluzione: un modello rifiutato conta come consumato; archivio per esito (rifiutato, ottimo, inammissibile, altro) con i campi mancanti segnati.
- Le sezioni dei limiti, delle tolleranze, del L3, della scala, delle unità, delle origini, delle configurazioni, di I^exo e del pilota sono uguali a `config/pp3/f3.toml` approvato (controlli in sezione 6).
- Letture preregistrate (§7): C0 -> C1 misura insieme le due correzioni, che non si separano; C1 -> C2 e C1 -> C3 misurano la capacita in tutti i settori nei due estremi; C2 e C3 si presentano come intervallo, non come scelta.
- Formulazioni (nota n. 1, §7): C0 e «PP2 con il nuovo risolutore», non «PP2 riprodotta»; f^exo fermo e L3 sono «candidati a spiegare» il taglio del 2018-2019; C0 -> C1 ne misura solo l'effetto congiunto; C2 e C3 sono «due scenari estremi di misura»; le inversioni fra C2 e C3, per origine o per settore, si registrano; il pilota (b) e uno «scenario di valutazione a prezzi differenziati», non un cambio di unita; la differenza da (r) non ha una lettura causale.

**Applicazioni dichiarate** (nessuna aggiunge esecuzioni o misure; da approvare con la F5):
- *Campione dei duali.* I 3 parametri e le 2 origini della F5 di PP2 (C_apertura, x_fix_ridotto, B_est; 2017 e 2018), livelli L1 e L2. Il settore si sceglie fra J\* e J°: per C_apertura di J° la sensibilità somma le righe V3o e V5o del primo anno (forma canonica approvata in F3); per x_fix_ridotto le righe V6 e V6o.
- *Ottimi multipli.* Come la F5 di PP2 (5 settori con J maggiore, minimo e massimo, 2017 e 2018), fra i settori con investimento endogeno (J\* e i gruppi privati di J°). Ancoraggi: L1, L2, le righe fissate nei round del L3 e il L4 entro ε; se il L4 non si esegue, tutte le righe del L3 sono fissate e conservano il loro valore entro ε.
- *Pilota.* Le esecuzioni di (r) e (b) dipendono dalla catena C2 completa all'origine, da cui prendono la capacità d'apertura; (a) dal L1 di (r), con cui si confronta.
- *Inversioni fra C2 e C3* (nota n. 1, §7): per origine λ, per gruppo il consumo pianificato del primo anno; inversione se la variante ampia dà meno della prudente oltre 10⁻⁶ relativo; coppie C2/C3, C2_w1/C3_w1, C2_dFhalf/C3_dFhalf.
- *Valutatore, investimento di J°.* Diviso in E e S con le quote osservate dei Fixed Assets dell'anno d'origine (per J\* le quote della F2 di PP2); GOV e HSG con I^exo, esogeno.

## 4. Tavole e misure del rapporto

Solo queste tavole, con queste colonne (sezione `[tables]`); nessuna misura si aggiunge dopo i risultati. Milioni di dollari ai prezzi dell'origine e milioni di ore; valutatore a prezzi 2017.

| Tavola | Colonne |
|---|---|
| `esiti` | configuration, origin, outcome, complete, lambda, unsupported_share, L2_objective, l3_rounds, l3_stop, L4 |
| `certificazioni` | group, configuration, origin, run_id, level, round, outcome, status, certified, objective, primal_residual_scaled, dual_residual_scaled, relative_gap, complementarity_scaled, primal_residual_original, primal_row_max, dual_column_max, max_abs_ax_minus_solver_activity, seconds, rows, columns, nonzeros, min_abs, max_abs, out_of_limits |
| `prime10` | run_id, kind, rank, name, family, value_scaled, value_original |
| `stato_esecuzioni` | run_id, group, configuration, origin, level, status, detail |
| `consumo` | configuration, origin, year, s32, c_households, chat_households, c_government, chat_government, gap_from_forecast_households, gap_from_forecast_government, lambda, unsupported_share |
| `settori` | configuration, origin, year, s32, set, x, hours_million, A, F, J, I_exo, C_next, capacity_left_terminal, terminal_requirement |
| `aggregati` | configuration, origin, year, level, lambda, unsupported_share, L2_objective, hours_million, H_million, hours_over_H, investment_total, imports_total, B_est |
| `attribuzione` | configuration, origin, level, family, label, parameter, S, G, slack, shadow, class |
| `round_L3` | configuration, origin, round, s, free_before, fixed_now, free_after, ymax, stop, s_star_round1, s0_round1, class_round1 |
| `prova_ponte` | origin, lambda, lambda_PP2, lambda_relative_difference, L2, L2_PP2, L2_relative_difference, result |
| `confronto_unita` | configuration, origin, lambda_billions, lambda_millions, relative_difference, result |
| `pilota_esiti` | origin, case, outcome, complete, lambda, L2_objective, l3_rounds, l3_stop, L4 |
| `pilota_a` | origin, lambda_r, lambda_a, relative_difference, result |
| `pilota_b` | origin, closing_gap_TWh, lambda_r, lambda_b, lambda_difference |
| `pilota_b_piano` | origin, year, s32, x_r, x_b, x_difference, c_r, c_b, c_difference, J_r, J_b, J_difference, x_ELE_TWh_b |
| `campione_duali` | run_id, origin, level, parameter, sector, S, S_times_theta, z_base, z_perturbed, dz, result, status |
| `ottimi_multipli` | origin, rank, sector, J_base, J_min, J_max, width, width_over_J, flag, statuses |
| `inversioni_C2_C3` | pair, origin, measure, s32, value_prudente, value_ampia, inversion |
| `valutatore_produzione` | configuration, origin, year, s32, planned_2017_prices, observed_2017_prices, ratio, difference |
| `valutatore_capacita_J0` | configuration, variant, origin, year_end, s32, C_plan_prices_tau_plus_1, C_reference_F2, ratio, difference |
| `valutatore_investimento` | configuration, origin, year, s32, planned_2017_prices, observed_2017_prices, ratio, difference |
| `valutatore_C0_PP2` | origin, year, s32, quantity, C0_PP3, central_PP2, difference |

Le misure richieste: λ, L2, quota non sostenuta (`unsupported_share`) e scarto dal consumo previsto (`gap_from_forecast`) per gruppo in `consumo` ed `esiti`; investimento, ore e capacità lasciata in `settori` e `aggregati`; attribuzione in `attribuzione`; valutatore nelle quattro tavole `valutatore_*`; tempi di risoluzione nella colonna `seconds` di `certificazioni` e nel registro.

## 5. Impronte registrate nella preregistrazione

| Voce | Valore |
|---|---|
| Commit del codice | `dc4d461495a5e2ce38fc1f3c5211e66a716b1b01` |
| Manifest.toml | `40569d32cb0874350c4997206ef15525cc9e8ca7ab1f8db144834371b594319d` |
| HiGHS | 1.15.1 (HiGHS.jl 1.26.0, HiGHS_jll 1.15.1+3); Julia 1.12.7 |
| Contratto | `1a2a8f93fc939027fba1061eacb1e90a5e7f0f359a6585fcd654fb454a09f9e6` |
| Nota n. 1 | `d686e79f244109dc705453c90895641fbb24ee6a716da55684651470cb600761` |
| `receipts/PP3/F0/manifest_F0.toml` | `6e39923b05f4d261e538eac37d13b7c44202ff4ab8ecd95091bb271ee19ab54e` |
| `receipts/PP3/F1/manifest_F1.toml` | `f71cc97fe2dcba1bf658b57673378c0c147070df1d32753d0a350ae37972a570` |
| `receipts/PP3/F2/manifest_F2.toml` | `fa637d59febf66e6a689624ab1261c263b76a6ccd525899b40744a360314ce2a` |
| `receipts/PP3/F3/manifest_F3.toml` | `8a725504aad833102e48b8ce68ae53e47a740a3e60b3ac5b0d356448d2e2cd18` |
| `receipts/PP3/F4/manifest_F4.toml` | `4f39efbfcd563c5f21d1b8472bca5baa3bf99899ce5f817ffe3dc5b011f3e728` |
| Configurazioni | 15 file: `config/f0.toml`, `config/f2.toml`, `config/pp3/f0.toml`, `config/pp3/f1.toml`, `config/pp3/f2.toml`, `config/pp3/f3.toml`, `config/pp3/f3_toy.toml`, `config/pp3/f4.toml`, `config/pp3/mappatura_fa.toml`, `config/pp3/schede/E1.toml`, `config/pp3/schede/L-PP3-F0-HSG.toml`, `config/pp3/schede/L-PP3-F0-ORE.toml`, `config/pp3/schede/L-PP3-F1-DEFL.toml`, `config/s32_classification.toml`, `config/sources.toml` |
| Codice | 92 file (`Project.toml`, `Manifest.toml`, `src/`, `scripts/`; prove escluse) |

All'avvio l'esecutore verifica, dopo l'autorizzazione, ogni impronta contro il repository e la versione di HiGHS caricata; una differenza lo ferma.

## 6. Controlli e prova senza risoluzione

| Controllo | Esito | Dettaglio |
|---|---|---|
| manifest delle fasi F0-F4 verificati contro le loro uscite | superato | receipts/PP3/F0/manifest_F0.toml, receipts/PP3/F1/manifest_F1.toml, receipts/PP3/F2/manifest_F2.toml, receipts/PP3/F3/manifest_F3.toml, receipts/PP3/F4/manifest_F4.toml |
| sezione [limits] uguale a config/pp3/f3.toml approvato | superato |  |
| sezione [tolerances] uguale a config/pp3/f3.toml approvato | superato |  |
| sezione [lex] uguale a config/pp3/f3.toml approvato | superato |  |
| sezione [scale] uguale a config/pp3/f3.toml approvato | superato |  |
| sezione [units] uguale a config/pp3/f3.toml approvato | superato |  |
| sezione [origins] uguale a config/pp3/f3.toml approvato | superato |  |
| sezione [configuration] uguale a config/pp3/f3.toml approvato | superato |  |
| sezione [iexo] uguale a config/pp3/f3.toml approvato | superato |  |
| sezione [pilot] uguale a config/pp3/f3.toml approvato | superato |  |
| sezione [real_data] uguale a config/pp3/f3.toml approvato | superato |  |
| risolutore R3 uguale a config/pp3/f3.toml (opzioni e limite di tempo); un tentativo | superato |  |
| tavole del rapporto: ogni tavola dell'esecutore e nella preregistrazione | superato | aggregati, attribuzione, campione_duali, certificazioni, confronto_unita, consumo, esiti, inversioni_C2_C3, ottimi_multipli, pilota_a, pilota_b, pilota_b_piano, pilota_esiti, prime10, prova_ponte, round_L3, settori, stato_esecuzioni, valutatore_C0_PP2, valutatore_capacita_J0, valutatore_investimento, valutatore_produzione |
| tavole del rapporto: colonne della preregistrazione uguali alle righe scritte dall'esecutore | superato |  |
| budget: prova_ponte preregistrate 10 <= 10 | superato |  |
| budget: catene preregistrate 300 <= 320 | superato |  |
| budget: confronto_unita preregistrate 4 <= 4 | superato |  |
| budget: pilota preregistrate 34 <= 34 | superato |  |
| budget: campione_duali preregistrate 12 <= 12 | superato |  |
| budget: ottimi_multipli preregistrate 20 <= 20 | superato |  |
| budget: totale preregistrate 380 <= 400 | superato |  |
| dipendenze: ognuna precede l'esecuzione che ne dipende | superato | 380 esecuzioni |
| ordine: la prova ponte va per prima | superato |  |
| ordine: la catena C0 prima della catena C1 | superato |  |
| ordine: confronto fra unita, pilota, campione dei duali e ottimi multipli dopo le catene | superato |  |
| identificativi delle esecuzioni unici | superato |  |
| preregistrazione sigillata: regole invariate, elenco e impronte leggibili | superato |  |
| impronte del sigillo verificate contro il repository e il risolutore | superato | HiGHS 1.15.1 (HiGHS.jl 1.26.0, HiGHS_jll 1.15.1+3); 92 file di codice; 15 configurazioni |
| con approvata = false l'esecutore della F6 si ferma prima di costruire il primo modello | superato | messaggio: «F6 non autorizzata: approvata = false in config/pp3/f6_autorizzazione.toml; nessun modello costruito»; prima istruzione di run_pp3_f6: controllo dell'autorizzazione; nessuna tavola e nessun registro della F6 |

## 7. Codice

- `src/pp3_f6.jl` (nuovo): esecutore della F6 (autorizzazione come prima istruzione, guardiano di ogni risoluzione con registro persistente, prova ponte, catene, confronto fra unità, pilota, campione dei duali, ottimi multipli, stati, inversioni, valutatore, tavole).
- `src/pp3_engine.jl` (modificato, dichiarato): `pp3_optimize!` con il ramo `:f6` (guardiano della F6, errori e tempi nel registro); `pp3_level!` e `pp3_lex!` con l'argomento `transform` per i casi (a) e (b) del pilota e il rifiuto registrato anche nella F6. Il comportamento del giocattolo e del rifiuto sui dati reali è invariato.
- `src/pp3_f5.jl`, `src/pp3_f5_receipt.jl`, `scripts/build_pp3_f5.jl`, `scripts/run_pp3_f6.jl`, `config/pp3/f6_preregistrazione.toml`, `test/runtests_pp3_f5.jl` (nuovi); `src/S32PP2.jl`, `test/runtests.jl` (inclusioni).
- L'esecutore non è stato provato con risoluzioni (la F5 non ne ha): le sue funzioni di livello sono quelle della F3, provate sul giocattolo.

## 8. File

- `config/pp3/f6_preregistrazione.toml` (sigillata), `config/pp3/f6_autorizzazione.toml` (bozza, `approvata = false`).
- `data/pp3/f5/`: `budget.csv`, `controlli.csv`, `esecuzioni_preregistrate.csv`, `impronte_preregistrate.csv`.
- `receipts/PP3/F5/`: `manifest_F5.toml`, `impronte_F5.csv`, questa ricevuta.

Consegnata in attesa di approvazione; approvazione in fondo. La F6 parte solo con l'autorizzazione approvata.

## Nota sulle esecuzioni della build

La build della F5 è partita quattro volte; nessuna ha eseguito risoluzioni. Dopo ogni interruzione ho ripristinato lo stato committato (preregistrazione non sigillata, nessuna autorizzazione, nessuna uscita), corretto il codice, committato e rieseguito:
- `fca29f6`: errore nel controllo della prima istruzione dell'esecutore (fine riga del file); corretto in `baf715d`.
- `baf715d`: errore nella scrittura della ricevuta (ordinamento delle opzioni del risolutore); corretto in `0bc51a5`.
- `0bc51a5`: build completa, ma la prova di terminologia di `Pkg.test()` ha rifiutato la preregistrazione, che citava la parola esclusa dal §0 per dire che non si usa; riformulata in `dc4d461`.
- `dc4d461`: build consegnata, impronta della preregistrazione `64f5757d26bdc52ca96f86c2b73d97b7414af66460225f2576fb6a8831dc74c7`.

Esito di `Pkg.test()` su questa build: superate tutte le prove tranne le 2 ereditate della F3 di S32-PP2 (`test/runtests_f3.jl`, righe 77 e 78); S32-PP3 F5 17 su 17.

## Approvazione (21/10/2026)

La ricevuta F5 (codice `dc4d461`, uscite `c6eeb1b`, preregistrazione `64f5757d…74c7`) è approvata dal committente; testo alla lettera in `receipts/PP3/F5/approvazione_F5.toml`.

- **Approvate:** la lettura su C0 (4 risoluzioni per origine, 380 in totale, le 20 non usate non si riallocano); le cinque applicazioni dichiarate (campione dei duali, ottimi multipli, pilota, inversioni fra C2 e C3, valutatore); la modifica dichiarata del codice della F3 (guardiano e argomento `transform`).
- **Regola di scelta dei settori** del campione dei duali e degli ottimi multipli (regola di PP2 applicata a J\* e J°): è già scritta nella preregistrazione sigillata, `config/pp3/f6_preregistrazione.toml`, righe 199–201 e 213–214; la preregistrazione non cambia.
- `config/pp3/f6_autorizzazione.toml` resta `approvata = false`.
- **Prova dell'esecutore della F6 sul giocattolo** (decisione del committente fuori dalle fasi scritte, scostamento dichiarato): al più 31 risoluzioni; ricevuta a parte in `receipts/PP3/F5_prova/`.

Approvata dal committente il 21/10/2026; tag `s32-pp3-F5`. La F6 si autorizza con una riga separata.
