# Integrazione della ricevuta F2 — contratto S32-PP2

Risponde all'esame del committente della ricevuta F2 (manifest `2193d44e…4b440`, commit 7eb77af) del 16 ottobre 2026. **Stato: integrazione consegnata, in attesa di approvazione. Nessuna ottimizzazione.**  
Ricostruita il 2026-10-16T17:44:13 UTC · commit `f4cd2e490346`. Manifest nuovo: `receipts/F2/manifest_F2.toml`; impronte in `receipts/F2/impronte_F2.csv`; ricevuta completa aggiornata in `receipts/F2/ricevuta_F2.md`.

## 1. Cosa cambia rispetto alla consegna

- **Scheda L-04** registrata come approvata (limite dichiarato), con la nota del committente; nessun valore cambia.
- **Offerta di lavoro H** per origine e anno della finestra fino a 3 avanti (par. 3): nuovo file `labor_supply_H_by_origin.csv`, righe H in `provenance_by_origin.csv`.
- **Diagnostica L-04** per le origini 2016 e 2018, riportata e non adottata: nuovo file `L04_diagnostic_xhat.csv`.
- **Promemoria per la F6** registrato nella ricevuta: la prova ponte usa gli input approvati di S32-PP1 con le loro impronte (par. 7), non i parametri 2017 di S32-PP2.

## 2. Uscite contro il manifest consegnato

- Identiche byte per byte (19): `L3_L4_references_by_origin.csv`, `capacity_and_capital_by_origin.csv`, `capacity_price_factors_by_origin.csv`, `check_origin_2017_vs_S32PP1.csv`, `closure_diagnostics_by_origin.csv`, `f_exo_register_by_origin.csv`, `import_budget_B_est_by_origin.csv`, `import_caps_by_origin.csv`, `import_share_history.csv`, `investment_pi_by_origin.csv`, `kappa_d_pairs_by_origin.csv`, `labor_intensity_by_origin.csv`, `maintenance_m_by_origin.csv`, `matrices_by_origin.csv`, `p2_log.csv`, `read_log.csv`, `s32_vectors_by_origin.csv`, `split_log.csv`, `terminal_parts_by_origin.csv`.
- Cambiate (1): `provenance_by_origin.csv`.
- Nuove (2): `L04_diagnostic_xhat.csv`, `labor_supply_H_by_origin.csv`.

## 3. Offerta di lavoro H

Serie L12 del pacchetto F0 dal 2011, solo anni ≤ origine; regola R0 congelata di F1 con i ripieghi del par. 3 (codice `src/pp1/f1_rules.jl` invariato): persistenza dell'ultimo valore con 4–5 osservazioni, H_τ + h · media(D3, D5) con 6–10. Milioni di ore (`labor_supply_H_by_origin.csv`).

| Origine | Osservazioni | Ramo | H_τ | D3 | D5 | H τ+1 | H τ+2 | H τ+3 | Diagnostica 52 settimane τ+1 |
|---|---|---|---|---|---|---|---|---|---|
| 2014 | 4 | persistence | 277.007 | 3.260 | — | 277.007 | 277.007 | 277.007 | 312.967 |
| 2015 | 5 | persistence | 279.168 | 2.729 | — | 279.168 | 279.168 | 279.168 | 315.391 |
| 2016 | 6 | mean_D3_D5 | 284.560 | 3.395 | 3.467 | 287.992 | 291.423 | 294.854 | 323.197 |
| 2017 | 7 | mean_D3_D5 | 287.935 | 3.643 | 3.391 | 291.452 | 294.968 | 298.485 | 325.475 |
| 2018 | 8 | mean_D3_D5 | 294.118 | 4.983 | 3.949 | 298.584 | 303.049 | 307.515 | 331.516 |

La variante a 52 settimane è riportata solo come diagnostica e non entra in alcun parametro.

## 4. Diagnostica della scheda L-04

x̂(W) = x_exo + Σ_k G_k C_k + x̂^cons(W) con λ = 1 e C = raccordo L-03 di dicembre τ (solo riferimento della diagnostica), con B^d com'è e con le celle della scheda a zero. Scarto = valore con celle a zero − valore com'è, in milioni (`L04_diagnostic_xhat.csv`).

| Origine | W | Parte | Scarto massimo (settore) | Scarto relativo massimo | Scarto totale | Scarto totale relativo |
|---|---|---|---|---|---|---|
| 2016 | — | x_exo | 0,05 (ELC) | 2,61e-7 | 0,07 | 8,58e-9 |
| 2016 | — | x_fix_C_raccordo | 0,06 (ELC) | 2,55e-7 | 0,08 | 8,51e-9 |
| 2016 | 1 | x_cons | 2,1 (ELC) | 1,63e-5 | 2,82 | 1,14e-7 |
| 2016 | 1 | x_hat_lambda_1 | 2,16 (ELC) | 6,19e-6 | 2,89 | 8,61e-8 |
| 2016 | 2 | x_cons | 2,14 (ELC) | 1,62e-5 | 2,88 | 1,14e-7 |
| 2016 | 2 | x_hat_lambda_1 | 2,2 (ELC) | 6,26e-6 | 2,95 | 8,66e-8 |
| 2016 | 3 | x_cons | 2,19 (ELC) | 1,61e-5 | 2,93 | 1,14e-7 |
| 2016 | 3 | x_hat_lambda_1 | 2,24 (ELC) | 6,32e-6 | 3,01 | 8,71e-8 |
| 2018 | — | x_exo | 92,35 (MAC) | 0,000321 | 165,98 | 1,74e-5 |
| 2018 | — | x_fix_C_raccordo | 94,67 (MAC) | 0,000306 | 170,25 | 1,7e-5 |
| 2018 | 1 | x_cons | 254,83 (MAC) | 0,00459 | 455,58 | 1,67e-5 |
| 2018 | 1 | x_hat_lambda_1 | 349,5 (MAC) | 0,000957 | 625,83 | 1,68e-5 |
| 2018 | 2 | x_cons | 259,73 (MAC) | 0,00457 | 464,33 | 1,67e-5 |
| 2018 | 2 | x_hat_lambda_1 | 354,4 (MAC) | 0,000967 | 634,59 | 1,68e-5 |
| 2018 | 3 | x_cons | 264,63 (MAC) | 0,00455 | 473,09 | 1,67e-5 |
| 2018 | 3 | x_hat_lambda_1 | 359,3 (MAC) | 0,000977 | 643,34 | 1,68e-5 |

In attesa di approvazione del committente. Nessuna ottimizzazione eseguita.
