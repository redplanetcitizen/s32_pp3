# Ricevuta della fase F0 — pacchetto dati esteso (contratto S32-PP3)

**Stato: approvata dal committente il 21/10/2026 (sezione 6); tag `s32-pp3-F0`.** Nessuna ottimizzazione. Nessun parametro, regola di previsione o capacità calcolati: sono della F1 e della F2.

- Contratto `contract/S32_PP3_Contratto.md`, SHA-256 `1a2a8f93fc939027fba1061eacb1e90a5e7f0f359a6585fcd654fb454a09f9e6`, registrato nel commit `90504d5`.
- Pacchetto costruito dal commit `b94e37160f14`. `s32_pp2` (`9505ebf`) e `s32_pp3_preliminari` (`71d43f6`) letti in sola lettura e controllati puliti a ogni lettura.
- Anni: 1997–2018 (EIA dal 2010). Nessun dato del 2019 o successivo entra nel pacchetto. L'annata è quella delle release archiviate (regola L-02 di S32-PP2).

## 1. Contenuto

| File (`data/pp3/f0/`) | Contenuto | Fonte | Unità |
|---|---|---|---|
| `controlli.csv` | esito dei controlli (sezione 2) | controlli della fase | - |
| `detail_2017_utl.csv` | celle Detail 2017 di Make, Use e Import nelle righe e colonne 221100, 221200, 221300, colonne di domanda finale comprese | BEA Detail 2017 Make, Use e Import prima delle ridefinizioni | milioni di dollari correnti 2017 |
| `documenti_progetto.csv` | impronte dei tre documenti del §13 | motore_piano/documenti_progetto | - |
| `eia_vendite_ricavi_usa.csv` | Stati Uniti, 2010–2018: ricavi, vendite, clienti e prezzo per settore | EIA-861, Annual sales to ultimate customers by state and sector (HS861 2010-), Stati Uniti | ricavi in migliaia di dollari; vendite in MWh; clienti; prezzo in centesimi per kWh |
| `fexo_componenti_s32.csv` | componenti di f^exo per prodotto S32 e anno: F030, F040, F06S/E/N, F07S/E/N, F10S/E/N, F02R, F02N | BEA Use Summary prima delle ridefinizioni, aggregazione S32 della F0 di S32-PP2 (valore con la scheda P2) | milioni di dollari correnti |
| `fixed_assets_righe_usate.csv` | righe delle tavole FA per gruppo e tipo (mappatura della verifica preliminare, invariata) | BEA Fixed Assets, descrizioni delle righe | - |
| `fixed_assets_s32.csv` | 32 gruppi × anni: stock netto a costo corrente, indice di quantità, investimento e ammortamento per E, S, N e per E+S ed E+S+N | BEA Fixed Assets, tavole 3.1, 3.2, 3.4, 3.7 (E, S, I), 5.1, 5.2, 5.4, 5.7, 7.1, 7.2, 7.3, 7.5 | milioni di dollari correnti; indice di quantita a catena di Fisher, 2013 = 100 |
| `fonti_archivio.csv` | file d'archivio letti, con impronta | file d'archivio letti, verificati contro MANIFEST_RELEASE.json | - |
| `g17_annuale.csv` | medie annue e valore di dicembre delle stesse serie | come g17_mensile.csv, medie annue e dicembre | come sopra |
| `g17_mensile.csv` | G2211A2 (UTL) e B50001 (industria totale): capacità, utilizzo e produzione mensili | Federal Reserve G.17, capacita e utilizzo (G2211A2, B50001) | indici 2017 = 100; utilizzo in percento; produzione = capacita x utilizzo / 100 |
| `importazioni_s32.csv` | importazioni, produzione per prodotto e quota d'importazione per prodotto S32 e anno | BEA Import Matrices e Make Summary, regola import_share_history della F2 di S32-PP2 | milioni di dollari correnti; quota m/(q+m) |
| `importazioni_totali.csv` | importazioni totali per anno | somma di importazioni_s32.csv per anno | milioni di dollari correnti |
| `input_PP2.csv` | input di S32-PP2 riusati, confrontati con il repository chiuso | repository s32_pp2, commit 9505ebf | - |
| `ore_naics_utl_pilota.csv` | ore lavorate NAICS 2211, 2212, 2213 (per ℓ di ELE e UTR nel pilota) | BLS ore lavorate, NAICS 2211, 2212, 2213 | milioni di ore |
| `ore_s32.csv` | ore lavorate per gruppo S32 e anno, con la regola della F2 di PP2 | BLS ore lavorate per industria dettagliata (All workers) e BEA Use Detail/Summary per BMR e HSG (regola L10-L11) | milioni di ore |
| `schede_aperte.csv` | schede aperte (sezione 3) | schede aperte dalla fase | - |

**Note sul contenuto:**
- *Fixed Assets.* N è il tipo IPP delle tavole BEA (variante I). HSG ha solo E+S: le tavole 5.x non separano E e S e non hanno IPP; le righe E, S, N, E+S+N di HSG sono vuote con lo stato `non_separato_nella_fonte` o `non_pertinente`, non zero. GOV usa le righe 2 (E), 3 (S), 18 (N) delle tavole 7.x.
- *f^exo.* I valori sono quelli della F0 di S32-PP2 con la scheda P2, per chiave S32: i codici suddivisi (23, 5412OP, 81) restano nelle chiavi `SPLIT_*`, perché la loro divisione fra gruppi è una regola della F1 e della F2. F06, F07 e F10 sono le colonne S, E e N dell'investimento pubblico; le colonne C sono consumo pubblico e restano fuori, come nella F2 di PP2.
- *Ore.* Per gli anni dal 2007 la regola L11 separa BMR e CONR con la Use Detail dell'ultimo benchmark; per i 10 anni 1997–2006 i benchmark 1997 e 2002 non sono nell'archivio: BMR e CONR sono vuoti e si registra il totale NAICS 23 (`SPLIT_23`), scheda L-PP3-F0-ORE.
- *Detail 2017.* Le celle vuote restano vuote (nota BEA: i valori nulli non sono mostrati); nessuna è convertita in zero.
- *EIA.* File `HS861 2010-.xlsx` scaricato il 21/10/2026 da www.eia.gov e archiviato in `dati_economici/eia/2026-10-21`, con `MANIFEST_RELEASE.json` e `NOTE.md`; foglio Total Electric Industry, riga US.

## 2. Controlli

| Controllo | Esito | Dettaglio |
|---|---|---|
| input di S32-PP2 uguali al repository chiuso | superato | 14 file su 14 |
| Fixed Assets 2013-2018 uguali alla verifica preliminare | superato | 1140 confronti, scarto relativo massimo 4.086129234323565e-16 |
| Fixed Assets 1997-2018 per i 32 gruppi | superato |  |
| G.17: utilizzo annuo uguale alla verifica preliminare | superato | G2211A2 0.0, B50001 0.0 |
| tavole S32 di PP2 (Use, Import, totali) ricostruite dall'archivio 1997-2018 | superato | use 31680, import 31680, totali 1936 righe uguali; diverse: 0 |
| f^exo 2014-2018 uguale al registro della F2 di PP2 (gruppi; famiglie dei codici suddivisi) | superato | 1885 confronti per origine, colonna e gruppo, scarto relativo massimo 1.4500872158369393e-16 |
| importazioni e quote uguali a import_share_history della F2 di PP2 | superato | 616 righe |
| ore 2014-2018 uguali alla F2 di PP2 | superato | scarto massimo 0.0 milioni di ore |
| Detail 2017: righe e colonne 221100, 221200, 221300 presenti in Make, Use e Import | superato | 6150 celle, 2032 numeriche, 0 "...", 4118 vuote |
| Detail 2017: concordanza Detail-Summary dei tre codici al codice 22 | superato |  |
| EIA: somma dei quattro settori uguale al totale (ricavi e vendite) | superato | scarto relativo massimo 2.6950611481750145e-9 |
| EIA: prezzo = ricavi / vendite entro l'arrotondamento a 0,01 centesimi | superato | scarto massimo 0.004997430958255222 centesimi per kWh |
| nessun anno successivo al 2018 nel pacchetto | superato |  |

Il controllo su f^exo confronta, per origine e colonna, i gruppi senza suddivisioni uno per uno. Per le famiglie dei codici suddivisi confronta il totale: il registro della F2 di PP2 divide il codice fra i gruppi, il pacchetto F0 lo lascia nella chiave `SPLIT_*`.

## 3. Schede aperte

| Scheda | Oggetto | Dettaglio | Regola |
|---|---|---|---|
| L-PP3-F0-HSG | Fixed Assets HSG | le tavole 5.x danno il capitale residenziale senza separare E e S; N non pertinente: si registra solo E+S | da approvare |
| L-PP3-F0-ORE | ore di BMR e CONR 1997-2006 | la regola L11 richiede la Use Detail dell'ultimo benchmark <= anno; i benchmark 1997 e 2002 non sono nell'archivio: si registra il totale NAICS 23 | da approvare |

Le schede nuove sono descritte in `config/pp3/schede/`; alla consegna nessuna era approvata (approvazioni nella sezione 6). Nessun dato mancante è stato convertito in zero.

## 4. Input di S32-PP2 e documenti

Input riusati, stessi byte del repository `s32_pp2` al commit `9505ebf`: `data/plan/f0/use_s32.csv`, `data/plan/f0/make_s32.csv`, `data/plan/f0/import_s32.csv`, `data/plan/f0/published_totals.csv`, `data/plan/f0/line_checks.csv`, `data/plan/f2/f_exo_register_by_origin.csv`, `data/plan/f2/labor_intensity_by_origin.csv`, `data/plan/f2/import_share_history.csv`, `config/f0.toml`, `config/f2.toml`, `config/sources.toml`, `config/s32_classification.toml`, `config/schede/P2_dati_mancanti.toml`, `config/schede/L-02_release_dei_dati.toml`.

| Documento (§13) | SHA-256 |
|---|---|
| `19_rapporto_S32_PP2.md` | `dd435897ca316e056c06416be37a9203e52fb157daca8833ad61f2950b6cd01a` |
| `21_proposta_PP3_verifica_preliminare.md` | `dbc8c18d0ece42a58e87063f7bd27a35b936931de1c3e5b9e0c24b0bc06c835c` |
| `22_contratto_tecnico_S32_PP3_T.md` | `028c53d740a9f48fb5116ff2fd2394fff06dde8d891bc289cc86681ba823ccf1` |

## 5. File

- `data/pp3/f0/`: i 16 file della sezione 1.
- `receipts/PP3/F0/`: `manifest_F0.toml` (fonte, annata, unità e impronta di ogni file), `impronte_F0.csv`, questa ricevuta.
- Codice: `src/pp3_f0.jl`, `src/pp3_f0_receipt.jl`, `scripts/build_pp3_f0.jl`, `config/pp3/f0.toml`, `config/pp3/mappatura_fa.toml`, `test/runtests_pp3_f0.jl`.


## 6. Aggiunte dopo l'approvazione (21/10/2026)

La ricevuta F0 (commit `508775b`) è approvata dal committente. Le schede sono approvate così, alla lettera, e registrate in `config/pp3/schede/`:

- «L-PP3-F0-HSG: per HSG si usa solo E+S, che è l'aggregato di riferimento del contratto.»
- «L-PP3-F0-ORE: per il 1997–2006 BMR e CONR restano nel totale NAICS 23 (SPLIT_23). Nessuna regola di PP3 usa le ore prima delle origini 2014–2018; se una fase successiva ne avesse bisogno, si apre una scheda.»

**Le 2 prove fallite della suite**, ereditate dalla F3 di S32-PP2:

| Prova | Testset | Dove |
|---|---|---|
| `all(r -> r["matches_hand"] == "true", (r for r in lv if r["hand"] != ""))`: i livelli del giocattolo coincidono con le soluzioni a mano entro 10⁻⁶ | «Giocattolo: risultati registrati contro le soluzioni a mano», dentro «S32-PP2 F3» | `test/runtests_f3.jl`, riga 77 |
| `all(r -> r["matches_hand"] == "true", toy3("toy_plans.csv"))`: i piani del giocattolo coincidono con le soluzioni a mano entro 10⁻⁶ | come sopra | `test/runtests_f3.jl`, riga 78 |

**Dove sono registrate come fallite:**
- `receipts/F3/ricevuta_F3.md`, sezione «Scostamenti dalle soluzioni a mano»: livelli 29 su 30 e piani 48 su 57 coincidono. Scarti fino a 1,1·10⁻⁵ in T1, T4 e T6, causati dal rilassamento lessicografico ε del par. 5 e dalla sua propagazione lungo la catena; nessun difetto del codice.
- `receipts/F3/approvazione_F3.toml`: «Le prove che applicano il criterio preregistrato di 10⁻⁶ restano invariate e registrate come fallite» ed esito «192 superate, 2 non superate».
- `receipts/F4/approvazione_F4.toml`: «Le 2 prove F3 restano fallite e devono comparire come fallite (non broken, non skip)». La prova aggiuntiva con ε, approvata con la chiusura della F3, è superata 89 su 89.

Approvata dal committente il 21/10/2026; tag `s32-pp3-F0`. La F1 richiede una nuova riga di approvazione.
