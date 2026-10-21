# Ricevuta della fase F1 — previsioni (contratto S32-PP3)

**Stato: approvata dal committente il 21/10/2026 (sezione 8); tag `s32-pp3-F1`.** Nessuna ottimizzazione. Nessun parametro e nessuna capacità: sono della F2.

- Contratto SHA-256 `1a2a8f93fc939027fba1061eacb1e90a5e7f0f359a6585fcd654fb454a09f9e6`; nota interpretativa n. 1 SHA-256 `d686e79f244109dc705453c90895641fbb24ee6a716da55684651470cb600761` (la F1 non applica sezioni della nota: il §3 è della F2, i §2, §4, §5, §6 della F3, il §7 del rapporto finale).
- Costruita dal commit `9b1b32c034a5`. Pacchetto F0 (tag `s32-pp3-F0`) verificato contro il suo manifest; input di S32-PP2 uguali al repository chiuso (`9505ebf`).
- Origini 2014, 2015, 2016, 2017, 2018; storia 1997–τ; orizzonti di f^exo 1, 2, 3.

## 1. Consumo previsto ĉ

Riuso delle previsioni R0 della F1 di S32-PP2, senza ricalcolo: `data/plan/f1/forecasts_R0.csv` e `forecasts_R0_units.csv`, impronte uguali al manifest F1 di PP2 e al repository chiuso (`data/pp3/f1/chat_riuso.csv`). Origini 2014–2018, orizzonti 1–4, prezzi di τ.

## 2. Componenti di f^exo

| Componente | Colonne | Regola |
|---|---|---|
| scorte | F030 | media degli anni τ−2, τ−1, τ ai prezzi di τ, costante sugli orizzonti |
| esportazioni | F040 | R0 di S32-PP2 sulla serie 1997–τ ai prezzi di τ, stesso ripiego |
| investimento pubblico | F06S, F06E, F06N, F07S, F07E, F07N, F10S, F10E, F10N | R0 di S32-PP2 sulla serie 1997–τ ai prezzi di τ, stesso ripiego |
| abitativo | F02R | R0 di S32-PP2 sulla serie 1997–τ ai prezzi di τ, stesso ripiego |
| IPP privati | F02N | R0 di S32-PP2 sulla serie 1997–τ ai prezzi di τ, stesso ripiego |
| investimento E+S dei gruppi privati di J° | J_scoperti_E, J_scoperti_S | R0 di S32-PP2 sulla serie 1997–τ ai prezzi di τ, stesso ripiego |

**Come si applica la regola:**
- *Prezzi.* Ogni valore annuo si porta ai prezzi di τ prima della media o di R0. Indice di ĉ (L08 della F1 di PP2: indici T20404 con i pesi del ponte PCE) per tutti i prodotti, salvo SPLIT_23, BMR, CONR (indice della produzione lorda del codice 23) e ITS (codice 5415), come la scheda L-PP3-F1-DEFL. L'indice esiste per ogni anno e prodotto con un valore non nullo: nessuna fermata. Rapporti in `deflatori.csv`.
- *Codici suddivisi.* SPLIT_23, SPLIT_5412OP e SPLIT_81 si dividono fra i gruppi con la regola della F2 di PP2 (`split_weights` sul blocco della Use Detail dell'ultimo benchmark ≤ τ, per colonna). Gli stessi pesi dell'origine τ si applicano a ogni anno della storia, perché la regola richiede un benchmark ≤ τ e prima del 2007 non ce n'è; i valori di τ così divisi coincidono con il registro della F2 (controllo in sezione 4). Pesi in `pesi_suddivisione.csv`.
- *R0 per componente e prodotto.* Le colonne di una componente (per esempio le nove dell'investimento pubblico) si sommano per gruppo ai prezzi di τ, poi R0 si applica alla serie della componente. R0 tronca a zero, come in PP2; le scorte, una media, possono essere negative.
- *Investimento E+S dei 21 gruppi senza capacità in PP2.* **Interpretazione del committente**: il §3 del contratto non nomina questa componente. È la componente `J_scoperti` del registro della F2 di PP2: (1 − s_E) F02E + (1 − s_S) F02S, con s_E e s_S quote dell'investimento E e S di J\* (Fixed Assets 3.7E e 3.7S del pacchetto F0) sul totale delle colonne. Prevista con R0 per prodotto; entra solo in C1, mentre in C2 e C3 è zero perché diventa investimento endogeno. F02E e F02S per prodotto vengono dalla F0 di PP2 (input riusato e verificato in F0), perché il pacchetto F0 di PP3 contiene solo le colonne esogene.

## 3. Tre insiemi di f^exo

| Insieme | File | SHA-256 | Contenuto |
|---|---|---|---|
| C0 | `data/pp3/f1/fexo_C0.csv` | `6f28bb907e1309645a881a153ce0568d5091d4808f23ec91f7642c9befd42770` | registro della F2 di PP2, invariato, costante nella finestra come in PP2 |
| C1 | `data/pp3/f1/fexo_C1.csv` | `bb38e2b2c3b77de485c0d1f62acfbc130b4148fc0d46a1fb042ea9b5959a9b9a` | regola della sezione 2, compreso l'investimento E+S dei gruppi privati di J° |
| C2 e C3 | `data/pp3/f1/fexo_C2_C3.csv` | `bfc977849f5d1575b517777d0eb1ee7d32039cc593353ce917839392ace869b9` | regola della sezione 2, senza l'investimento E+S dei gruppi privati di J° |

Totali per origine, orizzonte 1 (milioni di dollari ai prezzi dell'origine):

| Origine | C0 | C1 | C2 e C3 | C1 − C2 |
|---|---|---|---|---|
| 2014 | 5.302643e6 | 5.511926e6 | 4.020404e6 | 1.491522e6 |
| 2015 | 5.459496e6 | 5.639705e6 | 4.042267e6 | 1.597437e6 |
| 2016 | 5.535112e6 | 5.783132e6 | 4.119332e6 | 1.663801e6 |
| 2017 | 5.850533e6 | 6.092991e6 | 4.41155e6 | 1.681441e6 |
| 2018 | 6.251598e6 | 6.456784e6 | 4.69861e6 | 1.758173e6 |

## 4. Controlli

| Controllo | Esito | Dettaglio |
|---|---|---|
| input di S32-PP2 uguali al repository chiuso | superato | 11 file su 11 |
| c-cappello: previsioni R0 della F1 di PP2 con l'impronta del manifest F1 | superato |  |
| quote di J* in F02E e F02S 2014-2018 uguali alla F2 di PP2 | superato | scarto massimo 0.0 |
| f^exo nominale di tau dopo la suddivisione uguale al registro della F2 di PP2, gruppo per gruppo | superato | 670 voci, scarto relativo massimo 0.0; voci non nel registro: 0 |
| C0: somma del registro uguale al vettore f_exo della F2 di PP2 | superato | scarto relativo massimo 2.1640471167856833e-16 |
| C1 - C2 uguale all'investimento E+S previsto dei gruppi privati di J°, per origine, orizzonte e gruppo | superato | scarto relativo massimo 1.3303385915022779e-14 |
| previsioni: storia letta solo fino all'anno d'origine | superato |  |

## 5. Valutazione a posteriori (solo descrittiva)

Previsioni contro valori osservati sulla stessa base (prezzi di τ, suddivisione di τ), per gli anni obiettivo presenti nel pacchetto F0, cioè fino al 2018. Nessuna regola si sceglie o si cambia guardando questa tavola. Dettaglio per gruppo in `valutazione_a_posteriori.csv`.

| Componente | Orizzonte | Origini | WAPE |
|---|---|---|---|
| scorte | 1 | 4 | 0.738 |
| scorte | 2 | 3 | 0.892 |
| scorte | 3 | 2 | 0.906 |
| esportazioni | 1 | 4 | 0.0705 |
| esportazioni | 2 | 3 | 0.116 |
| esportazioni | 3 | 2 | 0.126 |
| investimento_pubblico | 1 | 4 | 0.06 |
| investimento_pubblico | 2 | 3 | 0.0982 |
| investimento_pubblico | 3 | 2 | 0.15 |
| abitativo | 1 | 4 | 0.0444 |
| abitativo | 2 | 3 | 0.0736 |
| abitativo | 3 | 2 | 0.0888 |
| IPP_privati | 1 | 4 | 0.0293 |
| IPP_privati | 2 | 3 | 0.0551 |
| IPP_privati | 3 | 2 | 0.0886 |
| investimento_ES_J0_privati | 1 | 4 | 0.082 |
| investimento_ES_J0_privati | 2 | 3 | 0.132 |
| investimento_ES_J0_privati | 3 | 2 | 0.143 |

## 6. Schede

| Scheda | Oggetto | Dettaglio | Stato |
|---|---|---|---|
| L-PP3-F1-DEFL | indice di prezzo di SPLIT_23 e ITS | f^exo usa indici di consumo per alcuni prodotti e indici della produzione lorda per SPLIT_23 e ITS. | approvata |

Nessun dato mancante è stato convertito in zero.

## 7. File

- `data/pp3/f1/`: `chat_riuso.csv`, `controlli.csv`, `deflatori.csv`, `fexo_C0.csv`, `fexo_C1.csv`, `fexo_C2_C3.csv`, `input_PP2.csv`, `pesi_suddivisione.csv`, `previsioni_componenti.csv`, `quota_J_star_investimento.csv`, `schede_aperte.csv`, `serie_prezzi_origine.csv`, `valutazione_a_posteriori.csv`, `valutazione_wape.csv`.
- `receipts/PP3/F1/`: `manifest_F1.toml` (fonte, unità e impronta di ogni file, impronte dei tre insiemi), `impronte_F1.csv`, questa ricevuta.
- Codice: `src/pp3_f1.jl`, `src/pp3_f1_receipt.jl`, `scripts/build_pp3_f1.jl`, `config/pp3/f1.toml`, `config/pp3/schede/L-PP3-F1-DEFL.toml`, `test/runtests_pp3_f1.jl`.


## 8. Approvazione (21/10/2026)

La ricevuta F1 (commit `20a3e35`, manifest `f71cc97f…a570`) è approvata dal committente. Testo alla lettera in `receipts/PP3/F1/approvazione_F1.toml`. Sono approvate le due scelte di lettura dichiarate nella sezione 2:

1. «R0 si applica alla serie della componente intera, sommando le colonne per gruppo prima della previsione;»
2. «F02E e F02S per prodotto vengono dalla F0 di S32-PP2, input verificato nella F0 di S32-PP3.»

Dati e manifest invariati.

Approvata dal committente il 21/10/2026; tag `s32-pp3-F1`. La F2 richiede una nuova riga di approvazione.
