# Ricevuta della fase U1 — codice e prove senza solve (linea S32-PP3-U)

**Stato: consegnata, in attesa di approvazione; nessun tag.** Nessuna ottimizzazione. Costruita dal commit `ee58c50841ac` sul ramo `s32-pp3-u`, a partire da `s32-pp3-F6` (`ef89bf8`). Contratto `contract/S32_PP3_U_Contratto.md` (SHA-256 `8bf5679a`), approvato come U0 il 29/11/2026 (`receipts/PP3U/U0/approvazione_U0.toml`). U2 e U3 richiedono ciascuna un'approvazione scritta (par. 6).

## 1. Cosa contiene la U1

- **Inventario** dei punti di accesso a "prudente"/"ampia", compilato prima di modificare e integrato prima dell'approvazione: `receipts/PP3U/U1/inventario_varianti.md` (28 punti: 7 modificati, 6 generici, 14 solo PP3, gli altri senza accesso).
- **Codice** (par. 3): in `src/pp3_f2.jl` u_τ(s) = 1 − s(1 − u^G17_τ) (`u_share`) al posto di `u_of` (riga 123); variante del terminale dalla configurazione al posto della riga 297; capacità, (κ, d) e G_k di J° passano da funzioni comuni (`j0_capacity`, `kappa_d_pair`, `gk_j0`). In `src/pp3_assemble.jl` il terminale si filtra anche per variante quando la tavola ha la colonna `variant`. Modulo `src/pp3u.jl`: tavole di J° per ogni s della griglia, prove d'identità, contesto dell'assemblaggio senza archivio BEA.
- **Tavole di J° per s** (`data/pp3u/f2/`), griglia s ∈ {0.0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1.0}: capacità e (κ, d) dei 21 gruppi, terminale dell'insieme f^exo C2/C3 con un blocco per variante, u per origine. Si ricalcola solo ciò che dipende da u; π, fattori di Fisher, UTL, x_exo, x_cons e G_k di J\* si leggono dalla F2 approvata di PP3 (manifest verificato), L, D e quote d'importazione dai file di S32-PP2 nel repository (impronte di `input_PP2.csv` verificate).

## 2. Identità delle tavole F2 (par. 4, tolleranza 10⁻¹² relativa)

Ogni campo numerico della tavola U alla variante indicata contro la stessa riga di PP3; ogni campo di testo uguale. Prova ripetuta sulle tavole come scritte e rilette.

| Prova | Tavola | s | Variante PP3 | Righe U / PP3 | Campi numerici | Scarto relativo massimo | Esito |
|---|---|---|---|---|---|---|---|
| in memoria | `capacita_J0` | 0 | prudente (C2) | 105 / 105 | 536 | 0.0 | superata |
| in memoria | `kappa_d_J0` | 0 | prudente (C2) | 105 / 105 | 735 | 0.0 | superata |
| in memoria | `terminale_parti` | 0 | prudente (C2) | 10880 / 10880 | 21760 | 4.28e-16 | superata |
| in memoria | `capacita_J0` | 1 | ampia (C3) | 105 / 105 | 536 | 0.0 | superata |
| in memoria | `kappa_d_J0` | 1 | ampia (C3) | 105 / 105 | 735 | 0.0 | superata |
| in memoria | `terminale_parti` | 1 | ampia (C3) | 10880 / 10880 | 21760 | 4.12e-16 | superata |
| rilette | `capacita_J0` | 0 | prudente (C2) | 105 / 105 | 536 | 0.0 | superata |
| rilette | `kappa_d_J0` | 0 | prudente (C2) | 105 / 105 | 735 | 0.0 | superata |
| rilette | `terminale_parti` | 0 | prudente (C2) | 10880 / 10880 | 21760 | 4.28e-16 | superata |
| rilette | `capacita_J0` | 1 | ampia (C3) | 105 / 105 | 536 | 0.0 | superata |
| rilette | `kappa_d_J0` | 1 | ampia (C3) | 105 / 105 | 735 | 0.0 | superata |
| rilette | `terminale_parti` | 1 | ampia (C3) | 10880 / 10880 | 21760 | 4.12e-16 | superata |

## 3. Identità delle istanze assemblate (nessuna solve)

A ogni origine 2014–2018, istanza U a s = 0 contro C2 e a s = 1 contro C3, con le aperture sostitutive dell'inventario della F6 di PP3 (catena centrale di PP2 per J\*, capacità di riferimento F2 della variante per J°; aperture 2014 alla prima origine): tutti i campi di `PP3Instance`, della `WindowInstance` di base (tranne etichetta e provenienza) e delle opzioni. **460 confronti su 460 superati**, scarto relativo massimo 2.16e-16. Dettaglio in `identita_istanze.csv`. Con istanze identiche e la stessa capacità trasferita, la catena a s = 0 e s = 1 è quella di C2 e C3: la prova ponte della U3 (λ e L2 entro 10⁻⁶ contro le tavole F6) verificherà il risolutore e la catena, non i dati.

**Nessuna risoluzione sui dati reali.** Il codice della U1 non chiama il risolutore (`optimize!`, `pp3_level!`, `pp3_lex!`); l'assemblaggio costruisce le istanze, non i modelli. Verifica d'esecuzione: `scripts/verifica_nessuna_solve_u1.jl` ripete l'intero percorso di calcolo (ingressi, tavole, identità F2, identità delle istanze) con `JuMP.optimize!` e `HiGHS.Highs_run` sostituiti da un errore, dopo aver provato che il blocco intercetta una solve; esito: zero chiamate. Nessun registro d'esecuzione né archivio di modelli è stato scritto.

## 4. u per origine e capacità

| Origine | u^G17 (B50001) | u a s = 0.0 | u a s = 0.2 | u a s = 0.5 | u a s = 0.8 | u a s = 1.0 |
|---|---|---|---|---|---|---|
| 2014 | 0.78637 | 1.0 | 0.95727 | 0.89318 | 0.8291 | 0.78637 |
| 2015 | 0.77119 | 1.0 | 0.95424 | 0.88559 | 0.81695 | 0.77119 |
| 2016 | 0.7543 | 1.0 | 0.95086 | 0.87715 | 0.80344 | 0.7543 |
| 2017 | 0.7639 | 1.0 | 0.95278 | 0.88195 | 0.81112 | 0.7639 |
| 2018 | 0.79233 | 1.0 | 0.95847 | 0.89616 | 0.83386 | 0.79233 |

Somma della capacità di riferimento dei 20 gruppi (milioni), per meccanica crescente in s (x/u): 2014: 2.74095e7 a s = 0, 3.48557e7 a s = 1; 2015: 2.8307e7 a s = 0, 3.67057e7 a s = 1; 2016: 2.92106e7 a s = 0, 3.87256e7 a s = 1; 2017: 3.05386e7 a s = 0, 3.99774e7 a s = 1; 2018: 3.2291e7 a s = 0, 4.07547e7 a s = 1.

**Dominio** (nota n. 1 di PP3, par. 3): κ > 0 e 0 ≤ d < 1 per tutti i gruppi, origini e valori di s; capacità positive; nessuna scheda P3.

## 5. Scostamenti dichiarati

1. **Repository.** Il contratto propone `motore_piano\s32_pp3_u`. Il committente ha pubblicato il repository come `redplanetcitizen/s32_pp3`; la linea U lavora sul ramo `s32-pp3-u`, con `main` e i tag di PP3 invariati.
2. **F2 di PP3 non rieseguita.** `scripts/build_pp3_f2.jl` richiede `../s32_pp2`, `../s32_pp3_preliminari` e l'archivio BEA, assenti qui; le sue righe 123 e 297 sono modificate come prescritto ma non eseguite. L'identità è verificata sulle parti che dipendono da u, con le stesse funzioni.
3. **Portabilità.** `verify_outputs` (`src/f1_build.jl`) normalizza `\` in `/` nei percorsi dei manifest di PP2 scritti su Windows; nessun valore cambia.
4. **Ambiente.** Julia 1.12.7 e i pacchetti di `Manifest.toml` (invariato), su Linux.

## 6. Per la U2 (non eseguito)

Il driver delle catene U (prova ponte contro le tavole F6, 11 catene di al più 40 risoluzioni, tavole d'uscita del par. 5) è il prossimo lavoro di codice; la preregistrazione U2 ne fisserà le impronte insieme alle configurazioni `U_s0.0` … `U_s1.0` scritte per esteso.

## 7. Riproduzione

`julia --project=. scripts/build_pp3u_u1.jl` (richiede albero pulito), poi `julia --project=. test/runtests_pp3u_u1.jl`. Impronte in `impronte_U1.csv`.
