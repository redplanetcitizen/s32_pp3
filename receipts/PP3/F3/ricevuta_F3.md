# Ricevuta della fase F3 — codice e prove (contratto S32-PP3)

**Stato: approvata dal committente il 21/10/2026 (sezione «Approvazione»); tag `s32-pp3-F3`.** Nessuna risoluzione sui dati reali: il guardiano le rifiuta finché la F6 non è autorizzata (prova in sezione 4). Risoluzioni del giocattolo: **9 su 40**, una sola esecuzione, registro `receipts/PP3/F3/registro_risoluzioni_giocattolo_F3.csv`. Costruita dal commit `93ca89c6b8b7`.

## 1. Decisioni del committente (21/10/2026)

1. **I^exo di GOV**: previsione F1 dell'investimento pubblico sommata sui prodotti, per la quota E+S (colonne S ed E di F06, F07, F10 sul totale delle nove) dell'anno d'origine; la componente intera resta in f^exo come domanda. **HSG**: previsione F1 di F02R sommata sui prodotti. Nell'anno t della finestra l'orizzonte t della F1. Valori in `iexo_GOV_HSG.csv`.
2. **Valutatore a prezzi 2017**: produzione con l'indice della produzione lorda dei codici Summary, Fisher con i pesi della decisione 1 della F2; investimento con il prezzo implicito dei Fixed Assets per gruppo e tipo (valore corrente / indice di quantità), per osservato e pianificato. Le tavole 3.8E, 3.8S, 5.8 e 7.6 sono nell'archivio: nessuna scheda.
3. **Pilota, componenti aggregate**: investimento pubblico e consumo pubblico (F06C, F07C, F10C) divisi con la quota delle celle Detail sommate sulle loro colonne.
4. **Inventario della F6 senza risoluzione** con valori sostitutivi dichiarati: J\* dalla catena centrale di PP2; J° dalla capacità di riferimento della F2 della variante; ancoraggi λ, L2 (e s del L3 per il L4) dai valori centrali di PP2. Il controllo infinite_bound sui termini noti è indicativo.
5. **Milioni** nel confronto fra unità: divisore 1, righe V9 non normalizzate (come la T2 e la prova di scala di PP2).
6. **Attribuzione della capacità**: forma canonica di PP2, S = y · ∂rhs/∂θ.

**Note di applicazione** (nessuna cambia una decisione):
- *Decisione 6.* Nel modello C_j di J° entra in due righe del primo anno: la capacità, x ≤ ū C, e la dinamica, con termine noto (1 − d) C + I^exo/κ. La forma canonica somma le due, S = y₁ · ū C_j + y₂ · (1 − d) C_j, perché S sia la derivata intera come per la riga V3a di J\* in PP2. Il primo termine è y · C_j per i 20 gruppi con ū = 1 e y · ū · C_j per UTL; il giocattolo TJ2 lo verifica contro una perturbazione (sezione 5).
- *Valutatore, produzione osservata.* La regola P2 di PP2 non risolve una cella della tavola import Summary 2019 (riga 42); la produzione per industria non ne ha bisogno. Si calcola dalle righe Make con la regola di divisione della F2 (la costruzione di `tech.x`): coincide con x della F2 di PP2 nel 2015–2018 (sezione 4) e vale anche per il 2019.

## 2. Modifiche al codice

Codice nuovo, committato prima dell'esecuzione (commit `93ca89c6b8b7`):
- `src/pp3_model.jl`: modello di finestra di PP3. J° con x ≤ ū C e C' = (1 − d) C + J/κ + I^exo/κ (J = 0 per GOV e HSG, m = 0), f^exo per anno, V6 per J°, L3 max-min lessicografico troncato a cinque round (righe fissate se |yᵢ| / max_h |y_h| > 10⁻⁹, conservate entro ε), L4 sulle righe libere con i pesi rinormalizzati. Con J° vuoto e il L3 di PP2 scrive lo stesso modello di `build_window` (prova in sezione 4).
- `src/pp3_assemble.jl`: istanze per configurazione e origine (J\* da PP2; f^exo, terminale, J° dalla F1 e F2 di PP3; I^exo della decisione 1); passaggio della capacità fra origini con i fattori di Fisher di J\* e di J°; valori sostitutivi dell'inventario.
- `src/pp3_engine.jl`: controllo preventivo dei limiti di HiGHS 1.15.1, guardiano (giocattolo nel registro, dati reali rifiutati), risolutore R3, certificazione con a·x e differenza dalle attività del risolutore, tavola persistente con le prime 10 righe e colonne, archivio per esito, sequenza lessicografica, catena.
- `src/pp3_analysis.jl`: attribuzione della capacità di J°, istanze perturbate del campione dei duali, ottimi multipli con le righe fissate nei round del L3, informatività del primo round (regola s₀).
- `src/pp3_evaluator.jl`: valutatore esteso (produzione dei 32 gruppi, capacità di J° contro riferimento, investimento a prezzi 2017, C0 contro la catena centrale di PP2).
- `src/pp3_pilot.jl`: pilota a 33 gruppi (tavole con il codice 22 diviso, istanza (r), trasformazioni (a) e (b), scarto di chiusura).
- `src/pp3_f3.jl`, `src/pp3_f3_build.jl`, `src/pp3_f3_receipt.jl`, `scripts/build_pp3_f3.jl`, `config/pp3/f3.toml` (configurazioni C0–C3, varianti, risolutore, limiti), `config/pp3/f3_toy.toml`, `test/runtests_pp3_f3.jl`.
- Modificati: `src/S32PP2.jl` (inclusioni), `test/runtests.jl` (fase F3). Il codice di S32-PP2 e di S32-PP3-T non è cambiato.

## 3. Inventario dei modelli della F6 (senza risoluzione)

| Blocco | Modelli | Righe | Colonne | Coefficiente minimo | Coefficiente massimo | Modelli fuori limite |
|---|---|---|---|---|---|---|
| ponte | 10 | 463–464 | 487–487 | 2.694e-7| 563.2 | 0 |
| catena | 160 | 300–722 | 284–568 | 2.694e-7| 6120.0 | 0 |
| unita | 4 | 568–568 | 567–567 | 2.694e-7| 3.891e6 | 0 |
| pilota | 18 | 583–742 | 581–582 | 2.694e-7| 4691.0 | 0 |

Totale: 192 modelli: prova ponte 10 (C0 contro `t2_instance`, L1 e L2), catene 160 (8 configurazioni × 5 origini × L1–L4, il L3 al primo round), confronto fra unità 4 (milioni), pilota 18 (casi r, a, b). Nessun modello ha valori fuori dai limiti di HiGHS. Dettaglio in `inventario_modelli_F6.csv`, voci in `voci_fuori_limite.csv`. Valori sostitutivi della decisione 4 dove la catena reale userebbe i risultati delle origini precedenti (colonna `inputs`). Il controllo infinite_bound sui termini noti è indicativo. Il campione dei duali e gli ottimi multipli usano modelli della stessa forma delle catene.

## 4. Prove senza risoluzione sui dati reali

| Controllo | Esito | Dettaglio |
|---|---|---|
| inventario: modelli della F6 costruiti senza risoluzione | superato | 192 modelli; con valori fuori limite: 0 modelli, 0 voci |
| C0 uguale al modello di PP2 (righe, termini noti, limiti, obiettivo), ogni origine e livello | superato | 20 modelli, scarto relativo massimo 2.1133272624860187e-16 |
| terminale: (I - D B^d) x_hat = D (1 - s)(f + sostituzione + c), G = 0 per GOV e HSG, righe dell'istanza | superato | 30 casi, residuo relativo massimo 9.585464915604995e-15 |
| pilota: tavole a 33 gruppi riaggregate uguali a quelle di PP2 | superato | scarto massimo 7.275957614183426e-12 milioni |
| valutatore: produzione osservata dalle righe Make con la regola della F2, uguale a x della F2 di PP2 nel 2015-2018 | superato | scarto relativo massimo 2.112448237125089e-16; il 2019 dalla stessa regola (la tavola import 2019 non serve) |
| valutatore: confronti con se stessi (catena centrale di PP2, capacita di riferimento) a differenza zero | superato | 540 voci della catena, 168 capacita |
| valutatore: produzione dei 32 gruppi e investimento ai prezzi 2017 per le cinque origini | superato | produzione 160 righe (osservato mancante: 0), investimento 55 righe |
| guardiano: una catena sui dati reali e rifiutata prima di risolvere | superato |  |
| giocattolo: risultati contro le soluzioni a mano e verifiche | superato | 17 su 17; esecuzioni del giocattolo: 9 su 40 |

Pilota, scarto di chiusura del bilancio dell'elettricità nell'anno d'origine (TWh): 2017 -95.22 ai prezzi per settore, -0.02159 al prezzo unico; 2018 -158.7 ai prezzi per settore, -1.997 al prezzo unico.

## 5. Giocattolo

| Caso | Voce | Risultato | Atteso o a mano | Coincide |
|---|---|---|---|---|
| TJ1_J0_lex_due_round | L1 | 0.8 | 0.8 | sì |
| TJ1_J0_lex_due_round | L2 | 1.8 | 1.8 | sì |
| TJ1_J0_lex_due_round | L3r1 | 9.999999995e-8 | 1.0e-7 | sì |
| TJ1_J0_lex_due_round | L3r2 | 0.4000000574 | 0.4 | sì |
| TJ1_J0_lex_due_round | round | 2.0 | 2.0 | sì |
| TJ1_J0_lex_due_round | L4 | non_eseguito_nessuna_riga_libera | non_eseguito_nessuna_riga_libera | sì |
| TJ1_J0_lex_due_round | J0 | 3.999999659 | 4.0 | sì |
| TJ1_J0_lex_due_round | l3_stop | nessuna_riga_libera | nessuna_riga_libera | sì |
| TJ1_J0_lex_due_round | informativita_round_1 | non_informativo | registrata | sì |
| TJ2_J0_esogeno_due_anni | L1 | 0.8333333333 | 0.8333333333 | sì |
| TJ2_J0_esogeno_due_anni | L2 | 5.833333333 | 5.833333333 | sì |
| TJ2_J0_esogeno_due_anni | L1_pert_C_G | 0.834 | 0.834 | sì |
| TJ2_J0_esogeno_due_anni | S_previsto_per_theta_contro_dz | 0.0006666666667 | 0.0006666666667 | sì |
| T8_inammissibile | stato | inammissibile | inammissibile | sì |
| T8_inammissibile | certificato_di_Farkas_restituito | false | registrato | sì |
| T8_inammissibile | certificato_di_Farkas_valido | — | registrato | sì |
| TJ1_J0_lex_due_round_rifiuto | esito | rifiutato | rifiutato | sì |

Esecuzioni registrate: 9 su 40 (8 risoluzioni, 1 modello rifiutato dal controllo preventivo, che conta come esecuzione consumata).

Round del L3 in TJ1: round 1: s = 1.0e-7, fissate 1 su 3; round 2: s = 0.4, fissate 2 su 2.

Le 2 prove della F3 di S32-PP2 (`test/runtests_f3.jl`, righe 77 e 78) restano registrate come fallite.

## 6. Schede

Nessuna scheda aperta.

## 7. File

- `data/pp3/f3/`: `controlli.csv`, `giocattolo_certificazioni.csv`, `giocattolo_esiti.csv`, `giocattolo_prime10.csv`, `giocattolo_round_L3.csv`, `identita_C0_PP2.csv`, `identita_terminale.csv`, `iexo_GOV_HSG.csv`, `inventario_modelli_F6.csv`, `pilota_identita_tavole.csv`, `pilota_scarto_di_chiusura.csv`, `prezzi_investimento_2017.csv`, `prezzi_produzione_2017.csv`, `schede_aperte.csv`, `valutatore_prova_C0_contro_PP2.csv`, `valutatore_prova_capacita_J0.csv`, `valutatore_prova_investimento.csv`, `valutatore_prova_produzione.csv`, `voci_fuori_limite.csv`; `archivio_giocattolo/` (9 file).
- `receipts/PP3/F3/`: `manifest_F3.toml`, `impronte_F3.csv`, `registro_risoluzioni_giocattolo_F3.csv`, questa ricevuta.

Consegnata in attesa di approvazione; approvazione in fondo.

## Nota successiva alla costruzione

Alla prima esecuzione di `Pkg.test()` una prova di `test/runtests_pp3_f3.jl` (riga 15) dava errore per il nome della chiave delle configurazioni (`configurations` invece di `configuration`, come in `config/pp3/f3.toml`). Corretto il nome nella prova; nessun codice di `src/`, nessuna uscita e nessun parametro sono cambiati, e la build non è stata rieseguita (il registro del giocattolo resta di 9 esecuzioni). L'impronta di `test/runtests_pp3_f3.jl` nel manifesto è quella al momento della costruzione; la versione corretta è nel commit successivo. Esito di `Pkg.test()`: tutte le prove superate tranne le 2 ereditate della F3 di S32-PP2 (`test/runtests_f3.jl`, righe 77 e 78), registrate come fallite; S32-PP3 F3 21 su 21.

## Approvazione (21/10/2026)

La ricevuta F3 (codice `93ca89c`, risultati `ba865a4`, manifest `8a725504…cd18`) è approvata dal committente; testo alla lettera in `receipts/PP3/F3/approvazione_F3.toml`.

- **Limiti dichiarati per il rapporto finale:**
  1. IPX non restituisce il certificato di Farkas: «nella F6 ogni inammissibilità risulterà «fallimento numerico», come prevede il §8»;
  2. scarti di chiusura del bilancio dell'elettricità nel pilota: −95,2 TWh (2017) e −158,7 TWh (2018) a prezzi per settore, −0,02 e −2,0 TWh a prezzo unico; «lo scarto a prezzo unico del 2018 va spiegato nel rapporto della F6, senza modifiche al modello».
- **Scostamenti approvati:** produzione osservata del 2019 dalla tavola Make, solo per il valutatore; attribuzione della capacità di J° come somma delle righe di capacità e di dinamica del primo anno, nella forma canonica.
- **Prova corretta dopo la build** approvata: `test/runtests_pp3_f3.jl`, impronta nel manifest `5bc33a36…4521`, dopo la correzione `20458359…5c57` (commit `ba865a4`).

Dati e manifest invariati.

Approvata dal committente il 21/10/2026; tag `s32-pp3-F3`. La F4 richiede una nuova riga di approvazione.
