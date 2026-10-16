# Ricevuta della fase F1 — contratto S32-PP2

Previsioni R0 per origine 2014–2018 e orizzonte 1–4, ai prezzi dell'origine; valutazione a posteriori degli orizzonti 3 e 4, solo descrittiva. **Stato: consegnata, in attesa di approvazione. Nessuna ottimizzazione; R0 non si riseleziona.**  
Costruita il 2026-10-16T12:10:15 UTC · commit `ba7eb07e2ea3`. Anno massimo letto: **2018**.

## Regole ereditate e input

- **R0 congelata** (par. 3): c_τ + h · mediana(g3, g5, g10), con i ripieghi di S32-PP1 (6–10 osservazioni: media di D3 e D5; meno di 6: persistenza). Codice `src/pp1/f1_rules.jl` e `src/pp1/f1_forecast.jl` copiato invariato da S32-PP1 (commit b1260fb).
- **Deflatori**: regola L08 di S32-PP1, invariata (`src/pp1/f1_data.jl`): prezzi dell'origine dagli indici PCE T20404 con i pesi del ponte PCE Summary; pubblico T30904.
- **Serie**: famiglie F010 per i 32 gruppi; pubblico sola serie GOV (L03 di S32-PP1, confermata il 16 ottobre 2026).
- **Valori nominali**: dal pacchetto F0 di S32-PP2 (impronte verificate sul manifest F0), colonna `value_under_P2_proposal`, cioè con i punti (a) e (d) di P2 approvati.

**Condizione (b) di L02 negli anni benchmark** (P2, approvata): 672 celle "..." su 672 delle colonne di consumo nei benchmark 2007, 2012 e 2017 hanno tutti i figli Detail vuoti. Lettura più stretta di S32-PP1 (ogni cella "..." di ogni anno 1997–2018 con i figli Detail vuoti in tutti e tre i benchmark): 4928 celle su 4928 la soddisfano: le due letture danno lo stesso esito.

**Quote dei codici suddivisi** (P2 (d), ultimo benchmark ≤ origine: 2012 per le origini 2014–2016, 2017 per 2017–2018), componente famiglie:

| Benchmark | Padre | Gruppo | Valore figli | Valore padre | Quota |
|---|---|---|---|---|---|
| 2012 | 23 | BMR | 0 | 0 | padre nullo |
| 2012 | 23 | CONR | 0 | 0 | padre nullo |
| 2012 | 5412OP | ENG | 0 | 55.629 | 0,0% |
| 2012 | 5412OP | PBSR | 55.629 | 55.629 | 100,0% |
| 2012 | 81 | IMM | 0 | 512.966 | 0,0% |
| 2012 | 81 | AVM | 137.982 | 512.966 | 26,9% |
| 2012 | 81 | EPM | 4.884 | 512.966 | 0,95% |
| 2012 | 81 | OTHR | 370.100 | 512.966 | 72,15% |
| 2017 | 23 | BMR | 0 | 0 | padre nullo |
| 2017 | 23 | CONR | 0 | 0 | padre nullo |
| 2017 | 5412OP | ENG | 0 | 72.409 | 0,0% |
| 2017 | 5412OP | PBSR | 72.409 | 72.409 | 100,0% |
| 2017 | 81 | IMM | 0 | 613.310 | 0,0% |
| 2017 | 81 | AVM | 164.881 | 613.310 | 26,88% |
| 2017 | 81 | EPM | 4.114 | 613.310 | 0,67% |
| 2017 | 81 | OTHR | 444.315 | 613.310 | 72,45% |

Rami di R0 usati (unità × origine × orizzonte): mediana_g3_g5_g10 580. Con le serie dal 1997 ogni origine ha almeno 18 osservazioni.

## Previsioni (milioni di dollari ai prezzi dell'origine)

| Origine | Componente | h = 1 | h = 2 | h = 3 | h = 4 |
|---|---|---|---|---|---|
| 2014 | households | 12.122.157 | 12.338.978 | 12.555.798 | 12.772.619 |
| 2014 | government | 2.525.230 | 2.488.183 | 2.451.137 | 2.414.090 |
| 2015 | households | 12.565.204 | 12.808.162 | 13.051.121 | 13.294.079 |
| 2015 | government | 2.594.796 | 2.585.606 | 2.576.415 | 2.567.225 |
| 2016 | households | 13.011.321 | 13.278.649 | 13.545.977 | 13.813.305 |
| 2016 | government | 2.664.412 | 2.675.449 | 2.686.487 | 2.697.525 |
| 2017 | households | 13.594.317 | 13.888.559 | 14.182.802 | 14.477.045 |
| 2017 | government | 2.722.673 | 2.729.632 | 2.736.591 | 2.743.550 |
| 2018 | households | 14.238.954 | 14.548.566 | 14.858.178 | 15.167.789 |
| 2018 | government | 2.881.802 | 2.903.872 | 2.925.942 | 2.948.012 |

Le previsioni per gruppo S32, componente, origine e orizzonte sono in `data/plan/f1/forecasts_R0.csv`; per unità di previsione in `forecasts_R0_units.csv`.

## Valutazione a posteriori (solo descrittiva)

WAPE di S32-PP1 su previsto e osservato alla stessa base (prezzi dell'origine r, quote dell'ultimo benchmark ≤ r), origini r ≥ 2007 con r + h ≤ 2018 (solo dati dell'area del piano). La persistenza P è riportata come riferimento ingenuo: nessuna regola si seleziona.

| Regola | Orizzonte | Coppie serie × origine | WAPE |
|---|---|---|---|
| P | 1 | 363 | 2,45% |
| P | 2 | 330 | 4,49% |
| P | 3 | 297 | 6,11% |
| P | 4 | 264 | 7,75% |
| R0 | 1 | 363 | 1,96% |
| R0 | 2 | 330 | 3,5% |
| R0 | 3 | 297 | 5,15% |
| R0 | 4 | 264 | 6,91% |

WAPE degli orizzonti 3 e 4 con le sole coppie disponibili a ciascuna origine (r + h ≤ τ, par. 9):

| Origine τ | Regola | Orizzonte | Origini r usate | WAPE |
|---|---|---|---|---|
| 2014 | R0 | 3 | 5 | 5,75% |
| 2014 | R0 | 4 | 4 | 7,56% |
| 2014 | P | 3 | 5 | 5,22% |
| 2014 | P | 4 | 4 | 6,35% |
| 2015 | R0 | 3 | 6 | 5,61% |
| 2015 | R0 | 4 | 5 | 7,45% |
| 2015 | P | 3 | 6 | 5,47% |
| 2015 | P | 4 | 5 | 6,74% |
| 2016 | R0 | 3 | 7 | 5,55% |
| 2016 | R0 | 4 | 6 | 7,16% |
| 2016 | P | 3 | 7 | 5,78% |
| 2016 | P | 4 | 6 | 7,06% |
| 2017 | R0 | 3 | 8 | 5,45% |
| 2017 | R0 | 4 | 7 | 7,09% |
| 2017 | P | 3 | 8 | 6,02% |
| 2017 | P | 4 | 7 | 7,45% |
| 2018 | R0 | 3 | 9 | 5,15% |
| 2018 | R0 | 4 | 8 | 6,91% |
| 2018 | P | 3 | 9 | 6,11% |
| 2018 | P | 4 | 8 | 7,75% |

Lettura: su tutte le origini r da 2007 a 2018 − h, R0 ha WAPE minore della persistenza a ogni orizzonte. Con le sole coppie disponibili alle origini più vicine la persistenza ha WAPE minore negli orizzonti 3 all'origine 2014, 4 all'origine 2014, 3 all'origine 2015, 4 all'origine 2015, 4 all'origine 2016: è il limite dichiarato del par. 3 (gli orizzonti oltre 2 non erano validati).

La valutazione non ha effetto sulla regola: R0 resta la regola di tutte le origini e di tutti gli orizzonti.
