# Ricevuta della fase F5 — preregistrazione (contratto S32-PP2)

Preregistrazione delle 206 ottimizzazioni della F6, con configurazioni, dipendenze, tolleranze, impronte di input, codice e valutatore, e bozza dell'autorizzazione F6 (non approvata). **Stato: consegnata, in attesa di approvazione. Nessuna ottimizzazione.**  
Costruita il 2026-10-17T10:35:07 UTC · commit `f820cdf7b998`.  
Impronta della preregistrazione (manifest F5): `a6cb07096a4b768558db6d567648c3b1649cea11ee6eaa729921c471c63cc0ee`. Impronta del codice (52 file, prove escluse): `aed493558ea8585659a8af1c28dc29fffe54e0e965b1b6eed57d639ea46803c6`.

## 1. File preregistrati

- `config/f5_preregistrazione.toml`: valori; le sezioni origini, scala, tolleranze, risolutore e configurazioni coincidono con `config/f3.toml` approvato (14 controlli su 14 uguali).
- `data/plan/f5/planned_runs.csv`: le 206 esecuzioni in ordine, con la dipendenza di ciascuna; ogni dipendenza precede l'esecuzione che ne dipende: sì.
- `src/f6_engine.jl` (motore della F6) e `evaluator/f6_evaluator.jl` (valutatore, fuori da `src/`, mai caricato dal codice del piano), con il resto del codice nell'impronta.
- `config/f6_autorizzazione.toml`: bozza con `approvata = false`, che cita l'impronta del manifest F5 e l'impronta del codice; il motore rifiuta ogni ottimizzazione finché non è approvata.

## 2. Configurazioni e ordine

| Configurazione | Modalità | W | φ | ρ | (κ, d) | Livelli | Schede |
|---|---|---|---|---|---|---|---|
| `central` | pp2 | 2 | 0.5 | 0.0 | central | 4 | — |
| `w1` | pp2 | 1 | 0.5 | 0.0 | central | 4 | — |
| `w3` | pp2 | 3 | 0.5 | 0.0 | central | 4 | — |
| `phi025` | pp2 | 2 | 0.25 | 0.0 | phi025 | 4 | — |
| `dF_half` | pp2 | 2 | 0.5 | 0.0 | dF_half | 4 | — |
| `reactivation` | pp2 | 2 | 0.5 | 1.0 | reactivation | 4 | — |
| `logic_pp1` | pp1 | 1 | 0.5 | 0.0 | central | 3 | — |
| `priority` | pp2 | 2 | 0.5 | 0.0 | central | 5 | P1 |

Ordine: prova_ponte → central → w1 → w3 → phi025 → dF_half → reactivation → logic_pp1 → priority → prova_di_scala → campione_duali → ottimi_multipli. La prova ponte viene prima di tutto; se non è superata la F6 si ferma (par. 7). Catena: l'origine successiva parte da C(t+1) del primo anno dell'ultimo livello, con i fattori Fisher; nella `reactivation` passano K^A e K^F.

## 3. Budget

| Gruppo | Preregistrate | Contratto |
|---|---|---|
| campione_duali | 12 | 12 |
| istanze | 160 | 160 |
| ottimi_multipli | 20 | 20 |
| prova_di_scala | 8 | 8 |
| prova_ponte | 6 | 6 |
| **Totale** | **206** | **206** |

Le 25 esecuzioni di `priority` sono preregistrate ma bloccate finché la scheda P1 è aperta: non si eseguono e non si riallocano. Un tentativo per esecuzione, 60 secondi; timeout ed errori consumano il budget. Dipendenze: livello precedente della stessa origine; L1 dall'ultimo livello dell'origine precedente; prova di scala da L4 della centrale della stessa origine; campione dei duali da L3 e ottimi multipli da L4 della centrale.

## 4. Regole delle esecuzioni

- **Prova ponte**: modalità S32-PP1 con gli input approvati di S32-PP1 (12 file, impronte uguali al suo manifest F5); superata se λ 2018 = 1.0 e λ 2019 = 0.88377583 entro 1.0e-6, L2 e L3 entro 1.0e-6 relativo. L3 è l'obiettivo in scala (miliardi di ore): in `config/f3.toml` l'etichetta «million_hours» era errata, il valore no; qui è corretta.
- **Prova di scala**: centrale delle origini 2017 e 2018 in milioni con righe V9 non normalizzate, stessa istanza della centrale; λ entro 1.0e-6, L2–L4 entro 1.0e-6 relativo; piani: diagnostica.
- **Campione dei duali**: centrale, origini 2017 e 2018, livelli L1 e L3; C_j (|S| massimo fra le righe V3a, aumentato), x̂^fix_j (|S| massimo fra le righe V6, ridotto), B^est (aumentato); θ = 0.001; conforme se |Δz − S θ| ≤ 0.001 |S θ| + 1.0e-7 max(1, |z|).
- **Ottimi multipli**: minimo e massimo di J del primo anno nei 5 settori con J centrale maggiore, L1–L4 conservati entro ε; segnalati oltre l'1% (1 milione sotto 1 milione).
- **Esiti, attribuzione, rapporti**: come nella F3 e nel par. 8; per ogni origine e configurazione, la tavola dei settori con S < 0 sulla capacità complessiva V3a (nota di approvazione della F3).

## 5. Informatività di L3 (nota di approvazione della F4)

Regola preregistrata: s0 = s* + Σ_k y_k ε_k, con y_k il prezzo ombra della riga di ancoraggio k (keep_L1, keep_L2) nella soluzione L3 e ε_k l'epsilon di quella riga. L3 è **non informativo** se s0 ≤ max(10⁻⁹, 10⁻⁷|s*|): un vincolo di margine è necessariamente attivo per raggiungere λ* e la scelta fra i piani equivalenti è di L4. Ogni esecuzione L3 riporta s*, s0, la classificazione e le righe che raggiungono il minimo. **Da confermare**: è la mia traduzione operativa di «s* ≤ ε». Letta alla lettera, con l'ε del par. 5 calcolata su s* (10⁻⁷|s*|), la regola non classificherebbe i casi di riferimento (s* = 7,55·10⁻⁷ contro 7,6·10⁻¹⁴); s0 toglie a s* proprio il rilassamento degli ancoraggi.

| Caso | s* registrato | ds*/da a mano | ε di L1 | s0 | Classe | Attesa | Coincide |
|---|---|---|---|---|---|---|---|
| T1_ferma | 7.55e-7 | -8.0 | 9.4375e-8 | -4.141e-16 | non_informativo | non_informativo | sì |
| T3_catena_ferma | 0.0919193 | -0.808081 | 1.0e-7 | 0.09192 | informativo | informativo | sì |
| T5_margine_minimo | 0.0500001 | -0.875 | 1.0e-7 | 0.05 | informativo | informativo | sì |
| T6_finestra_2 | 7.55e-7 | -8.0 | 9.4375e-8 | 7.047e-15 | non_informativo | non_informativo | sì |
| T6b_catena_finestra_2 | 0.0445509 | -0.808081 | 1.0e-7 | 0.04455 | informativo | informativo | sì |
| T7_riattivazione | 8.45e-8 | -0.888889 | 9.50625e-8 | 8.351e-17 | non_informativo | non_informativo | sì |

Prova senza risoluzioni: s* dal registro del giocattolo, la derivata dalle forme chiuse della prova aggiuntiva della F3; nella F6 la derivata viene dai prezzi ombra.

## 6. Prove a vuoto, senza ottimizzazioni

- Modelli costruiti senza risolvere: 30 (prova ponte 2018 L1–L3 e ogni configurazione all'origine 2014, tutti i livelli); priority.2014 non_valutabile_scheda_P1.
- Guardiano della F6 senza autorizzazione approvata: rifiutata; nessuna risoluzione registrata.
- Valutatore su tavole fittizie (c = ĉ, λ = 1, quantità dell'anno d'origine; non un piano) e sull'area osservata: tavole prodotte `applied_capacity.csv`, `applied_consumption.csv`, `applied_consumption_totals.csv`, `applied_hours.csv`, `applied_imports.csv`, `applied_imports_totals.csv`, `comparison_S32PP1_2018_2019.csv`, `forecast_error_by_origin_horizon.csv`, `forecast_wape_by_origin_horizon.csv` in `data/evaluation/f5_prova_a_vuoto`. Nessun dato osservato mancante.

## 7. Impronte

41 file di input (configurazioni, schede, manifest F0–F4, tavole F1–F2 lette dal motore, area osservata letta dal valutatore), 52 file di codice, 12 input di S32-PP1 per la prova ponte e 3 tavole di S32-PP1 per il confronto del valutatore: `receipts/F5/impronte_F5.csv` e `manifest_F5.toml`. Le prove (test/) non entrano nell'impronta del codice: si possono estendere nella F6 senza invalidare l'autorizzazione.

## 8. Punti da decidere o da notare

- **Regola di informatività di L3**: confermare la traduzione operativa del par. 5.
- **Scheda P1 aperta**: `priority` resta non valutabile. Il modello a priorità esiste (F3), ma l'assemblaggio dell'istanza reale con λ_P e λ_R (x̂^cons separato per i gruppi P e R) non è scritto: se P1 venisse approvata servirebbe un emendamento con nuove impronte prima della F6.
- **Prova di scala**: «unità originali» preregistrate come milioni con righe V9 non normalizzate, come la prova di robustezza di S32-PP1.
- **Valutatore**: consumo ai prezzi 2017 con i deflatori centrali della F1 (piano convertito con il deflatore implicito della previsione dello stesso gruppo); importazioni e capacità confrontate alle proprie basi di prezzo (origine contro anno corrente), dichiarato.
- **Motore della F6**: costruito e verificato a vuoto, mai eseguito; un difetto scoperto nella F6 ferma la fase (par. 12).

In attesa di approvazione del committente. Nessuna ottimizzazione eseguita.
