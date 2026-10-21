# Rapporto finale del contratto S32-PP3

**Approvato dal committente il 21/10/2026, con due aggiunte (testo alla lettera in `receipts/PP3/F6/approvazione_F6.toml`); tag `s32-pp3-F6`; contratto chiuso.** Piano con capacità in tutti i settori e certificazione rafforzata. Esecuzione della F6 del 21/10/2026 (commit `8a8d859`, uscite `d6c0974`), preregistrazione `64f5757d26bdc52ca96f86c2b73d97b7414af66460225f2576fb6a8831dc74c7`. Dati e tavole: `receipts/PP3/F6/ricevuta_F6.md` e `data/pp3/f6/`.

Il rapporto distingue tre piani (§1 del contratto): **A. ammissibilità** dei bilanci, **B. qualità economica** della soluzione, **C. capacità di spiegare** l'economia osservata. Un modello risolvibile è un risultato analitico, non una prova della praticabilità economica e politica della pianificazione.

Terminologia: «quota non sostenuta» = 1 − λ (`unsupported_share`); «scarto dal consumo previsto» = ĉ − consumo pianificato (`gap_from_forecast`). Il L3 è il «max-min lessicografico troncato a cinque round».

## Sintesi delle risposte

| Domanda (§1) | Risposta in breve |
|---|---|
| 1. Correzioni (C0 → C1) | Sì: λ sale da 0,901 a 0,970 nel 2018 e da 0,811 a 0,940 nel 2019; all'origine 2016 C1 investe in OTR (1.338 milioni), C0 no. Le due correzioni non si separano. |
| 2. Capacità in tutti i settori | Fra due scenari estremi di misura: con la variante prudente (C2) λ scende da 0,984 (2015) a 0,717 (2019); con la variante ampia (C3) λ = 1 a ogni origine. |
| 3. Accumulazione | L'investimento endogeno del primo anno va soprattutto a INF, PBSR, TRN, FIRR, CONR (C2) e a INF, UTL, FIRR, PBSR (C3); le ore restano sotto il monte ore (fra il 70 e il 95%). |
| 4. Orizzonte e capacità ferma | W = 1 abbassa λ, e nella variante ampia porta gli anni 2018 e 2019 sotto 1 (0,981 e 0,895); d^F = d/2 cambia λ di al più 0,0024. |
| 5. Robustezza numerica | All'origine 2018 λ coincide fra milioni e miliardi (4·10⁻¹⁴); all'origine 2017 il confronto non è valutabile perché il L1 in milioni non rispetta la soglia del residuo primale. |
| 6. Unità fisiche | Con il prezzo unico il piano in TWh coincide con quello in valore (scarto 10⁻¹³); con i prezzi differenziati λ cambia di −0,00024 e −0,00038. |

## A. Ammissibilità dei bilanci

**Esecuzione.** 367 risoluzioni su 380 preregistrate (budget 400), un tentativo ciascuna, risolutore R3 (IPX con crossover, HiGHS 1.15.1). Tutte terminano `OPTIMAL`; 364 superano le soglie di certificazione di PP2 (residui scalati, gap e complementarità ≤ 10⁻⁷, residuo primale calcolato da a·x). Nessun modello rifiutato dal controllo dei limiti; nessuna inammissibilità, quindi il limite sul certificato di Farkas (IPX non lo restituisce) non è entrato in gioco. Tempo di risoluzione complessivo 23 s.

**Tre risoluzioni non certificate**, con le conseguenze preregistrate:
- `C3_dFhalf.2017.L3r1`, residuo duale 2,0·10⁻⁷: l'origine 2017 di C3_dFhalf (anno 2018) non è completa e l'origine 2018 di quella catena (anno 2019), con le esecuzioni che ne dipendono (13), è **non valutabile**;
- i due L1 in milioni del confronto fra unità all'origine 2017 (C2 e C3), residuo primale 1,05·10⁻⁷ e 1,27·10⁻⁷: confronto **non valutabile**.

**Prova ponte.** C0 con la capacità d'apertura della catena centrale di PP2 riproduce λ e L2 di PP2 alle cinque origini (scarto relativo massimo 3·10⁻¹⁴ su λ, 3·10⁻⁹ su L2). C0 è **«PP2 con il nuovo risolutore», non «PP2 riprodotta»**: la sua catena propria differisce da quella centrale di PP2 al più di 1,4·10⁻⁴ milioni (540 voci di capacità, investimento e importazioni).

**Unità (domanda 5).** All'origine 2018 λ coincide in milioni e in miliardi entro 4·10⁻¹⁴ (C2) e 0 (C3). All'origine 2017 il modello in milioni (righe V9 non normalizzate) termina ottimo, ma il suo residuo primale supera di poco la soglia: è un esito registrato, non un motivo per cambiare parametri o unità (§7). Il pilota (a), un altro cambio di scala, dà lo stesso λ di (r) entro 5·10⁻¹³.

**Determinatezza della soluzione.** Gli ottimi multipli dell'investimento del primo anno (C2, 2017 e 2018, cinque settori ciascuno) hanno ampiezza sotto 10⁻⁹ di J: il piano dell'ultimo livello è determinato. Nel campione dei duali le 6 perturbazioni del L1 e le 2 di B_est sul L2 sono conformi alla previsione S·θ; le 4 perturbazioni di C_apertura (ITS) e x_fix_ridotto (INF) sul L2 sono «diagnostica non conclusa»: con l'ancoraggio del L1 il valore del L2 non è lineare nel passo θ = 10⁻³.

**L3.** In tutte le 37 sequenze lessicografiche complete (33 delle catene, 4 del pilota) il L3 si è fermato al limite dei cinque round con righe ancora libere, e il L4 si è eseguito sulle righe rimaste. Il troncamento a cinque round è stato quindi sempre vincolante.

## B. Qualità economica della soluzione

**Domanda 1 — correzioni, C0 → C1.** La previsione di f^exo per anno (insieme C1 della F1) e il L3 lessicografico, insieme, alzano λ del 2018 da 0,901 a 0,970 e del 2019 da 0,811 a 0,940; la quota non sostenuta del 2019 scende dal 18,9% al 6,0%. **C0 → C1 misura insieme le due correzioni, che non si separano**: f^exo fermo e L3 sono **«candidati a spiegare»** il taglio del 2018–2019, e C0 → C1 ne misura solo l'effetto congiunto. All'origine 2016 C1 investe in OTR 1.338 milioni nel primo anno; C0 non investe in OTR. Righe limitanti del L1 (attribuzione S = y · ∂rhs/∂θ): in C0 la capacità di OTR alle origini 2017 e 2018 (S ≈ 2,8); in C1 OTR all'origine 2017 e MOT all'origine 2018.

**Domanda 2 — capacità in tutti i settori, C1 → C2 e C1 → C3.** **C2 e C3 sono «due scenari estremi di misura»** e si presentano come intervallo, non come scelta:

| Anno applicato | 2015 | 2016 | 2017 | 2018 | 2019 |
|---|---|---|---|---|---|
| λ, C1 | 1 | 1 | 1 | 0,970 | 0,940 |
| λ, C2 (prudente) | 0,984 | 0,927 | 0,851 | 0,772 | 0,717 |
| λ, C3 (ampia) | 1 | 1 | 1 | 1 | 1 |

Con la capacità prudente (u = 1) la quota non sostenuta cresce con le origini, fino al 28,3% del consumo previsto nel 2019; con la capacità ampia (divisa per l'utilizzo dell'industria totale) il consumo previsto è sostenuto a ogni origine. Nessuna inversione fra prudente e ampia, né in λ né nel consumo del primo anno per gruppo, in nessuna delle tre coppie. In C2 la riga che limita λ è la capacità di ITS (servizi informatici, gruppo di J°), con il tetto d'importazione dello stesso gruppo. Il minimo di λ_max della F4 per l'anno 2017 (CONR, 0,052, variante prudente), calcolato con l'investimento di J° come domanda fissa, era una stima pessimista, come registrato nell'approvazione della F4: con l'investimento endogeno λ del 2017 in C2 è 0,851.

**Domanda 3 — accumulazione.** Investimento del primo anno (J\* e gruppi privati di J°, più I^exo di GOV e HSG): C1 da 56 a 195 miliardi; C2 da 450 a 1.120 miliardi; C3 da 199 a 1.291 miliardi. Nel 2019 C2 investe soprattutto in INF, PBSR, TRN, FIRR, CONR, WHL; C3 in INF, UTL, FIRR, PBSR, TRN, EHS. Le ore usate nel primo anno sono fra il 70 e il 91% del monte ore in C2 e fra il 92 e il 95% in C3: il lavoro non vincola (resta solo un vincolo, §4.3). La capacità lasciata al terminale è nelle tavole `settori` (righe del terminale per J\* e J°).

In C2 λ diminuisce a ogni origine (da 0,984 a 0,717). Nella stessa catena la capacità di J° trasferita è sotto la capacità di riferimento della F2 (mediana 0,897, da 0,772 a 1,065) e l'investimento pianificato del primo anno è fra il 56 e il 78% dell'osservato; con W = 1 il calo è più forte (0,686 nel 2019). È un accostamento di risultati, non una spiegazione dimostrata.

**Domanda 4 — orizzonte e capacità ferma.** Con W = 1 λ scende in C2 di 0,002–0,03 e in C3 il 2018 e il 2019 vanno sotto 1 (0,981 e 0,895): con una finestra di un anno diventano limitanti le righe del terminale di J° (INF, FIRR, PBSR, TRN). Con d^F = d/2 (solo J\*) λ di C2 cambia di al più 0,0024; C3_dFhalf coincide con C3 negli anni 2015–2018 ed è non valutabile nel 2019 (sezione A).

**Domanda 6 — unità fisiche (pilota, 33 gruppi, base C2).** (a) Prezzo unico: λ coincide con (r) entro 5·10⁻¹³ nel 2017 e 1·10⁻¹³ nel 2018. (b) Prezzi differenziati per settore (scheda E1): λ 0,771813 contro 0,772058 nel 2017 e 0,716792 contro 0,717177 nel 2018. **Il pilota (b) è uno «scenario di valutazione a prezzi differenziati», non un cambio di unità; la differenza da (r) non ha una lettura causale.** Scarto di chiusura del bilancio dell'elettricità nell'anno d'origine, a prezzi per settore: −95,2 TWh (2017) e −158,7 TWh (2018).

**Scarto a prezzo unico del 2018 (−2,0 TWh), spiegato senza modifiche al modello** (richiesta dell'approvazione della F3; `rapporto/diagnosi/scarto_pilota_prezzo_unico.jl`). Le tavole a 33 gruppi dividono ogni cella Summary del codice 22 (UTL) fra ELE e UTR con la quota Detail 2017 della stessa cella (decisione 3 della F3). Nel 2017 le celle sono quelle del benchmark e il bilancio di ELE quasi chiude: −2,3 milioni (−0,02 TWh). Nel 2018 le stesse quote si applicano a celle che pesano diversamente: ELE ha il 74,205% dell'offerta di UTL e il 74,236% degli usi, quindi l'offerta di ELE è 210 milioni sotto gli usi (−2,0 TWh a p̄) e quella di UTR 205 milioni sopra (+1,95 TWh). Il bilancio di UTL nel suo insieme resta chiuso entro 5 milioni. Lo scarto è quindi un effetto della divisione con quote fisse di un anno diverso, compensato dentro UTL, non un bilancio del modello che non chiude.

## C. Capacità di spiegare l'economia osservata (valutatore, prezzi 2017)

Il valutatore è descrittivo e separato dal piano.

**Produzione del primo anno applicato contro produzione osservata**, 32 gruppi, rapporto del totale:

| Anno applicato | 2015 | 2016 | 2017 | 2018 | 2019 |
|---|---|---|---|---|---|
| C0 | 0,968 | 0,981 | 0,984 | 0,893 | 0,834 |
| C1 | 0,976 | 0,994 | 0,993 | 0,962 | 0,949 |
| C2 | 0,914 | 0,897 | 0,819 | 0,758 | 0,727 |
| C3 | 0,921 | 0,959 | 0,952 | 0,946 | 0,966 |

C1 è la configurazione più vicina alla produzione osservata dal 2015 al 2018, C3 nel 2019; C2 se ne allontana a ogni origine. La produzione pianificata resta sotto quella osservata in tutte le configurazioni: il piano sostiene al più il consumo previsto, non la crescita osservata.

**Investimento pianificato contro osservato**, primo anno: in C0 e C1 (solo gli 11 settori di J\*) fra il 12 e l'82% dell'osservato; in C2 e C3 (32 gruppi, GOV e HSG con I^exo esogeno) fra il 44 e l'80%.

**Capacità di J° del piano contro la capacità di riferimento della F2** (confronto fra proxy): rapporto mediano 0,90 in C2 e 0,84 in C3, fra 0,66 e 1,07.

## Limiti dichiarati

Dalle schede della verifica preliminare (§10): PP3-01 FIRR senza la riga Real estate; PP3-02 AGR senza terra; PP3-03 UTL senza acqua e fognature nel raccordo G.17; PP3-04 classificazione di F02N nella variante (ii); PP3-05 gruppi figli con la riga Fixed Assets del padre; PP3-06 raccordo della F2 o catena del piano nell'aritmetica di λ_max; PP3-07 utilizzo dell'industria applicato ai servizi nella variante ampia; PP3-08 annate riviste dei dati.

Altri limiti del contratto: tetto aggregato delle importazioni fermo all'anno d'origine; IPP privati esogeni; manutenzione di J° dentro B, UTL compresa; capacità di riferimento di J° costruita con la regola della verifica preliminare, non osservata; identificazione delle righe bloccanti del L3 tramite i duali; pilota con riferimento al modello diviso, ELE e UTR con i parametri di UTL, quote Detail 2017 pubblicate dopo le origini, prezzi EIA al dettaglio applicati a flussi valutati da BEA.

Registrati nelle fasi:
- IPX non restituisce il certificato di Farkas: un'inammissibilità sarebbe stata «fallimento numerico» (F3); nella F6 non se ne sono avute.
- Scarti di chiusura del bilancio dell'elettricità nel pilota (F3); quello a prezzo unico del 2018 è spiegato sopra.
- Produzione osservata del 2019 dalla tavola Make, solo per il valutatore; attribuzione della capacità di J° come somma delle righe di capacità e di dinamica del primo anno (scostamenti approvati in F3).
- Nella F4 l'investimento E+S previsto di J° trattato come domanda fissa: i minimi prudenti di λ_max sono una stima pessimista (F4).
- C0 con il L3 e il L4 di PP2: 4 risoluzioni per origine, 380 in tutto; le 20 non usate non si riallocano (F5).
- Prova dell'esecutore sul giocattolo fuori dalle fasi scritte, con il tetto di 40 risoluzioni del giocattolo superato (F5).
- Nella F6: L3 sempre troncato al quinto round; confronto fra unità del 2017 e catena C3_dFhalf del 2018 non valutabili; diagnostica dei duali sul L2 non conclusa per C_apertura e x_fix_ridotto.

## Decisioni sociali distinte dalle verifiche tecniche (§11)

Le stesse cinque di PP2, che il modello misura e non giustifica: il paniere da garantire è la previsione dei consumi; la quota non sostenuta è comune a tutti i gruppi (λ unico); il peso del futuro sta nell'orizzonte della finestra e nel terminale proporzionale a λ; il piano economizza la risorsa più scarsa, non il tempo di lavoro; le ore entro il monte ore possono andare all'accumulazione senza un costo nell'obiettivo. Più una: **l'ipotesi sull'utilizzo nei servizi è una scelta di misura, non un dato**, e per questo si pubblicano entrambe le varianti (C2 e C3).

## Questioni aperte

1. Quale utilizzo della capacità nei servizi è plausibile fra u = 1 (C2) e l'utilizzo dell'industria totale (C3), dato che l'intervallo di λ nel 2019 va da 0,717 a 1?
2. La capacità di ITS, che limita λ in C2, è sottostimata dal metodo x_τ · Kq della capacità di riferimento, o è un vincolo reale del periodo?
3. Il troncamento del L3 a cinque round, sempre vincolante, cambia in modo apprezzabile il piano del primo anno rispetto a un L3 con più round?
4. Perché sul L2 il campione dei duali non segue la previsione lineare: il valore del L2 ha un punto angoloso nell'ancoraggio di λ?
5. Un modello in milioni con righe V9 normalizzate supererebbe la soglia del residuo primale nel 2017, o il residuo dipende dalla scala delle sole righe V9?
6. Con quote Detail aggiornate o un vincolo di bilancio di ELE costruito per anno, quanto si ridurrebbe lo scarto di chiusura del pilota?
7. Quanto dell'effetto C0 → C1 si deve alla previsione di f^exo e quanto al L3 lessicografico, se un contratto successivo le separasse?
8. La discesa di λ lungo la catena C2 dipende da un'accumulazione insufficiente, dovuta a un obiettivo che massimizza il primo anno con una finestra breve? Un contratto successivo potrebbe verificarlo con finestre più lunghe o con un terminale diverso.

## Consegne

Codice con l'ambiente bloccato (`Project.toml`, `Manifest.toml`); tavole per origine, configurazione e livello con l'archivio dei punti e i tempi (`data/pp3/f6/`); ricevute F0–F6 (`receipts/PP3/`); questo rapporto; autorizzazione della F6 chiusa come consumata (`config/pp3/f6_autorizzazione.toml`). Tag `s32-pp3-F6`.
