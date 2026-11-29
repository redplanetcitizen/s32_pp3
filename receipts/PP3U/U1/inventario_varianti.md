# Inventario dei punti di accesso a "prudente" e "ampia" (S32-PP3-U, fase U1, par. 3)

Compilato prima di ogni modifica, sul commit `ef89bf8` (tag `s32-pp3-F6`). I numeri di riga si riferiscono a quel commit. Ricerca eseguita su `src/`, `evaluator/`, `scripts/`, `test/` e `config/` (compresa la preregistrazione della F6 di PP3). Sono stati cercati i letterali `prudente` e `ampia`, la chiave di configurazione `j0` e la parola `variant`, perché la variante si legge anche per via indiretta, ad esempio con `c["j0"]` o con la colonna `variant`.

Classi:
- **M**: modificato per la linea U.
- **G**: invariato; legge la variante dalla configurazione o dalla colonna `variant` e funziona con le etichette di s (`s0.0` … `s1.0`).
- **P**: solo PP3; invariato e non usato dalla linea U.

## Parametri (F2)

| # | Punto | Uso | Classe |
|---|---|---|---|
| 1 | `src/pp3_f2.jl:123` `u_of(v, y)` | u = 1 per prudente, B50001/100 per ampia | **M**: `u_share(s, u_G17) = 1 − s(1 − u_G17)`; s di ciascuna variante da `config/pp3/f2.toml` (`[variants] s = [0.0, 1.0]`) |
| 2 | `src/pp3_f2.jl:141-142` capacità dei 20 gruppi | C^rif = (x/u)·Kq, in servizio x/u | **M** (solo forma): funzione comune `j0_capacity`, aritmetica identica |
| 3 | `src/pp3_f2.jl:177` (κ, d) | coppie della F2 di PP2 | **M** (solo forma): funzione comune `kappa_d_pair`, aritmetica identica |
| 4 | `src/pp3_f2.jl:297` `v = setname == "C2" ? "prudente" : "ampia"` | variante di J° nel terminale G_k | **M**: `cfg["variants"]["terminal"][setname]` (`{ C2 = "prudente", C3 = "ampia" }`), cioè la variante della configurazione |
| 5 | `src/pp3_f2.jl:299` G_k dei gruppi privati di J° | L·D·(1 − s_imp)·π·d·κ | **M** (solo forma): funzione comune `gk_j0`, aritmetica identica |
| 6 | `src/pp3_f2.jl:165-171` controllo contro `s32_pp3_preliminari` (colonne `C_prudente`, `C_ampia`) | verifica preliminare di PP3 | **P** |
| 7 | `src/pp3_f2_receipt.jl:69-79` | testo e tavole della ricevuta F2 per variante | **P** |
| 8 | `config/pp3/f2.toml:26` `names = ["prudente", "ampia"]` | elenco delle varianti | **M**: aggiunti `s = [0.0, 1.0]` e `terminal`; la griglia della linea U sta in `config/pp3u/u.toml` |

## Assemblaggio delle istanze

| # | Punto | Uso | Classe |
|---|---|---|---|
| 9 | `src/pp3_assemble.jl:46` (κ, d) per `c["j0"]` (`"none"` → prudente) | parametri di J° della variante | **G** (per C0 e C1 J° è vuoto, il ripiego non ha effetto) |
| 10 | `src/pp3_assemble.jl:55` capacità d'apertura 2014 per variante | prima origine | **G** |
| 11 | `src/pp3_assemble.jl:63-64` terminale filtrato per `fexo_set` | G_k di J° dipende dalla variante solo tramite l'insieme (C2 o C3) | **M**: filtro aggiuntivo `get(r, "variant", v) == v`. Le tavole di PP3 non hanno la colonna e restano lette come prima; la tavola U ha un blocco per variante |
| 12 | `src/pp3_assemble.jl:112` `inventory_openings`, riferimento F2 per variante | aperture sostitutive dell'inventario | **G** |

## F3, F4, F5 (fasi chiuse di PP3)

| # | Punto | Uso | Classe |
|---|---|---|---|
| 13 | `src/pp3_f3.jl:66, 134-158` | confronto di unità e controlli su C2/C3 scritti nel codice | **P** |
| 14 | `src/pp3_f3_build.jl:50-51, 94-95, 108` | I^exo e guardia su C2; prova d'identità del valutatore per variante | **P** |
| 15 | `src/pp3_f4.jl:26, 41, 108-167`, `src/pp3_f4_receipt.jl:82-96`, `config/pp3/f4.toml:27-57`, `test/runtests_pp3_f4.jl:24` | vaglio F4 per variante | **P** |
| 16 | `src/pp3_f5_receipt.jl:74` | testo delle inversioni C2/C3 | **P** |
| 17 | `config/pp3/f3.toml:89-129` | configurazioni C2, C3, C2_w1, C3_w1, C2_dFhalf, C3_dFhalf (`j0`) | **P**: le configurazioni U (`U_s0.0` … `U_s1.0`, W = 2, f^exo C2/C3, L3 lessicografico, coppie centrali) si generano da `config/pp3u/u.toml` (`pp3u_cfg3`) e saranno scritte per esteso nella preregistrazione U2 |
| 18 | `test/prova_f6_giocattolo.jl:74, 102` | giocattolo della F6 | **P** |

## F6 ed evaluatore

| # | Punto | Uso | Classe |
|---|---|---|---|
| 19 | `src/pp3_f6.jl:524-536` `inversions_pp3!` | inversioni fra le coppie C2/C3 della preregistrazione PP3 | **P**: la linea U registra la monotonia di λ in s come esito (par. 5), senza riusare questa funzione |
| 20 | `src/pp3_f6.jl:562` `Cref` per (origine, variante, gruppo) da `D["cap"]` | riferimento F2 della capacità di J° | **G** se `D` contiene le tavole U (`pp3u_data`) |
| 21 | `src/pp3_f6.jl:585` capacità trasferita, chiave `c["j0"]` | valutatore della capacità di J° | **G** |
| 22 | `src/pp3_evaluator.jl:65-74` `eval_capacity_j0` | confronto con il riferimento F2 della stessa variante | **G** |
| 23 | `src/pp3_f6.jl` pilota, campione duali, ottimi multipli (configurazione C2 della preregistrazione) | gruppi della F6 di PP3 | **P**, fuori perimetro (par. 7) |
| 24 | `evaluator/f6_evaluator.jl` | valutatore di S32-PP2 (195 righe): fuori da `src/`, caricato solo da `scripts/build_f5.jl` di PP2, mai dalla F6 di PP3 (che usa `src/pp3_evaluator.jl`, punto 22) | nessuna occorrenza di `prudente`, `ampia`, `j0`, `variant` (ricerca nel codice, senza aprire i dati osservati che legge in `data/observed/f0`): nessun accesso alle varianti; non è una restrizione d'accesso |
| 25 | `config/pp3/f6_preregistrazione.toml`: righe 88-131 (configurazioni C2, C3, C2_w1, C3_w1, C2_dFhalf, C3_dFhalf con `j0 = "prudente"`/`"ampia"`); 141 (base del pilota C2); 181 (confronto di unità C2, C3); 204, 219 (duali e ottimi su C2); 305-334 (tavola e coppie delle inversioni); 1252-4651 (elenco sigillato delle esecuzioni, `configuration = "C2"`/`"C3"`) | è da qui che `pp3_f6` legge la variante (`c["j0"]` delle configurazioni della preregistrazione) | **P**: preregistrazione sigillata di PP3; la linea U avrà la propria (U2) |
| 26 | `src/pp3_f6.jl:12, 16, 635` | nome e budget della tavola `inversioni_C2_C3`, chiamata di `inversions_pp3!` | **P** (con il punto 19) |
| 27 | `src/pp3_f3.jl:24` | f^exo terminale dell'insieme C2/C3 per il pilota | **P** |
| 28 | `src/pp3_f3_receipt.jl:44, 72` | testo della ricevuta F3 («variante», configurazioni C0–C3) | **P** |

Nota: in `src/pp3_f3.jl:169, 176` `c["j0"]` è l'elenco dei gruppi del giocattolo, non una variante; non è un punto d'accesso.

Integrazione del 29/11/2026 (punto 24): nella prima stesura il valutatore di PP2 era stato vagliato solo con la ricerca generale; ora la ricerca dei quattro termini è ripetuta sul file e la classe è motivata.

Integrazione del 29/11/2026, prima dell'approvazione della U1: la prima stesura (24 punti) ometteva i punti 25-28, trovati ricontrollando `pp3_f3`, `pp3_f6` e il valutatore su richiesta del committente. Nessuno dei quattro richiede modifiche.

## Altri cambiamenti necessari, fuori dall'inventario

- `src/f1_build.jl:13` `verify_outputs`: i manifest di PP2 (`receipts/F1`, `receipts/F2`) sono stati scritti su Windows e hanno percorsi con `\`. Ora il percorso si normalizza a `/`, che vale su entrambi i sistemi. Senza questa modifica il lettore del piano di PP2 non si apre su Linux. Scostamento di portabilità dichiarato; nessun valore cambia.
- La F2 completa di PP3 (`scripts/build_pp3_f2.jl`) non è stata rieseguita. Richiede `../s32_pp2` al commit `9505ebf`, `../s32_pp3_preliminari` e l'archivio BEA, che non sono in questo repository. Le parti che dipendono da u passano ora da funzioni comuni (`u_share`, `j0_capacity`, `kappa_d_pair`, `gk_j0`), e la linea U le esegue sui dati reali. Le parti che non dipendono da u (π, Fisher, UTL, x_exo, x_cons, G_k di J\*) si leggono dai pacchetti approvati della F2 di PP3, verificati con il loro manifest.
