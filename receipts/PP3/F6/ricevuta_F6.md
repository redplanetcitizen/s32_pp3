# Ricevuta della fase F6 — esecuzione preregistrata (contratto S32-PP3)

**Stato: eseguita una volta; rapporto finale approvato dal committente il 21/10/2026 (`approvazione_F6.toml`); tag `s32-pp3-F6`; contratto chiuso.** Autorizzazione `config/pp3/f6_autorizzazione.toml` approvata dal committente il 21/10/2026 (testo alla lettera in `receipts/PP3/F5/prova_giocattolo/approvazione_prova_e_autorizzazione_F6.toml`), ora `stato = "consumata"`.

- Esecuzione dal commit `8a8d859` (`julia --project=. scripts/run_pp3_f6.jl`), uscite nel commit `d6c0974`. Preregistrazione `config/pp3/f6_preregistrazione.toml`, SHA-256 `64f5757d26bdc52ca96f86c2b73d97b7414af66460225f2576fb6a8831dc74c7`, invariata; all'avvio l'esecutore ha verificato l'autorizzazione e tutte le impronte del sigillo (codice di `dc4d461`, `Manifest.toml`, HiGHS 1.15.1, manifest F0–F4, configurazioni, contratto, nota n. 1).
- **Nessun difetto**: l'esecuzione è arrivata in fondo senza errori; nessuna correzione e nessuna ripetizione.
- Manifest `receipts/PP3/F6/manifest_F6.toml` (393 file, SHA-256 `3a5ea81a43391dda11d8d0f129c876bbc265706d1fcbf18eb3836a085a8497cc`), impronte in `impronte_F6.csv`, scritto da `scripts/manifest_pp3_f6.jl` dopo l'esecuzione.

## 1. Registro, tempi, certificazione, archivio

| Voce | Valore |
|---|---|
| Risoluzioni registrate | **367** su 380 preregistrate e 400 di budget; un tentativo ciascuna |
| Non eseguite | 13, `non_valutabile_per_dipendenza` (sezione 2); nessuna «non necessaria»: ogni L3 lessicografico ha usato i cinque round e ogni L4 è stato eseguito |
| Stato del risolutore | `OPTIMAL` in tutte le 367 |
| Certificate (soglie 10⁻⁷ di PP2, residuo primale da a·x) | **364**; 3 non certificate (sotto) |
| Rifiutate dal controllo dei limiti | 0 |
| Tempo di risoluzione | 23,2 s in tutto; mediana 0,068 s; massimo 0,41 s; nessun limite di 60 s raggiunto |
| Durata dal registro | 18:25:20 – 18:26:47 UTC del 21/10/2026 (dalla prima all'ultima risoluzione) |
| Differenza massima fra a·x e attività del risolutore | 1,35·10⁻⁷ (unità del modello) |
| Archivio per esito | 367 file in `data/pp3/f6/archivio/`, tutti «ottimo» (punto primale e duale completo) |

Registro persistente: `receipts/PP3/F6/registro_esecuzioni_F6.csv` (una riga per risoluzione, scritta prima e dopo il risolutore). Tavola delle certificazioni con le prime 10 righe e colonne per residuo: `certificazioni.csv`, `prime10.csv`.

**Le 3 risoluzioni non certificate:**

| Esecuzione | Residuo primale scalato | Residuo duale scalato | Conseguenza preregistrata |
|---|---|---|---|
| `C3_dFhalf.2017.L3r1` | 1,3·10⁻¹¹ | **2,0·10⁻⁷** | origine 2017 di C3_dFhalf non completa; 2017 L3r2–L4 e l'origine 2018 (13 esecuzioni) non valutabili per dipendenza |
| `unita.C2.2017.L1` (milioni) | **1,05·10⁻⁷** | 9,7·10⁻⁹ | confronto fra unità di C2 2017 non valutabile |
| `unita.C3.2017.L1` (milioni) | **1,27·10⁻⁷** | 0 | confronto fra unità di C3 2017 non valutabile |

## 2. Prova ponte e esiti per configurazione

**Prova ponte** (C0 con la capacità d'apertura della catena centrale di PP2): superata alle 5 origini.

| Origine | λ | λ di PP2 | Scarto relativo | L2 | L2 di PP2 | Scarto relativo |
|---|---|---|---|---|---|---|
| 2014 | 1 | 1 | 0 | 56 | 56 | 0 |
| 2015 | 1 | 1 | 0 | 56 | 56 | 0 |
| 2016 | 1 | 1 | 0 | 56 | 56 | 0 |
| 2017 | 0,901175 | 0,901175 | 3,1·10⁻¹⁴ | 50,533243 | 50,533243 | 4,8·10⁻¹⁰ |
| 2018 | 0,811232 | 0,811232 | 1,8·10⁻¹⁴ | 45,512091 | 45,512091 | 2,7·10⁻⁹ |

**λ del L1 per configurazione e origine** (anno applicato τ+1). Esito del L1: 1 = previsione sostenuta; sotto 1 = sostegno parziale.

| Configurazione | 2014 | 2015 | 2016 | 2017 | 2018 |
|---|---|---|---|---|---|
| C0 | 1 | 1 | 1 | 0,9012 | 0,8112 |
| C1 | 1 | 1 | 1 | 0,9695 | 0,9397 |
| C2 (prudente) | 0,9836 | 0,9269 | 0,8505 | 0,7720 | 0,7172 |
| C3 (ampia) | 1 | 1 | 1 | 1 | 1 |
| C2_w1 | 0,9820 | 0,9245 | 0,8432 | 0,7506 | 0,6857 |
| C3_w1 | 1 | 1 | 1 | 0,9806 | 0,8948 |
| C2_dFhalf | 0,9836 | 0,9273 | 0,8514 | 0,7739 | 0,7196 |
| C3_dFhalf | 1 | 1 | 1 | 1 (origine non completa) | non valutabile |

Quota non sostenuta del primo anno (1 − λ, `unsupported_share`) e scarto dal consumo previsto (`gap_from_forecast`) per gruppo in `consumo.csv`; L2, round del L3 e L4 in `esiti.csv`; ore, investimento, importazioni in `aggregati.csv`; investimento, ore e capacità lasciata per settore in `settori.csv`; attribuzione del L1 in `attribuzione.csv`; round del L3 e informatività del primo round in `round_L3.csv`.

**L3 lessicografico.** In tutte le 37 sequenze lessicografiche complete il L3 si è fermato per il limite dei cinque round (`cinque_round`), con righe ancora libere; il L4 è stato eseguito ogni volta. Primo round (regola s₀): informativo in C3 (5 origini), C3_dFhalf (3), C1 (3), C3_w1 (3); non informativo in C2, C2_w1, C2_dFhalf (5 ciascuna), C1 (2), C3_w1 (2).

## 3. Confronto fra unità, pilota

| Confronto fra unità | λ in miliardi | λ in milioni | Scarto relativo | Esito |
|---|---|---|---|---|
| C2, 2017 | 0,772049 | — (L1 in milioni non certificato) | — | non valutabile |
| C2, 2018 | 0,717167 | 0,717167 | 4,2·10⁻¹⁴ | coincide |
| C3, 2017 | 1 | — (L1 in milioni non certificato) | — | non valutabile |
| C3, 2018 | 1 | 1 | 0 | coincide |

| Pilota (33 gruppi, base C2) | 2017 | 2018 |
|---|---|---|
| (r) λ | 0,772058 | 0,717177 |
| (a) λ, scarto relativo da (r) | 0,772058; 4,8·10⁻¹³ (coincide) | 0,717177; 1,3·10⁻¹³ (coincide) |
| (b) λ, differenza da (r) | 0,771813; −2,45·10⁻⁴ | 0,716792; −3,85·10⁻⁴ |
| Scarto di chiusura del bilancio dell'elettricità (TWh, prezzi per settore) | −95,2 | −158,7 |

(r), (a) e (b) sono tutte certificate; (r) e (b) con cinque round del L3 e L4. Differenza del piano (b) da (r) per gruppo in `pilota_b_piano.csv`, senza soglia.

## 4. Campione dei duali, ottimi multipli, inversioni

**Campione dei duali** (C2, 2017 e 2018): settori scelti con la regola preregistrata: ITS per C_apertura (riga V3o di J°), INF per x_fix_ridotto (riga V6o), B_est.

| Origine | Livello | C_apertura (ITS) | x_fix_ridotto (INF) | B_est |
|---|---|---|---|---|
| 2017 | L1 | conforme (Δz 1,1889·10⁻³ = Sθ) | conforme | conforme (S = 0) |
| 2017 | L2 | diagnostica non conclusa (Sθ 1572, Δz 3,97) | diagnostica non conclusa (Sθ 14,5, Δz 0,90) | conforme (S = 0) |
| 2018 | L1 | conforme (Δz 1,0162·10⁻³ = Sθ) | conforme | conforme (S = 0) |
| 2018 | L2 | diagnostica non conclusa (Sθ 1498, Δz 4,49) | diagnostica non conclusa (Sθ 17,5, Δz 1,13) | conforme (S = 0) |

Sul L2 la previsione lineare S·θ non vale per un passo θ = 10⁻³: è l'esito preregistrato «diagnostica non conclusa», senza rilancio.

**Ottimi multipli** (C2, 2017 e 2018, 5 settori con J maggiore, con il L4 eseguito e le righe fissate nei round del L3): ampiezze fra 3,4·10⁻⁵ e 5,1·10⁻⁵ milioni, cioè sotto 10⁻⁹ di J; tutti «entro». Settori: 2017 INF, TRN, PBSR, WHL, CONR; 2018 INF, PBSR, TRN, FIRR, CONR.

**Inversioni fra prudente e ampia** (C2/C3, C2_w1/C3_w1, C2_dFhalf/C3_dFhalf): nessuna, né in λ per origine né nel consumo del primo anno per gruppo (14 confronti di λ, 448 per gruppo).

## 5. Valutatore (prezzi 2017; descrittivo)

Produzione pianificata del primo anno su produzione osservata, totale dei 32 gruppi (mediana per gruppo fra parentesi):

| Configurazione | 2015 | 2016 | 2017 | 2018 | 2019 |
|---|---|---|---|---|---|
| C0 | 0,968 (0,971) | 0,981 (0,987) | 0,984 (0,997) | 0,893 (0,894) | 0,834 (0,846) |
| C1 | 0,976 (0,978) | 0,994 (0,997) | 0,993 (1,000) | 0,962 (0,962) | 0,949 (0,959) |
| C2 | 0,914 (0,907) | 0,897 (0,902) | 0,819 (0,827) | 0,758 (0,765) | 0,727 (0,724) |
| C3 | 0,921 (0,924) | 0,959 (0,969) | 0,952 (0,957) | 0,946 (0,950) | 0,966 (0,973) |

Investimento pianificato su osservato, primo anno, somma dei settori valutati (C0 e C1: gli 11 di J\*; C2 e C3: i 32 gruppi, con GOV e HSG a I^exo esogeno): C0 da 0,12 a 0,44; C1 da 0,20 a 0,82; C2 da 0,56 a 0,78; C3 da 0,44 a 0,80.

Capacità di J° passata contro la capacità di riferimento della F2 (confronto fra proxy, 84 voci per configurazione): mediana 0,897 in C2 (da 0,772 a 1,065), 0,838 in C3 (da 0,664 a 1,040).

Catena di C0 contro la catena centrale di PP2 (capacità trasferita, investimento, importazioni): 540 voci, scarto assoluto massimo 1,4·10⁻⁴ milioni.

## 6. Rischi dichiarati della F6

| Percorso non provato sul giocattolo | Nella F6 |
|---|---|
| confronto C0–PP2 del valutatore | eseguito: 540 voci (sezione 5) |
| inversioni fra C2 e C3 | eseguito: nessuna inversione |
| esito d'archivio «altro» | non verificatosi (367 esiti «ottimo») |
| ottimi multipli con il L4 eseguito | eseguito: 20 risoluzioni, tutte certificate |
| parametro B_est | eseguito: 4 risoluzioni, S = 0, conformi |

## 7. File

- `data/pp3/f6/`: le 22 tavole preregistrate (`esiti`, `certificazioni`, `prime10`, `stato_esecuzioni`, `consumo`, `settori`, `aggregati`, `attribuzione`, `round_L3`, `prova_ponte`, `confronto_unita`, `pilota_esiti`, `pilota_a`, `pilota_b`, `pilota_b_piano`, `campione_duali`, `ottimi_multipli`, `inversioni_C2_C3`, `valutatore_produzione`, `valutatore_capacita_J0`, `valutatore_investimento`, `valutatore_C0_PP2`) e `archivio/` (367 file JSON).
- `receipts/PP3/F6/`: `registro_esecuzioni_F6.csv`, `log_esecuzione_F6.txt`, `manifest_F6.toml`, `impronte_F6.csv`, questa ricevuta.
- Rapporto finale: `rapporto/rapporto_finale_S32_PP3.md` (SHA-256 `49de5848c29ce5fc8b5662d63b916914fc12c23142ec18b817225ae66a94780e`).

## 8. Prove e codice scritto dopo l'esecuzione

- `scripts/manifest_pp3_f6.jl` (manifest) e `rapporto/diagnosi/scarto_pilota_prezzo_unico.jl` (bilancio dell'elettricità del pilota, solo aritmetica) sono stati scritti dopo l'esecuzione; non risolvono nulla.
- `test/runtests_pp3_f5.jl` aggiornato per lo stato dopo la F6: il manifest della F5 contiene l'autorizzazione in bozza, quindi quel file si esclude dal confronto delle impronte; con l'autorizzazione approvata e consumata la prova verifica lo stato e l'esistenza del registro e non chiama più l'esecutore, che rifiuterebbe comunque una seconda esecuzione.
- `Pkg.test()`: superate tutte le prove tranne le 2 ereditate della F3 di S32-PP2 (`test/runtests_f3.jl`, righe 77 e 78).

Rapporto approvato con due aggiunte (paragrafo descrittivo nella Domanda 3, questione aperta n. 8); testo alla lettera in `approvazione_F6.toml`. Tag `s32-pp3-F6`. Il contratto S32-PP3 è chiuso.
