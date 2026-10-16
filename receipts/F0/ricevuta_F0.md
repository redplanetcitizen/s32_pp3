# Ricevuta della fase F0 — contratto S32-PP2

Piano pluriennale con capacità ferma e orizzonte mobile. Contratto `contract/S32_PP2_Contratto.md`, SHA-256 `d787435217c97d2e72047893f579a225796ff7b77186b178e14a43501ef00635`. **Stato: consegnata, in attesa di approvazione. Nessuna ottimizzazione, nessun parametro del piano.**  
Costruita il 2026-10-16T11:26:56 UTC · commit `5b4f84385358`.

## Aree separate e vincolo temporale

- `data/plan/f0`: dati per le origini 2014–2018, solo anni ≤ 2018. Ogni origine legge solo gli anni ≤ origine (`inputs_by_origin.csv`). Anno massimo letto per il piano: **2018**.
- `data/observed/f0`: dati osservati 2015–2019 per il valutatore, archiviati a parte; il codice del piano non legge questa cartella (prova automatica).
- Nessun dato mancante diventa zero: un valore di gruppo che contiene una cella "..." resta vuoto; il valore che avrebbe con la proposta della scheda P2 è in una colonna distinta, mai attivata.

## Codice riusato da S32-PP1

Copiati da git al commit `b1260fbdc0e1e231bfa866f7d2ced28aab36a29a` (tag `s32-pp1-F6`), byte per byte, con impronta verificata a ogni build (`config/provenienza_S32PP1.toml`). Unica modifica dichiarata: nome e uuid del pacchetto in `Project.toml`; `Manifest.toml` e versioni invariati.

| Origine | Destinazione | SHA-256 | Modifica |
|---|---|---|---|
| `src/csvio.jl` | `src/pp1/csvio.jl` | `f158bca2634ce3f0…` | nessuna |
| `src/sources.jl` | `src/pp1/sources.jl` | `40551c2093e7129e…` | nessuna |
| `src/bea_io.jl` | `src/pp1/bea_io.jl` | `29ba498719a0a64b…` | nessuna |
| `src/classification.jl` | `src/pp1/classification.jl` | `b74d598406700dd0…` | nessuna |
| `src/availability.jl` | `src/pp1/availability.jl` | `e64c3f330d379d5f…` | nessuna |
| `src/f2_capacity.jl` | `src/pp1/f2_capacity.jl` | `9c6003e9d032bb64…` | nessuna |
| `src/gaps.jl` | `src/pp1/gaps.jl` | `e5d939819fc1b031…` | nessuna |
| `src/receipt.jl` | `src/pp1/receipt.jl` | `eef3539493772763…` | nessuna |
| `config/s32_classification.toml` | `config/s32_classification.toml` | `4fda149f4dc2d402…` | nessuna |
| `config/g17_capacity.toml` | `config/g17_capacity.toml` | `e918a5a1acfc6515…` | nessuna |
| `Manifest.toml` | `Manifest.toml` | `9bbb764eb5a02ec1…` | project_hash e voce del pacchetto stesso (nome S32PP2, uuid, dipendenze dichiarate) aggiornati da Pkg.resolve dopo il cambio di nome; versioni di tutte le dipendenze invariate |
| `Project.toml` | `Project.toml` | `315089e42e21a538…` | nome S32PP1 -> S32PP2 e nuovo uuid; dipendenze e versioni invariate |

## Fonti

| Fonte | File d'archivio | SHA-256 | Verifica | Uso |
|---|---|---|---|---|
| `BEA_IO_MUI_ZIP` | `C:\Users\franc\Documents\dati_economici\bea\2026-09-22\manual\M1\MAKE-USE-IMPORTS (BEFORE REDEFINITIONS).zip` | `10c634abb1d662d0…` | verified | F0: tavole Make, Use e matrici import Summary 1997-2019 (piano: anni <= origine; osservato 2015-2019 a parte) |
| `GDPBI_T18_GO_PRICE` | `C:\Users\franc\Documents\dati_economici\bea\2026-09-23\api\raw\GDPbyIndustry\18.json` | `24ee12798e7e1888…` | verified | F0: indici dei prezzi della produzione lorda per industria (conversione della capacita fra origini, par. 6) |
| `GDPBI_T15_GO` | `C:\Users\franc\Documents\dati_economici\bea\2026-09-23\api\raw\GDPbyIndustry\15.json` | `4995d2810b251f90…` | verified | F0: produzione lorda nominale per industria (pesi per l'aggregazione degli indici a S32, scheda L-01) |
| `G17_CAPACITY` | `C:\Users\franc\Documents\dati_economici\fed_g17\2026-09-18\FRB-g17-industrial-capacity.txt` | `411064d9d3428b7d…` | verified | F0: capacita G.17 mensile (apertura dicembre 2014; raccordo osservato 2015-2019 a parte) |
| `G17_UTILIZATION` | `C:\Users\franc\Documents\dati_economici\fed_g17\2026-09-18\FRB-g17-capacity-utilization.txt` | `388cc0379bbd1f2d…` | verified | F0: utilizzo G.17 mensile (stesse finalita) |
| `G17_DOCUMENTATION` | `C:\Users\franc\Documents\dati_economici\fed_g17\2026-09-18\FRB-g17-capacity-documentation.txt` | `5bdf9762f6f79fe1…` | verified | F0: documentazione G.17 |
| `BLS_CPS_L12` | `C:\Users\franc\Documents\dati_economici\bls\2026-10-15\cps_offerta_di_lavoro_2011_2019.csv` | `a8d2c31a05e0c460…` | verified | F0: serie H 2011-2019 (piano: anni <= origine; osservato 2015-2019 a parte) |
| `BLS_CPS_L12_ESTRATTI` | `C:\Users\franc\Documents\dati_economici\bls\2026-10-15\estratti_pagine_bls.md` | `daccdc209de55d72…` | verified | F0: estratti delle pagine BLS della trascrizione |
| `BEA_PCE_BRIDGE_SUMMARY` | `C:\Users\franc\Documents\dati_economici\bea\2026-09-22\manual\M4\PCEBridge_Summary.xlsx` | `01f56c71e9e77ee4…` | verified | F0, disponibilita per la F1: raccordo PCE per i deflatori |
| `NIPA_T20404` | `C:\Users\franc\Documents\dati_economici\bea\2026-09-23\api\raw\NIPA\T20404.json` | `ea5550f7c8a0a725…` | verified | F0, disponibilita per la F1: indici dei prezzi PCE |
| `NIPA_T30904` | `C:\Users\franc\Documents\dati_economici\bea\2026-09-23\api\raw\NIPA\T30904.json` | `7c92d1e97217d75b…` | verified | F0, disponibilita per la F1: indici dei prezzi della spesa pubblica |
| `NIPA_T20405` | `C:\Users\franc\Documents\dati_economici\bea\2026-09-23\api\raw\NIPA\T20405.json` | `3236baa8f04831ce…` | verified | F0, controllo indipendente dei consumi delle famiglie |
| `NIPA_T30905` | `C:\Users\franc\Documents\dati_economici\bea\2026-09-23\api\raw\NIPA\T30905.json` | `6abd592ed0f80b21…` | verified | F0, controllo indipendente dei consumi pubblici |
| `NIPA_T10105` | `C:\Users\franc\Documents\dati_economici\bea\2026-09-23\api\raw\NIPA\T10105.json` | `b309c8c3023d1580…` | verified | F0, disponibilita per la F2: commercio estero (B_est) |
| `FA_T301E` | `C:\Users\franc\Documents\dati_economici\bea\2026-09-23\api\raw\FixedAssets\FAAt301E.json` | `175031831d85cb57…` | verified | F0, disponibilita per la F2: stock netti E (kappa, d) |
| `FA_T301S` | `C:\Users\franc\Documents\dati_economici\bea\2026-09-23\api\raw\FixedAssets\FAAt301S.json` | `d36455f14c0f65af…` | verified | F0, disponibilita per la F2: stock netti S |
| `FA_T304E` | `C:\Users\franc\Documents\dati_economici\bea\2026-09-23\api\raw\FixedAssets\FAAt304E.json` | `32455e1c8ee30ff9…` | verified | F0, disponibilita per la F2: ammortamenti E |
| `FA_T304S` | `C:\Users\franc\Documents\dati_economici\bea\2026-09-23\api\raw\FixedAssets\FAAt304S.json` | `6519fb11f57cc28d…` | verified | F0, disponibilita per la F2: ammortamenti S |
| `FA_T307E` | `C:\Users\franc\Documents\dati_economici\bea\2026-09-23\api\raw\FixedAssets\FAAt307E.json` | `5cb139b883959035…` | verified | F0, disponibilita per la F2: investimenti E |
| `FA_T307S` | `C:\Users\franc\Documents\dati_economici\bea\2026-09-23\api\raw\FixedAssets\FAAt307S.json` | `61856d55ce126665…` | verified | F0, disponibilita per la F2: investimenti S |
| `BEA_BLS_KLEMS` | `C:\Users\franc\Documents\dati_economici\bls\2026-09-18\BEA-BLS-industry-level-production-account-1997-2024.xlsx` | `00ec79ec205d7f72…` | verified | F0, disponibilita per la F2: ore per industria (l) |

Tutte le tavole BEA sono dell'aggiornamento di settembre 2025: per ogni origine si usano anni ≤ origine, ma nella versione pubblicata nel 2025, non nella versione disponibile all'epoca (scheda L-02).

## Tavole Make, Use e matrici import aggregate a S32

Summary a 71 industrie, 1997–2018, aggregate a S32 con la concordanza approvata in F0 di S32-PP1; i codici 23, 5412OP e 81 restano interi (`SPLIT_…`, scheda P2). Una cella "..." non è mai zero.

| Tavola | Anno | Valori S32 | Completi | Con "..." in righe verificate | Con "..." non verificati |
|---|---|---|---|---|---|
| use | 2014 | 1440 | 709 | 731 | 0 |
| use | 2015 | 1440 | 709 | 731 | 0 |
| use | 2016 | 1440 | 709 | 731 | 0 |
| use | 2017 | 1440 | 709 | 731 | 0 |
| use | 2018 | 1440 | 709 | 731 | 0 |
| make | 2014 | 840 | 218 | 622 | 0 |
| make | 2015 | 840 | 218 | 622 | 0 |
| make | 2016 | 840 | 218 | 622 | 0 |
| make | 2017 | 840 | 216 | 624 | 0 |
| make | 2018 | 840 | 216 | 624 | 0 |
| import | 2014 | 1440 | 475 | 503 | 462 |
| import | 2015 | 1440 | 476 | 532 | 432 |
| import | 2016 | 1440 | 476 | 532 | 432 |
| import | 2017 | 1440 | 476 | 532 | 432 |
| import | 2018 | 1440 | 476 | 532 | 432 |

Controllo delle righe di totale (evidenza per la scheda P2, `line_checks.csv`): su 5214 linee 1997–2018, 4757 hanno il totale pubblicato uguale alla somma delle celle numeriche entro l'arrotondamento; 17 no; 440 senza totale numerico.

Totali pubblicati, senza celle "..." (`published_totals.csv`): produzione per industria (Use, Total Industry Output), produzione per prodotto (Make, Total Commodity Output), importazioni (−F050).

| Anno | Produzione per industria x | Produzione per prodotto q | Importazioni m | Voci non numeriche |
|---|---|---|---|---|
| 2014 | 31.795.748 | 31.795.746 | 2.566.904 | 9 |
| 2015 | 32.233.942 | 32.233.938 | 2.458.828 | 9 |
| 2016 | 32.898.137 | 32.898.138 | 2.401.923 | 9 |
| 2017 | 34.468.131 | 34.468.132 | 2.567.451 | 9 |
| 2018 | 36.504.512 | 36.504.511 | 2.763.242 | 9 |

## Serie dei consumi

Famiglie = F010; pubblico = F06C + F07C + F10C, per prodotto S32, 1997–2018 (`consumption_s32.csv`). La definizione della serie pubblica (sola GOV in S32-PP1, scheda L03 di quel contratto) si conferma in F1.

| Anno | Componente | Valori completi | Con "..." verificati | Non verificati | Totale dei completi + verificati (milioni) |
|---|---|---|---|---|---|
| 2014 | households | 25 | 5 | 0 | 11.874.452 |
| 2014 | government | 0 | 30 | 0 | 2.562.276 |
| 2015 | households | 25 | 5 | 0 | 12.297.437 |
| 2015 | government | 0 | 30 | 0 | 2.603.987 |
| 2016 | households | 25 | 5 | 0 | 12.726.845 |
| 2016 | government | 0 | 30 | 0 | 2.653.374 |
| 2017 | households | 25 | 5 | 0 | 13.290.626 |
| 2017 | government | 0 | 30 | 0 | 2.715.714 |
| 2018 | households | 25 | 5 | 0 | 13.934.439 |
| 2018 | government | 0 | 30 | 0 | 2.859.732 |

## Capacità d'apertura: dicembre 2014

Raccordo G.17 di F2 di S32-PP1, con la produzione Summary dell'anno al posto della Make Detail 2017 (scheda L-03). Solo dati del 2014.

| Settore | Serie G.17 | Produzione 2014 | Indice medio 2014 | Scala | Capacità G.17 dicembre | C dicembre 2014 (milioni) |
|---|---|---|---|---|---|---|
| MIN | G21 | 727.643 | 111,2 | 6543,3 | 133,86 | 875.915 |
| MET | G331 | 265.772 | 113,51 | 2341,5 | 152,34 | 356.699 |
| FAB | G332 | 360.645 | 106,14 | 3397,8 | 124,95 | 424.566 |
| MAC | G333 | 411.011 | 112,75 | 3645,2 | 139,99 | 510.306 |
| ELC | G334 | 347.933 | 90,15 | 3859,6 | 125,86 | 485.765 |
| ELT | G335 | 127.425 | 101,67 | 1253,4 | 126,32 | 158.320 |
| MOT | G3361T3 | 598.887 | 96,71 | 6192,9 | 124,43 | 770.575 |
| OTR | G3364T9 | 320.975 | 102,25 | 3139,2 | 121,61 | 381.745 |
| NMM | G327 | 113.397 | 98,47 | 1151,6 | 153,38 | 176.623 |
| CHE | G325 | 828.376 | 102,39 | 8090,3 | 140,81 | 1.139.183 |
| PLR | G326 | 231.470 | 98,21 | 2356,9 | 119,57 | 281.820 |

## Fattori di conversione della capacità fra origini (par. 6)

P_j(τ+1)/P_j(τ) dagli indici dei prezzi della produzione lorda (GDP by Industry, tavola 18) dei codici Summary del settore, con pesi della produzione lorda nominale (tavola 15). Tre aggregazioni proposte, nessuna adottata (scheda L-01).

| Settore | Da | A | Laspeyres | Paasche | Fisher |
|---|---|---|---|---|---|
| MIN | 2014 | 2015 | 0,7235 | 0,7143 | 0,7189 |
| MIN | 2015 | 2016 | 0,9335 | 0,927 | 0,9302 |
| MIN | 2016 | 2017 | 1,1597 | 1,1497 | 1,1547 |
| MIN | 2017 | 2018 | 1,0921 | 1,0918 | 1,092 |
| MET | 2014 | 2015 | 0,9083 | 0,9083 | 0,9083 |
| MET | 2015 | 2016 | 0,9454 | 0,9454 | 0,9454 |
| MET | 2016 | 2017 | 1,1045 | 1,1045 | 1,1045 |
| MET | 2017 | 2018 | 1,0968 | 1,0968 | 1,0968 |
| FAB | 2014 | 2015 | 1,0007 | 1,0007 | 1,0007 |
| FAB | 2015 | 2016 | 0,9938 | 0,9938 | 0,9938 |
| FAB | 2016 | 2017 | 1,0162 | 1,0162 | 1,0162 |
| FAB | 2017 | 2018 | 1,0446 | 1,0446 | 1,0446 |
| MAC | 2014 | 2015 | 1,0121 | 1,0121 | 1,0121 |
| MAC | 2015 | 2016 | 1,0059 | 1,0059 | 1,0059 |
| MAC | 2016 | 2017 | 1,0108 | 1,0108 | 1,0108 |
| MAC | 2017 | 2018 | 1,0208 | 1,0208 | 1,0208 |
| ELC | 2014 | 2015 | 0,985 | 0,985 | 0,985 |
| ELC | 2015 | 2016 | 0,9746 | 0,9746 | 0,9746 |
| ELC | 2016 | 2017 | 0,9971 | 0,9971 | 0,9971 |
| ELC | 2017 | 2018 | 0,9926 | 0,9926 | 0,9926 |
| ELT | 2014 | 2015 | 0,9942 | 0,9942 | 0,9942 |
| ELT | 2015 | 2016 | 0,989 | 0,989 | 0,989 |
| ELT | 2016 | 2017 | 1,0154 | 1,0154 | 1,0154 |
| ELT | 2017 | 2018 | 1,0421 | 1,0421 | 1,0421 |
| MOT | 2014 | 2015 | 1,0135 | 1,0135 | 1,0135 |
| MOT | 2015 | 2016 | 0,9973 | 0,9973 | 0,9973 |
| MOT | 2016 | 2017 | 1,0103 | 1,0103 | 1,0103 |
| MOT | 2017 | 2018 | 1,0153 | 1,0153 | 1,0153 |
| OTR | 2014 | 2015 | 1,01 | 1,01 | 1,01 |
| OTR | 2015 | 2016 | 1,0049 | 1,0049 | 1,0049 |
| OTR | 2016 | 2017 | 1,0109 | 1,0109 | 1,0109 |
| OTR | 2017 | 2018 | 1,0148 | 1,0148 | 1,0148 |
| NMM | 2014 | 2015 | 1,0293 | 1,0293 | 1,0293 |
| NMM | 2015 | 2016 | 1,0275 | 1,0275 | 1,0275 |
| NMM | 2016 | 2017 | 1,0253 | 1,0253 | 1,0253 |
| NMM | 2017 | 2018 | 1,0338 | 1,0338 | 1,0338 |
| CHE | 2014 | 2015 | 0,9506 | 0,9506 | 0,9506 |
| CHE | 2015 | 2016 | 0,9786 | 0,9786 | 0,9786 |
| CHE | 2016 | 2017 | 1,0549 | 1,0549 | 1,0549 |
| CHE | 2017 | 2018 | 1,0494 | 1,0494 | 1,0494 |
| PLR | 2014 | 2015 | 0,9887 | 0,9887 | 0,9887 |
| PLR | 2015 | 2016 | 0,9884 | 0,9884 | 0,9884 |
| PLR | 2016 | 2017 | 1,0197 | 1,0197 | 1,0197 |
| PLR | 2017 | 2018 | 1,0318 | 1,0318 | 1,0318 |

## Offerta di lavoro H

Serie archiviata di L12 di S32-PP1 (`dati_economici/bls/2026-10-15`), milioni di ore; piano 2011–2018. Le origini 2014 e 2015 hanno 4 e 5 osservazioni (par. 3: persistenza).

| Anno | Forza lavoro | Ore settimanali | Settimane | H | H a 52 settimane |
|---|---|---|---|---|---|
| 2011 | 153.617 | 38,3 | 45,42 | 267.226 | 305.944 |
| 2012 | 154.975 | 38,5 | 45,42 | 270.981 | 310.260 |
| 2013 | 155.389 | 38,6 | 45,74 | 274.374 | 311.897 |
| 2014 | 155.922 | 38,6 | 46,03 | 277.007 | 312.967 |
| 2015 | 157.130 | 38,6 | 46,03 | 279.168 | 315.391 |
| 2016 | 159.187 | 38,7 | 46,19 | 284.560 | 320.348 |
| 2017 | 160.320 | 38,7 | 46,41 | 287.935 | 322.628 |
| 2018 | 162.075 | 38,9 | 46,65 | 294.118 | 327.845 |

## Copertura degli input di F1 e F2

| Fonte | Ruolo | Primo anno | Ultimo anno | Stato |
|---|---|---|---|---|
| `BEA_PCE_BRIDGE_SUMMARY` | F0, disponibilita per la F1: raccordo PCE per i deflatori | 1997 | 2024 | copre_1997_2018 |
| `NIPA_T20404` | F0, disponibilita per la F1: indici dei prezzi PCE | 1929 | 2025 | copre_1997_2018 |
| `NIPA_T30904` | F0, disponibilita per la F1: indici dei prezzi della spesa pubblica | 1929 | 2025 | copre_1997_2018 |
| `NIPA_T20405` | F0, controllo indipendente dei consumi delle famiglie | 1929 | 2025 | copre_1997_2018 |
| `NIPA_T30905` | F0, controllo indipendente dei consumi pubblici | 1929 | 2025 | copre_1997_2018 |
| `NIPA_T10105` | F0, disponibilita per la F2: commercio estero (B_est) | 1929 | 2025 | copre_1997_2018 |
| `FA_T301E` | F0, disponibilita per la F2: stock netti E (kappa, d) | 1947 | 2024 | copre_1997_2018 |
| `FA_T301S` | F0, disponibilita per la F2: stock netti S | 1947 | 2024 | copre_1997_2018 |
| `FA_T304E` | F0, disponibilita per la F2: ammortamenti E | 1947 | 2024 | copre_1997_2018 |
| `FA_T304S` | F0, disponibilita per la F2: ammortamenti S | 1947 | 2024 | copre_1997_2018 |
| `FA_T307E` | F0, disponibilita per la F2: investimenti E | 1947 | 2024 | copre_1997_2018 |
| `FA_T307S` | F0, disponibilita per la F2: investimenti S | 1947 | 2024 | copre_1997_2018 |
| `BEA_BLS_KLEMS` | F0, disponibilita per la F2: ore per industria (l) | — | — | verificata_anni_da_leggere_in_F2 |

## Area dei dati osservati (valutatore)

Anni 2015–2019: consumi per prodotto e componente, totali pubblicati (produzione, importazioni per prodotto), raccordo G.17 della capacità a dicembre di ogni anno (confronto fra proxy, par. 8) e H osservato. Elenco e impronte nel manifest (`observed_outputs`).

## Schede

- **L-01** — Aggregazione a S32 degli indici dei prezzi della produzione lorda: aperta_da_approvare; approvazione: da dare.
- **L-02** — Release dei dati: aggiornamento BEA 2025, non versioni d'epoca: aperta_da_approvare; approvazione: da dare.
- **L-03** — Produzione usata nel raccordo della capacita di dicembre 2014: aperta_da_approvare; approvazione: da dare.
- **P2** — Dati mancanti: celle con tre puntini e codici Summary suddivisi: aperta_da_approvare; approvazione: da dare.

Nessuna scheda è approvata da questa consegna. La scheda P1 (gruppi prioritari) è una decisione del committente prima della F5 e non riguarda la F0.
