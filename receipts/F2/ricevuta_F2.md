# Ricevuta della fase F2 — contratto S32-PP2

Parametri per origine 2014–2018 con provenienza (par. 3 e 9), finestre W = 1, 2, 3. **Stato: consegnata, in attesa di approvazione. Nessuna ottimizzazione.**  
Costruita il 2026-10-16T17:44:13 UTC · commit `f4cd2e490346`. Anno massimo letto: **2018**; ogni origine usa solo anni ≤ origine (`provenance_by_origin.csv`, verificato nelle prove).

## 1. Input e regole

- **Pacchetti F0 e F1** verificati sulle impronte dei manifest prima della lettura; previsioni R0 da `data/plan/f1/forecasts_R0.csv`.
- **Schede applicate** (tutte approvate dal committente): P2 (a, b, c per i totali, d), P2-c lettura 1, L-01 (Fisher), L-02 (annate 2025 dei Fixed Assets, limite dichiarato), L-03 (raccordo con la produzione Use Summary).
- **Codice di S32-PP1 riusato invariato** (commit b1260fb): `src/pp1/f2_io.jl`, `src/pp1/f2_params.jl` (tecnologia, m, π, ℓ, f^exo, chiusura L), `src/pp1/f2_capacity.jl`. Nuovo in S32-PP2: `src/f2_tables.jl` (tavole S32 dell'anno d'origine), `src/f2_origin.jl` (capacità per origine, quote d'importazione, parti terminali), `src/f2_build.jl`.
- **Etichette ereditate**: il codice di S32-PP1 scrive "2017" in due etichette (tipo di voce di f^exo, nota di BMR); nelle tavole di uscita sono sostituite con l'anno d'origine e con il benchmark usato. I valori non cambiano.

## 2. Tavole S32 dell'anno d'origine

Tavole Summary dell'anno τ (Make, Use, Import) con la scheda P2; codici 23, 5412OP e 81 suddivisi con i blocchi della tavola Detail dell'ultimo benchmark ≤ τ (P2 (d); metodo `blocco_detail_del_benchmark_con_ripiego_marginale`).

| Origine | Benchmark | Produzione x (milioni) | P2 (a) | P2 (b) | P2-c | Celle suddivise: blocco | marginali | F050 coerente |
|---|---|---|---|---|---|---|---|---|
| 2014 | 2012 | 31.784.622 | 196 | 20 | 1 | 801 | 8 | 4 |
| 2015 | 2012 | 32.222.462 | 197 | 20 | 0 | 800 | 10 | 4 |
| 2016 | 2012 | 32.886.614 | 197 | 20 | 0 | 800 | 11 | 4 |
| 2017 | 2017 | 34.453.887 | 197 | 20 | 0 | 799 | 6 | 4 |
| 2018 | 2017 | 36.489.395 | 197 | 20 | 0 | 798 | 5 | 4 |

**P2-c, lettura 1** (solo origine 2014, riga 211): residuo nascosto 53,0 milioni, ripartito GFGN 0,204, F040 52,796 milioni. Le righe 211 del 2015–2018 verificano.

## 3. Capacità, ū e coppie (κ⁰, d)

Raccordo L-03: scala(τ) = produzione Use Summary di τ / media di τ di capacità × utilizzo G.17; C in servizio in τ = scala × dicembre τ−1; C d'apertura di τ+1 = scala × dicembre τ. κ⁰ = stock netto E+S di fine τ / C d'apertura; d appaiato sulla transizione di τ. ū = massimo delle medie annuali G.17 1997–τ. Tutte le d sono nel dominio [0, 1).

| Settore | ū (anno) | κ⁰ 2014 | κ⁰ 2015 | κ⁰ 2016 | κ⁰ 2017 | κ⁰ 2018 | d 2014 | d 2015 | d 2016 | d 2017 | d 2018 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| MIN | 0,9178 (1997) | 2,5738 | 3,4261 | 3,7326 | 3,153 | 2,6822 | 0,0235 | 0,0604 | 0,0306 | 0,0527 | 0,053 |
| MET | 0,8927 (1997) | 0,4521 | 0,4833 | 0,5224 | 0,494 | 0,508 | 0,0396 | 0,0424 | 0,066 | 0,0768 | 0,1397 |
| FAB | 0,9026 (2007) | 0,391 | 0,397 | 0,4003 | 0,4151 | 0,4204 | 0,0923 | 0,0961 | 0,0851 | 0,0854 | 0,0766 |
| MAC | 0,8621 (1997) | 0,3413 | 0,3442 | 0,352 | 0,362 | 0,3911 | 0,0797 | 0,0816 | 0,0972 | 0,0873 | 0,0892 |
| ELC | 0,8432 (2000) | 0,6194 | 0,6093 | 0,5781 | 0,6073 | 0,6102 | 0,0529 | 0,0563 | 0,0046 | 0,058 | 0,0392 |
| ELT | 0,8829 (1997) | 0,3245 | 0,3194 | 0,3313 | 0,336 | 0,3389 | 0,0711 | 0,0555 | 0,0717 | 0,0798 | 0,0589 |
| MOT | 0,8404 (1999) | 0,2382 | 0,2418 | 0,245 | 0,2512 | 0,2559 | 0,1501 | 0,1288 | 0,0956 | 0,0921 | 0,1113 |
| OTR | 0,8436 (2007) | 0,2655 | 0,2666 | 0,2719 | 0,2653 | 0,2657 | 0,1069 | 0,0807 | 0,0809 | 0,0803 | 0,0818 |
| NMM | 0,847 (1998) | 0,4267 | 0,4311 | 0,426 | 0,4453 | 0,4653 | 0,115 | 0,1186 | 0,0958 | 0,1206 | 0,1075 |
| CHE | 0,8126 (1997) | 0,2877 | 0,3288 | 0,3537 | 0,3683 | 0,3683 | 0,135 | 0,1448 | 0,1337 | 0,1287 | 0,1082 |
| PLR | 0,8849 (1997) | 0,3087 | 0,323 | 0,3353 | 0,3429 | 0,352 | 0,1281 | 0,1282 | 0,1043 | 0,1307 | 0,1174 |

ū è lo stesso a tutte le origini: per ogni settore l'anno del massimo è anteriore al 2014, quindi il ricalcolo per origine non lo cambia.

Configurazioni (`kappa_d_pairs_by_origin.csv`): centrale d^F = d, φ = 0,5, ρ = 0; `dF_half` d^F = d/2; `phi025` φ = 0,25; `reactivation` ρ = 1,0 anno di manutenzione piena. Il contratto non ha varianti di κ: solo κ⁰.

Capacità d'apertura dell'origine 2014 (dicembre 2014, milioni ai prezzi 2014): MIN 875.915; MET 356.699; FAB 424.566; MAC 510.306; ELC 485.765; ELT 158.320; MOT 770.575; OTR 381.745; NMM 176.623; CHE 1.139.183; PLR 281.820. Coincide con `capacity_opening_december_2014.csv` della F0 (prova).

## 4. m, π, ℓ, f^exo

- **m**: manutenzione acquistata in τ (BMR, AVM, EPM, IMM) per unità di capacità in servizio in τ (`maintenance_m_by_origin.csv`).
- **π**: composizione delle colonne F02E e F02S della Summary di τ, pesata con J_E e J_S dei Fixed Assets di τ (`investment_pi_by_origin.csv`).
- **ℓ**: ore BLS "All workers" dell'anno τ (L10); BMR con la quota dei redditi da lavoro dipendente della Use Detail del benchmark (L11 centrale, sensibilità all'intensità media del 23); HSG e ORE con il V001 Summary di τ (`labor_intensity_by_origin.csv`).
- **f^exo**: livelli di τ (colonne esogene, investimento dei settori scoperti, Used e Other con segno); voci negative per origine: 2014 11, 2015 10, 2016 15, 2017 14, 2018 13 (`f_exo_register_by_origin.csv`).

| Origine | f^exo (milioni) | ℓ min–max (ore per migliaio di dollari) | raggio spettrale D B^d | cond₁(I − D B^d) |
|---|---|---|---|---|
| 2014 | 5.302.643 | 0,32–19,06 | 0,439 | 3,254 |
| 2015 | 5.459.496 | 0,31–18,4 | 0,4293 | 3,201 |
| 2016 | 5.535.112 | 0,3–17,73 | 0,4269 | 3,172 |
| 2017 | 5.850.533 | 0,29–17,28 | 0,4276 | 3,032 |
| 2018 | 6.251.598 | 0,3–16,88 | 0,4298 | 3,036 |

## 5. Importazioni: B^est e s̄*

B^est = somma delle importazioni dei 32 prodotti nell'anno τ sulla base del LP (L13). s̄*_p = max(s̄_p(τ), quota di τ), con s̄_p(τ) massimo 1997–τ di m/(q+m) sui totali pubblicati per prodotto (P2 (c); righe con −F050 "..." a zero per P2 (b), senza celle numeriche non nulle); i gruppi figli dei codici suddivisi prendono la quota del padre.

| Origine | B^est | Esportazioni S32 (F040) | Disavanzo sulla base del LP | Prodotti con s̄* dalla quota di τ | Righe di riferimento nullo |
|---|---|---|---|---|---|
| 2014 | 2.440.089 | 1.898.723 | 541.366 | 3 | 5 |
| 2015 | 2.323.095 | 1.763.320 | 559.775 | 4 | 5 |
| 2016 | 2.255.670 | 1.731.928 | 523.742 | 3 | 5 |
| 2017 | 2.413.420 | 1.857.606 | 555.814 | 7 | 5 |
| 2018 | 2.591.325 | 1.972.380 | 618.945 | 5 | 5 |

Nelle origini in cui la quota di τ fissa s̄*, la differenza dal massimo storico è per lo più di arrotondamento fra totali pubblicati e celle della matrice; OTHR prende la quota del padre 81 e la supera in ogni origine (come nel punto 2017 di S32-PP1). I prodotti con riferimento nullo (BMR, CONR, WHL, RET, HSG) non hanno importazioni nel LP: il loro vincolo resta, la riga esce da L3 e L4.

## 6. Fattori di conversione della capacità (L-01, Fisher)

C ai prezzi di τ = C ai prezzi di τ−1 × fattore (τ−1 → τ), dagli indici di prezzo della produzione lorda (F0).

| Settore | 2014→2015 | 2015→2016 | 2016→2017 | 2017→2018 |
|---|---|---|---|---|
| MIN | 0,7189 | 0,9302 | 1,1547 | 1,092 |
| MET | 0,9083 | 0,9454 | 1,1045 | 1,0968 |
| FAB | 1,0007 | 0,9938 | 1,0162 | 1,0446 |
| MAC | 1,0121 | 1,0059 | 1,0108 | 1,0208 |
| ELC | 0,985 | 0,9746 | 0,9971 | 0,9926 |
| ELT | 0,9942 | 0,989 | 1,0154 | 1,0421 |
| MOT | 1,0135 | 0,9973 | 1,0103 | 1,0153 |
| OTR | 1,01 | 1,0049 | 1,0109 | 1,0148 |
| NMM | 1,0293 | 1,0275 | 1,0253 | 1,0338 |
| CHE | 0,9506 | 0,9786 | 1,0549 | 1,0494 |
| PLR | 0,9887 | 0,9884 | 1,0197 | 1,0318 |

## 7. x̂ terminale per finestra

Chiusura T1–T5 di S32-PP1 con le tavole di τ: x_exo = L D (1−s) f^exo; G_k = L D (1−s)(m_k + π_k d_k κ_k) per ciascun settore k ∈ J*, così che x̂^fix = x_exo + Σ_k G_k C_k con C la capacità d'apertura della finestra; x̂^cons(W) = L D (1−s) ĉ(τ+W+1) con le previsioni R0 dell'origine (orizzonte W+1). Per l'origine 2014 x̂^fix è calcolato con la capacità di dicembre 2014; per le altre origini la capacità d'apertura è lo stato della catena e x̂^fix si forma in esecuzione con G_k. Nessuna componente è negativa (0 valori negativi).

| Origine | x_exo (J*) | x̂^cons W=1 (J*, anno 2 avanti) | x̂^cons W=2 (J*, anno 3 avanti) | x̂^cons W=3 (J*, anno 4 avanti) |
|---|---|---|---|---|
| 2014 | 2.186.308 | 1.824.973 | 1.848.049 | 1.871.124 |
| 2015 | 2.112.016 | 1.675.477 | 1.701.333 | 1.727.188 |
| 2016 | 1.996.548 | 1.646.751 | 1.667.434 | 1.688.117 |
| 2017 | 2.066.069 | 1.722.468 | 1.743.376 | 1.764.283 |
| 2018 | 2.238.811 | 1.833.542 | 1.863.352 | 1.893.162 |

x̂^fix dell'origine 2014 (J*, capacità di dicembre 2014): 2.312.264 milioni.

## 8. Riferimenti di L3 e L4 (par. 5)

`L3_L4_references_by_origin.csv`: importazioni totali (B^est) e per prodotto (s̄*_p × offerta di τ) sono fissi a ogni origine; capacità dell'anno ū_j C_{j,τ+1} è fissa per il 2014 e si forma con la catena dal 2015; capacità lasciata x̂^fix + λ* x̂^cons si forma in esecuzione dopo L1 (λ*). Il lavoro non è una risorsa di L3 né di L4.

## 9. Controllo all'origine 2017 con la F2 approvata di S32-PP1

- **ubar**: massimo scarto relativo 0,0 su 11 valori.
- **d**: massimo scarto relativo 0,0 su 11 valori.
- **hours**: massimo scarto relativo 0,0 su 32 valori.
- **kappa0**: massimo scarto relativo 0,0084527 su 11 valori.
- **C_opening**: massimo scarto relativo 0,0085248 su 11 valori.
- **l**: massimo scarto relativo 8,85e-5 su 32 valori.
- **m**: massimo scarto relativo 0,0141959 su 44 valori.

Le differenze di κ⁰, C, ℓ e m vengono dalla base della produzione (Make e Use Summary 2017 qui, Detail 2017 in S32-PP1); d e ū non dipendono dalla scala e le ore coincidono. File di S32-PP1 letti solo per il controllo, con le impronte in `impronte_F2.csv`.

## 10. Offerta di lavoro H per origine

Serie L12 del pacchetto F0 dal 2011, solo anni ≤ origine; regola R0 congelata di F1 con i ripieghi del par. 3 (codice `src/pp1/f1_rules.jl` invariato): persistenza dell'ultimo valore con 4–5 osservazioni, H_τ + h · media(D3, D5) con 6–10. Milioni di ore (`labor_supply_H_by_origin.csv`).

| Origine | Osservazioni | Ramo | H_τ | D3 | D5 | H τ+1 | H τ+2 | H τ+3 | Diagnostica 52 settimane τ+1 |
|---|---|---|---|---|---|---|---|---|---|
| 2014 | 4 | persistence | 277.007 | 3.260 | — | 277.007 | 277.007 | 277.007 | 312.967 |
| 2015 | 5 | persistence | 279.168 | 2.729 | — | 279.168 | 279.168 | 279.168 | 315.391 |
| 2016 | 6 | mean_D3_D5 | 284.560 | 3.395 | 3.467 | 287.992 | 291.423 | 294.854 | 323.197 |
| 2017 | 7 | mean_D3_D5 | 287.935 | 3.643 | 3.391 | 291.452 | 294.968 | 298.485 | 325.475 |
| 2018 | 8 | mean_D3_D5 | 294.118 | 4.983 | 3.949 | 298.584 | 303.049 | 307.515 | 331.516 |

La variante a 52 settimane è riportata solo come diagnostica e non entra in alcun parametro.

## 11. Diagnostica della scheda L-04 (riportata, non adottata)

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

## 12. Limiti e segnalazioni

- **Scheda L-04, approvata come limite dichiarato** il 2026-10-16: le 3 celle con B^d negativo restano come pubblicate o derivate; la diagnostica del par. 11 non è adottata.
- **L-02**: stock, ammortamenti e investimenti Fixed Assets sono dell'annata 2025 per ogni origine (valori rivisti dopo τ): limite dichiarato e approvato.
- **Promemoria per la F6** (nota del committente del 16 ottobre 2026): la prova ponte usa gli input approvati di S32-PP1 con le loro impronte (par. 7), non i parametri 2017 di S32-PP2.
- **Consumo pubblico**: la previsione decrescente alle origini 2014–2015 è una proprietà di R0 (nota di approvazione F1) e entra in x̂^cons; il rapporto finale la distinguerà dagli effetti del piano.
- **Ore BLS**: file congelato di S15 (radice workspace), stessa fonte di S32-PP1.

## 13. File

`data/plan/f2/`: `L04_diagnostic_xhat.csv`, `L3_L4_references_by_origin.csv`, `capacity_and_capital_by_origin.csv`, `capacity_price_factors_by_origin.csv`, `check_origin_2017_vs_S32PP1.csv`, `closure_diagnostics_by_origin.csv`, `f_exo_register_by_origin.csv`, `import_budget_B_est_by_origin.csv`, `import_caps_by_origin.csv`, `import_share_history.csv`, `investment_pi_by_origin.csv`, `kappa_d_pairs_by_origin.csv`, `labor_intensity_by_origin.csv`, `labor_supply_H_by_origin.csv`, `maintenance_m_by_origin.csv`, `matrices_by_origin.csv`, `p2_log.csv`, `provenance_by_origin.csv`, `read_log.csv`, `s32_vectors_by_origin.csv`, `split_log.csv`, `terminal_parts_by_origin.csv`.  
`receipts/F2/`: `manifest_F2.toml`, `impronte_F2.csv`, `registro_esecuzione_F2.json`, questa ricevuta; prove della scheda P2-c (`P2c_*.csv`).

In attesa di approvazione del committente. Nessuna ottimizzazione eseguita.
