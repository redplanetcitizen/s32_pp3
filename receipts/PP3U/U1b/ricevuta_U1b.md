# Ricevuta della fase U1b — codice delle catene U (linea S32-PP3-U)

**Stato: consegnata, in attesa di approvazione; nessun tag.** Nessuna risoluzione sui dati reali. Fase aggiunta al par. 6 e autorizzata dal committente il 29/11/2026 (`receipts/PP3U/U1b/autorizzazione_U1b.toml`, alla lettera). Ricevuta costruita dal commit `b598386210bb` sul ramo `s32-pp3-u`; prova sul giocattolo eseguita dal commit `5b30aac27624`. Prima di iniziare: tag `s32-pp3-F6` (oggetto `4b3171f`, commit `ef89bf8`) e `main` (`ef89bf8`) invariati, in locale e sul remoto.

## 1. Il codice (`src/pp3u_run.jl`)

Riusa senza modifiche il motore di PP3: `pp3_lex!` (L1, L2, L3 lessicografico a cinque round, L4; certificazione da a·x; archivio per esito), `pp3_optimize!` con il guardiano della F6 (`f6_begin_pp3!`: autorizzazione, esecuzione pianificata, un tentativo, budget, registro scritto prima del risolutore), `harvest_pp3!` (tavole di una sequenza) e `attribution_pp3` (righe limitanti e S). Ciò che distingue dati reali e giocattolo sta in un fornitore (istanze, capacità trasferita, riferimenti del ponte e del valutatore).

- `pp3u_prereg_draft`: bozza della preregistrazione U2. Le sezioni risolutore, limiti, soglie, L3, scala, unità, origini, I^exo, sequenza, catena, dipendenze, esiti, attribuzione, informatività, archivio sono **copiate dalla preregistrazione sigillata della F6 di PP3** (verificato uguale campo per campo). Aggiunge griglia, 11 configurazioni `U_s0.0` … `U_s1.0` (W = 2, f^exo C2/C3, L3 lessicografico, coppie centrali), prova ponte, ordine, budget (440), tavole, valutatore e piattaforma (Ubuntu 24.04, Julia 1.12.7, HiGHS_jll 1.15.1+3, come chiesto dall'approvazione U1).
- `planned_runs_pp3u`: 440 esecuzioni (11 × 5 origini × 8 livelli), nell'ordine: catene di s = 0 e s = 1 (la prova ponte, 80), poi le altre 9 in s crescente; dipendenze come PP3 (livello precedente; ultimo livello dell'origine precedente; per le catene non di ponte, la prova ponte).
- `run_pp3u_solves!`: catene di ponte, `bridge_pp3u!` (λ e L2 contro C2 e C3 delle tavole F6 entro 10⁻⁶, a ogni origine), le altre catene solo se il ponte è superato. Esiti del ponte: `superata`, `NON_SUPERATA`, `non_certificata_in_U3` (certificato in F6 e non in U3: si registra, senza cambiare parametri), `non_eseguita_in_U3`.
- `pp3u_post!` (nessuna chiamata al risolutore): tavole del par. 5 — `lambda_s` (λ per s e origine, con certificazione), `riga_principale` (prima riga limitante del L1 per |S|) e `cambio_riga` (fra valori adiacenti della griglia: quale riga smette di limitare e quale la sostituisce), S di ogni riga in `attribuzione`, `intervallo_lambda_1` (coppie [s_k, s_{k+1}] in cui λ raggiunge 1 entro 10⁻⁶, senza interpolazione; anche `ricaduta`, `gia_a_s_minimo`, `mai_entro_s_massimo`, `non_determinabile`), `monotonia` (registrata, non assunta), valutatore, stato di ogni esecuzione pianificata.
- `pp3u_u3_authorization` e `run_pp3u_u3`: senza `config/pp3u/u3_autorizzazione.toml` con `approvata = true`, che citi la preregistrazione sigillata e le cui impronte tengano tutte, si ferma prima di costruire qualunque modello.
- `pp3u_fixed_files`, `fingerprints_pp3u`, `check_fingerprints_pp3u`: i file che U2 fissa e il loro controllo (sezione 5).

## 2. Guardiano: nessuna risoluzione sui dati reali

Verificato in `test/runtests_pp3u_u1b.jl` con il risolutore bloccato (ogni chiamata è un errore): `run_pp3u_u3` si ferma con «U3 non autorizzata … nessun modello costruito» e non crea cartelle né registri; un contesto dei dati reali senza autorizzazione rifiuta nel guardiano della F6 prima del risolutore, senza scrivere il registro; un tipo d'esecuzione diverso da giocattolo e F6 rifiuta nel guardiano della F3 (`solve_authorized = false`). Chiamate al risolutore nelle prove senza risoluzioni: 0. Prove: 119 superate su 119 (comprese quelle sugli esiti della prova).

## 3. Prova sul giocattolo (tetto 40)

Istanza: il giocattolo della F6 di PP3 (A in J\*, B in J°, W = 1), con la parte di J° che dipende da u calcolata dalle funzioni della linea U: u(s) = 1 − 0,3 s, C_rif = 8/u(s), κ = u(s), d = 0,1. A s = 0 è esattamente la catena C2 del giocattolo di PP3. Griglia del giocattolo: s ∈ {0.0; 0.3; 0.6; 1.0}; soluzioni a mano in `test/u1b_giocattolo.toml`, fissate prima di ogni risoluzione.

**Risoluzioni: 34 su un tetto di 40** (pianificate al più 64; nessun superamento, niente da riallocare). Controlli contro le soluzioni a mano: **33 su 33**.

| s | Origine | λ ottenuta | λ a mano | L2 ottenuto | L2 a mano | Certificato L1 |
|---|---|---|---|---|---|---|
| 0 | 1 | 0.8 | 0.8 | 1.8 | 1.8 | true |
| 0 | 2 | 1 | 1.0 | 2 | 2.0 | true |
| 0.3 | 1 | 0.8791208791208791 | 0.8791208791208791 | 1.879120879120879 | 1.879120879120879 | true |
| 0.3 | 2 | 1 | 1.0 | 2 | 2.0 | true |
| 0.6 | 1 | 0.975609756097561 | 0.975609756097561 | 1.975609756097561 | 1.975609756097561 | true |
| 0.6 | 2 | 1 | 1.0 | 2 | 2.0 | true |
| 1 | 1 | 1 | 1.0 | 2 | 2.0 | true |
| 1 | 2 | 1 | 1.0 | 2 | 2.0 | true |

Tre valori di s con λ < 1 calcolata a mano all'origine 1: λ = min(1, 0,8/u(s)) = 0,8; 0,8791209; 0,9756098. Prova ponte del giocattolo: s = 0 contro la catena C2 registrata nella prova della F6 di PP3, s = 1 contro un riferimento C3 calcolato a mano: s = 0, origine 1: superata; s = 0, origine 2: superata; s = 1, origine 1: superata; s = 1, origine 2: superata.

- Intervallo in cui λ raggiunge 1: origine 1: intervallo [0.6, 1]; origine 2: gia_a_s_minimo [0, 0] (soglia esatta 2/3 all'origine 1, non interpolata).
- Monotonia: origine 1: non decrescente = true; origine 2: non decrescente = true.
- Riga limitante del L1 all'origine 1: s = 0: V3o B (S = 0.8); s = 0.3: V3o B (S = 0.879121); s = 0.6: V3o B (S = 0.97561); s = 1: nessuna.
- Stato delle 64 esecuzioni pianificate: OPTIMAL 34, non_necessaria 30.

## 4. Scelte da approvare

1. **Valutatore della produzione.** In PP3 legge la produzione osservata e gli indici di prezzo dall'archivio BEA, che non è in questo repository. Proposta: usare come riferimento le tavole F6 di PP3 per C2 (`settori.csv`, `valutatore_produzione.csv`, manifest F6 verificato): pianificata a prezzi 2017 = pianificata di C2 × x_U / x_C2 (stesso gruppo, origine e anno), osservata dalla stessa tavola. È aritmeticamente la regola di PP3 con gli stessi indici; se x_C2 = 0 il valore manca. Si legge solo dopo che i piani sono scritti. Il valutatore dell'investimento non è fra le uscite del par. 5 e non è incluso.
2. **Prova ponte = catene di s = 0 e s = 1.** Non aggiunge risoluzioni: sono le prime 80 delle 440. Se non è superata, le altre 9 catene non si eseguono.
3. **Dati osservati nelle uscite di U3.** La tavola del valutatore conterrà valori osservati presi dalle tavole F6 (già nel repository). Il limite dei push esclude i file di dati osservati: va deciso se questa tavola derivata si spinge.
4. **Grafico di λ(s).** Il par. 6 lo mette nel rapporto della U3; il codice del grafico non è in questa fase e non entra nelle impronte.
5. **Prova ponte del giocattolo per s = 1** contro valori a mano, perché la prova della F6 di PP3 non ha una catena C3.

## 5. Impronte dei file da fissare in U2

Elenco completo con SHA-256 in `receipts/PP3U/U1b/impronte_da_fissare_U2.csv` (130 file, più i 4 file della prova in `test/`, fuori dall'impronta come in PP3). Runtime: Julia 1.12.7, HiGHS 1.15.1 (HiGHS.jl 1.26.0, HiGHS_jll 1.15.1+3). Sono esclusi la preregistrazione U2 e l'autorizzazione U3. L'approvazione della U1b, quando registrata, si aggiungerà ai documenti in U2.

File di codice cambiati fra il commit della prova e questa ricevuta: `scripts/build_pp3u_u1b.jl`, `src/S32PP2.jl`, `src/pp3u_receipts.jl`. Sono lo scrittore di questa ricevuta, il suo script e la riga che lo include nel modulo: nessuna funzione usata dalla prova cambia (`git diff 5b30aac HEAD -- src/S32PP2.jl` aggiunge solo `include("pp3u_receipts.jl")`).

Principali (codice della linea U e documenti):

| Tipo | File | SHA-256 |
|---|---|---|
| code | `Manifest.toml` | `40569d32cb0874350c4997206ef15525cc9e8ca7ab1f8db144834371b594319d` |
| code | `Project.toml` | `cf7481545f9bae74938093d8b79d9e6bfba69031efd9ee8bb9ce86fe6ce0c6e0` |
| code | `scripts/build_pp3u_u1.jl` | `c7267422dcad2f87cb311c16ede160bb672a11d967e034b36f89d3ed3aad56ee` |
| code | `scripts/build_pp3u_u1b.jl` | `2226e1200ee5d4cb807980cf542110e770aa7fc4e26dfa8bf457f9af3f31ae38` |
| code | `src/f1_build.jl` | `ccb6d7dadbf5a0fc9597ff9e35b55edb2edaacdb2a52d6b80aeefdbe1d466056` |
| code | `src/pp3_analysis.jl` | `03468503e79d9b563019b83166a8d9e079ad078823490cdae75bf1a6501b4e61` |
| code | `src/pp3_assemble.jl` | `250040245eefb0498c03f08c5efc026b65807d510318fcb32945584ebe78c46c` |
| code | `src/pp3_engine.jl` | `8348bad4562e38326d0e150812985accccac532af45453841d438264d37ac75d` |
| code | `src/pp3_f2.jl` | `3f9dca23c47d92e38765bdf00ffd2103f4b69af1df2bb0da1e338fd177e1e917` |
| code | `src/pp3_f6.jl` | `dcca725effa75caf234fa389634f44d5c7253d578617767d8207725620f5c241` |
| code | `src/pp3u.jl` | `bc9838610cb5b652724f66b9c219ef03f7bbb921551ce67d414547d4dfc0b610` |
| code | `src/pp3u_receipts.jl` | `3023a8cd39c4a581b78f1fec7e8ee5c7418154fa8c7cd0d5d4c7bbd081bffd4b` |
| code | `src/pp3u_run.jl` | `82fde773882784a618ff1e65e587d2f918472fe896d6c38679ccc4e44706259d` |
| configs | `config/pp3u/u.toml` | `3923cf9750bff8b1a7fef8880f204834d58e75ca44bb9c516e57c990160629d1` |
| documents | `contract/S32_PP3_Contratto.md` | `1a2a8f93fc939027fba1061eacb1e90a5e7f0f359a6585fcd654fb454a09f9e6` |
| documents | `contract/S32_PP3_U_Contratto.md` | `8bf5679ada7f3e4ca9d766e162c59a5bb1f53f6b2d4852c155144cd1e0a58a79` |
| documents | `contract/S32_PP3_nota_interpretativa_01.md` | `d686e79f244109dc705453c90895641fbb24ee6a716da55684651470cb600761` |
| documents | `receipts/PP3U/U0/approvazione_U0.toml` | `47352143e4a3cbaf01159b9f4ebd39c46cc6a525d4ca49835094586fc25f53bd` |
| documents | `receipts/PP3U/U1/approvazione_U1.toml` | `d19144884012f74205567898bb9a69883b13fcacc4b685dfc76a21b8e0834d37` |
| documents | `receipts/PP3U/U1b/autorizzazione_U1b.toml` | `8b9da16597f11b590f13bf21652069bba104df08410b86c0f02e2943fc681719` |
| manifests | `receipts/PP3/F0/manifest_F0.toml` | `6e39923b05f4d261e538eac37d13b7c44202ff4ab8ecd95091bb271ee19ab54e` |
| manifests | `receipts/PP3/F1/manifest_F1.toml` | `f71cc97fe2dcba1bf658b57673378c0c147070df1d32753d0a350ae37972a570` |
| manifests | `receipts/PP3/F2/manifest_F2.toml` | `fa637d59febf66e6a689624ab1261c263b76a6ccd525899b40744a360314ce2a` |
| manifests | `receipts/PP3/F3/manifest_F3.toml` | `8a725504aad833102e48b8ce68ae53e47a740a3e60b3ac5b0d356448d2e2cd18` |
| manifests | `receipts/PP3/F4/manifest_F4.toml` | `4f39efbfcd563c5f21d1b8472bca5baa3bf99899ce5f817ffe3dc5b011f3e728` |
| manifests | `receipts/PP3/F6/manifest_F6.toml` | `3a5ea81a43391dda11d8d0f129c876bbc265706d1fcbf18eb3836a085a8497cc` |
| manifests | `receipts/PP3U/U1/manifest_U1.toml` | `74db5a8df012e2dd11036ebff022ce18c5fcaaa311016d2533d7fc5b371b768e` |
| prova_fuori_impronta | `test/runtests_pp3u_u1b.jl` | `94ee4d38ae11cbec224d68d26ee56ce7a6fd3dd492cbaf813885acba40d030c3` |

## 6. Push della fase

Dal registro `receipts/PP3U/registro_push.csv` (push automatici entro i limiti del chiarimento del 29/11/2026: solo `s32-pp3-u`, mai `main`, nessun force-push, nessun tag modificato, nessun dato osservato; prima di ogni push si verificano tag `s32-pp3-F6` e `main`):

- n. 11, `refs/heads/s32-pp3-u`, 5b30aac276243b6dcbaa5b6aca9639db08c6b1e3: riuscito (avanzamento rapido baa6148..5b30aac): codice delle catene U e autorizzazione U1b, prima della prova sul giocattolo
- n. 12, `refs/heads/s32-pp3-u`, commit della ricevuta U1b che contiene questa riga: chiarimento del 29/11/2026 (FM)

## 7. Riproduzione

`julia --project=. test/runtests_pp3u_u1b.jl` (nessuna risoluzione; controlla anche gli esiti della prova). La prova `test/prova_u1b_giocattolo.jl` si è eseguita una volta e si rifiuta se il registro esiste. `julia --project=. scripts/build_pp3u_u1b.jl` riscrive manifest, impronte e questa ricevuta.
