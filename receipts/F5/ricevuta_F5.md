# Ricevuta della fase F5 — preregistrazione (contratto S32-PP2)

Preregistrazione delle 206 ottimizzazioni della F6, con configurazioni, dipendenze, tolleranze, impronte di input, codice e valutatore, e bozza dell'autorizzazione F6 (non approvata). **Versione ricostruita dopo l'esame del 17 ottobre 2026** (commit della consegna precedente eead3a0, manifest a6cb0709…c0ee): regola di L3 approvata con la convenzione di segno, scheda P1 approvata, istanza reale di `priority` scritta e provata senza risoluzioni. **Stato: consegnata, in attesa di approvazione. Nessuna ottimizzazione.**  
Costruita il 2026-10-17T10:53:33 UTC · commit `7e1d79f47e06` · codice non committato al momento della build.  
Impronta della preregistrazione (manifest F5): `77e144ab5883c90aad241a416d5ac3cb5c4715141f5b301786bf94d3ac28fc36`. Impronta del codice (52 file, prove escluse): `167d0cb44fe3085195dfcea36aea4deade71ba00eb038dde8c2e8953b27d8049`.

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

Le 25 esecuzioni di `priority` sono sbloccate dalla scheda P1 approvata; il budget resta 206. Un tentativo per esecuzione, 60 secondi; timeout ed errori consumano il budget. Dipendenze: livello precedente della stessa origine; L1 dall'ultimo livello dell'origine precedente; prova di scala da L4 della centrale della stessa origine; campione dei duali da L3 e ottimi multipli da L4 della centrale.

## 4. Regole delle esecuzioni

- **Prova ponte**: modalità S32-PP1 con gli input approvati di S32-PP1 (12 file, impronte uguali al suo manifest F5); superata se λ 2018 = 1.0 e λ 2019 = 0.88377583 entro 1.0e-6, L2 e L3 entro 1.0e-6 relativo. L3 è l'obiettivo in scala (miliardi di ore): in `config/f3.toml` l'etichetta «million_hours» era errata, il valore no; qui è corretta.
- **Prova di scala**: centrale delle origini 2017 e 2018 in milioni con righe V9 non normalizzate, stessa istanza della centrale; λ entro 1.0e-6, L2–L4 entro 1.0e-6 relativo; piani: diagnostica.
- **Campione dei duali**: centrale, origini 2017 e 2018, livelli L1 e L3; C_j (|S| massimo fra le righe V3a, aumentato), x̂^fix_j (|S| massimo fra le righe V6, ridotto), B^est (aumentato); θ = 0.001; conforme se |Δz − S θ| ≤ 0.001 |S θ| + 1.0e-7 max(1, |z|).
- **Ottimi multipli**: minimo e massimo di J del primo anno nei 5 settori con J centrale maggiore, L1–L4 conservati entro ε; segnalati oltre l'1% (1 milione sotto 1 milione).
- **Esiti, attribuzione, rapporti**: come nella F3 e nel par. 8; per ogni origine e configurazione, la tavola dei settori con S < 0 sulla capacità complessiva V3a (nota di approvazione della F3).

## 5. Informatività di L3 (approvata con l'esame della F5)

Regola: s0 = s* + Σ_k y_k ε_k, con ε_k l'epsilon della riga di ancoraggio k (keep_L1, keep_L2; keep_L1a, keep_L1b in `priority`) e y_k il suo prezzo ombra nella soluzione L3. L3 è **non informativo** se s0 ≤ max(10⁻⁹, 10⁻⁷|s*|): un vincolo di margine è necessariamente attivo per raggiungere λ* e la scelta fra i piani equivalenti è di L4. **Convenzione di segno** (dichiarata nella preregistrazione): y_k è la derivata di s* rispetto al termine noto della riga di ancoraggio, z_k − ε_k (funzione `shadow` di S32-PP1, −dual per un problema di massimo nella convenzione di JuMP); togliere ε_k alza il termine noto di ε_k, quindi al primo ordine s*(ε = 0) = s* + Σ_k y_k ε_k = s0, con y_k ≤ 0 per una riga attiva e s0 ≤ s*. Ogni esecuzione L3 riporta s*, s0, la classificazione e le righe che raggiungono il minimo.

| Caso | s* registrato | ds*/da a mano | ε di L1 | s0 | Classe | Attesa | Coincide |
|---|---|---|---|---|---|---|---|
| T1_ferma | 7.55e-7 | -8.0 | 9.4375e-8 | -4.141e-16 | non_informativo | non_informativo | sì |
| T3_catena_ferma | 0.0919193 | -0.808081 | 1.0e-7 | 0.09192 | informativo | informativo | sì |
| T5_margine_minimo | 0.0500001 | -0.875 | 1.0e-7 | 0.05 | informativo | informativo | sì |
| T6_finestra_2 | 7.55e-7 | -8.0 | 9.4375e-8 | 7.047e-15 | non_informativo | non_informativo | sì |
| T6b_catena_finestra_2 | 0.0445509 | -0.808081 | 1.0e-7 | 0.04455 | informativo | informativo | sì |
| T7_riattivazione | 8.45e-8 | -0.888889 | 9.50625e-8 | 8.351e-17 | non_informativo | non_informativo | sì |

Prova senza risoluzioni: s* dal registro del giocattolo, la derivata dalle forme chiuse della prova aggiuntiva della F3; nella F6 la derivata viene dai prezzi ombra.

## 6. Variante priority (scheda P1 approvata)

P = EHS, HSG, UTL, GOV con tutte le componenti presenti; R = gli altri gruppi. Verifica chiesta prima di procedere: i quattro gruppi corrispondono alla descrizione.

| Gruppo | Codici Summary (denominazione BEA) |
|---|---|
| EHS | 61 Educational services; 621 Ambulatory health care services; 622 Hospitals; 623 Nursing and residential care facilities; 624 Social assistance |
| GOV | GFE Federal government enterprises; GFGD Federal general government (defense); GFGN Federal general government (nondefense); GSLE State and local government enterprises; GSLG State and local general government |
| HSG | HS Housing |
| UTL | 22 Utilities |

Componenti presenti: famiglie per i quattro gruppi, pubblico solo per GOV (serie L03); la componente famiglie di GOV sono acquisti delle famiglie di prodotti pubblici. Peso di P nel consumo previsto (R0, prezzi dell'origine):

| Origine | h = 1 | h = 2 | h = 3 | h = 4 |
|---|---|---|---|---|
| 2014 | 49,7% | 49,2% | 48,7% | 48,2% |
| 2015 | 49,8% | 49,3% | 48,9% | 48,5% |
| 2016 | 50,0% | 49,6% | 49,2% | 48,9% |
| 2017 | 49,5% | 49,1% | 48,7% | 48,4% |
| 2018 | 49,6% | 49,3% | 49,0% | 48,7% |

Istanza reale (`src/f3_instances.jl`): righe V9 con λ_P per le componenti in P e λ_R per le altre; V6 con λ_P x̂^cons_P + λ_R x̂^cons_R, dove x̂^cons_P e x̂^cons_R vengono dalla chiusura T1–T5 dell'origine (L, D, s della F2) applicata alle previsioni R0 dell'anno terminale; livelli L1a, L1b, L2–L4. Prove senza risoluzioni a ogni origine (dal 2015 con il segnaposto strutturale della F3):

| Origine | Σ x̂^cons_P (J*) | Σ x̂^cons_R (J*) | max scarto P + R contro F2 | righe V9 con λ_P | con λ_R | livelli costruiti |
|---|---|---|---|---|---|---|
| 2014 | 488.435 | 1.359.614 | 2.0e-16 | 10 | 46 | 5 |
| 2015 | 456.897 | 1.244.436 | 1.5e-16 | 10 | 46 | 5 |
| 2016 | 458.659 | 1.208.775 | 1.9e-16 | 10 | 46 | 5 |
| 2017 | 504.258 | 1.239.118 | 2.9e-16 | 10 | 46 | 5 |
| 2018 | 531.230 | 1.332.122 | 2.2e-16 | 10 | 46 | 5 |

## 7. Prove a vuoto, senza ottimizzazioni

- Modelli costruiti senza risolvere: 35 (prova ponte 2018 L1–L3 e ogni configurazione all'origine 2014, tutti i livelli); .
- Guardiano della F6 senza autorizzazione approvata: rifiutata; nessuna risoluzione registrata.
- Valutatore su tavole fittizie (c = ĉ, λ = 1, quantità dell'anno d'origine; non un piano) e sull'area osservata: tavole prodotte `applied_capacity.csv`, `applied_consumption.csv`, `applied_consumption_totals.csv`, `applied_hours.csv`, `applied_imports.csv`, `applied_imports_totals.csv`, `comparison_S32PP1_2018_2019.csv`, `forecast_error_by_origin_horizon.csv`, `forecast_wape_by_origin_horizon.csv` in `data/evaluation/f5_prova_a_vuoto`. Nessun dato osservato mancante.

## 8. Impronte

42 file di input (configurazioni, schede, manifest F0–F4, tavole F1–F2 lette dal motore, area osservata letta dal valutatore), 52 file di codice, 12 input di S32-PP1 per la prova ponte e 3 tavole di S32-PP1 per il confronto del valutatore: `receipts/F5/impronte_F5.csv` e `manifest_F5.toml`. Le prove (test/) non entrano nell'impronta del codice: si possono estendere nella F6 senza invalidare l'autorizzazione.

## 9. Punti da notare

- **Codice approvato modificato in questa revisione**, su richiesta: `src/f3_instances.jl` (assemblaggio di `priority`, prima un errore esplicito), `src/f6_engine.jl` (λ_P e λ_R nella tavola degli aggregati), `evaluator/f6_evaluator.jl` (quote non sostenute di P e R). Le uscite della F3 non cambiano.
- **Prova di scala**: «unità originali» preregistrate come milioni con righe V9 non normalizzate, come la prova di robustezza di S32-PP1.
- **Valutatore**: consumo ai prezzi 2017 con i deflatori centrali della F1 (piano convertito con il deflatore implicito della previsione dello stesso gruppo); importazioni e capacità confrontate alle proprie basi di prezzo (origine contro anno corrente), dichiarato.
- **Motore della F6**: costruito e verificato a vuoto, mai eseguito; un difetto scoperto nella F6 ferma la fase (par. 12).

In attesa di approvazione del committente. Nessuna ottimizzazione eseguita.
