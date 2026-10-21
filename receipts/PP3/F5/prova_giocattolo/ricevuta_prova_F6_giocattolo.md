# Ricevuta della prova dell'esecutore della F6 sul giocattolo (contratto S32-PP3)

**Scostamento dichiarato**, decisione del committente del 21/10/2026 fuori dalle fasi scritte: provare con risoluzioni il codice nuovo dell'esecutore della F6 prima della F6. Solo istanze del giocattolo; nessun dato reale; il guardiano sui dati reali resta attivo (`config/pp3/f6_autorizzazione.toml`, `approvata = false`, invariata). Eseguita dal commit `cbc53a5b99a8`.

**Risoluzioni usate in questa esecuzione (la ripetizione): 30 su 31**, registro `receipts/PP3/F5/prova_giocattolo/registro_risoluzioni_giocattolo_F6.csv`, aggiornato dal guardiano prima e dopo ogni risoluzione. Esiti archiviati: ottimo 28, rifiutato 1 (conta come consumato), inammissibile 1, altro 0.

**Prima esecuzione** (commit `987d310`): interrotta da un difetto del codice della prova, registro temporaneo perso; registrata come esecuzione consumata con 13–23 risoluzioni (stima 15) e nessun esito utilizzabile (`prima_esecuzione_interrotta.md`). **Scostamento dichiarato** (decisione del committente, `approvazione_ripetizione.toml`): le risoluzioni del giocattolo superano il tetto di 40 della F3: 9 + da 13 a 23 + 30, cioè da 52 a 62 (stima 54); solo giocattolo, nessun dato reale.

**Confronti con le soluzioni a mano e i valori attesi: 98 su 98** coincidono. Nessun difetto dell'esecutore; nessuna correzione del codice in `src/`; la preregistrazione e la sua impronta restano `64f5757d26bdc52ca96f86c2b73d97b7414af66460225f2576fb6a8831dc74c7`.

## 1. Come è fatta la prova

- `test/prova_f6_giocattolo.jl` esegue `run_pp3_f6` di `src/pp3_f6.jl` senza modifiche su un repository giocattolo nella cartella `receipts/PP3/F5/prova_giocattolo/repository_giocattolo/`, con una preregistrazione e un'autorizzazione del giocattolo: stesse regole, tavole, limiti, tolleranze e opzioni del risolutore della preregistrazione sigillata; origini 1 e 2; budget 31. Il guardiano della F6 conta le risoluzioni e rifiuta quelle non preregistrate.
- Sono sostituite, per tipo e solo nel repository giocattolo, le funzioni che leggono i dati reali: istanze e capacità d'apertura, ancoraggi della prova ponte, fattori di Fisher, istanza e tavole del pilota, prezzi EIA e scheda E1, ingressi del valutatore. Tutto il resto dell'esecutore è quello preregistrato: autorizzazione e impronte, guardiano e registro, livelli e round, catena, rifiuto, esiti, archivio, prova ponte, confronto fra unità, pilota (a) e (b), campione dei duali, ottimi multipli, stati, valutatore, scrittura delle tavole.
- Il codice della prova e i casi (`test/f6_giocattolo.toml`, scritti prima dell'esecuzione) stanno in `test/`, fuori dall'impronta del codice sigillata.

## 2. Percorsi coperti

| Percorso | Dove | Esito |
|---|---|---|
| catena di 2 origini con passaggio della capacità di J\* e J° e fattori di Fisher | C2_origine_1, C2_origine_2 | 20 su 20 |
| L3 a più round e L4 saltato | C2_origine_1, C2_origine_2, pilota_r, pilota_b | 40 su 40 |
| modello rifiutato che conta come consumato | TR | 6 su 6 |
| origine senza ottimo certificato, successive non valutabili | TB, TR | 12 su 12 |
| prova ponte | prova_ponte_1, prova_ponte_2 | 6 su 6 |
| confronto fra unità | confronto_unita | 2 su 2 |
| trasformazioni (a) e (b) del pilota | pilota_a, pilota_b | 15 su 15 |
| campione dei duali | duali_ | 16 su 16 |
| ottimi multipli con le righe fissate nei round del L3 (L4 non eseguito) | ottimi_multipli | 5 su 5 |
| tavole, registro, archivio per esito, stati | tavole, registro, archivio, stati | 6 su 6 |
| valutatore | valutatore | 8 su 8 |

Non coperti con dati, dichiarato: il confronto C0–PP2 del valutatore (nessuna catena C0 nella prova: tavola vuota, come atteso), le inversioni fra C2 e C3 (nessuna coppia), l'esito d'archivio «altro», il ramo degli ottimi multipli con il L4 eseguito, il parametro B_est del campione dei duali.

## 3. Confronti

| Caso | Voce | Risultato | Atteso | Criterio | Coincide |
|---|---|---|---|---|---|
| prova_ponte_1 | L1 | 0.8 | 0.8 | 1e-6 rel | sì |
| prova_ponte_1 | L2 | 1.8 | 1.8 | 1e-6 rel | sì |
| prova_ponte_1 | esito | superata | superata | uguale | sì |
| prova_ponte_2 | L1 | 0.8 | 0.8 | 1e-6 rel | sì |
| prova_ponte_2 | L2 | 1.8 | 1.8 | 1e-6 rel | sì |
| prova_ponte_2 | esito | superata | superata | uguale | sì |
| C2_origine_1 | L1 | 0.8 | 0.8 | 1e-6 rel | sì |
| C2_origine_1 | L2 | 1.8 | 1.8 | 1e-6 rel | sì |
| C2_origine_1 | esito | sostegno_parziale | sostegno_parziale | uguale | sì |
| C2_origine_1 | round del L3 | 2.0 | 2 | uguale | sì |
| C2_origine_1 | L4 | non_eseguito_nessuna_riga_libera | non_eseguito_nessuna_riga_libera | uguale | sì |
| C2_origine_1 | L3r1 | 9.999999995e-8 | 1.0e-7 | 1e-9 ass | sì |
| C2_origine_1 | L3r2 | 0.4000000574 | 0.4 | 1e-6 rel | sì |
| C2_origine_1 | J di B (J°) | 3.999999659 | 4.0 | 1e-6 rel | sì |
| C2_origine_1 | C lasciata da A (J*) | 18.0 | 18.0 | 1e-6 rel | sì |
| C2_origine_1 | C lasciata da B (J°) | 11.19999966 | 11.2 | 1e-6 rel | sì |
| C2_origine_2 | L1 | 1.0 | 1.0 | 1e-6 rel | sì |
| C2_origine_2 | L2 | 2.0 | 2.0 | 1e-6 rel | sì |
| C2_origine_2 | esito | previsione_sostenuta | previsione_sostenuta | uguale | sì |
| C2_origine_2 | round del L3 | 2.0 | 2 | uguale | sì |
| C2_origine_2 | L4 | non_eseguito_nessuna_riga_libera | non_eseguito_nessuna_riga_libera | uguale | sì |
| C2_origine_2 | L3r1 | 0.2857143354 | 0.2857142857 | 1e-6 rel | sì |
| C2_origine_2 | L3r2 | 0.4122137945 | 0.4122137405 | 1e-6 rel | sì |
| C2_origine_2 | J di B (J°) | 1.522137329 | 1.522137405 | 1e-6 rel | sì |
| C2_origine_2 | apertura di A con Fisher 0,9 | 16.2 | 16.2 | 1e-6 rel | sì |
| C2_origine_2 | apertura di B con Fisher 1,25 | 13.99999957 | 14.0 | 1e-6 rel | sì |
| TR | esito | rifiutato | rifiutato | uguale | sì |
| TR | registro | RIFIUTATO_LIMITI | RIFIUTATO_LIMITI | uguale | sì |
| TR | archivio | rifiutato | rifiutato | uguale | sì |
| TB | esito | fallimento_numerico | fallimento_numerico | uguale | sì |
| TB | archivio | inammissibile | inammissibile | uguale | sì |
| TB | raggio di Farkas | mancante: raggio di Farkas non restituito | mancante | segnato come mancante | sì |
| TR | stato TR.1.L2 | non_valutabile_per_dipendenza | non_valutabile_per_dipendenza | uguale | sì |
| TR | stato TR.2.L1 | non_valutabile_per_dipendenza | non_valutabile_per_dipendenza | uguale | sì |
| TR | stato TR.2.L4 | non_valutabile_per_dipendenza | non_valutabile_per_dipendenza | uguale | sì |
| TB | stato TB.1.L2 | non_valutabile_per_dipendenza | non_valutabile_per_dipendenza | uguale | sì |
| TB | stato TB.2.L1 | non_valutabile_per_dipendenza | non_valutabile_per_dipendenza | uguale | sì |
| TB | stato TB.2.L3r1 | non_valutabile_per_dipendenza | non_valutabile_per_dipendenza | uguale | sì |
| confronto_unita | lambda in milioni | 1.0 | 1.0 | 1e-6 rel | sì |
| confronto_unita | esito | coincide | coincide | uguale | sì |
| pilota_r | L1 | 0.8 | 0.8 | 1e-6 rel | sì |
| pilota_r | L2 | 1.8 | 1.8 | 1e-6 rel | sì |
| pilota_r | round del L3 | 2.0 | 2 | uguale | sì |
| pilota_r | L4 | non_eseguito_nessuna_riga_libera | non_eseguito_nessuna_riga_libera | uguale | sì |
| pilota_r | L3r1 | 9.999999995e-8 | 1.0e-7 | 1e-9 ass | sì |
| pilota_r | L3r2 | 0.4000000574 | 0.4 | 1e-6 rel | sì |
| pilota_b | L1 | 0.88 | 0.88 | 1e-6 rel | sì |
| pilota_b | L2 | 1.88 | 1.88 | 1e-6 rel | sì |
| pilota_b | round del L3 | 2.0 | 2 | uguale | sì |
| pilota_b | L4 | non_eseguito_nessuna_riga_libera | non_eseguito_nessuna_riga_libera | uguale | sì |
| pilota_b | L3r1 | 9.999999995e-8 | 1.0e-7 | 1e-9 ass | sì |
| pilota_b | L3r2 | 0.3611111697 | 0.3611111111 | 1e-6 rel | sì |
| pilota_r | J di ELE | 3.999999659 | 4.0 | 1e-6 rel | sì |
| pilota_b | J di ELE | 4.777777413 | 4.777777778 | 1e-6 rel | sì |
| pilota_a | L1 | 0.8 | 0.8 | 1e-6 rel | sì |
| pilota_a | esito | coincide | coincide | uguale | sì |
| pilota_b | scarto di chiusura (TWh) | 0.007272727273 | 0.007272727273 | 1e-9 rel | sì |
| pilota_b | lambda (b) - (r) | 0.08 | 0.08 | 1e-6 ass | sì |
| pilota_b | x_difference di ELE | 0.0 | 0.0 | 1e-5 ass | sì |
| pilota_b | c_difference di ELE | 0.7999999208 | 0.8 | 1e-5 ass | sì |
| pilota_b | J_difference di ELE | 0.7777777543 | 0.7777777778 | 1e-5 ass | sì |
| pilota_b | x_ELE_TWh_b di ELE | 0.07999999208 | 0.08 | 1e-5 ass | sì |
| duali_x_fix_ridotto_L1 | settore | A | A | uguale | sì |
| duali_x_fix_ridotto_L1 | S | 0.0 | 0.0 | 1e-6 ass | sì |
| duali_x_fix_ridotto_L1 | z perturbato | 0.8 | 0.8 | 1e-6 rel | sì |
| duali_x_fix_ridotto_L1 | esito | conforme | conforme | uguale | sì |
| duali_x_fix_ridotto_L2 | settore | A | A | uguale | sì |
| duali_x_fix_ridotto_L2 | S | 0.0 | 0.0 | 1e-6 ass | sì |
| duali_x_fix_ridotto_L2 | z perturbato | 1.8 | 1.8 | 1e-6 rel | sì |
| duali_x_fix_ridotto_L2 | esito | conforme | conforme | uguale | sì |
| duali_C_apertura_L1 | settore | B | B | uguale | sì |
| duali_C_apertura_L1 | S | 0.8 | 0.8 | 1e-6 ass | sì |
| duali_C_apertura_L1 | z perturbato | 0.8008 | 0.8008 | 1e-6 rel | sì |
| duali_C_apertura_L1 | esito | conforme | conforme | uguale | sì |
| duali_C_apertura_L2 | settore | B | B | uguale | sì |
| duali_C_apertura_L2 | S | 0.8 | 0.8 | 1e-6 ass | sì |
| duali_C_apertura_L2 | z perturbato | 1.8008 | 1.8008 | 1e-6 rel | sì |
| duali_C_apertura_L2 | esito | conforme | conforme | uguale | sì |
| ottimi_multipli | settore | B | B | uguale | sì |
| ottimi_multipli | J_base | 3.999999659 | 4.0 | 1.0e-5 ass | sì |
| ottimi_multipli | J_min | 3.999999339 | 4.0 | 1.0e-5 ass | sì |
| ottimi_multipli | J_max | 4.000000459 | 4.0 | 1.0e-5 ass | sì |
| ottimi_multipli | segnalazione | entro | entro | uguale | sì |
| valutatore | produzione B origine 1 | 0.999999901 | 1.0 | 1e-6 rel | sì |
| valutatore | produzione A origine 2 | 0.9522136529 | 0.9522137405 | 1e-6 rel | sì |
| valutatore | produzione A origine 1 | 0.9999999044 | 1.0 | 1e-6 rel | sì |
| valutatore | produzione B origine 2 | 0.9999999 | 1.0 | 1e-6 rel | sì |
| valutatore | investimento B origine 1 | 0.9999999147 | 1.0 | 1e-6 rel | sì |
| valutatore | investimento B origine 2 | 0.3805343322 | 0.3805343511 | 1e-6 rel | sì |
| valutatore | capacita di B passata contro riferimento | 0.9999999696 | 1.0 | 1e-6 rel | sì |
| valutatore | righe C0 contro PP2 | 0 | 0 | uguale | sì |
| registro | risoluzioni registrate | 30 | 30 | uguale, <= 31 | sì |
| registro | nessuna esecuzione IN_CORSO | 0 | 0 | uguale | sì |
| archivio | un file per esecuzione registrata | 30 | 30 | uguale | sì |
| archivio | esiti | altro 0; inammissibile 1; ottimo 28; rifiutato 1 | ottimo 28; rifiutato 1; inammissibile 1; altro 0 | uguale | sì |
| tavole | 22 tavole scritte con le colonne preregistrate | 22 | 22 | uguale | sì |
| stati | uno per esecuzione preregistrata | 76 | 76 | uguale | sì |
| guardiano | autorizzazione reale ancora approvata = false | false | false | uguale | sì |

## 4. Stati delle esecuzioni preregistrate della prova

- `INFEASIBLE`: 1
- `OPTIMAL`: 28
- `RIFIUTATO_LIMITI`: 1
- `non_necessaria`: 8
- `non_valutabile_per_dipendenza`: 38

## 5. File

- `receipts/PP3/F5/prova_giocattolo/`: `registro_risoluzioni_giocattolo_F6.csv`, `esiti_prova.csv`, `tavole/` (le 22 tavole e l'archivio per esito), `repository_giocattolo/` (preregistrazione e autorizzazione del giocattolo, copie dei file delle impronte; contratto e nota come segnaposto con l'impronta dei veri), `prima_esecuzione_interrotta.md`, `prima_esecuzione_log.txt`, `approvazione_ripetizione.toml`, `manifest_prova.toml`, questa ricevuta.
- Il contratto non è copiato nel repository giocattolo: contiene la parola esclusa dal §0 per vietarla, e la prova di terminologia rifiuta i file della cartella `receipts/` che la contengono.

La F6 si autorizza con una riga separata del committente. Nessun tag.

## Nota successiva

- `log_ripetizione.txt` (uscita della console) ha nel manifest un'impronta scritta prima della sua ultima riga, «prova: 98/98 confronti; risoluzioni 30», stampata dopo la ricevuta; impronta finale `ffdd584607ac055f50a728e4a635d6ee3327e2519a8beabdd67336356d358a78`. Gli altri 75 file coincidono con il manifest.
- `Pkg.test()` dopo la prova: superate tutte le prove tranne le 2 ereditate della F3 di S32-PP2 (`test/runtests_f3.jl`, righe 77 e 78).
