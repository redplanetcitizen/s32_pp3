# Ricevuta della fase F6 — esecuzione (contratto S32-PP2)

Esecuzione delle ottimizzazioni preregistrate (preregistrazione f6d3d2d, manifest ac39eae4…3b90, codice 167d0cb4…8049), autorizzata il 17 ottobre 2026. **Stato: consegnata, in attesa dell'esame del committente; il rapporto finale si redige dopo.**  
Commit dell'esecuzione `2303f02be289` · inizio 2026-10-17T11:00:39 UTC · fine 2026-10-17T11:01:07 UTC · Julia 1.12.7.

## 1. Prova ponte

| Anno | λ | atteso | L2 | atteso | L3 (miliardi di ore) | atteso | Esito |
|---|---|---|---|---|---|---|---|
| 2018 | 1,0 | 1 | 28,0 | 28,0 | 278,1463311 | 278,1463311 | superata |
| 2019 | 0,8837758294 | 0.88377583 | 24,75283072 | 24,75283072 | 258,1325278 | 258,1325278 | superata |

Prova ponte **superata**: la F6 è proseguita.

## 2. Budget e stati delle esecuzioni

Ottimizzazioni eseguite: **200 su 206**, un tentativo ciascuna, nessun rilancio; terminazioni diverse da OPTIMAL: 0. Tempo totale di risoluzione: 5,922 s; massimo 0,459 s.

| Gruppo | certificata | inammissibile | fallimento numerico | non valutabile per dipendenza | non eseguita | totale |
|---|---|---|---|---|---|---|
| prova_ponte | 6 | 0 | 0 | 0 | 0 | 6 |
| istanze | 160 | 0 | 0 | 0 | 0 | 160 |
| prova_di_scala | 0 | 0 | 2 | 6 | 0 | 8 |
| campione_duali | 12 | 0 | 0 | 0 | 0 | 12 |
| ottimi_multipli | 20 | 0 | 0 | 0 | 0 | 20 |

Esito per esecuzione in `data/plan/f6/run_statuses.csv`; registro in `run_register.csv`.

## 3. Esiti, λ e obiettivi per livello

Esito dalla soluzione L1 (L1a in `priority`), tolleranza su λ 10⁻⁶. Obiettivi: L1 = λ (L1a = λ_P, L1b = λ_R), L2 = somma delle quote c/ĉ, L3 = s* (ore minime in miliardi in `logic_pp1`), L4 = media dei margini.

| Configurazione | Origine | Esito | L1 / L1a | L1b | L2 | L3 | L4 |
|---|---|---|---|---|---|---|---|
| central | 2014 | previsione_sostenuta | 1,0 | — | 56,0 | 0,0356026 | 0,107313 |
| central | 2015 | previsione_sostenuta | 1,0 | — | 56,0 | 0,0183161 | 0,122431 |
| central | 2016 | previsione_sostenuta | 1,0 | — | 56,0 | 0,0162048 | 0,0985453 |
| central | 2017 | sostegno_parziale | 0,90117452 | — | 50,533243 | 1,59964e-12 | 0,0263293 |
| central | 2018 | sostegno_parziale | 0,8112319 | — | 45,512091 | 1,05251e-12 | 0,00298268 |
| dF_half | 2014 | previsione_sostenuta | 1,0 | — | 56,0 | 0,0359693 | 0,108514 |
| dF_half | 2015 | previsione_sostenuta | 1,0 | — | 56,0 | 0,0187117 | 0,123591 |
| dF_half | 2016 | previsione_sostenuta | 1,0 | — | 56,0 | 0,0183708 | 0,0987701 |
| dF_half | 2017 | sostegno_parziale | 0,91512765 | — | 51,311091 | 1,74318e-12 | 0,0329003 |
| dF_half | 2018 | sostegno_parziale | 0,82790488 | — | 46,432958 | 1,29189e-12 | 0,00438999 |
| logic_pp1 | 2014 | previsione_sostenuta | 1,0 | — | 28,0 | 262,461 | — |
| logic_pp1 | 2015 | sostegno_parziale | 0,86944234 | — | 24,35231 | 241,282 | — |
| logic_pp1 | 2016 | sostegno_parziale | 0,83806908 | — | 23,478632 | 239,205 | — |
| logic_pp1 | 2017 | sostegno_parziale | 0,59289056 | — | 16,602843 | 189,532 | — |
| logic_pp1 | 2018 | sostegno_parziale | 0,46016918 | — | 12,888235 | 166,105 | — |
| phi025 | 2014 | previsione_sostenuta | 1,0 | — | 56,0 | 0,0356082 | 0,107317 |
| phi025 | 2015 | previsione_sostenuta | 1,0 | — | 56,0 | 0,0183269 | 0,122419 |
| phi025 | 2016 | previsione_sostenuta | 1,0 | — | 56,0 | 0,0162093 | 0,0985432 |
| phi025 | 2017 | sostegno_parziale | 0,90122193 | — | 50,535663 | 1,60593e-12 | 0,0263556 |
| phi025 | 2018 | sostegno_parziale | 0,81128962 | — | 45,515144 | 1,17687e-12 | 0,0029828 |
| priority | 2014 | previsione_sostenuta | 1,0 | 1,0 | 56,0 | 0,0356026 | 0,107313 |
| priority | 2015 | previsione_sostenuta | 1,0 | 1,0 | 56,0 | 0,0183161 | 0,122431 |
| priority | 2016 | previsione_sostenuta | 1,0 | 1,0 | 56,0 | 0,0162048 | 0,0985453 |
| priority | 2017 | previsione_sostenuta | 1,0 | 0,8037047 | 47,015746 | 9,58185e-13 | 0,009727 |
| priority | 2018 | previsione_sostenuta | 1,0 | 0,64243167 | 39,589849 | 8,48094e-13 | 0,0140736 |
| reactivation | 2014 | previsione_sostenuta | 1,0 | — | 56,0 | 0,0356007 | 0,113493 |
| reactivation | 2015 | previsione_sostenuta | 1,0 | — | 56,0 | 0,0183131 | 0,122442 |
| reactivation | 2016 | previsione_sostenuta | 1,0 | — | 56,0 | 0,0161932 | 0,0985942 |
| reactivation | 2017 | sostegno_parziale | 0,90115424 | — | 50,532092 | 1,6385e-12 | 0,0334692 |
| reactivation | 2018 | sostegno_parziale | 0,81120165 | — | 45,510773 | 1,02361e-12 | 0,0091096 |
| w1 | 2014 | previsione_sostenuta | 1,0 | — | 28,0 | 0,0363444 | 0,0768679 |
| w1 | 2015 | previsione_sostenuta | 1,0 | — | 28,0 | 0,00259375 | 0,0495876 |
| w1 | 2016 | sostegno_parziale | 0,99050344 | — | 27,741689 | 9,21837e-12 | 0,0717843 |
| w1 | 2017 | sostegno_parziale | 0,77570551 | — | 21,779241 | 6,79192e-13 | 0,0289948 |
| w1 | 2018 | sostegno_parziale | 0,70834401 | — | 19,837718 | 5,45319e-12 | 0,0227284 |
| w3 | 2014 | previsione_sostenuta | 1,0 | — | 84,0 | 0,0352919 | 0,114707 |
| w3 | 2015 | previsione_sostenuta | 1,0 | — | 84,0 | 0,0185456 | 0,103847 |
| w3 | 2016 | previsione_sostenuta | 1,0 | — | 84,0 | 0,016247 | 0,106905 |
| w3 | 2017 | sostegno_parziale | 0,90695716 | — | 76,316864 | 3,24818e-12 | 0,0317361 |
| w3 | 2018 | sostegno_parziale | 0,81188992 | — | 68,43638 | 2,05053e-12 | 0,00253452 |

In `priority` l'esito si classifica sulla soluzione L1a (λ_P), come preregistrato: alle origini 2017 e 2018 λ_P = 1 e l'esito è «previsione sostenuta», mentre λ_R è parziale (sezione 8).

Certificazione: residui massimi scalati fra tutte le soluzioni certificate — primale 5,0e-9, duale 5,47e-12, gap 3,97e-9.

## 4. Informatività di L3

| Configurazione | Origine | s* | s₀ | Classe | Righe al minimo |
|---|---|---|---|---|---|
| central | 2014 | 0,0356026 | 0,0356 | informativo | importazioni_totale:1|totale; importazioni_prodotto:1|UTL; importazioni_prodotto:1|MET; importazioni_prodotto:1|FAB … (69) |
| central | 2015 | 0,0183161 | 0,0183 | informativo | importazioni_totale:1|totale; importazioni_prodotto:1|AGR; importazioni_prodotto:1|MIN; importazioni_prodotto:1|MET … (63) |
| central | 2016 | 0,0162048 | 0,0162 | informativo | importazioni_totale:1|totale; importazioni_prodotto:1|MET; importazioni_prodotto:1|FAB; importazioni_prodotto:1|MAC … (70) |
| central | 2017 | 1,59964e-12 | -2,14e-8 | non_informativo | importazioni_totale:1|totale; importazioni_prodotto:1|AGR; importazioni_prodotto:1|UTL; importazioni_prodotto:1|MET … (81) |
| central | 2018 | 1,05251e-12 | -1,88e-8 | non_informativo | importazioni_prodotto:1|AGR; importazioni_prodotto:1|MIN; importazioni_prodotto:1|UTL; importazioni_prodotto:1|MET … (86) |
| dF_half | 2014 | 0,0359693 | 0,036 | informativo | importazioni_totale:1|totale; importazioni_prodotto:1|UTL; importazioni_prodotto:1|MET; importazioni_prodotto:1|FAB … (69) |
| dF_half | 2015 | 0,0187117 | 0,0187 | informativo | importazioni_totale:1|totale; importazioni_prodotto:1|AGR; importazioni_prodotto:1|MIN; importazioni_prodotto:1|MET … (63) |
| dF_half | 2016 | 0,0183708 | 0,0184 | informativo | importazioni_totale:1|totale; importazioni_prodotto:1|MET; importazioni_prodotto:1|FAB; importazioni_prodotto:1|MAC … (70) |
| dF_half | 2017 | 1,74318e-12 | -2,17e-8 | non_informativo | importazioni_totale:1|totale; importazioni_prodotto:1|AGR; importazioni_prodotto:1|UTL; importazioni_prodotto:1|MET … (80) |
| dF_half | 2018 | 1,29189e-12 | -1,95e-8 | non_informativo | importazioni_totale:1|totale; importazioni_prodotto:1|MIN; importazioni_prodotto:1|UTL; importazioni_prodotto:1|MET … (86) |
| phi025 | 2014 | 0,0356082 | 0,0356 | informativo | importazioni_totale:1|totale; importazioni_prodotto:1|UTL; importazioni_prodotto:1|MET; importazioni_prodotto:1|FAB … (69) |
| phi025 | 2015 | 0,0183269 | 0,0183 | informativo | importazioni_totale:1|totale; importazioni_prodotto:1|AGR; importazioni_prodotto:1|MIN; importazioni_prodotto:1|MET … (63) |
| phi025 | 2016 | 0,0162093 | 0,0162 | informativo | importazioni_totale:1|totale; importazioni_prodotto:1|MET; importazioni_prodotto:1|FAB; importazioni_prodotto:1|MAC … (70) |
| phi025 | 2017 | 1,60593e-12 | -2,14e-8 | non_informativo | importazioni_totale:1|totale; importazioni_prodotto:1|AGR; importazioni_prodotto:1|UTL; importazioni_prodotto:1|MET … (81) |
| phi025 | 2018 | 1,17687e-12 | -2,14e-8 | non_informativo | importazioni_prodotto:1|AGR; importazioni_prodotto:1|MIN; importazioni_prodotto:1|UTL; importazioni_prodotto:1|MET … (86) |
| priority | 2014 | 0,0356026 | 0,0356 | informativo | importazioni_totale:1|totale; importazioni_prodotto:1|UTL; importazioni_prodotto:1|MET; importazioni_prodotto:1|FAB … (69) |
| priority | 2015 | 0,0183161 | 0,0183 | informativo | importazioni_totale:1|totale; importazioni_prodotto:1|AGR; importazioni_prodotto:1|MIN; importazioni_prodotto:1|MET … (63) |
| priority | 2016 | 0,0162048 | 0,0162 | informativo | importazioni_totale:1|totale; importazioni_prodotto:1|MET; importazioni_prodotto:1|FAB; importazioni_prodotto:1|MAC … (70) |
| priority | 2017 | 9,58185e-13 | -2,08e-8 | non_informativo | importazioni_prodotto:1|AGR; importazioni_prodotto:1|MIN; importazioni_prodotto:1|UTL; importazioni_prodotto:1|MET … (85) |
| priority | 2018 | 8,48094e-13 | -1,85e-8 | non_informativo | importazioni_prodotto:1|AGR; importazioni_prodotto:1|MIN; importazioni_prodotto:1|UTL; importazioni_prodotto:1|MET … (85) |
| reactivation | 2014 | 0,0356007 | 0,0356 | informativo | importazioni_totale:1|totale; importazioni_prodotto:1|UTL; importazioni_prodotto:1|MET; importazioni_prodotto:1|FAB … (60) |
| reactivation | 2015 | 0,0183131 | 0,0183 | informativo | importazioni_totale:1|totale; importazioni_prodotto:1|AGR; importazioni_prodotto:1|MIN; importazioni_prodotto:1|MET … (63) |
| reactivation | 2016 | 0,0161932 | 0,0162 | informativo | importazioni_totale:1|totale; importazioni_prodotto:1|MET; importazioni_prodotto:1|FAB; importazioni_prodotto:1|MAC … (70) |
| reactivation | 2017 | 1,6385e-12 | -2,14e-8 | non_informativo | importazioni_totale:1|totale; importazioni_prodotto:1|AGR; importazioni_prodotto:1|UTL; importazioni_prodotto:1|MET … (74) |
| reactivation | 2018 | 1,02361e-12 | -1,88e-8 | non_informativo | importazioni_prodotto:1|AGR; importazioni_prodotto:1|MIN; importazioni_prodotto:1|UTL; importazioni_prodotto:1|MET … (76) |
| w1 | 2014 | 0,0363444 | 0,0363 | informativo | importazioni_totale:totale; importazioni_prodotto:UTL; importazioni_prodotto:MET; importazioni_prodotto:FAB … (41) |
| w1 | 2015 | 0,00259375 | 0,00259 | informativo | importazioni_totale:totale; importazioni_prodotto:UTL; importazioni_prodotto:MET; importazioni_prodotto:FAB … (41) |
| w1 | 2016 | 9,21837e-12 | -2,52e-8 | non_informativo | importazioni_totale:totale; importazioni_prodotto:AGR; importazioni_prodotto:MET; importazioni_prodotto:FAB … (38) |
| w1 | 2017 | 6,79192e-13 | -1,89e-8 | non_informativo | importazioni_prodotto:AGR; importazioni_prodotto:MIN; importazioni_prodotto:UTL; importazioni_prodotto:MET … (43) |
| w1 | 2018 | 5,45319e-12 | -1,12e-8 | non_informativo | importazioni_prodotto:AGR; importazioni_prodotto:MIN; importazioni_prodotto:UTL; importazioni_prodotto:MET … (45) |
| w3 | 2014 | 0,0352919 | 0,0353 | informativo | importazioni_totale:1|totale; importazioni_prodotto:1|UTL; importazioni_prodotto:1|MET; importazioni_prodotto:1|FAB … (99) |
| w3 | 2015 | 0,0185456 | 0,0185 | informativo | importazioni_totale:1|totale; importazioni_prodotto:1|AGR; importazioni_prodotto:1|MIN; importazioni_prodotto:1|MET … (96) |
| w3 | 2016 | 0,016247 | 0,0162 | informativo | importazioni_totale:1|totale; importazioni_prodotto:1|MET; importazioni_prodotto:1|FAB; importazioni_prodotto:1|MAC … (97) |
| w3 | 2017 | 3,24818e-12 | -2,22e-8 | non_informativo | importazioni_totale:1|totale; importazioni_prodotto:1|AGR; importazioni_prodotto:1|UTL; importazioni_prodotto:1|MET … (115) |
| w3 | 2018 | 2,05053e-12 | -2,47e-8 | non_informativo | importazioni_prodotto:1|AGR; importazioni_prodotto:1|MIN; importazioni_prodotto:1|UTL; importazioni_prodotto:1|MET … (125) |

Con s* ≈ 10⁻¹², s₀ risulta negativo (circa −2·10⁻⁸): la derivata dai prezzi ombra delle righe di ancoraggio è unilaterale in una base degenere (par. 8) e l'estrapolazione supera lo zero; la classificazione «non informativo» non dipende da questo, perché anche s* è nullo entro la soglia.

## 5. Vincoli limitanti per λ (L1, L1a in priority)

Attivo se scarto ≤ 10⁻⁷ G_i in unità originali; limitante se anche |S_i| > 10⁻⁶; ordine per |S_i| decrescente, descrittivo. Per ogni esecuzione: numero di vincoli limitanti e i 5 con |S_i| maggiore; elenco completo in `data/plan/f6/attribution.csv`. Con λ = 1 il limite è il tetto di λ stesso e nessuna riga ha |S_i| > 10⁻⁶.

| Configurazione | Origine | Limitanti | I 5 con |S_i| maggiore (vincolo riga: S_i) |
|---|---|---|---|
| central | 2014 | 0 | — |
| central | 2015 | 0 | — |
| central | 2016 | 0 | — |
| central | 2017 | 92 | V3a 1|OTR: 2,853; V3b 1|OTR: 2,818; V8cap 1|OTR: 0,6667; V3a 1|ELC: 0,1001; V3b 2|ELC: 0,08959 |
| central | 2018 | 97 | V3a 1|OTR: 2,729; V3b 1|OTR: 2,698; V8cap 1|OTR: 0,6479; V3a 1|CHE: 0,111; V3b 2|CHE: 0,09992 |
| dF_half | 2014 | 0 | — |
| dF_half | 2015 | 0 | — |
| dF_half | 2016 | 0 | — |
| dF_half | 2017 | 90 | V3a 1|OTR: 2,833; V3b 1|OTR: 2,798; V8cap 1|OTR: 0,6617; V3a 1|ELC: 0,103; V3b 2|ELC: 0,08949 |
| dF_half | 2018 | 95 | V3a 1|OTR: 2,643; V3b 1|OTR: 2,612; V8cap 1|OTR: 0,6264; V3a 1|CHE: 0,1172; V3b 2|CHE: 0,09952 |
| logic_pp1 | 2014 | 0 | — |
| logic_pp1 | 2015 | 45 | V3a ELT: 1,866; V3b ELT: 1,855; V8cap ELT: 1,348; V3a CHE: 0,07716; V3a ELC: 0,06681 |
| logic_pp1 | 2016 | 48 | V3a ELT: 1,844; V3b ELT: 1,833; V8cap ELT: 1,349; V3a CHE: 0,07643; V3a ELC: 0,06419 |
| logic_pp1 | 2017 | 42 | V3a MAC: 4,731; V3b MAC: 4,535; V8cap MAC: 2,012; V6 MAC: 0,1951; V8cap MOT: 0,1555 |
| logic_pp1 | 2018 | 48 | V3a MAC: 2,475; V3b MAC: 2,37; V8cap MAC: 1,162; V3a MIN: 0,268; V6 MIN: 0,2068 |
| phi025 | 2014 | 0 | — |
| phi025 | 2015 | 0 | — |
| phi025 | 2016 | 0 | — |
| phi025 | 2017 | 92 | V3a 1|OTR: 2,853; V3b 1|OTR: 2,818; V8cap 1|OTR: 0,6666; V3a 1|ELC: 0,1001; V3b 2|ELC: 0,08958 |
| phi025 | 2018 | 97 | V3a 1|OTR: 2,729; V3b 1|OTR: 2,698; V8cap 1|OTR: 0,6479; V3a 1|CHE: 0,111; V3b 2|CHE: 0,09992 |
| priority | 2014 | 0 | — |
| priority | 2015 | 0 | — |
| priority | 2016 | 0 | — |
| priority | 2017 | 0 | — |
| priority | 2018 | 0 | — |
| reactivation | 2014 | 0 | — |
| reactivation | 2015 | 0 | — |
| reactivation | 2016 | 0 | — |
| reactivation | 2017 | 85 | V3b 1|OTR: 2,819; V8cap 1|OTR: 0,6667; V3a 1|ELC: 0,1001; V3b 2|ELC: 0,08959; V8cap 2|ELC: 0,08824 |
| reactivation | 2018 | 87 | V3b 1|OTR: 2,698; V8cap 1|OTR: 0,6479; V3a 1|CHE: 0,1109; V3b 2|CHE: 0,09991; V3a 1|ELC: 0,08499 |
| w1 | 2014 | 0 | — |
| w1 | 2015 | 0 | — |
| w1 | 2016 | 49 | V3a ELT: 1,972; V3b ELT: 1,959; V8cap ELT: 1,437; V3a CHE: 0,08689; V8bal : 0,07581 |
| w1 | 2017 | 54 | V3a OTR: 2,997; V3b OTR: 2,961; V8cap OTR: 0,7035; V3a ELC: 0,1062; V6 ELC: 0,07327 |
| w1 | 2018 | 56 | V3a MAC: 3,379; V3b MAC: 3,235; V8cap MAC: 1,577; V3a ELC: 0,2187; V3a MOT: 0,1624 |
| w3 | 2014 | 0 | — |
| w3 | 2015 | 0 | — |
| w3 | 2016 | 0 | — |
| w3 | 2017 | 120 | V3a 1|OTR: 2,613; V3b 1|OTR: 2,581; V8cap 1|OTR: 0,6105; V3a 1|CHE: 0,1251; V3b 2|CHE: 0,11 |
| w3 | 2018 | 131 | V3a 1|OTR: 2,709; V3b 1|OTR: 2,677; V8cap 1|OTR: 0,643; V3a 1|CHE: 0,1103; V3b 2|CHE: 0,0992 |

## 6. Settori con S < 0 sulla capacità complessiva (V3a)

| Configurazione | Origine | Settore | S | Classe |
|---|---|---|---|---|
| central | 2017 | 1|MIN | -8,52569e-5 | limitante |
| central | 2017 | 1|MET | -2,45688e-5 | limitante |
| central | 2018 | 1|MIN | -8,7921e-5 | limitante |
| dF_half | 2017 | 1|MIN | -9,07931e-5 | limitante |
| dF_half | 2017 | 1|MET | -2,62822e-5 | limitante |
| dF_half | 2018 | 1|MIN | -9,66967e-5 | limitante |
| phi025 | 2017 | 1|MIN | -4,26373e-5 | limitante |
| phi025 | 2017 | 1|MET | -1,22864e-5 | limitante |
| phi025 | 2018 | 1|MIN | -4,39653e-5 | limitante |
| reactivation | 2017 | 1|MIN | -8,52459e-5 | limitante |
| reactivation | 2017 | 1|MET | -2,45664e-5 | limitante |
| reactivation | 2018 | 1|MIN | -8,79133e-5 | limitante |
| w1 | 2016 | MIN | -0,000839605 | limitante |
| w1 | 2016 | MET | -0,000140122 | limitante |
| w1 | 2016 | MAC | -0,000128236 | limitante |
| w1 | 2016 | ELC | -6,9891e-5 | limitante |
| w1 | 2016 | OTR | -6,69826e-5 | limitante |
| w1 | 2017 | MIN | -3,22065e-5 | limitante |
| w1 | 2017 | CHE | -2,82968e-5 | limitante |
| w1 | 2017 | FAB | -1,79856e-5 | limitante |
| w1 | 2017 | MET | -1,13789e-5 | limitante |
| w1 | 2017 | MOT | -1,11719e-5 | limitante |
| w1 | 2017 | ELT | -1,72961e-6 | limitante |
| w1 | 2018 | CHE | -0,00027306 | limitante |
| w1 | 2018 | MIN | -0,000251128 | limitante |
| w1 | 2018 | MET | -0,000154135 | limitante |
| w1 | 2018 | ELT | -2,16474e-5 | limitante |
| w3 | 2017 | 1|MIN | -9,73167e-5 | limitante |

## 7. Lavoro: scarto e duale di V7

Scarto in milioni di ore; prezzo ombra = derivata dell'obiettivo del livello rispetto al termine noto (in scala). Livello L1 (L1a) e ultimo livello; ore / H del primo anno dall'ultimo livello.

| Configurazione | Origine | Anno | scarto L1 | prezzo ombra L1 | scarto ultimo livello | prezzo ombra ultimo livello | ore / H |
|---|---|---|---|---|---|---|---|
| central | 2014 | 2015 | 0,0 | 0,0 | 12164,6 | 0,0 | 0,95609 |
| central | 2014 | 2016 | 0,0 | 0,0 | 8209,6 | 0,0 | 0,97036 |
| central | 2015 | 2016 | 418,136 | 0,0 | 8070,38 | 0,0 | 0,97109 |
| central | 2015 | 2017 | 0,0 | 0,0 | 3473,87 | 0,0 | 0,98756 |
| central | 2016 | 2017 | 6196,26 | 0,0 | 11171,5 | 0,0 | 0,96121 |
| central | 2016 | 2018 | 0,0 | 0,0 | 10123,0 | 0,0 | 0,96526 |
| central | 2017 | 2018 | 35907,1 | 0,0 | 35907,1 | 0,0 | 0,8768 |
| central | 2017 | 2019 | 33522,4 | 0,0 | 33522,3 | 0,0 | 0,88635 |
| central | 2018 | 2019 | 58153,9 | 0,0 | 58153,8 | 0,0 | 0,80523 |
| central | 2018 | 2020 | 57945,1 | 0,0 | 57945,1 | 0,0 | 0,80879 |
| dF_half | 2014 | 2015 | 0,0 | 0,0 | 12192,2 | 0,0 | 0,95599 |
| dF_half | 2014 | 2016 | 0,0 | 0,0 | 8199,56 | 0,0 | 0,9704 |
| dF_half | 2015 | 2016 | 298,593 | 0,0 | 8070,02 | 0,0 | 0,97109 |
| dF_half | 2015 | 2017 | 0,0 | 0,0 | 3506,32 | 0,0 | 0,98744 |
| dF_half | 2016 | 2017 | 4768,53 | 0,0 | 11876,0 | 0,0 | 0,95876 |
| dF_half | 2016 | 2018 | 0,0 | 0,0 | 10078,4 | 0,0 | 0,96542 |
| dF_half | 2017 | 2018 | 32799,7 | 0,0 | 32799,7 | 0,0 | 0,88746 |
| dF_half | 2017 | 2019 | 30189,6 | 0,0 | 30189,5 | 0,0 | 0,89765 |
| dF_half | 2018 | 2019 | 54398,8 | 0,0 | 54398,8 | 0,0 | 0,81781 |
| dF_half | 2018 | 2020 | 54075,6 | 0,0 | 54075,5 | 0,0 | 0,82156 |
| logic_pp1 | 2014 | 2015 | 0,0 | 0,0 | 14545,5 | 0,0 | 0,94749 |
| logic_pp1 | 2015 | 2016 | 37886,3 | 0,0 | 37886,3 | 0,0 | 0,86429 |
| logic_pp1 | 2016 | 2017 | 48786,2 | 0,0 | 48786,2 | 0,0 | 0,8306 |
| logic_pp1 | 2017 | 2018 | 101919,0 | 0,0 | 101919,0 | 0,0 | 0,6503 |
| logic_pp1 | 2018 | 2019 | 132478,0 | 0,0 | 132478,0 | 0,0 | 0,55631 |
| phi025 | 2014 | 2015 | 0,0 | 0,0 | 12171,2 | 0,0 | 0,95606 |
| phi025 | 2014 | 2016 | 0,0 | 0,0 | 8221,68 | 0,0 | 0,97032 |
| phi025 | 2015 | 2016 | 421,631 | 0,0 | 8086,3 | 0,0 | 0,97103 |
| phi025 | 2015 | 2017 | 0,0 | 0,0 | 3485,16 | 0,0 | 0,98752 |
| phi025 | 2016 | 2017 | 6243,67 | 0,0 | 11177,9 | 0,0 | 0,96119 |
| phi025 | 2016 | 2018 | 0,0 | 0,0 | 10130,6 | 0,0 | 0,96524 |
| phi025 | 2017 | 2018 | 35908,2 | 0,0 | 35908,2 | 0,0 | 0,8768 |
| phi025 | 2017 | 2019 | 33518,2 | 0,0 | 33518,1 | 0,0 | 0,88637 |
| phi025 | 2018 | 2019 | 58150,1 | 0,0 | 58150,0 | 0,0 | 0,80525 |
| phi025 | 2018 | 2020 | 57936,4 | 0,0 | 57936,5 | 0,0 | 0,80882 |
| priority | 2014 | 2015 | 107850,0 | 0,0 | 12164,6 | 0,0 | 0,95609 |
| priority | 2014 | 2016 | 106181,0 | 0,0 | 8209,6 | 0,0 | 0,97036 |
| priority | 2015 | 2016 | 106026,0 | 0,0 | 8070,38 | 0,0 | 0,97109 |
| priority | 2015 | 2017 | 105277,0 | 0,0 | 3473,87 | 0,0 | 0,98756 |
| priority | 2016 | 2017 | 110241,0 | 0,0 | 11171,5 | 0,0 | 0,96121 |
| priority | 2016 | 2018 | 112623,0 | 0,0 | 10123,0 | 0,0 | 0,96526 |
| priority | 2017 | 2018 | 112840,0 | 0,0 | 37505,4 | 0,0 | 0,87132 |
| priority | 2017 | 2019 | 115025,0 | 0,0 | 35649,1 | 0,0 | 0,87914 |
| priority | 2018 | 2019 | 118462,0 | 0,0 | 58165,7 | 0,0 | 0,80519 |
| priority | 2018 | 2020 | 120619,0 | 0,0 | 58122,4 | 0,0 | 0,80821 |
| reactivation | 2014 | 2015 | 0,0 | 0,0 | 12156,3 | 0,0 | 0,95612 |
| reactivation | 2014 | 2016 | 0,0 | 0,0 | 8209,65 | 0,0 | 0,97036 |
| reactivation | 2015 | 2016 | 739,825 | 0,0 | 8069,97 | 0,0 | 0,97109 |
| reactivation | 2015 | 2017 | 0,0 | 0,0 | 3459,03 | 0,0 | 0,98761 |
| reactivation | 2016 | 2017 | 4006,67 | 0,0 | 11153,4 | 0,0 | 0,96127 |
| reactivation | 2016 | 2018 | 0,0 | 0,0 | 10118,7 | 0,0 | 0,96528 |
| reactivation | 2017 | 2018 | 35899,5 | 0,0 | 35899,5 | 0,0 | 0,87683 |
| reactivation | 2017 | 2019 | 33523,9 | 0,0 | 33523,8 | 0,0 | 0,88635 |
| reactivation | 2018 | 2019 | 58145,1 | 0,0 | 58145,1 | 0,0 | 0,80526 |
| reactivation | 2018 | 2020 | 57952,2 | 0,0 | 57952,2 | 0,0 | 0,80877 |
| w1 | 2014 | 2015 | 0,0 | 0,0 | 12214,1 | 0,0 | 0,95591 |
| w1 | 2015 | 2016 | 2230,89 | 0,0 | 8411,06 | 0,0 | 0,96987 |
| w1 | 2016 | 2017 | 14554,7 | 0,0 | 14554,7 | 0,0 | 0,94946 |
| w1 | 2017 | 2018 | 63101,4 | 0,0 | 63101,4 | 0,0 | 0,78349 |
| w1 | 2018 | 2019 | 80484,9 | 0,0 | 80484,9 | 0,0 | 0,73044 |
| w3 | 2014 | 2015 | 3514,43 | 0,0 | 12142,8 | 0,0 | 0,95616 |
| w3 | 2014 | 2016 | 0,0 | 0,0 | 7929,81 | 0,0 | 0,97137 |
| w3 | 2014 | 2017 | 0,0 | 0,0 | 5573,07 | 0,0 | 0,97988 |
| w3 | 2015 | 2016 | 593,164 | 0,0 | 8066,12 | 0,0 | 0,97111 |
| w3 | 2015 | 2017 | 0,0 | 0,0 | 3338,77 | 0,0 | 0,98804 |
| w3 | 2015 | 2018 | 0,0 | 0,0 | 0,0 | 3,251 | 1,0 |
| w3 | 2016 | 2017 | 6323,21 | 0,0 | 11091,9 | 0,0 | 0,96149 |
| w3 | 2016 | 2018 | 0,0 | 0,0 | 10035,2 | 0,0 | 0,96556 |
| w3 | 2016 | 2019 | 0,0 | 0,0 | 8875,53 | 0,0 | 0,9699 |
| w3 | 2017 | 2018 | 34624,9 | 0,0 | 34624,9 | 0,0 | 0,8812 |
| w3 | 2017 | 2019 | 32314,6 | 0,0 | 32314,5 | 0,0 | 0,89045 |
| w3 | 2017 | 2020 | 31163,1 | 0,0 | 31163,0 | 0,0 | 0,8956 |
| w3 | 2018 | 2019 | 58020,7 | 0,0 | 58020,7 | 0,0 | 0,80568 |
| w3 | 2018 | 2020 | 57822,4 | 0,0 | 57822,4 | 0,0 | 0,8092 |
| w3 | 2018 | 2021 | 57917,6 | 0,0 | 57917,5 | 0,0 | 0,81166 |

## 8. λ_P e λ_R (priority) e quote non sostenute

λ_P e λ_R dagli obiettivi di L1a e L1b (gli stessi valori, entro ε, valgono in tutta la finestra). Per confronto, λ comune della centrale.

| Origine | λ_P | λ_R | quota non sostenuta P | quota non sostenuta R | λ centrale |
|---|---|---|---|---|---|
| 2014 | 1,0 | 1,0 | 0,0 | 0,0 | 1,0 |
| 2015 | 1,0 | 1,0 | 0,0 | 0,0 | 1,0 |
| 2016 | 1,0 | 1,0 | 0,0 | 0,0 | 1,0 |
| 2017 | 1,0 | 0,8037047 | 0,0 | 0,1963 | 0,90117452 |
| 2018 | 1,0 | 0,64243167 | 0,0 | 0,3576 | 0,8112319 |

## 9. Prove e diagnostiche

**Prova di scala** (milioni, V9 non normalizzate): **non superata, fallimento numerico**. Le esecuzioni scale.2017.L1 e scale.2018.L1 sono terminate OPTIMAL per HiGHS ma la soluzione non ha superato la certificazione preregistrata (residui scalati, gap e complementarità ≤ 10⁻⁷); per regola sono fallimenti numerici, senza rilancio, e i livelli successivi sono non valutabili per dipendenza (6 esecuzioni non eseguite, budget non riallocato). Lacuna dichiarata: il codice preregistrato scrive i valori della certificazione solo per le catene, non per la prova di scala, quindi i residui che hanno fatto fallire la certificazione non sono nelle tavole e non si possono ricostruire senza risolvere di nuovo.

| Origine | Livello | centrale | unità originali | differenza | esito | piano |
|---|---|---|---|---|---|---|
| 2017 | L1 | 0,9011745201 | — | — | non_valutabile | non_valutabile |
| 2017 | L2 | 50,53324323 | — | — | non_valutabile | non_valutabile |
| 2017 | L3 | 1,599635975e-12 | — | — | non_valutabile | non_valutabile |
| 2017 | L4 | 0,02632931292 | — | — | non_valutabile | non_valutabile |
| 2018 | L1 | 0,8112318971 | — | — | non_valutabile | non_valutabile |
| 2018 | L2 | 45,51209053 | — | — | non_valutabile | non_valutabile |
| 2018 | L3 | 1,052513075e-12 | — | — | non_valutabile | non_valutabile |
| 2018 | L4 | 0,002982681154 | — | — | non_valutabile | non_valutabile |

**Campione dei duali** (θ = 10⁻³):

| Esecuzione | Riga | S | S·θ | Δz osservato | esito |
|---|---|---|---|---|---|
| duals.2017.L1.C_apertura | OTR | 2,8533 | 0,0028533 | 0,00285231 | conforme |
| duals.2017.L1.x_fix_ridotto | ELC | 0,00892227 | 8,92227e-6 | 8,92227e-6 | conforme |
| duals.2017.L1.B_est | — | 0,0459564 | 4,59564e-5 | 4,58147e-5 | conforme |
| duals.2017.L3.C_apertura | OTR | 0,676643 | 0,000676643 | 0,000676643 | conforme |
| duals.2017.L3.x_fix_ridotto | ELC | 0,00211587 | 2,11587e-6 | 2,11587e-6 | conforme |
| duals.2017.L3.B_est | — | 0,0108983 | 1,08983e-5 | 1,08633e-5 | conforme |
| duals.2018.L1.C_apertura | OTR | 2,72946 | 0,00272946 | 0,00272946 | conforme |
| duals.2018.L1.x_fix_ridotto | ELC | 0,0104672 | 1,04672e-5 | 1,04672e-5 | conforme |
| duals.2018.L1.B_est | — | 0,0129762 | 1,29762e-5 | 1,29762e-5 | conforme |
| duals.2018.L3.C_apertura | OTR | 0,631546 | 0,000631546 | 0,000631546 | conforme |
| duals.2018.L3.x_fix_ridotto | ELC | 0,00242191 | 2,42191e-6 | 2,42191e-6 | conforme |
| duals.2018.L3.B_est | — | 0,00300245 | 3,00245e-6 | 3,00245e-6 | conforme |

**Ottimi multipli** (J del primo anno, milioni):

| Origine | Settore | J centrale | minimo | massimo | ampiezza relativa | segnale |
|---|---|---|---|---|---|---|
| 2017 | MAC | 13612,0 | 13612,0 | 13612,0 | 1,15e-10 | entro |
| 2017 | OTR | 9785,06 | 9785,06 | 9785,06 | 3,44e-10 | entro |
| 2017 | ELC | 5205,94 | 5205,94 | 5205,94 | 1,56e-9 | entro |
| 2017 | PLR | 5165,47 | 5165,47 | 5165,47 | 1,38e-9 | entro |
| 2017 | NMM | 3284,79 | 3284,79 | 3284,79 | 5,78e-10 | entro |
| 2018 | CHE | 19809,3 | 19809,3 | 19809,3 | 3,13e-11 | entro |
| 2018 | MOT | 16020,7 | 16020,7 | 16020,7 | -2,89e-10 | entro |
| 2018 | MAC | 12983,2 | 12983,2 | 12983,2 | 4,83e-11 | entro |
| 2018 | ELC | 10361,4 | 10361,4 | 10361,4 | 5,99e-11 | entro |
| 2018 | FAB | 9717,52 | 9717,52 | 9717,52 | 5,11e-11 | entro |

## 10. Valutatore (solo descrittivo)

Errore della previsione R0 (WAPE ai prezzi 2017) per origine e orizzonte: 2014+1 0,0235; 2014+2 0,0353; 2014+3 0,0465; 2014+4 0,0555; 2015+1 0,0155; 2015+2 0,0197; 2015+3 0,0294; 2015+4 0,0421; 2016+1 0,00967; 2016+2 0,0149; 2016+3 0,0283; 2017+1 0,0135; 2017+2 0,0288; 2018+1 0,0147.

Consumo degli anni applicati, configurazione centrale (milioni ai prezzi 2017): 

| Anno | previsto | pianificato | osservato | errore della previsione | scarto dal consumo previsto |
|---|---|---|---|---|---|
| 2015 | 1,510583e7 | 1,5105829e7 | 1,5362352e7 | -256522,0 | 1,51058 |
| 2016 | 1,559873e7 | 1,5598728e7 | 1,5694462e7 | -95732,3 | 1,55987 |
| 2017 | 1,5975216e7 | 1,5975214e7 | 1,6015788e7 | -40572,0 | 1,59752 |
| 2018 | 1,631699e7 | 1,4704454e7 | 1,6405476e7 | -88486,3 | 1,61254e6 |
| 2019 | 1,6732705e7 | 1,3574113e7 | 1,6809881e7 | -77176,0 | 3,15859e6 |

Confronto descrittivo con S32-PP1 (modelli e dati diversi): 2018: λ S32-PP1 1,0, λ centrale S32-PP2 0,901174; 2019: λ S32-PP1 0,883776, λ centrale S32-PP2 0,811232.

Tavole complete in `data/evaluation/f6/`: errore della previsione, consumo, ore, importazioni e capacità degli anni applicati, confronto con S32-PP1.

## 11. File

`data/plan/f6/`: `attribution.csv`, `bridge.csv`, `duals_sample.csv`, `esecuzione.json`, `l3.csv`, `levels.csv`, `multiple_optima.csv`, `negative_capacity_S.csv`, `outcomes.csv`, `plan_aggregates.csv`, `plan_capacity.csv`, `plan_consumption.csv`, `plan_imports.csv`, `reports.csv`, `run_register.csv`, `run_statuses.csv`, `scale_test.csv`.  
`data/evaluation/f6/`: `applied_capacity.csv`, `applied_consumption.csv`, `applied_consumption_totals.csv`, `applied_hours.csv`, `applied_imports.csv`, `applied_imports_totals.csv`, `comparison_S32PP1_2018_2019.csv`, `forecast_error_by_origin_horizon.csv`, `forecast_wape_by_origin_horizon.csv`.  
`receipts/F6/`: `esegui_F6.jl`, `compila_ricevuta_F6.jl`, `manifest_F6.toml`, `impronte_F6.csv`, `registro_esecuzione_F6.json`, questa ricevuta.

Nessun parametro, limite o file di codice è stato cambiato in base agli esiti. In attesa dell'esame del committente.
