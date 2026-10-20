# Ricevuta della fase T1 — certificazione completa (contratto S32-PP3-T)

**Stato: consegnata, in attesa di approvazione; nessun tag.** Nessuna ottimizzazione su dati reali; 17 risoluzioni del giocattolo su 20 (17 preregistrate in `config/t1.toml`). Build dal commit `3335c8010683`; giocattolo eseguito una volta dal commit `dbc20b547f78`.

## 1. Repository

`motore_piano/s32_pp3` è una copia di `s32_pp2` al tag `s32-pp2-F6` (commit `9505ebf5203abb7bb99edc121351edf7df53fb65`), senza remoto; `s32_pp2` è rimasto in sola lettura e pulito. Le impronte dei 77 file di codice e configurazione d'origine sono in `config/origine_S32PP2.toml`; il contratto è in `contract/S32_PP3_T_Contratto.md` (SHA-256 `329c16d7…bfe0`, verificata prima di iniziare). Il pacchetto Julia conserva il nome `S32PP2`.

## 2. Che cosa cambia nella certificazione

- **Difetto di S32-PP2**: la certificazione restituiva i residui solo in memoria e, per un esito non OPTIMAL, solo lo stato; il motore della F6 li scriveva solo per le catene. La prova di scala (OPTIMAL ma non certificata) non ha lasciato i residui che l'hanno fatta fallire.
- **Nuovo** (`src/t1_certification.jl`): `certify_full` calcola gli stessi residui scalati e la stessa decisione di `certify` di S32-PP1 e in più i residui nelle unità originali (primale: violazione × fattore della riga; duale: stazionarietà / fattore della colonna; complementarità invariante), la riga del residuo primale massimo, la colonna del residuo duale massimo, la riga della violazione di segno e della complementarità massime, gli stati primale e duale. `record_certification!` aggiunge una riga alla tavola persistente con anche le regole di scala di righe e colonne, le opzioni del risolutore e le soglie. `solve_level_certified!` scrive la riga **prima** di restituire il risultato, qualunque sia l'esito; anche un errore nella certificazione viene scritto.
- Le formule e le soglie della certificazione di S32-PP2 non cambiano: nessuna tolleranza è stata scelta in questa fase.

## 3. Prove sul giocattolo

| Esecuzione | Stato | Certificata | Obiettivo | Stato F3 | Certificata F3 | Stesso esito della F3 | certify_full = certify |
|---|---|---|---|---|---|---|---|
| T1_ferma_L1 | OPTIMAL | true | 0.94375 | OPTIMAL | true | sì | sì |
| T1_ferma_L2 | OPTIMAL | true | 0.94375 | OPTIMAL | true | sì | sì |
| T1_ferma_L3 | OPTIMAL | true | 7.55e-7 | OPTIMAL | true | sì | sì |
| T1_ferma_L4 | OPTIMAL | true | 0.4536428116 | OPTIMAL | true | sì | sì |
| T2_dismissione_L1 | OPTIMAL | true | 0.987804878 | OPTIMAL | true | sì | sì |
| T2_dismissione_L2 | OPTIMAL | true | 0.9878048918 | OPTIMAL | true | sì | sì |
| T2_dismissione_L3 | OPTIMAL | true | 4.4999996049 | OPTIMAL | true | sì | sì |
| T5_margine_minimo_L1 | OPTIMAL | true | 1.0 | OPTIMAL | true | sì | sì |
| T5_margine_minimo_L2 | OPTIMAL | true | 1.0 | OPTIMAL | true | sì | sì |
| T5_margine_minimo_L3 | OPTIMAL | true | 0.0500000875 | OPTIMAL | true | sì | sì |
| T5_margine_minimo_L4 | OPTIMAL | true | 0.140000064 | OPTIMAL | true | sì | sì |
| T7_riattivazione_L1 | OPTIMAL | true | 0.950625 | OPTIMAL | true | sì | sì |
| T7_riattivazione_L2 | OPTIMAL | true | 0.950625 | OPTIMAL | true | sì | sì |
| T7_riattivazione_L3 | OPTIMAL | true | 8.45e-8 | OPTIMAL | true | sì | sì |
| T7_riattivazione_L4 | OPTIMAL | true | 0.3520710986 | OPTIMAL | true | sì | sì |
| T8_inammissibile_L1 | INFEASIBLE | false | -4.1 | INFEASIBLE | false | sì | sì |

Con le soglie di S32-PP2 il giocattolo dà gli stessi esiti della F3: sì (stato, decisione e obiettivo entro 1.0e-9 × max(1, |z|)); `certify_full` coincide con `certify` su ogni modello: sì.

**Esiti non certificati scritti**: T8_inammissibile_L1 (INFEASIBLE); T5_L1_limite_iterazioni_0 (ITERATION_LIMIT). Prova dello scrittore: T5_L1_limite_iterazioni_0 stato ITERATION_LIMIT, atteso ITERATION_LIMIT, non certificato: sì.

**Tavola delle certificazioni** (`data/toy/t1/certificazioni.csv`, 17 righe; massimi sulle esecuzioni certificate):

| Residuo | Massimo scalato | Massimo nelle unità originali |
|---|---|---|
| primale | 0.0 | 0.0 |
| duale | 1.11e-16 | 1.11e-16 |
| complementarità | 0.0 | 0.0 |
| gap relativo | 1.07e-15 | — |

Ogni riga riporta la riga e la colonna del residuo massimo, le regole di scala (`righe monetarie x 1.0; V9 e ancoraggi x 1; V9 divise per c_hat`) e le opzioni (`dual_feasibility_tolerance=1.0e-9;presolve=off;primal_feasibility_tolerance=1.0e-9;random_seed=0;solver=simplex;threads=1;time_limit_seconds=60.0`). Il nome resta vuoto solo quando il residuo massimo è esattamente zero, cioè nessuna riga ha un residuo positivo: è il caso del residuo primale in tutte le 15 esecuzioni certificate del giocattolo; la colonna del residuo duale massimo è indicata dove il residuo è positivo (per esempio `T1_ferma_L1`: colonna `x1[1]`). Negli esiti non certificati i nomi sono presenti: `T8_inammissibile_L1` riga `limite:lam`, `T5_L1_limite_iterazioni_0` riga `V3a|g`.

**Prove ereditate da S32-PP2**: la prova della F5 sull'impronta del codice citata dall'autorizzazione F6 ora si controlla sui file del commit d'origine 9505ebf, perché in s32_pp3 il codice è esteso; le 2 prove della F3 registrate come fallite con l'approvazione della F3 restano fallite.

## 4. File

- Codice nuovo: `src/t1_certification.jl`, `src/t1_toy.jl`, `src/t1_receipt.jl`, `scripts/run_toy_t1.jl`, `scripts/build_t1.jl`, `config/t1.toml`, `test/runtests_t1.jl`; modificati: `src/S32PP2.jl` (inclusioni), `test/runtests.jl` (fase T1), `test/runtests_f5.jl` (impronta sul commit d'origine). Il resto del codice è quello di S32-PP2.
- Uscite: `data/toy/t1/certificazioni.csv`, `data/toy/t1/confronto_con_F3.csv`, `data/toy/t1/prova_scrittore.csv`, `data/toy/t1/toy_run_commit.txt`; registro `receipts/T1/registro_risoluzioni_giocattolo_T1.csv`.
- `receipts/T1/`: `manifest_T1.toml`, `impronte_T1.csv`, questa ricevuta.

In attesa di approvazione del committente. Nessun tag.
