# Contratto S32-PP3 — Piano con capacità in tutti i settori e certificazione rafforzata

Bozza del 21 ottobre 2026 · Francesco Murano (committente) · da sottoporre a revisione

## 0. Stato, eredità e terminologia

Bozza, versione 4. Diventa operativa solo con l'approvazione del committente; fino ad allora non autorizza alcuna fase.

- **Storia della bozza.**
  - v2: rilettura con il committente del 21/10/2026. UTL spostata in J°, riferimento diviso per il pilota, F4 solo descrittiva; confermate le altre scelte tecniche.
  - v4: recepisce i due difetti bloccanti del controllo di Code sulla v3 (`S32_PP3_bozza_v3_controllo.md`): capacità in servizio di J° per la stima di d (§3) e codici delle costruzioni nella concordanza EIA (§7); dichiara s̄ e ℓ di ELE e UTR (§7).
  - v3: recepisce la nota di revisione di Code sulla v2 (`S32_PP3_bozza_v2_nota_revisione.md`, SHA-256 `f06d50443d67a0d8862b47d356e058aac944d4f7a6944ce4054c8a575591c7b7`), punti a1–a10, b1–b6, c1–c8, e1–e15. Decisione del committente sul pilota: si dividono prodotto e industria UTL.
- **Eredità.** Si riusano:
  - il modello, il codice, i dati e le regole approvate di S32-PP2 (tag `s32-pp2-F0` … `s32-pp2-F6`, `9505ebf`);
  - la certificazione del contratto S32-PP3-T:
    - tavola persistente: T1, `s32-pp3-T1`, `28607f3`;
    - prime 10 righe e colonne per residuo (`residual_ranking`), certificazione di un punto con a·x (`certify_core`), inventario delle voci rispetto ai limiti di HiGHS (`matrix_entries_t2`), ricostruzione della capacità d'apertura dalle tavole della F6 (`t2_instance`), confronto fra unità: T2, `s32-pp3-T2`, `fc57f2a`.

  Ogni elemento riusato è citato con il suo commit; ogni modifica è dichiarata.
- **Separazione.** S32-PP3 lavora nel repository `motore_piano\s32_pp3`, a partire dal tag `s32-pp3-T-chiuso` (`b1a3f1f`), con tag `s32-pp3-F0` … `s32-pp3-F6`. `s32_pp2` resta in sola lettura. Nessun risultato di S32-PP3 si attribuisce a S32-PP2, e viceversa.
- **Origine delle modifiche.** Le modifiche rispondono a tre fonti, archiviate con impronta in `motore_piano\documenti_progetto` (§13):
  - le questioni aperte del rapporto F6 di S32-PP2 (`19_rapporto_S32_PP2.md`);
  - la proposta e le due verifiche preliminari, con le decisioni del committente al §7 (`21_proposta_PP3_verifica_preliminare.md`);
  - i requisiti trasmessi dal contratto S32-PP3-T: ricevuta T2, §6, e rapporto finale `rapporto/rapporto_finale_S32_PP3_T.md`, §4; registro nel documento di progetto `22_contratto_tecnico_S32_PP3_T.md`, §7.
- **Terminologia.** Non si usa «razionamento». Si scrive «quota non sostenuta» (1 − λ) e «scarto dal consumo previsto» (ĉ − consumo pianificato); nelle tavole `unsupported_share` e `gap_from_forecast`.
- **Lingua.** Rapporti e ricevute in italiano; codice e nomi di variabile in inglese.
- **Tolleranze.** Ogni tolleranza di confronto in questo contratto è relativa, salvo dove è scritto «assoluta».
- **Regola generale.** Un difetto scoperto in una fase la ferma. Diventa un limite dichiarato o un requisito di un contratto successivo, non una fase correttiva.

## 1. Scopo e domande

Lo scopo è verificare se il piano pluriennale di S32-PP2 sostiene il consumo previsto quando tutti i settori produttivi hanno un vincolo di capacità e quando sono corretti i due difetti che hanno causato il taglio del 2018–2019: f^exo fermo all'anno d'origine e un terzo livello che spende le riserve di capacità.

Domande tecniche:

1. **Correzioni.** La previsione di f^exo e il terzo livello lessicografico cambiano l'esito di PP2 a parità di capacità vincolata (C0 → C1)? In particolare, il piano investe in OTR all'origine 2016?
2. **Capacità in tutti i settori.** Con un vincolo di capacità anche nei 21 gruppi finora liberi, quanto consumo previsto resta sostenuto? Si misura fra due estremi di utilizzo, prudente e ampio (C1 → C2 e C3).
3. **Accumulazione.** Con l'investimento endogeno in tutti i settori privati, dove va l'investimento, quante ore usa e quanta capacità lascia agli anni successivi?
4. **Orizzonte e capacità ferma.** Le due varianti mantenute da PP2 (W = 1 e d^F = d/2) cambiano le risposte 2 e 3?
5. **Robustezza numerica.** Con il risolutore e la certificazione rafforzati, λ coincide fra milioni e miliardi?
6. **Unità fisiche.** Con l'elettricità misurata in TWh, il piano coincide con quello in valore se si usa un prezzo unico? Di quanto cambia con i prezzi differenziati per settore?

Il contratto distingue in ogni rapporto tre piani:
- (a) l'ammissibilità dei bilanci;
- (b) la qualità economica della soluzione;
- (c) la capacità di spiegare l'economia osservata.

Un modello risolvibile è un risultato analitico, non una prova della praticabilità economica e politica della pianificazione.

## 2. Perimetro

| Voce | Valore |
| --- | --- |
| Anni applicati | 2015–2019 |
| Origini | 2014–2018 |
| Finestra | W = 2; variante W = 1 |
| Anni oltre il 2019 | solo nella finestra e nel terminale; mai applicati né valutati |
| Classificazione | 32 gruppi S32, concordanza approvata in F0 di S32-PP1; 33 gruppi nel solo pilota (§7) |
| Settori con capacità | tutti i gruppi con produzione positiva (§4.1) |
| Componenti di consumo | famiglie e pubblica amministrazione (GOV), come in PP2 |
| Unità | miliardi di dollari ai prezzi dell'anno d'origine nel LP; miliardi di ore; valutazione a prezzi 2017; pilota in TWh per l'elettricità (§7) |

Esclusi:
- la variante a priorità e la configurazione `logic_pp1`;
- la mobilità del lavoro e la composizione π variabile;
- un tetto aggregato delle importazioni crescente;
- pavimenti sociali e soglie ecologiche;
- la minimizzazione delle ore in qualsiasi livello.

Restano esogeni: investimento pubblico, investimento abitativo, IPP, esportazioni e variazione delle scorte.

## 3. Dati per origine e vincolo temporale

Ogni piano usa solo dati pubblicati per anni non successivi alla sua origine τ, con la regola L-02 di PP2 sulle annate (aggiornamento BEA 2025, non versioni d'epoca). Ogni input porta fonte, anno, unità e impronta SHA-256. Un dato mancante non diventa zero: apre una scheda (§10).

**Istante della capacità d'apertura.** In tutti gli insiemi la capacità d'apertura dell'origine 2014 è quella di fine 2014 (dicembre), come in PP2 (scheda L-03).

| Input | Regola per l'origine τ | Eredità |
| --- | --- | --- |
| B, D, quote d'importazione s | tavole annuali BEA Make e Use dell'anno τ, aggregate a S32 | PP2, F0–F2 |
| Consumo previsto ĉ | R0 congelata, serie fino a τ, prezzi di τ | PP2, F1 |
| H | regola L12 di PP2 | PP2 |
| B^est | importazioni dell'anno τ, costante nella finestra | PP2, L13 |
| s̄\* | max(s̄_p(τ), quota dell'anno τ) | PP2 |
| **f^exo** | **variazione delle scorte (F030): media degli anni τ−2, τ−1, τ, con il valore di ciascun anno portato ai prezzi di τ prima della media; esportazioni, investimento pubblico, abitativo e IPP: R0 per componente e prodotto, con lo stesso ripiego di R0. Deflatori: gli indici di prezzo per prodotto usati in F1 per ĉ** | **nuovo** |
| Capacità degli 11 settori J\* | come PP2: raccordo G.17–produzione Use Summary (scheda L-03), capacità di dicembre 2014, poi catena | PP2 |
| **Capacità di UTL** (in J°) | **regola della F2 di PP2 applicata alla serie G.17 G2211A2: scala = x / indice di produzione medio, moltiplicata per l'indice di capacità di dicembre 2014; ū = massimo delle medie annuali di utilizzo 1997–τ; uguale nelle due varianti; poi catena** | **nuovo** |
| **Capacità degli altri 20 gruppi di J°** | **origine 2014: x₂₀₁₄ × Kq(fine 2014)/Kq(fine 2013) / u, con Kq l'indice di quantità dello stock netto E+S; u = 1 (prudente) oppure u = utilizzo G.17 dell'industria totale (B50001) del 2014, pubblicato in percentuale e diviso per 100 (ampia); poi catena** | **nuovo** |
| **Capacità di riferimento di J° per la stima** | **per ogni τ = 2014–2018, solo per stimare (κ, d) in F2 e mai come input del piano: per i 20 gruppi C^rif_{τ+1} = x_τ × Kq(fine τ)/Kq(fine τ−1) / u_τ, con la regola della verifica preliminare e u_τ della variante; per UTL la capacità G.17 di dicembre di ogni τ** | **nuovo** |
| **κ, d dei 21 gruppi di J°** | **metodo delle coppie (κ, d) della F2 di PP2 sulla capacità di riferimento, con i Fixed Assets di tutti i gruppi, UTL compresa; stimati separatamente per la variante prudente e per quella ampia. Per i 20 gruppi la capacità in servizio dell'anno τ è x_τ / u_τ, sulla stessa scala della capacità d'apertura C^rif_{τ+1} = (x_τ / u_τ) × Kq(fine τ)/Kq(fine τ−1); quindi d = 1 − (C^rif_{τ+1} − J_τ/κ) / (x_τ / u_τ). Per UTL vale la regola della F2 sulla serie G.17** | **nuovo** |
| **π dei gruppi privati di J°** | **composizione per prodotto delle colonne F02E e F02S combinata con la quota E e S dell'investimento dell'industria, con il metodo della F2 di PP2; non si stima per GOV e HSG** | **nuovo** |
| **Fattori di prezzo di Fisher di J°** | **con il metodo di `capacity_price_factors_by_origin.csv` di PP2, esteso ai 21 gruppi** | **nuovo** |

Conseguenze dichiarate:
- **Investimento endogeno.** L'investimento E+S dei gruppi di J°, esclusi GOV e HSG, diventa endogeno (J) e si toglie da f^exo, perché non va contato due volte.
- **GOV e HSG:** J = 0, fissato. La loro capacità cresce con l'investimento esogeno (pubblico, abitativo), previsto con R0 e convertito in capacità con il loro κ.
- **Le schede PP3-01…08** della verifica preliminare sono limiti dichiarati (§10).

## 4. Modello

Il modello è quello di PP2 (§4 del contratto PP2) con tre cambiamenti.

### 4.1 Capacità in tutti i settori

Due insiemi di settori:
- **J\*:** gli 11 settori di PP2, con capacità attiva e ferma come in PP2 (V3–V5).
- **J°:** gli altri 21 gruppi con produzione positiva, UTL compresa:

  ```latex
  x_{j,t} \le \bar u_j\, C_{j,t}, \qquad C_{j,t+1} = (1-d_j)\,C_{j,t} + J_{j,t}/\kappa_j + I^{exo}_{j,t}/\kappa_j
  ```

  - ū_j = 1 nella variante prudente e nella ampia, perché la differenza fra le due varianti sta già nella capacità d'apertura (divisore u del §3). Fa eccezione UTL, con ū dal G.17 (§3) in entrambe le varianti.
  - J_{j,t} = 0 per GOV e HSG; I^{exo} è diverso da zero solo per GOV e HSG.
  - In J° non c'è distinzione fra capacità attiva e ferma, e la manutenzione resta dentro B: m = 0, dichiarato.

**Terminale V6** per tutti i settori di J\* e J°, con x̂ calcolato con la chiusura T1–T5 di PP2, estesa a tutti i settori.

### 4.2 Componenti esogene

f^exo varia per anno della finestra secondo la regola del §3. La variazione delle scorte resta costante nella finestra, perché è già una media; le altre componenti seguono R0 all'orizzonte dell'anno.

### 4.3 Investimento

V1 contiene π J per i settori di J\* e per i gruppi privati di J°. V5 vale per J\*, la dinamica del §4.1 per J°. Il lavoro resta solo un vincolo (V7).

## 5. Obiettivo lessicografico

Quattro livelli in cascata; il terzo è diviso in al più 5 round. Ciascuna risoluzione conserva gli ottimi precedenti entro ε = max(10⁻⁹, 10⁻⁷·|z\*|).

1. **L1:** massimizza λ, come in PP2.
2. **L2:** massimizza Σ c/ĉ, come in PP2.
3. **L3 lessicografico, al più 5 round.** Insieme iniziale R₁ = tutte le righe di margine. Le famiglie sono le stesse di PP2, con le righe di capacità estese a J\* e J°.
   - Al round k si massimizza s_k sulle righe ancora libere. Le righe fissate nei round precedenti conservano il valore ottenuto entro ε, come gli altri livelli.
   - Al round k una riga libera si fissa al valore s_k se il suo duale, diviso per il massimo valore assoluto dei duali delle righe libere in quel round, supera 10⁻⁹.
   - Ci si ferma quando non restano righe libere, quando nessuna riga si fissa, o dopo 5 round.
   - Regola d'identificazione dichiarata: con basi degeneri il duale può non identificare tutte le righe bloccanti, ed è un limite.
4. **L4:** media dei margini delle righe ancora libere, con i pesi di PP2. Se non restano righe libere, il L4 non si esegue e non consuma budget.

Si confermano dal contratto PP2:
- la regola s₀ per un L3 non informativo, applicata al primo round;
- l'esclusione delle ore da ogni livello;
- l'esclusione dei riferimenti nulli.

## 6. Struttura temporale

Come PP2: finestra mobile di 2 anni, si applica il primo anno.
- **Passaggio fra origini.** Passa la capacità C di tutti i settori, convertita con i fattori di prezzo di Fisher dell'industria (per J° con i fattori del §3). La capacità osservata non rientra dopo il 2014.
- **Orizzonti di previsione.** Fino a 3 anni (W = 2), anche per le componenti di f^exo.

## 7. Configurazioni, prove e pilota

| Configurazione | Contenuto | Domanda |
| --- | --- | --- |
| `C0` | PP2 centrale, riprodotta con il nuovo risolutore | 1, 5 |
| `C1` | C0 + regola f^exo (§3) + L3 lessicografico (§5) | 1 |
| `C2` | C1 + capacità in tutti i settori, variante prudente | 2, 3 |
| `C3` | C1 + capacità in tutti i settori, variante ampia | 2, 3 |
| `C2_w1`, `C3_w1` | come C2 e C3, con W = 1 | 4 |
| `C2_dFhalf`, `C3_dFhalf` | come C2 e C3, con d^F = d/2 (solo J\*) | 4 |

Letture preregistrate:
- C0 → C1 misura insieme le due correzioni, che non si separano.
- C1 → C2 e C1 → C3 misurano la capacità in tutti i settori nei due estremi.
- C2 e C3 si presentano come intervallo, non come scelta.

**Prova ponte.** C0 risolto alle 5 origini con la capacità d'apertura della catena centrale di PP2 (dalle tavole della F6, con `t2_instance`) deve riprodurre:
- λ di PP2 entro 10⁻⁶ relativo;
- L2 entro 10⁻⁶ relativo.

Se la prova fallisce, la F6 si ferma. Poi C0 si esegue anche come catena propria, ed è il riferimento di C1. All'origine 2014 la prova ponte e i primi due livelli della catena C0 sono lo stesso modello, perché la capacità d'apertura è la stessa: le due risoluzioni si contano entrambe nel budget, dichiarato.

**Confronto fra unità.** C2 e C3, origini 2017 e 2018, livello L1, risolti in milioni e in miliardi: λ deve coincidere entro 10⁻⁶ relativo. Un fallimento è un esito registrato, non un motivo per cambiare parametri.

**Pilota in unità fisiche (elettricità).** Base C2, origini 2017 e 2018.

1. **Divisione di UTL.** Il prodotto e l'industria UTL si dividono in due: elettricità (ELE, codice Detail 221100) e resto di UTL (UTR, gas, acqua e fognature). Il modello ha 33 gruppi e resta quadrato.
   - B, D e le quote d'importazione si dividono con le tavole Detail Make, Use e Import dell'ultimo benchmark ≤ τ. Per entrambe le origini è il 2017, pubblicato dopo le origini: ricade nella regola L-02, dichiarato.
   - ĉ e f^exo di UTL si dividono con le quote Detail delle colonne di domanda finale.
   - Capacità d'apertura: la capacità della catena C2 di UTL all'origine, divisa fra ELE e UTR in proporzione alla produzione Detail delle due industrie. Deriva quindi dal raccordo G2211A2 attraverso la catena.
   - ū, κ, d e π di ELE e UTR sono quelli di UTL, dichiarato.
   - s̄ di ELE e UTR: regola di `config/f2.toml` di PP2 per i gruppi figli di codici suddivisi, che ereditano la quota del padre. ℓ di ELE e UTR: regola delle ore di PP2. Entrambe si dichiarano in F2.
2. **Unità.** L'elettricità si misura in TWh. Con prezzi dell'ordine di 0,1 $/kWh, un TWh vale circa 0,1 miliardi di dollari, quindi i coefficienti restano lontani dai limiti di HiGHS. Il controllo del requisito 2 del §8 si applica comunque: un modello rifiutato conta come esecuzione consumata, con esito «rifiutato».
3. **Casi:**
   - **(r) Riferimento diviso in dollari**, L1–L4.
   - **(a) Prezzo unico.** Tutti i flussi di elettricità si convertono con p̄ = ricavi totali / vendite totali EIA dell'anno d'origine. Solo L1: λ deve coincidere con (r) entro 10⁻⁶ relativo, perché è un cambio di scala.
   - **(b) Prezzi differenziati**, L1–L4. I flussi verso gli utilizzatori si convertono con il prezzo EIA del settore corrispondente (scheda E1):
     - residenziale: consumo delle famiglie (ĉ);
     - commerciale: gruppi dei servizi e GOV;
     - industriale: AGR, MIN, BMR, CONR, gruppi manifatturieri, ELE e UTR;
     - trasporti: gruppi dei trasporti.

     Produzione, esportazioni, scorte e importazioni si convertono con p̄. Si registra lo scarto di chiusura del bilancio dell'elettricità in TWh nell'anno d'origine, poi la differenza del piano da (r), senza soglia.

## 8. Certificazione, esiti e valutatore

**Risolutore.** HiGHS 1.15.1, punto interno IPX con crossover (rimedio R3 di S32-PP3-T):
- `ipm_optimality_tolerance` 10⁻⁸;
- presolve spento;
- tolleranze di ammissibilità 10⁻⁹;
- seme 0, un thread, 60 secondi;
- un tentativo, nessun rilancio.

Il tempo di ogni risoluzione si registra nella tavola delle certificazioni.

**Requisiti dal contratto S32-PP3-T:**
1. il residuo primale si calcola da a·x con i coefficienti del modello come scritto (`certify_core`), e si riporta la differenza massima dalle attività del risolutore;
2. prima di ogni risoluzione, un controllo rifiuta e registra i modelli con valori fuori da questi limiti di HiGHS 1.15.1:
   - coefficienti della matrice: `small_matrix_value` e `large_matrix_value`;
   - termini noti e limiti delle variabili: `infinite_bound`;
   - coefficienti dell'obiettivo: `infinite_cost`;
3. ogni esecuzione archivia il punto primale e duale completo;
4. la tavola persistente delle certificazioni della T1, scritta per ogni esito, con le prime 10 righe e colonne per residuo della T2;
5. il confronto di λ fra unità (§7).

**Soglie:** quelle di PP2, cioè residui scalati, gap e complementarità ≤ 10⁻⁷. L'inammissibilità richiede un certificato di Farkas verificato. Se IPX non restituisce il certificato, l'esito è «fallimento numerico»; la F3 verifica sul giocattolo se il certificato viene restituito (§9).

**Esiti, attribuzione, duali e ottimi multipli.** Come in PP2 (§8 del contratto PP2), con le righe di capacità di J°.
- La sensibilità alla capacità di J° si attribuisce con la stessa forma canonica: parametro C_j, S = y · C_j.
- Nel campione dei duali e negli ottimi multipli, gli ancoraggi comprendono le righe fissate nei round del L3.
- Il campione dei duali usa i livelli L1 e L2: 3 parametri × 2 livelli × 2 origini.

**Valutatore**, separato dal piano, solo descrittivo. Comprende quello di PP2 più:
- produzione pianificata del primo anno applicato contro produzione osservata dello stesso anno, per tutti i 32 gruppi, come rapporto e come differenza ai prezzi 2017 (il criterio della verifica ex post del 17/10, documento 21, §1);
- capacità del piano contro la capacità di riferimento del §3, per J°, come confronto fra proxy;
- investimento pianificato contro osservato per settore.

## 9. Fasi, approvazioni e budget

Sette fasi in sequenza. Nessuna inizia senza una riga di approvazione del committente, e solo la F6 risolve il LP sui dati reali. Ogni fase chiusa ha un tag `s32-pp3-F<n>`.

| Fase | Contenuto | Condizione di uscita |
| --- | --- | --- |
| F0 | Pacchetto dati esteso, rinviato dalla T3: Fixed Assets 1997–2018 per i 32 gruppi (estensione dell'estrazione della verifica preliminare); G.17 per UTL (G2211A2) e per l'industria totale (B50001); componenti di f^exo per prodotto e anno dalle Use Summary 1997–2018; ore per settore; importazioni; tavole Detail 2017 per la divisione di UTL; EIA, vendite e ricavi di elettricità al dettaglio per settore 2010–2018 (Electric Power Annual o modulo EIA-861), da archiviare; più gli input di PP2 verificati per impronta | ricevuta approvata |
| F1 | Previsioni: ĉ come in PP2; componenti di f^exo con R0 e media delle scorte, con i deflatori del §3; valutazione a posteriori solo descrittiva | approvata |
| F2 | Parametri per origine: capacità d'apertura 2014 di J° nelle due varianti; capacità d'apertura e ū di UTL dal G.17; capacità di riferimento di J°; (κ, d) di J° per variante, UTL compresa; π dei gruppi privati di J°; fattori di Fisher di J°; quote Detail per dividere UTL; concordanza EIA–S32 (scheda E1); x̂ terminale esteso | tabella con provenienza approvata |
| F3 | Codice: J° e suo passaggio fra origini; L3 lessicografico; nuovo f^exo; pilota a 33 gruppi; requisiti di certificazione; attribuzione della capacità di J°; adattamento del campione dei duali e degli ottimi multipli al L3 a round; valutatore esteso. Prove senza solve sui dati reali. Giocattolo con soluzioni a mano per J° e per il L3 lessicografico, e verifica del certificato di Farkas con IPX (caso T8), al più 40 risoluzioni | prove approvate |
| F4 | Verifica preliminare senza ottimizzazioni: aritmetica della verifica del 17/10 rifatta con i parametri di F2. Solo descrittiva: non ferma le fasi successive e non cambia parametri | esito registrato |
| F5 | Preregistrazione TOML di esecuzioni, dipendenze, budget e impronte; autorizzazione F6 | approvata |
| F6 | Prova ponte, catene, prove, pilota, valutatore, ricevuta e rapporto | rapporto approvato |

Budget della F6: al più 400 ottimizzazioni, un tentativo ciascuna. Ogni catena per origine conta fino a 8 risoluzioni (L1, L2, L3 fino a 5 round, L4). I round di L3 e i L4 non eseguiti non si riallocano. Un modello rifiutato dal controllo del requisito 2 conta come esecuzione consumata.

| Voce | Calcolo | Ottimizzazioni (massimo) |
| --- | --- | --- |
| Prova ponte | 5 origini × L1, L2 | 10 |
| C0–C3 e 4 varianti | 8 configurazioni × 5 origini × 8 | 320 |
| Confronto fra unità | 2 configurazioni × 2 origini × L1 in milioni | 4 |
| Pilota | 2 origini × [(r) fino a 8 + (a) 1 + (b) fino a 8] | 34 |
| Campione dei duali | 3 parametri × L1, L2 × 2 origini, su C2 | 12 |
| Ottimi multipli | come PP2, su C2 | 20 |
| **Totale** |  | **400** |

## 10. Limiti dichiarati e schede

Limiti dichiarati, dalle schede della verifica preliminare (`s32_pp3_preliminari`, `71d43f6`). In caso di difformità vale il testo della scheda nel repository.

| Codice | Limite |
| --- | --- |
| PP3-01 | FIRR senza la riga Real estate, che contiene il capitale residenziale (in HSG) |
| PP3-02 | AGR senza terra |
| PP3-03 | UTL senza acqua e fognature nel raccordo G.17 |
| PP3-04 | classificazione della colonna F02N nella variante (ii) della verifica preliminare |
| PP3-05 | gruppi figli che condividono la riga Fixed Assets del padre |
| PP3-06 | scelta fra raccordo della F2 e catena del piano nell'aritmetica di λ_max |
| PP3-07 | variante ampia: utilizzo dell'industria applicato ai servizi |
| PP3-08 | annate riviste dei dati |

Altri limiti dichiarati:
- tetto aggregato delle importazioni fermo all'anno d'origine;
- IPP privati esogeni;
- manutenzione di J° dentro B, UTL compresa;
- capacità di riferimento di J° costruita con la regola della verifica preliminare, non osservata;
- identificazione delle righe bloccanti nel L3 lessicografico tramite i duali;
- pilota: riferimento al modello diviso, non a C2; ELE e UTR con i parametri di UTL; quote Detail 2017 pubblicate dopo le origini; prezzi EIA al dettaglio applicati a flussi valutati da BEA.

Schede, con la regola che vale se non sono approvate:

| Scheda | Decisione | Se non approvata |
| --- | --- | --- |
| P2 — dati mancanti | trattamento come la scheda P2 di PP2 (celle con tre puntini e codici Summary suddivisi) | origine e catene a valle non valutabili |
| P3 — parametri non stimabili | (κ, d), π, ū di un settore | stesso esito di P2 |
| E1 — concordanza EIA–S32 | settori EIA → gruppi S32 e consumo delle famiglie (§7) | pilota (b) non eseguito, non riallocato |
| L-nn — lacune nuove | proposta, fonte e impronta | esecuzioni interessate non valutabili |

## 11. Decisioni sociali distinte dalle verifiche tecniche

Le stesse cinque di PP2 (§11 del contratto PP2), più una:

6. **L'ipotesi sull'utilizzo nei servizi** è una scelta di misura, non un dato. Per questo si pubblicano entrambe le varianti.

## 12. Consegne e chiusura

Si consegnano:
- il codice con l'ambiente bloccato;
- le tavole per origine, configurazione e livello, con i punti archiviati e i tempi di risoluzione;
- le ricevute F0–F6;
- il rapporto finale in tre parti (ammissibilità, qualità economica, capacità esplicativa), con limiti e questioni aperte formulate come domande;
- l'autorizzazione F6 chiusa come consumata.

Il contratto si chiude con il rapporto F6 approvato e il tag `s32-pp3-F6`. Si applicano le stesse regole d'arresto di PP2.

## 13. Documenti di riferimento archiviati

In `motore_piano\documenti_progetto`, con impronta SHA-256 registrata nella ricevuta F0:
- `19_rapporto_S32_PP2.md`;
- `21_proposta_PP3_verifica_preliminare.md` (§1: verifica ex post del 17/10; §7: decisioni del committente);
- `22_contratto_tecnico_S32_PP3_T.md` (registro del contratto S32-PP3-T, §7).
