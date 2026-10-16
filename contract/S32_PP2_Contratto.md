# Contratto S32-PP2 — Piano pluriennale con capacità ferma e orizzonte mobile

16 ottobre 2026 · Francesco Murano (committente)

## 0. Stato, rapporto con S32-PP1 e terminologia

Contratto proposto il 16 ottobre 2026 dal committente Francesco Murano, versione 1. Diventa operativo solo con l'approvazione del committente; fino ad allora non autorizza alcuna fase.

- **Eredità.** Si riusano il codice, la classificazione S32, le regole di previsione approvate (R0 centrale), la disciplina delle impronte, la guardia della F6 e il valutatore del contratto S32-PP1 (tag `s32-pp1-F0` … `s32-pp1-F6`). Ogni elemento riusato è citato con il suo commit; ogni modifica è dichiarata.
- **Separazione.** Il repository S32-PP1 resta immutato. S32-PP2 lavora in una cartella o in un ramo propri, con tag `s32-pp2-F0` … `s32-pp2-F6`. Nessun risultato di S32-PP2 si attribuisce a S32-PP1, e viceversa.
- **Origine delle modifiche.** Le tre modifiche di modello (capacità ferma, terzo livello sulla risorsa più scarsa, orizzonte mobile) rispondono alle questioni aperte 1, 2 e 3 del rapporto F6 di S32-PP1 e alle decisioni registrate il 16/10/2026 in `17_registro_S32_PP1.md`.
- **Terminologia.** Testi, tavole e nomi di colonna non usano «razionamento». Si scrive «quota non sostenuta» per 1 − λ e «scarto dal consumo previsto» per ĉ − consumo pianificato; nelle tavole `unsupported_share` e `gap_from_forecast`.
- **Lingua.** Rapporti e ricevute in italiano; codice e nomi di variabile in inglese, come in S32-PP1.

## 1. Scopo e domande

Lo scopo è verificare se un piano pluriennale 2015–2019, che conserva la capacità inutilizzata e guarda avanti, sostiene il consumo previsto meglio del piano annuale di S32-PP1, e per quali ragioni. Le risposte devono venire da confronti preregistrati, non da ritocchi dopo gli esiti.

Domande tecniche:

1. **Capacità ferma.** Sostituire la dismissione gratuita con una capacità ferma recuperabile elimina la perdita di capacità fra un anno e il successivo? Di quanto cambia la quota sostenuta?
2. **Orizzonte.** Un orizzonte mobile di 2 anni, applicando solo il primo, sostiene più consumo della ripianificazione annuale miope con lo stesso modello? E un orizzonte di 3 anni?
3. **Terzo livello.** Il criterio della risorsa più scarsa protegge la capacità futura senza far salire le importazioni oltre i tetti?
4. **Accumulazione.** Senza minimizzazione delle ore, quanto lavoro disponibile il piano destina all'investimento, e con quale effetto sulla capacità degli anni successivi?
5. **Raccordo con S32-PP1.** Il nuovo codice, in modalità S32-PP1, riproduce i risultati approvati del 2018–2019?

Domanda distributiva, decisa dal committente e solo misurata dal modello:

6. **Priorità.** Con gruppi di consumo prioritari dichiarati, come si distribuisce la quota non sostenuta rispetto al λ comune?

Il contratto distingue in ogni rapporto (a) l'ammissibilità dei bilanci, (b) la qualità economica della soluzione, (c) la capacità di spiegare l'economia osservata. Un modello risolvibile è un risultato analitico, non una prova della praticabilità economica e politica della pianificazione.

## 2. Perimetro

Il piano copre 5 anni applicati, dal 2015 al 2019, con origini dal 2014 al 2018; il resto è escluso.

| Voce | Valore |
| --- | --- |
| Anni applicati | 2015, 2016, 2017, 2018, 2019 |
| Origini | 2014 per il 2015, …, 2018 per il 2019 |
| Anni oltre il 2019 | solo dentro la finestra mobile e come riferimento terminale; mai applicati né valutati |
| Classificazione | 32 gruppi S32 e concordanza approvati in F0 di S32-PP1 |
| Capacità | 11 settori: MIN, MET, FAB, MAC, ELC, ELT, MOT, OTR, NMM, CHE, PLR; solo capitale E+S |
| Componenti di consumo | famiglie e pubblica amministrazione, come in S32-PP1 |
| Unità | miliardi di dollari ai prezzi dell'anno d'origine nel LP; miliardi di ore; valutazione a prezzi 2017 |

Esclusi: la variante MANR composita (salvo nuovo contratto), gli anni dal 2020 in poi come anni applicati, pavimenti sociali e soglie ecologiche, la minimizzazione delle ore in qualsiasi livello dell'obiettivo dei piani di S32-PP2. Fanno eccezione solo la prova ponte e la configurazione di confronto logic\_pp1 (§7): riproducono la regola di S32-PP1 a scopo di confronto e non sono piani di S32-PP2. IPP, investimento pubblico e abitativo restano componenti esogene, come in S32-PP1.

## 3. Dati per origine e vincolo temporale

Ogni piano usa solo dati pubblicati per anni non successivi alla sua origine τ; nessun parametro, limite o previsione di un'origine può dipendere da osservazioni posteriori a τ. Ogni input porta fonte, anno di riferimento, unità e impronta SHA-256. Un dato mancante non diventa zero: apre una scheda (§10).

| Input | Regola per l'origine τ | Eredità da S32-PP1 |
| --- | --- | --- |
| Coefficienti B, D, quote d'importazione | tavole annuali BEA Make e Use dell'anno τ a 71 industrie, aggregate a S32 con la concordanza di F0 | metodo di F0–F2; in S32-PP1 solo 2017 |
| Prezzi | il LP di τ lavora ai prezzi dell'anno τ; deflatori solo fino a τ | F1 |
| Consumo previsto ĉ | regola R0 congelata per l'esperimento retrospettivo, non riselezionata, sulle serie fino a τ, ai prezzi di τ; orizzonti fino all'ultimo anno della finestra più il terminale | regola approvata in F1 |
| Capacità d'apertura | origine 2014: raccordo G.17–Fixed Assets di F2 a dicembre 2014; origini successive: capacità lasciata dal piano precedente, convertita ai prezzi di τ (§6) | metodo di F2 |
| Tetto d'utilizzo ū | ricalcolato a ogni origine con la regola di F2 su dati fino a τ; è un parametro, non uno stato trasferito | metodo di F2 |
| Coppie (κ, d), m, π, ℓ | ricalibrate con dati fino a τ | metodo di F2 |
| Offerta di lavoro H | serie L12 dal 2011: R0 con ripiego (6–10 osservazioni: media di D3 e D5; meno di 6: persistenza dell'ultimo valore) | L12 |
| Tetto aggregato B^est | importazioni dell'anno τ sulla base del LP, costante nella finestra | regola L13 |
| Tetti per prodotto s̄\* | max(s̄\_p(τ), quota d'importazione dell'anno τ), con s̄\_p(τ) = quota massima del prodotto p nel periodo 1997–τ; il massimo 1997–2017 di S32-PP1 non si usa | regola L13, ricalcolata |
| Componenti esogene f^exo | livelli dell'anno τ, costanti nella finestra | §6.2 di S32-PP1 |

Conseguenze dichiarate: per le origini 2014 e 2015 H è la persistenza dell'ultimo valore (4 e 5 osservazioni). R0 è congelata per questo esperimento retrospettivo: è fissata ora, prima di ogni esecuzione, e non si riseleziona a nessuna origine. Il congelamento impedisce selezioni opportunistiche, ma non dimostra che R0 sarebbe stata scelta nel 2014: è un limite dichiarato. Gli orizzonti di previsione oltre 2 anni non erano validati in S32-PP1: la F1 li valuta solo a posteriori (§9), senza effetto sulla regola.

## 4. Modello

Il modello è quello di S32-PP1 con tre cambiamenti: la capacità si divide in attiva A e ferma F, la dismissione S non esiste, i vincoli valgono per ogni anno t della finestra τ+1 … τ+W. Indici: p prodotti, j industrie, g gruppi di consumo, j ∈ J\* per i vincoli di capacità.

```latex
\begin{aligned}
&\text{V1}\quad q_t + m_t = B\,x_t + \textstyle\sum_g c_{g,t} + \pi J_t + M_t + f^{exo}\\
&\text{V2}\quad x_t = D\,q_t\\
&\text{V3}\quad A_{j,t} + F_{j,t} = C_{j,t}, \qquad x_{j,t} \le \bar u_j\,A_{j,t}\\
&\text{V4}\quad M_{p,t} = \textstyle\sum_j m_{pj}\,(A_{j,t} + \varphi\,F_{j,t})\\
&\text{V5}\quad C_{j,t+1} = (1-d_j)\,A_{j,t} + (1-d^F_j)\,F_{j,t} + J_{j,t}/\kappa_j\\
&\text{V6}\quad \bar u_j\,C_{j,T+1} \ge \hat x^{fix}_{j,T+1} + \lambda\,\hat x^{cons}_{j,T+1}, \qquad T = \tau + W\\
&\text{V7}\quad \textstyle\sum_j \ell_j\,x_{j,t} \le H_t\\
&\text{V8}\quad m_{p,t} \le \bar s^{*}_p\,(q_{p,t} + m_{p,t}), \qquad \textstyle\sum_p m_{p,t} \le B^{est}\\
&\text{V9}\quad \lambda\,\hat c_{g,t} \le c_{g,t} \le \hat c_{g,t}
\end{aligned}
```

- **Capacità d'apertura.** C\_{τ+1} è un parametro: per l'origine 2014 il raccordo osservato, per le altre lo stato lasciato dal primo anno del piano precedente, convertito ai prezzi della nuova origine (§6). Tutte le variabili sono non negative.
- **Capacità ferma.** Non produce, costa la frazione φ della manutenzione e si deteriora al tasso d^F; l'anno dopo può tornare attiva senza costo nel caso centrale.
- **Un solo λ per finestra.** La stessa quota garantita vale per tutti gli anni e tutti i gruppi della finestra (V9), come nella variante biennale di S32-PP1.
- **Terminale.** V6 vale solo alla fine della finestra; x̂ si calcola con la chiusura T1–T5 di S32-PP1, usando la capacità d'apertura della finestra come capacità di riferimento. Resta proporzionale a λ nel caso centrale.
- **Lavoro.** V7 è solo un vincolo: nessun livello dell'obiettivo minimizza le ore.

## 5. Obiettivo lessicografico

Quattro livelli in cascata; ciascuno conserva gli ottimi precedenti entro ε = max(10⁻⁹, 10⁻⁷·|z\*|). Le ore non compaiono in nessun livello.

1. **L1 — quota garantita.** Massimizza λ, comune a tutti i gruppi e a tutti gli anni della finestra.
2. **L2 — quote dei gruppi.** Con λ ≥ λ\* − ε, massimizza la somma di c/ĉ su gruppi, componenti e anni con ĉ > 0, a pesi uguali.
3. **L3 — risorsa più scarsa.** Con L1 e L2 conservati, massimizza il minimo margine normalizzato s fra le righe di risorsa elencate sotto, per ogni anno della finestra. Non è esattamente un minimo dell'utilizzo massimo: alcuni riferimenti sono fissi e non coincidono con la disponibilità corrente.
4. **L4 — spareggio.** Con s ≥ s\* − ε, massimizza la media dei margini normalizzati con peso uguale per ciascuna delle quattro famiglie della tabella e, dentro una famiglia, per ciascuna riga: una famiglia con molte righe non pesa più di una con poche. È una scelta dichiarata, non neutrale. Fra i piani rimasti equivalenti la scelta è del risolutore e si misura con la prova degli ottimi multipli (§8).

Risorse di L3 e L4, ogni margine diviso per un riferimento fisso, così che i vincoli restino lineari:

| Risorsa | Margine ≥ s × riferimento | Riferimento |
| --- | --- | --- |
| Importazioni, totale | B^est − Σ m\_t | B^est |
| Importazioni, prodotto p | s̄\*\_p · (q\_{p,t} + m\_{p,t}) − m\_{p,t} | s̄\*\_p × offerta di p nell'anno τ |
| Capacità dell'anno, settore j | ū\_j A\_{j,t} − x\_{j,t} | ū\_j C\_{j,τ+1} |
| Capacità lasciata, settore j | ū\_j C\_{j,T+1} − x̂^fix − λ x̂^cons | x̂^fix + λ\* x̂^cons |

Il lavoro non è una risorsa di L3 né di L4: il limite è solo V7.

Una riga con riferimento nullo esce da L3 e L4, ma il suo vincolo resta nel modello: non si divide mai per zero.

Effetto da misurare, non da presumere: L3 e L4 non garantiscono che le ore disponibili vadano all'investimento. Se il margine minimo dipende da un vincolo che l'investimento non può migliorare, per esempio un tetto alle importazioni, L3 non premia capacità aggiuntiva; L4 introduce altri compromessi. Ogni soluzione riporta ore usate / H e investimento J per settore.

**Variante a priorità.** I gruppi si dividono in prioritari P e restanti R, ciascuno con il proprio λ. L1a massimizza λ\_P; L1b massimizza λ\_R con λ\_P ≥ λ\_P\* − ε; poi L2–L4. In V6 la parte di consumo diventa λ\_P x̂^cons\_P + λ\_R x̂^cons\_R. L'elenco dei gruppi P è una decisione del committente (§10, scheda P1).

## 6. Struttura temporale

La configurazione centrale è un orizzonte mobile di 2 anni: a ogni origine si risolve il piano sulla finestra, si applica solo il primo anno e l'anno dopo si ripianifica con dati nuovi. Le varianti usano finestre di 1 anno (ripianificazione annuale miope) e di 3 anni, con lo stesso modello e gli stessi dati.

| Origine | Finestra centrale (W = 2) | Terminale V6 | Anno applicato |
| --- | --- | --- | --- |
| 2014 | 2015–2016 | 2017 | 2015 |
| 2015 | 2016–2017 | 2018 | 2016 |
| 2016 | 2017–2018 | 2019 | 2017 |
| 2017 | 2018–2019 | 2020 | 2018 |
| 2018 | 2019–2020 | 2021 | 2019 |

- **Cosa passa da un'origine all'altra.** Solo la capacità C lasciata dal primo anno del piano precedente, convertita ai prezzi della nuova origine settore per settore: C\_j ai prezzi di τ+1 = C\_j ai prezzi di τ × P\_j(τ+1) / P\_j(τ), con P\_j l'indice dei prezzi della produzione lorda dell'industria j (BEA, aggregato a S32 con la concordanza di F0), noto all'origine τ+1. È un raccordo di unità, non un ritorno alla capacità osservata; la conversione e i suoi fattori sono riportati per ogni origine. La divisione fra attiva e ferma si decide di nuovo ogni anno. Dopo il 2014 la capacità osservata non rientra mai nel piano.
- **Anni non applicati.** Il secondo e il terzo anno di una finestra sono pianificati con le previsioni dell'origine e poi scartati; non entrano nella valutazione. Il 2020 e il 2021 compaiono solo così, senza dati osservati di quegli anni.
- **Orizzonti di previsione richiesti.** Con W = 1 fino a 2 anni avanti, con W = 2 fino a 3, con W = 3 fino a 4, sempre dall'origine. Con W = 3 l'ultima finestra, all'origine 2018, è 2019–2021 con terminale 2022.
- **Catena.** Il primo anno di ogni origine dipende dal primo anno dell'origine precedente della stessa configurazione; un fallimento interrompe la catena (§8).

## 7. Configurazioni, varianti e prova ponte

Ogni variante, tranne logic\_pp1, cambia una sola scelta rispetto alla centrale; le varianti non si combinano. La centrale è: W = 2, φ = 0,5, d^F = d, costo di riattivazione nullo, λ comune, coppie (κ⁰, d), previsione R0, L1–L4 come al §5.

| Configurazione | Cambia | Livelli | Domanda (§1) |
| --- | --- | --- | --- |
| `central` | — | 4 | 1–4 |
| `logic_pp1` | dismissione S gratuita al posto di F, L3 = minimo delle ore, nessun L4, W = 1 | 3 | 1, 2 |
| `w1` | W = 1 | 4 | 2 |
| `w3` | W = 3 | 4 | 2 |
| `phi025` | φ = 0,25 | 4 | 1 |
| `dF_half` | d^F = d/2 | 4 | 1 |
| `reactivation` | costo di riattivazione ρ = 1 anno di manutenzione piena | 4 | 1 |
| `priority` | λ\_P e λ\_R separati (§5) | 5 | 6 |

Letture preregistrate: `logic_pp1` → `w1` misura insieme capacità ferma e nuovo terzo livello sugli stessi dati; `w1` → `central` → `w3` misura l'orizzonte. Nessuna differenza si attribuisce a una sola causa se la coppia confrontata ne cambia più d'una.

**Variante `reactivation`.** Fra un anno e l'altro, e fra un'origine e la successiva, passano due stock: attivo K^A e fermo K^F, con C = K^A + K^F. All'origine 2014 tutta la capacità è attiva: K^A = C, K^F = 0. In ogni anno il piano sceglie la messa a riposo D\_t e la riattivazione R\_t, con vincoli lineari:

- A\_t = K^A\_t − D\_t + R\_t e F\_t = K^F\_t + D\_t − R\_t;
- 0 ≤ D\_t ≤ K^A\_t e 0 ≤ R\_t ≤ K^F\_t: non si riattiva più capacità di quella ferma;
- K^A\_{t+1} = (1 − d) A\_t + J\_t/κ e K^F\_{t+1} = (1 − d^F) F\_t;
- la riattivazione aggiunge ρ·m·R\_t alla manutenzione di V4.

Entrambi gli stock si convertono fra origini con il fattore di prezzo della capacità (§6). Nelle altre configurazioni ρ = 0, gli stock non si distinguono e passa solo C.

**Prova ponte.** Prima di ogni altra esecuzione della F6, il nuovo codice in modalità S32-PP1 (dismissione gratuita, L3 sulle ore, W = 1, input approvati di S32-PP1 con le loro impronte, origini 2017 e 2018) deve riprodurre i risultati approvati: λ 2018 = 1 e λ 2019 = 0,88377583 entro 10⁻⁶, obiettivi L2 e L3 entro 10⁻⁶ relativo. Se la prova fallisce, la F6 si ferma: è un difetto del codice, da segnalare senza correggerlo durante la fase.

**Prova di scala.** La centrale è risolta anche nelle unità originali (milioni) per le origini 2017 e 2018, con il criterio di robustezza di S32-PP1: λ e obiettivi coincidono entro le tolleranze; la differenza fra piani è diagnostica.

## 8. Certificazione, esiti e valutatore

Certificazione e classificazione degli esiti restano quelle preregistrate in S32-PP1, con due correzioni: la regola di attribuzione diventa indipendente dalla scala e il valutatore confronta anche importazioni e capacità.

**Risolutore e certificazione.** HiGHS simplex, presolve spento, tolleranze di ammissibilità 10⁻⁹, seme 0, un thread, 60 secondi, un tentativo, nessun rilancio. Una soluzione è certificata se lo stato è ottimo e residui primale e duale scalati, gap relativo e complementarità sono ≤ 10⁻⁷; il residuo primale si riporta anche nelle unità originali. L'inammissibilità richiede un certificato di Farkas verificato.

**Esiti.** Dalla soluzione L1 (tolleranza su λ 10⁻⁶): previsione sostenuta (λ = 1), sostegno parziale, sostegno nullo, inammissibile, fallimento numerico, non valutabile (scheda non approvata), non valutabile per dipendenza. Un esito che interrompe una catena rende non valutabili per dipendenza tutte le esecuzioni a valle, senza ripartire dalla capacità osservata e senza riallocare il budget.

**Attribuzione.** Ogni vincolo di limite si scrive in forma canonica rispetto a un parametro economico p\_i, che nella riga compare come p\_i · (1 + θ\_i), con θ\_i = 0 nel piano risolto. La sensibilità è S\_i = ∂z\*/∂θ\_i, la derivata dell'obiettivo del livello (λ a L1) rispetto all'allentamento relativo del parametro. Si calcola nelle unità originali, dopo aver annullato ogni scalatura di riga e di colonna, dal duale y\_i della riga in forma canonica: così non dipende da come il risolutore ha scritto o moltiplicato la riga.

- Parametro nel termine noto: S\_i = y\_i · p\_i.
- Parametro che moltiplica una variabile (ū\_j, s̄\*\_p): S\_i = y\_i · p\_i · (valore della variabile all'ottimo), per il teorema dell'inviluppo.
- S\_i è una derivata locale: con base degenere vale solo da un lato, e lo si dichiara.

| Vincolo | Parametro perturbato p\_i | S\_i | G\_i, riferimento per l'attività |
| --- | --- | --- | --- |
| Capacità dell'anno, x\_j ≤ ū\_j A\_j | ū\_j | y · ū\_j · A\_j\* | ū\_j · A\_j\* |
| Capacità complessiva, A\_j + F\_j = C\_j | C\_j d'apertura, con x̂ terminale fisso | y · C\_j | C\_j |
| Terminale V6 | x̂^fix\_j, ridotto | y · x̂^fix\_j | x̂^fix\_j |
| Tetto per prodotto V8 | s̄\*\_p | y · s̄\*\_p · (q\_p\* + m\_p\*) | s̄\*\_p · (q\_p\* + m\_p\*) |
| Tetto aggregato V8 | B^est | y · B^est | B^est |
| Lavoro V7 | H | y · H | H |

Un vincolo è limitante per λ se nella soluzione L1 è attivo e |S\_i| > 10⁻⁶.

- **Attivo:** scarto\_i ≤ 10⁻⁷ · G\_i, con scarto e G\_i nelle unità originali (milioni di dollari ai prezzi dell'origine, milioni di ore). La soglia è relativa, senza costanti additive.
- **Righe piccole:** una riga con G\_i < 1 milione di dollari o di ore non si attribuisce e si riporta a parte. La soglia è fissata in unità economiche e si converte con la scala, quindi la classificazione non cambia passando da milioni a miliardi.
- **Capacità d'apertura e terminale:** C\_j entra anche nel calcolo di x̂ terminale (T5). Nelle sensibilità e nelle diagnostiche x̂ resta fisso al valore calcolato prima del solve; S\_i misura solo l'effetto attraverso il vincolo A\_j + F\_j = C\_j.

I vincoli limitanti si elencano in ordine decrescente di |S\_i|; l'ordine è descrittivo, non una graduatoria di cause.

**Obblighi di rapporto per ogni soluzione e livello.** λ, obiettivi L1–L4, s\*, ore usate / H; per settore A, F, J, C, margini e duali di V3 e V6; importazioni, tetti, margini e duali di V8; scarto e duale di V7.

**Diagnostiche (configurazione centrale, origini 2017 e 2018).** Campione dei duali: a L1 e a L3, una perturbazione unilaterale per volta θ\_i = 10⁻³ di uno dei parametri della tabella, con x̂ terminale fisso e i livelli precedenti ancorati ai loro ottimi di base, come in S32-PP1. Cambia solo il termine che contiene p\_i; nessun altro input si ricalcola. Parametri: C\_j del settore con |S| maggiore fra le righe di capacità complessiva (aumentato), x̂^fix\_j del settore con |S| maggiore fra le righe V6 (ridotto), B^est (aumentato); a parità, il codice settoriale in ordine alfabetico. Si confronta la variazione osservata dell'obiettivo del livello con la previsione al primo ordine S\_i · θ\_i, con S\_i calcolata sullo stesso livello; conformità con il criterio di S32-PP1, altrimenti diagnostica non conclusa, senza rilancio. Ottimi multipli: minimo e massimo di J nei 5 settori con J centrale maggiore, con L1–L4 conservati entro ε.

**Valutatore**, separato dal piano, con impronta prima della prima ottimizzazione e solo descrittivo:

- errore della previsione per origine e orizzonte, ai prezzi 2017 con i deflatori centrali;
- per gli anni applicati 2015–2019: consumo pianificato contro osservato, diviso in errore della previsione e scarto dal consumo previsto;
- ore pianificate contro osservate e contro H;
- importazioni pianificate contro osservate, in totale e per prodotto;
- capacità del piano contro il raccordo G.17–Fixed Assets osservato dello stesso anno, come confronto fra proxy;
- per il 2018 e il 2019: confronto con gli esiti approvati di S32-PP1, dichiarando che modello e dati sono diversi.

## 9. Fasi, approvazioni e budget

Sette fasi in sequenza; nessuna inizia prima che il committente approvi la precedente con una riga scritta da lui, e solo la F6 risolve il LP sui dati reali. Ogni fase chiusa ha un commit con tag annotato `s32-pp2-F<n>` citato nella nota di approvazione.

| Fase | Contenuto | Condizione di uscita |
| --- | --- | --- |
| F0 | Dati per le origini 2014–2018: tavole Make e Use annuali, serie dei consumi, importazioni, capacità d'apertura 2014, serie H, indici dei prezzi della produzione lorda per industria; dati osservati 2015–2019 per il valutatore, archiviati a parte e non leggibili dal codice del piano | ricevuta approvata |
| F1 | Previsioni R0 per origine e orizzonte fino a 4 anni, ai prezzi dell'origine; valutazione a posteriori degli orizzonti 3 e 4 con il WAPE di S32-PP1, solo descrittiva: R0 non si riseleziona; un'eventuale scelta per l'origine τ potrebbe usare solo coppie di origine r e orizzonte h con r + h ≤ τ | previsioni e valutazione approvate |
| F2 | Parametri per origine: (κ, d), m, π, ℓ, ū, B^est, s̄\*, f^exo, x̂ terminale per finestra | tabella con provenienza approvata |
| F3 | Codice: capacità ferma, L3–L4, catena mobile, varianti; prove senza solve sui dati reali (identità, vincolo temporale, unità); economia giocattolo con soluzioni a mano per capacità ferma, margine minimo e catena mobile, massimo 40 risoluzioni | prove superate e approvate |
| F4 | Screening del 2015 all'origine 2014, solo diagnostico | esito registrato |
| F5 | Preregistrazione TOML: configurazioni, esecuzioni con dipendenze, tolleranze, budget, impronte di input, codice e valutatore; bozza dell'autorizzazione F6 | preregistrazione e autorizzazione approvate |
| F6 | Prova ponte, esecuzioni nell'ordine delle dipendenze, valutatore, ricevuta e rapporto | rapporto approvato |

Budget della F6: 206 ottimizzazioni, un tentativo ciascuna, 60 secondi.

| Voce | Calcolo | Ottimizzazioni |
| --- | --- | --- |
| Prova ponte | 2 origini × 3 livelli | 6 |
| `central`, `w1`, `w3`, `phi025`, `dF_half`, `reactivation` | 6 × 5 origini × 4 livelli | 120 |
| `logic_pp1` | 5 origini × 3 livelli | 15 |
| `priority` | 5 origini × 5 livelli | 25 |
| Prova di scala | 2 origini × 4 livelli | 8 |
| Campione dei duali | 3 vincoli × 2 livelli × 2 origini | 12 |
| Ottimi multipli | 5 settori × 2 × 2 origini | 20 |
| **Totale** |  | **206** |

Tutti i tentativi consumano il budget, anche timeout ed errori. Le esecuzioni saltate o bloccate non si riallocano. Un'ottimizzazione oltre il budget richiede un emendamento approvato.

## 10. Schede da approvare prima della F5 e regole predefinite

Il contratto fissa tutti i valori tranne quelli elencati qui; ognuno ha una regola che vale se il committente non approva la scheda, così nessuna fase resta senza istruzioni.

| Scheda | Cosa decide il committente | Se non approvata |
| --- | --- | --- |
| P1 — gruppi prioritari | elenco dei gruppi S32 e delle componenti nell'insieme P | variante `priority` non sperimentata: 25 esecuzioni non eseguite, non riallocate |
| P2 — dati mancanti | trattamento di celle soppresse o tavole assenti per un'origine, con la regola L02 di S32-PP1 come proposta | origine e esecuzioni a valle non valutabili |
| P3 — calibrazione per origine | (κ, d), ū, m o π di un settore non stimabili con dati fino all'origine | stesso esito di P2; vietato usare valori di anni successivi |
| L-nn — lacune nuove | ogni lacuna emersa nelle fasi, con proposta, fonte e impronta | le esecuzioni interessate non sono valutabili |

Valori fissati dal contratto e non soggetti a scheda: φ = 0,5 centrale e 0,25 variante; d^F = d centrale e d/2 variante; ρ = 0 centrale e 1 anno di manutenzione variante; W = 2 centrale, 1 e 3 varianti; pesi uguali in L2; in L4 pesi uguali per famiglia e, dentro la famiglia, per riga (§5); terminale proporzionale a λ; MANR escluso dalla capacità.

Una scheda si approva con una riga del committente fuori dal testo incollato; Code non scrive approvazioni di propria iniziativa.

## 11. Decisioni sociali distinte dalle verifiche tecniche

Cinque scelte del contratto sono normative: il modello ne misura l'effetto, non le giustifica, e il rapporto le presenta come scelte del committente.

1. **Il paniere da garantire** è la previsione dei consumi, cioè la continuazione delle abitudini osservate, non un obiettivo deliberato.
2. **La distribuzione della quota non sostenuta**: λ comune nella centrale, gruppi prioritari nella variante.
3. **Il peso del futuro**: orizzonte della finestra e terminale proporzionale a λ.
4. **Su che cosa il piano economizza**: la risorsa più scarsa, non il tempo di lavoro.
5. **L'uso del lavoro disponibile**: le ore entro il monte ore possono andare all'accumulazione senza un costo nell'obiettivo.

Nessun risultato tecnico del contratto vale come dimostrazione della praticabilità economica e politica della pianificazione.

## 12. Consegne e condizioni di chiusura

Il contratto si chiude con il rapporto F6 approvato e il tag `s32-pp2-F6`, anche se alcune configurazioni risultano inammissibili o non valutabili: un'inammissibilità certificata è un esito, non un motivo per cambiare parametri.

Consegne:

- codice Julia con ambiente bloccato, configurazioni TOML e tavole CSV per origine, configurazione e livello;
- ricevute F0–F6 con manifest, impronte e registri JSON delle esecuzioni;
- tavole della F6: esiti, λ e obiettivi, piani di produzione, consumo, importazioni, ore, capacità attiva e ferma, investimento, margini e duali;
- tavole del valutatore e rapporto finale in tre parti (ammissibilità, qualità economica, capacità esplicativa), con limiti e questioni aperte formulate come domande;
- autorizzazione F6 chiusa come consumata dopo l'esecuzione.

Regole di arresto valide in ogni fase:

- un difetto del codice scoperto durante una fase ferma la fase e si segnala; la correzione richiede l'approvazione del committente e nuove impronte;
- nessun parametro, limite o file di codice cambia in base agli esiti;
- una nuova esecuzione dopo la F6, un budget maggiore o una variante non elencata richiedono un emendamento approvato o un nuovo contratto;
- pubblicazione del repository e licenza non sono autorizzate da questo contratto.
