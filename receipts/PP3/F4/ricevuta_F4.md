# Ricevuta della fase F4 — verifica preliminare senza ottimizzazioni (contratto S32-PP3)

**Stato: approvata dal committente il 21/10/2026 (sezione «Approvazione»); tag `s32-pp3-F4`.** Nessuna ottimizzazione: solo aritmetica. La fase è descrittiva e nessuna lettura propone cambiamenti di parametri. Costruita dal commit `690e8dde0b80`; pacchetti F1 e F2 verificati contro i loro manifest; tavole di S32-PP2 uguali al repository chiuso (`9505ebf`, `input_PP2.csv`).

## 0. Controllo di riproduzione

Lo script dei passi 2–3 della verifica preliminare (`scripts/passo2_3_capacita_lambda.jl` con `scripts/comune.jl`, commit `71d43f6`) è stato eseguito senza modifiche, con i suoi input e l'ambiente di S32-PP2, in una copia temporanea del commit (estratta con `git show`; accanto, un collegamento in sola lettura a `s32_pp2`). Le tavole ricostruite dallo script si confrontano con quelle committate e con i valori di controllo del committente; tolleranza 0.001. Il repository della verifica preliminare non è stato toccato. Tempo dello script: 22.7 s.

| Controllo | Voce | Gruppo (riprodotto / riferimento) | Valore | Scarto | Esito |
|---|---|---|---|---|---|
| tabella_per_gruppo | lambda_max_i_prudente |  | 160.0 | 0.0 | riprodotto |
| tabella_per_gruppo | lambda_max_i_ampia |  | 160.0 | 0.0 | riprodotto |
| minimo_tutti | i_prudente 2015 | AVM / AVM | 0.9681 | 0.0 | riprodotto |
| minimo_non_importabili | i_prudente 2015 | AVM / AVM | 0.9681 | 0.0 | riprodotto |
| minimo_tutti | i_ampia 2015 | PLR / PLR | 1.1064 | 0.0 | riprodotto |
| minimo_non_importabili | i_ampia 2015 | AVM / AVM | 1.2531 | 0.0 | riprodotto |
| minimo_tutti | i_prudente 2016 | AVM / AVM | 0.9595 | 0.0 | riprodotto |
| minimo_non_importabili | i_prudente 2016 | AVM / AVM | 0.9595 | 0.0 | riprodotto |
| minimo_tutti | i_ampia 2016 | PLR / PLR | 1.0301 | 0.0 | riprodotto |
| minimo_non_importabili | i_ampia 2016 | FAB / FAB | 1.2369 | 0.0 | riprodotto |
| minimo_tutti | i_prudente 2017 | AGR / AGR | 0.9312 | 0.0 | riprodotto |
| minimo_non_importabili | i_prudente 2017 | AGR / AGR | 0.9312 | 0.0 | riprodotto |
| minimo_tutti | i_ampia 2017 | PLR / PLR | 1.0541 | 0.0 | riprodotto |
| minimo_non_importabili | i_ampia 2017 | CHE / CHE | 1.1023 | 0.0 | riprodotto |
| minimo_tutti | i_prudente 2018 | AGR / AGR | 0.9318 | 0.0 | riprodotto |
| minimo_non_importabili | i_prudente 2018 | RET / RET | 0.9649 | 0.0 | riprodotto |
| minimo_tutti | i_ampia 2018 | PLR / PLR | 1.0477 | 0.0 | riprodotto |
| minimo_non_importabili | i_ampia 2018 | PLR / PLR | 1.0477 | 0.0 | riprodotto |
| minimo_tutti | i_prudente 2019 | AGR / AGR | 0.925 | 0.0 | riprodotto |
| minimo_non_importabili | i_prudente 2019 | RET / RET | 0.9684 | 0.0 | riprodotto |
| minimo_tutti | i_ampia 2019 | PLR / PLR | 1.003 | 0.0 | riprodotto |
| minimo_non_importabili | i_ampia 2019 | CHE / CHE | 1.1026 | 0.0 | riprodotto |
| valore_di_controllo | i_prudente 2015 | AVM / AVM | 0.9681 | 0.000112 | riprodotto |
| valore_di_controllo | i_ampia 2015 | PLR / PLR | 1.1064 | 0.000356 | riprodotto |
| valore_di_controllo | i_prudente 2019 | AGR / AGR | 0.925 | 3.41e-5 | riprodotto |
| valore_di_controllo | i_ampia 2019 | PLR / PLR | 1.003 | 1.68e-5 | riprodotto |
| impronte_input_PP2 | registro delle letture di S32-PP2 |  | — | — | riprodotto |

## 1. Ricalcolo con gli input di S32-PP3

Per ogni origine τ = 2014–2018, anno τ+1 e gruppo: x_req = L·D·(1 − s)·(ĉ + f^exo + mr) = a + b, con la costruzione della verifica preliminare (`closure_parts`, portata in `src/pp3_f4.jl`); a è la parte dal consumo, b la parte fissa (f^exo e mr).
- L, D, s: F2 di S32-PP2 per origine.
- ĉ: F1, orizzonte 1 (le previsioni R0 di PP2 riusate dalla F1 di PP3).
- f^exo: insieme C1 della F1, orizzonte 1; comprende l'investimento previsto E+S dei gruppi privati di J°, che qui sostituisce l'investimento endogeno.
- mr: manutenzione e reintegro di J\* con la capacità della catena centrale di PP2 (righe V3a del L1), come nella verifica preliminare.
- Capacità dell'anno τ+1:
  - J°: capacità d'apertura 2014 della F2 per τ = 2014; per τ = 2015–2018 la capacità di riferimento della F2 dell'origine τ (`C_reference_tau_plus_1`, x_τ · Kq(fine τ)/Kq(fine τ−1) / u), sostituto dichiarato della catena; ū = 1;
  - UTL: capacità e ū della F2 (G.17 G2211A2), uguali nelle due varianti;
  - J\*: ū di PP2 per il raccordo osservato della F2 di PP2 (scheda PP3-06) e, in parallelo, per la capacità d'apertura della catena centrale di PP2.
- λ_max = (ū·C − b) / a, variante (i), usi esogeni fissi. Importabile: s > 0 e s̄\* > s (F2 di PP2).

| Controllo | Esito | Dettaglio |
|---|---|---|
| calcolo portato con gli input di PP2 uguale alla verifica preliminare (a, b), origine 2014 | superato | a 0.0, b 0.0 |
| parte dal consumo a uguale con gli input di PP3 (stesso c_hat), origine 2014 | superato | scarto relativo 0.0 |
| x_tau dei 20 gruppi di J° uguale a quello della F2 di PP3, origine 2014 | superato | scarto massimo 0.0; UTL (Use Summary nella F2) meno x di PP2: 0.0 milioni |
| calcolo portato con gli input di PP2 uguale alla verifica preliminare (a, b), origine 2015 | superato | a 0.0, b 0.0 |
| parte dal consumo a uguale con gli input di PP3 (stesso c_hat), origine 2015 | superato | scarto relativo 0.0 |
| x_tau dei 20 gruppi di J° uguale a quello della F2 di PP3, origine 2015 | superato | scarto massimo 0.0; UTL (Use Summary nella F2) meno x di PP2: 2.0 milioni |
| calcolo portato con gli input di PP2 uguale alla verifica preliminare (a, b), origine 2016 | superato | a 0.0, b 0.0 |
| parte dal consumo a uguale con gli input di PP3 (stesso c_hat), origine 2016 | superato | scarto relativo 0.0 |
| x_tau dei 20 gruppi di J° uguale a quello della F2 di PP3, origine 2016 | superato | scarto massimo 0.0; UTL (Use Summary nella F2) meno x di PP2: 0.0 milioni |
| calcolo portato con gli input di PP2 uguale alla verifica preliminare (a, b), origine 2017 | superato | a 0.0, b 0.0 |
| parte dal consumo a uguale con gli input di PP3 (stesso c_hat), origine 2017 | superato | scarto relativo 0.0 |
| x_tau dei 20 gruppi di J° uguale a quello della F2 di PP3, origine 2017 | superato | scarto massimo 0.0; UTL (Use Summary nella F2) meno x di PP2: 0.0 milioni |
| calcolo portato con gli input di PP2 uguale alla verifica preliminare (a, b), origine 2018 | superato | a 0.0, b 0.0 |
| parte dal consumo a uguale con gli input di PP3 (stesso c_hat), origine 2018 | superato | scarto relativo 0.0 |
| x_tau dei 20 gruppi di J° uguale a quello della F2 di PP3, origine 2018 | superato | scarto massimo 0.0; UTL (Use Summary nella F2) meno x di PP2: 0.0 milioni |
| lambda_max della verifica preliminare ricalcolato dai suoi input (base del confronto) | superato | scarto massimo 0.0 |

## 2. Tavole

### Minimo di λ_max per anno

| Anno | Variante | Capacità di J\* | Minimo, tutti i gruppi | Gruppo | Minimo, non importabili | Gruppo | Non importabili |
|---|---|---|---|---|---|---|---|
| 2015 | ampia | catena | 1.079 | PLR | 1.251 | AVM | 12 |
| 2015 | ampia | raccordo | 1.079 | PLR | 1.251 | AVM | 12 |
| 2015 | prudente | catena | 0.885 | ITS | 0.966 | AVM | 12 |
| 2015 | prudente | raccordo | 0.885 | ITS | 0.966 | AVM | 12 |
| 2016 | ampia | catena | 0.934 | MOT | 1.082 | FAB | 13 |
| 2016 | ampia | raccordo | 1.01 | PLR | 1.181 | FAB | 13 |
| 2016 | prudente | catena | 0.699 | CONR | 0.699 | CONR | 13 |
| 2016 | prudente | raccordo | 0.699 | CONR | 0.699 | CONR | 13 |
| 2017 | ampia | catena | 0.863 | NMM | 1.025 | CHE | 11 |
| 2017 | ampia | raccordo | 1.023 | PLR | 1.1 | CHE | 11 |
| 2017 | prudente | catena | 0.052 | CONR | 0.052 | CONR | 11 |
| 2017 | prudente | raccordo | 0.052 | CONR | 0.052 | CONR | 11 |
| 2018 | ampia | catena | 0.708 | OTR | 0.909 | ELC | 15 |
| 2018 | ampia | raccordo | 1.025 | PLR | 1.025 | PLR | 15 |
| 2018 | prudente | catena | 0.568 | CONR | 0.568 | CONR | 15 |
| 2018 | prudente | raccordo | 0.568 | CONR | 0.568 | CONR | 15 |
| 2019 | ampia | catena | 0.734 | ELC | 0.734 | ELC | 14 |
| 2019 | ampia | raccordo | 0.987 | PLR | 1.094 | CHE | 14 |
| 2019 | prudente | catena | 0.734 | ELC | 0.734 | ELC | 14 |
| 2019 | prudente | raccordo | 0.911 | AGR | 0.964 | RET | 14 |

### λ_max per gruppo e anno (capacità di J\*: raccordo)

| Gruppo | Classe | 2015 prud. | 2016 prud. | 2017 prud. | 2018 prud. | 2019 prud. | 2015 ampia | 2016 ampia | 2017 ampia | 2018 ampia | 2019 ampia |
|---|---|---|---|---|---|---|---|---|---|---|---|
| AGR | J° | 1.022 | 0.964 | 0.916 | 0.917 | 0.911 | 1.42 | 1.376 | 1.348 | 1.323 | 1.252 |
| MIN | J* | 1.526 | 1.7 | 1.975 | 1.744 | 1.522 | 1.526 | 1.7 | 1.975 | 1.744 | 1.522 |
| UTL | UTL | 1.196 | 1.205 | 1.224 | 1.247 | 1.186 | 1.196 | 1.205 | 1.224 | 1.247 | 1.186 |
| BMR | J° | 1.13 | 1.274 | 1.349 | 1.004 | 1.028 | 1.519 | 1.735 | 1.87 | 1.393 | 1.361 |
| CONR | J° | 2.191 | 0.699 | 0.052 | 0.568 | 1.052 | 6.022 | 5.165 | 5.037 | 5.707 | 5.795 |
| MET | J* | 1.78 | 2.017 | 2.074 | 2.167 | 1.818 | 1.78 | 2.017 | 2.074 | 2.167 | 1.818 |
| FAB | J* | 1.186 | 1.181 | 1.239 | 1.238 | 1.2 | 1.186 | 1.181 | 1.239 | 1.238 | 1.2 |
| MAC | J* | 1.79 | 2.199 | 2.424 | 2.201 | 1.771 | 1.79 | 2.199 | 2.424 | 2.201 | 1.771 |
| ELC | J* | 1.466 | 1.518 | 1.589 | 1.35 | 1.369 | 1.466 | 1.518 | 1.589 | 1.35 | 1.369 |
| ELT | J* | 1.436 | 1.485 | 1.434 | 1.386 | 1.502 | 1.436 | 1.485 | 1.434 | 1.386 | 1.502 |
| MOT | J* | 1.104 | 1.031 | 1.053 | 1.218 | 1.235 | 1.104 | 1.031 | 1.053 | 1.218 | 1.235 |
| OTR | J* | 1.153 | 1.117 | 1.345 | 1.239 | 1.432 | 1.153 | 1.117 | 1.345 | 1.239 | 1.432 |
| NMM | J* | 1.812 | 1.606 | 1.546 | 1.509 | 1.465 | 1.812 | 1.606 | 1.546 | 1.509 | 1.465 |
| CHE | J* | 1.165 | 1.132 | 1.1 | 1.098 | 1.094 | 1.165 | 1.132 | 1.1 | 1.098 | 1.094 |
| PLR | J* | 1.079 | 1.01 | 1.023 | 1.025 | 0.987 | 1.079 | 1.01 | 1.023 | 1.025 | 0.987 |
| MANR | J° | 0.995 | 0.991 | 0.973 | 0.955 | 0.98 | 1.363 | 1.388 | 1.401 | 1.359 | 1.328 |
| WHL | J° | 1.043 | 1.035 | 1.028 | 1.018 | 1.045 | 1.527 | 1.561 | 1.594 | 1.549 | 1.507 |
| RET | J° | 0.974 | 0.968 | 0.961 | 0.959 | 0.964 | 1.265 | 1.285 | 1.308 | 1.287 | 1.243 |
| TRN | J° | 1.047 | 1.045 | 1.017 | 1.011 | 1.026 | 1.457 | 1.486 | 1.487 | 1.461 | 1.409 |
| INF | J° | 1.029 | 1.03 | 1.027 | 1.031 | 1.028 | 1.446 | 1.483 | 1.523 | 1.511 | 1.437 |
| FIRR | J° | 1.035 | 1.035 | 1.021 | 1.007 | 1.021 | 1.404 | 1.437 | 1.457 | 1.418 | 1.372 |
| HSG | J° | 1.001 | 1.007 | 1.009 | 1.007 | 1.006 | 1.274 | 1.308 | 1.341 | 1.321 | 1.272 |
| ITS | J° | 0.885 | 0.907 | 0.91 | 0.879 | 0.999 | 1.614 | 1.715 | 1.82 | 1.798 | 1.818 |
| ENG | J° | 1.129 | 1.101 | 1.002 | 1.07 | 1.07 | 1.754 | 1.795 | 1.724 | 1.709 | 1.593 |
| PBSR | J° | 0.992 | 0.991 | 0.987 | 0.991 | 0.996 | 1.449 | 1.488 | 1.53 | 1.513 | 1.443 |
| EHS | J° | 1.005 | 1.003 | 0.999 | 1.0 | 0.999 | 1.281 | 1.304 | 1.329 | 1.313 | 1.265 |
| AER | J° | 0.999 | 0.996 | 1.0 | 0.994 | 0.998 | 1.29 | 1.313 | 1.349 | 1.325 | 1.279 |
| AVM | J° | 0.966 | 0.958 | 0.94 | 0.985 | 0.969 | 1.251 | 1.265 | 1.269 | 1.305 | 1.236 |
| EPM | J° | 1.004 | 0.974 | 0.997 | 0.977 | 1.073 | 1.349 | 1.336 | 1.395 | 1.356 | 1.423 |
| IMM | J° | 1.102 | 1.164 | 1.25 | 0.978 | 0.993 | 1.531 | 1.647 | 1.805 | 1.405 | 1.356 |
| OTHR | J° | 0.982 | 0.994 | 0.987 | 0.99 | 0.98 | 1.258 | 1.297 | 1.318 | 1.308 | 1.248 |
| GOV | J° | 1.016 | 1.006 | 1.0 | 1.002 | 0.999 | 1.304 | 1.318 | 1.34 | 1.325 | 1.272 |

### λ_max dei settori J\* con la capacità della catena centrale di PP2 (uguale nelle due varianti)

| Gruppo | 2015 | 2016 | 2017 | 2018 | 2019 |
|---|---|---|---|---|---|
| MIN | 1.526 | 1.637 | 1.877 | 1.551 | 1.106 |
| MET | 1.78 | 1.775 | 1.761 | 1.631 | 1.268 |
| FAB | 1.186 | 1.082 | 1.009 | 1.012 | 0.786 |
| MAC | 1.79 | 1.94 | 1.779 | 1.041 | 1.075 |
| ELC | 1.466 | 1.225 | 0.947 | 0.909 | 0.734 |
| ELT | 1.436 | 1.262 | 1.251 | 1.182 | 1.074 |
| MOT | 1.104 | 0.934 | 0.979 | 1.108 | 0.774 |
| OTR | 1.153 | 1.138 | 1.362 | 0.708 | 0.756 |
| NMM | 1.812 | 1.295 | 0.863 | 0.871 | 0.756 |
| CHE | 1.165 | 1.024 | 1.025 | 1.094 | 0.886 |
| PLR | 1.079 | 0.975 | 0.961 | 0.962 | 0.809 |

Rapporto x_req / (ū·C), produzione x_τ, capacità nelle due varianti, a, b e x_req per gruppo e anno: `lambda_per_gruppo.csv` (640 righe: 32 gruppi × 5 anni × 2 varianti × 2 capacità di J\*).

## 3. Confronto con la verifica preliminare

Base: la tavola della verifica preliminare riprodotta al passo 0 (per la catena di J\*, la sua colonna diagnostica). Ogni input si sostituisce da solo con quello di PP3 (capacità, ū, f^exo, cioè b); l'effetto è la variazione del minimo; l'input che spiega la differenza è quello con l'effetto assoluto maggiore, il resto è l'interazione (regola di `config/pp3/f4.toml`, fissata prima del calcolo).

| Anno | Variante | Capacità di J\* | Ambito | Preliminare | PP3 | Differenza | Capacità | ū | f^exo | Interazione | Input |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 2015 | ampia | catena | tutti | 1.106 PLR | 1.079 PLR | -0.028 | 0 | 0 | -0.028 | 0 | f^exo |
| 2015 | ampia | catena | non importabili | 1.253 AVM | 1.251 AVM | -0.002 | 0 | 0 | -0.002 | 0 | f^exo |
| 2015 | ampia | raccordo | tutti | 1.106 PLR | 1.079 PLR | -0.028 | 0 | 0 | -0.028 | 0 | f^exo |
| 2015 | ampia | raccordo | non importabili | 1.253 AVM | 1.251 AVM | -0.002 | 0 | 0 | -0.002 | 0 | f^exo |
| 2015 | prudente | catena | tutti | 0.968 AVM | 0.885 ITS | -0.084 | 0 | 0 | -0.084 | 0 | f^exo |
| 2015 | prudente | catena | non importabili | 0.968 AVM | 0.966 AVM | -0.002 | 0 | 0 | -0.002 | 0 | f^exo |
| 2015 | prudente | raccordo | tutti | 0.968 AVM | 0.885 ITS | -0.084 | 0 | 0 | -0.084 | 0 | f^exo |
| 2015 | prudente | raccordo | non importabili | 0.968 AVM | 0.966 AVM | -0.002 | 0 | 0 | -0.002 | 0 | f^exo |
| 2016 | ampia | catena | tutti | 0.994 PLR | 0.934 MOT | -0.06 | 0 | 0 | -0.06 | 0 | f^exo |
| 2016 | ampia | catena | non importabili | 1.138 FAB | 1.082 FAB | -0.056 | 0 | 0 | -0.056 | 0 | f^exo |
| 2016 | ampia | raccordo | tutti | 1.03 PLR | 1.01 PLR | -0.02 | 0 | 0 | -0.02 | 0 | f^exo |
| 2016 | ampia | raccordo | non importabili | 1.237 FAB | 1.181 FAB | -0.056 | 0 | 0 | -0.056 | 0 | f^exo |
| 2016 | prudente | catena | tutti | 0.959 AVM | 0.699 CONR | -0.26 | 0 | 0 | -0.26 | 0 | f^exo |
| 2016 | prudente | catena | non importabili | 0.959 AVM | 0.699 CONR | -0.26 | 0 | 0 | -0.26 | 0 | f^exo |
| 2016 | prudente | raccordo | tutti | 0.959 AVM | 0.699 CONR | -0.26 | 0 | 0 | -0.26 | 0 | f^exo |
| 2016 | prudente | raccordo | non importabili | 0.959 AVM | 0.699 CONR | -0.26 | 0 | 0 | -0.26 | 0 | f^exo |
| 2017 | ampia | catena | tutti | 0.943 NMM | 0.863 NMM | -0.08 | 0 | 0 | -0.08 | 0 | f^exo |
| 2017 | ampia | catena | non importabili | 1.028 CHE | 1.025 CHE | -0.003 | 0 | 0 | -0.003 | 0 | f^exo |
| 2017 | ampia | raccordo | tutti | 1.054 PLR | 1.023 PLR | -0.031 | 0 | 0 | -0.031 | 0 | f^exo |
| 2017 | ampia | raccordo | non importabili | 1.102 CHE | 1.1 CHE | -0.003 | 0 | 0 | -0.003 | 0 | f^exo |
| 2017 | prudente | catena | tutti | 0.931 AGR | 0.052 CONR | -0.879 | 0 | 0 | -0.879 | 0 | f^exo |
| 2017 | prudente | catena | non importabili | 0.931 AGR | 0.052 CONR | -0.879 | 0 | 0 | -0.879 | 0 | f^exo |
| 2017 | prudente | raccordo | tutti | 0.931 AGR | 0.052 CONR | -0.879 | 0 | 0 | -0.879 | 0 | f^exo |
| 2017 | prudente | raccordo | non importabili | 0.931 AGR | 0.052 CONR | -0.879 | 0 | 0 | -0.879 | 0 | f^exo |
| 2018 | ampia | catena | tutti | 0.798 OTR | 0.708 OTR | -0.09 | 0 | 0 | -0.09 | 0 | f^exo |
| 2018 | ampia | catena | non importabili | 0.985 PLR | 0.909 ELC | -0.075 | 0 | 0 | -0.075 | 0 | f^exo |
| 2018 | ampia | raccordo | tutti | 1.048 PLR | 1.025 PLR | -0.022 | 0 | 0 | -0.022 | 0 | f^exo |
| 2018 | ampia | raccordo | non importabili | 1.048 PLR | 1.025 PLR | -0.022 | 0 | 0 | -0.022 | 0 | f^exo |
| 2018 | prudente | catena | tutti | 0.798 OTR | 0.568 CONR | -0.23 | 0 | 0 | -0.23 | 0 | f^exo |
| 2018 | prudente | catena | non importabili | 0.965 RET | 0.568 CONR | -0.396 | 0 | 0 | -0.396 | 0 | f^exo |
| 2018 | prudente | raccordo | tutti | 0.932 AGR | 0.568 CONR | -0.363 | 0 | 0 | -0.363 | 0 | f^exo |
| 2018 | prudente | raccordo | non importabili | 0.965 RET | 0.568 CONR | -0.396 | 0 | 0 | -0.396 | 0 | f^exo |
| 2019 | ampia | catena | tutti | 0.789 OTR | 0.734 ELC | -0.055 | 0 | 0 | -0.055 | 0 | f^exo |
| 2019 | ampia | catena | non importabili | 0.795 NMM | 0.734 ELC | -0.061 | 0 | 0 | -0.061 | 0 | f^exo |
| 2019 | ampia | raccordo | tutti | 1.003 PLR | 0.987 PLR | -0.016 | 0 | 0 | -0.016 | 0 | f^exo |
| 2019 | ampia | raccordo | non importabili | 1.103 CHE | 1.094 CHE | -0.009 | 0 | 0 | -0.009 | 0 | f^exo |
| 2019 | prudente | catena | tutti | 0.789 OTR | 0.734 ELC | -0.055 | 0 | 0 | -0.055 | 0 | f^exo |
| 2019 | prudente | catena | non importabili | 0.795 NMM | 0.734 ELC | -0.061 | 0 | 0 | -0.061 | 0 | f^exo |
| 2019 | prudente | raccordo | tutti | 0.925 AGR | 0.911 AGR | -0.014 | 0 | 0 | -0.014 | 0 | f^exo |
| 2019 | prudente | raccordo | non importabili | 0.968 RET | 0.964 RET | -0.005 | 0 | 0 | -0.005 | 0 | f^exo |

Input per gruppo (`differenze_input_per_gruppo.csv`, capacità di J\* del raccordo, 320 righe), scarto relativo oltre 1.0e-12: capacità 0 righe (scarto massimo 2.2e-16, arrotondamento di ū·C / ū), ū 0 righe, f^exo 310 righe.

## 4. File e impronte

- `data/pp3/f4/`: `confronto_preliminare.csv`, `controlli.csv`, `differenze_input_per_gruppo.csv`, `input_PP2.csv`, `lambda_per_gruppo.csv`, `minimi_lambda.csv`, `passo0_riproduzione.csv`, `passo0_stdout_script_preliminare.txt`.
- `receipts/PP3/F4/`: `manifest_F4.toml` (uscite, input, codice), `impronte_F4.csv`, questa ricevuta.
- Script: `scripts/build_pp3_f4.jl` (`julia --project=. scripts/build_pp3_f4.jl`); passo 0: `scripts/passo2_3_capacita_lambda.jl` della verifica preliminare.

Consegnata in attesa di approvazione; approvazione in fondo.

## Approvazione (21/10/2026)

La ricevuta F4 (codice `690e8dd`, risultati `b36c39c`, manifest `4f39efbf…e728`) è approvata dal committente; testo alla lettera in `receipts/PP3/F4/approvazione_F4.toml`.

- **Approvati come dichiarati:** la capacità di riferimento della F2 come sostituto della catena per τ = 2015–2018; UTL esclusa dal controllo di x_τ, con lo scarto di 2 milioni del 2015 riportato a parte.
- **Lettura registrata, senza effetti sui parametri:** «nella F4 l'investimento E+S previsto dei gruppi di J° è trattato come domanda fissa (insieme C1), mentre in C2 e C3 è endogeno. Per questo i minimi della variante prudente (CONR: 0,699 nel 2016, 0,052 nel 2017, 0,568 nel 2018) sono una stima pessimista».
- **Esito di `Pkg.test()`** (commit `b36c39c`): 251 395 prove superate, 2 fallite, nessun errore. Fallite solo le 2 prove ereditate dalla F3 di S32-PP2 (`test/runtests_f3.jl`, righe 77–78); S32-PP3 F4 1333 su 1333.

Dati e manifest invariati.

Approvata dal committente il 21/10/2026; tag `s32-pp3-F4`. La F5 richiede una nuova riga di approvazione.
