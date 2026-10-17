# Rapporto F6 — contratto S32-PP2 (piano pluriennale con capacità ferma e orizzonte mobile)

17 ottobre 2026 · bozza per l'esame del committente (non approvata, nessun tag).

Basi: ricevuta F6 (commit a1580ed, manifest `dc901636…31bc`), tavole di `data/plan/f6/` e `data/evaluation/f6/` scritte dal codice
preregistrato (preregistrazione f6d3d2d, codice `167d0cb4…8049`). Nessuna ottimizzazione nuova e nessun parametro nuovo. Ogni valore che
non è in quelle tavole è **aritmetica** sulle tavole approvate (F1, F2, F5, F6), calcolata da `receipts/F6/analisi_rapporto_F6.jl` e
scritta in `data/evaluation/f6_rapporto/`; dove serve è indicato «(aritmetica)». Valori in milioni di dollari ai prezzi dell'origine,
salvo dove detto; ore in milioni. Il rapporto distingue (a) ammissibilità dei bilanci, (b) qualità economica della soluzione, (c)
capacità di spiegare l'economia osservata (par. 1). Un piano risolvibile è un risultato analitico, non una prova della praticabilità
economica e politica della pianificazione (par. 11).

---

## Parte A — Ammissibilità

**Prova ponte (par. 7): superata.** Il nuovo codice in modalità S32-PP1, con gli input approvati di S32-PP1, riproduce λ 2018 = 1 e
λ 2019 = 0,8837758294 (approvato 0,88377583), L2 = 28 e 24,752830716 (approvato 24,752830718), L3 = 278,146331142 e 258,132527814
miliardi di ore, tutti entro 10⁻⁶.

**Esecuzioni.** 200 ottimizzazioni su 206, un tentativo ciascuna, tutte OPTIMAL per il risolutore, nessun rilancio.

| Gruppo | Certificate | Fallimento numerico | Non valutabili per dipendenza | Totale |
|---|---|---|---|---|
| Prova ponte | 6 | 0 | 0 | 6 |
| Istanze (7 configurazioni × 5 origini × livelli, `logic_pp1` 3 livelli, `priority` 5) | 160 | 0 | 0 | 160 |
| Prova di scala | 0 | 2 | 6 | 8 |
| Campione dei duali | 12 | 0 | 0 | 12 |
| Ottimi multipli | 20 | 0 | 0 | 20 |

Nessuna istanza è inammissibile: le cinque origini di ogni configurazione hanno un piano certificato a tutti i livelli (residui
massimi scalati: primale 5,0·10⁻⁹, duale 5,5·10⁻¹², gap 4,0·10⁻⁹) e le catene sono complete dal 2014 al 2018.

**Prova di scala: non superata.** La centrale delle origini 2017 e 2018 risolta in milioni con righe V9 non normalizzate ha dato
OPTIMAL ma non ha superato la certificazione preregistrata (residui scalati, gap, complementarità ≤ 10⁻⁷): per regola è un
fallimento numerico, e i livelli L2–L4 di quelle due istanze non sono stati eseguiti (6 esecuzioni non valutabili per dipendenza,
budget non riallocato). **Difetto di progetto dichiarato:** il codice preregistrato scrive i valori della certificazione solo per le
catene; i residui che hanno fatto fallire la prova non sono stati salvati e non si possono ricostruire senza una nuova esecuzione.
La robustezza dei risultati alla scala resta quindi non dimostrata; il campione dei duali (12 su 12 conformi) e gli ottimi multipli
(ampiezza ≤ 1,6·10⁻⁹) indicano soluzioni stabili nella scala centrale, ma non sostituiscono la prova.

**Esiti (dalla soluzione L1; L1a in `priority`).**

| Configurazione | 2014 | 2015 | 2016 | 2017 | 2018 |
|---|---|---|---|---|---|
| `logic_pp1` | 1 | 0,8694 | 0,8381 | 0,5929 | 0,4602 |
| `w1` | 1 | 1 | 0,9905 | 0,7757 | 0,7083 |
| `central` | 1 | 1 | 1 | 0,9012 | 0,8112 |
| `w3` | 1 | 1 | 1 | 0,9070 | 0,8119 |
| `phi025` | 1 | 1 | 1 | 0,9012 | 0,8113 |
| `dF_half` | 1 | 1 | 1 | 0,9151 | 0,8279 |
| `reactivation` | 1 | 1 | 1 | 0,9012 | 0,8112 |
| `priority` (λ_P / λ_R) | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 0,8037 | 1 / 0,6424 |

λ = 1 è «previsione sostenuta»; sotto 1 «sostegno parziale». Le origini indicano l'anno applicato successivo (origine 2014 → 2015).

---

## Parte B — Qualità economica della soluzione

### B1. Scomposizione preregistrata (par. 7)

Ogni passaggio cambia una scelta di configurazione, ma lungo la catena cambia anche la capacità d'apertura delle origini successive:
nessuna differenza si attribuisce a una sola causa (par. 7). Capacità e investimento sono sommati sugli 11 settori J*, primo anno
(aritmetica su `plan_capacity.csv`).

| Passaggio | Cambia insieme | λ 2015 | λ 2016 | λ 2017 | λ 2018 | λ 2019 |
|---|---|---|---|---|---|---|
| `logic_pp1` → `w1` | dismissione gratuita S → capacità ferma F (costo φ m, deterioramento d^F); L3 ore minime → margine minimo; L4 aggiunto; capacità della catena | 1 → 1 | 0,869 → 1 | 0,838 → 0,991 | 0,593 → 0,776 | 0,460 → 0,708 |
| `w1` → `central` | finestra 1 → 2 anni (un λ per due anni, terminale V6 al terzo anno, previsioni a orizzonte 3); capacità della catena | 1 → 1 | 1 → 1 | 0,991 → 1 | 0,776 → 0,901 | 0,708 → 0,811 |
| `central` → `w3` | finestra 2 → 3 anni; terminale al quarto anno | = | = | = | 0,901 → 0,907 | 0,811 → 0,812 |
| `central` → `phi025` | manutenzione della capacità ferma 0,5 → 0,25 | = | = | = | +0,00005 | +0,00006 |
| `central` → `dF_half` | deterioramento della capacità ferma d → d/2 | = | = | = | +0,014 | +0,017 |
| `central` → `reactivation` | costo di riattivazione ρ = 1 anno di manutenzione; stock attivo e fermo separati | = | = | = | −0,00002 | −0,00003 |

Letture, descrittive:

- **Capacità ferma e terzo livello** (`logic_pp1` → `w1`): con le stesse previsioni e la stessa finestra di un anno, la capacità
  lasciata dal primo anno sugli 11 settori è 3,69 contro 4,36 milioni di milioni all'origine 2018 (aritmetica): la dismissione gratuita
  con L3 sulle ore riduce la capacità a ogni origine (capacità dismessa nel primo anno fino a 213.628 all'origine 2014) e la perdita si
  accumula lungo la catena. Il guadagno di λ cresce con gli anni applicati (+0,13 nel 2016, +0,15 nel 2017, +0,18 nel 2018, +0,25 nel 2019). Le due modifiche
  (capacità ferma e nuovo L3) non si separano con questa coppia.
- **Orizzonte** (`w1` → `central`): la finestra di due anni sostiene λ = 1 anche all'origine 2016 (anno 2017) e alza λ di 0,13 e 0,10 negli anni 2018 e 2019.
  La finestra di tre anni aggiunge poco (+0,006 e +0,001).
- **Varianti della capacità ferma**: φ e ρ quasi non contano (|Δλ| ≤ 6·10⁻⁵); d^F = d/2 alza λ di 0,014–0,017 perché la capacità
  ferma (571.675 nel primo anno all'origine 2017) si deteriora meno. In `reactivation` si ferma meno capacità (271.146 contro
  600.970 all'origine 2017) con λ invariato.

### B2. Origine del vincolo OTR nel 2017–2018

Nelle soluzioni L1 della centrale alle origini 2017 e 2018 i vincoli con |S_i| maggiore sono quelli di OTR (altri mezzi di trasporto):
capacità complessiva V3a (S = 2,853 e 2,729), utilizzo V3b (2,818 e 2,698) e tetto d'importazione V8cap (0,667 e 0,648); nelle altre
righe |S_i| ≤ 0,12.

**Capacità di OTR lungo la catena centrale** (primo anno di ogni origine; raccordo osservato di dicembre dello stesso anno, prezzi
dell'anno, confronto fra proxy; da `OTR_catena.csv`, aritmetica):

| Origine | C d'apertura | A | F | J | C lasciata | x di OTR | x / ū A | raccordo osservato | C lasciata / raccordo |
|---|---|---|---|---|---|---|---|---|---|
| 2014 | 381.745 | 381.745 | 0 | 11.689 | 384.944 | 310.577 | 0,964 | 387.003 | 0,995 |
| 2015 | 388.803 | 380.193 | 8.609 | 7.124 | 384.151 | 314.726 | 0,981 | 384.516 | 0,999 |
| 2016 | 386.040 | 349.857 | **36.182** | **0** | 354.825 | 289.864 | 0,982 | 416.167 | 0,853 |
| 2017 | 358.677 | 358.677 | 0 | 9.785 | 366.779 | 302.582 | 1 | 442.694 | 0,829 |
| 2018 | 372.208 | 372.208 | 0 | 9.383 | 377.077 | 313.996 | 1 | 460.806 | 0,818 |

**Produzione di OTR richiesta a λ = 1** (aritmetica, stessa lettura della F4: x = L D (1 − s)(ĉ + f^exo + Σ_j (m_j + π_j d_j κ_j) C_j)
con le tavole dell'origine e la capacità d'apertura della catena; prezzi del 2017 con i fattori Fisher di OTR, approssimazione
dichiarata; da `OTR_produzione_richiesta.csv`):

| Origine | Anno | dal consumo previsto | da f^exo | da manutenzione e reintegro | totale | totale / ū C d'apertura | totale ai prezzi 2017 |
|---|---|---|---|---|---|---|---|
| 2015 | 2017 | 71.369 | 231.327 | 8.111 | 310.807 | 0,948 | 315.726 |
| 2016 | 2017 | 72.836 | 205.220 | 5.440 | 283.497 | 0,871 | 286.574 |
| 2016 | 2018 | 74.086 | 205.220 | 5.440 | 284.747 | 0,874 | 287.838 |
| 2017 | 2018 | 91.365 | 221.791 | 7.864 | 321.020 | **1,061** | 321.020 |
| 2018 | 2019 | 87.993 | 237.351 | 7.232 | 332.576 | **1,059** | 327.726 |

Il **fabbisogno terminale** di OTR calcolato dalla centrale (x̂^fix + λ* x̂^cons, `OTR_catena.csv`): all'origine 2015 per il 2018
239.438 + 72.830 = 312.267 (ai prezzi 2017 circa 317.210), con V6 attivo a L1; all'origine 2016 per il 2019 210.661 + 75.337 =
285.998 (circa 289.103 ai prezzi 2017), con V6 non attivo (scarto 46.050 a L1, 4.635 a L4).

Confronto descrittivo: il fabbisogno terminale per il 2018 visto all'origine 2015 (circa 317.210 ai prezzi 2017) è vicino alla
produzione richiesta per il 2018 all'origine 2017 (321.020), con composizione diversa: la parte dal consumo è 72.830 (x̂^cons
dell'origine 2015, prezzi 2015) contro 91.365 (origine 2017). Il calo del fabbisogno stimato è specifico dell'origine 2016.

**Lettura.** La carenza nasce da **entrambe** le cause, in sequenza:

1. **Fabbisogno stimato in calo all'origine 2016.** Con le tavole e i livelli del 2016 la produzione di OTR richiesta per il 2017–2018
   è l'87% di ū C: c'è capacità in eccesso. Il piano dell'origine 2016 ferma 36.182 di capacità e non investe in OTR nel primo anno;
   la capacità lasciata scende a 354.825. È un sotto-investimento rispetto a quello che servirà dopo, coerente con l'informazione
   dell'origine 2016 (nessun vincolo di L1 chiedeva di più: V6 di OTR non attivo), ma prodotto dal pareggio dei margini di L3–L4:
   - alle origini con L3 informativo **tutte** le righe della capacità dell'anno sono al margine minimo (22 su 22 nella centrale,
     `L3_righe_al_minimo.csv`). La riga di OTR vale (ū A − x)/(ū C) = s*, con C la capacità d'apertura, quindi x/(ū A) = 1 − s* C/A
     (aritmetica sulla soluzione dell'ultimo livello): 2014 0,964397 = 1 − s* (A = C); 2015 0,981269 = 1 − 0,0183161 × 1,02265;
     2016 0,982119 = 1 − 0,0162048 × 1,10342. La forma 1 − s* vale solo dove A = C (2014);
   - anche la riga della capacità lasciata di OTR è al minimo: scarto di V6 a L3 / (x̂^fix + λ* x̂^cons) = 10.660/299.418 = 0,0356
     (2014), 5.720/312.267 = 0,0183 (2015), 4.635/285.998 = 0,0162 (2016), uguali a s* (aritmetica);
   - all'origine 2016 lo scarto di V6 di OTR passa da 44.982 a L2 a 4.635 a L3 (`reports.csv`; da 44.987 a 10.660 nel 2014): la
     capacità terminale di OTR si riduce nel passaggio a L3, non a L1–L2. Il terzo livello massimizza il margine minimo e non dà
     valore ai margini sopra il minimo: alle origini 2014–2016 il margine dell'anno e il margine terminale di OTR sono portati a s*,
     cioè la riserva di capacità di OTR viene spesa per alzare il margine limitante. Fermare capacità riduce il margine dell'anno e
     libera poca manutenzione; la quota maggiore delle risorse liberate viene plausibilmente dal mancato investimento (J = 0), che
     avrebbe richiesto produzione e importazioni sulle righe al minimo. Questa ultima parte non è verificata.
   Il fermo di 36.182 e J = 0 riflettono quindi anche il pareggio dei margini di L3–L4, non solo l'informazione dell'origine.
   Limite della lettura: il risparmio di manutenzione del fermo è piccolo (Σ m × (1 − φ) × F = 32 milioni, aritmetica), e le tavole
   non dicono quali righe di margine (importazioni o capacità di altri settori) abbiano usato le risorse liberate dal fermo e dal
   mancato investimento: servirebbe una scomposizione dei prezzi ombra delle righe di L3, non calcolata.
2. **Fabbisogno stimato in salita all'origine 2017.** Per lo stesso anno 2018 la produzione richiesta passa da 287.838 (origine 2016)
   a 321.020 (origine 2017), +11,5% ai prezzi 2017 (aritmetica): la parte da f^exo cresce di circa 14.300, quella dal consumo previsto
   di circa 16.500, quella da manutenzione e reintegro di circa 2.400. A ū C d'apertura la richiesta è il 106%: V3b di OTR si satura e
   λ scende sotto 1.
3. **f^exo dell'anno d'origine.** La regola del par. 3 tiene f^exo al livello dell'anno τ per tutta la finestra. Per il prodotto OTR
   (registro della F2) la variazione delle scorte F030 passa da +8.097 (2015) a −10.023 (2016) e a −4.902 (2017); l'investimento in
   attrezzature dei settori non coperti passa da 58.382 a 50.372 e a 62.693; le esportazioni da 125.758 a 128.388 e a 117.278. La
   riduzione delle scorte e il calo dell'investimento del 2016 sono stati trattati come persistenti per 2017–2018.
4. **Tetto d'importazione.** s̄*_OTR = 0,1791 (massimo storico, anno 2000) è lo stesso a tutte le origini: il tetto non è cambiato, ma
   all'origine 2017 è saturo (V8cap limitante, S = 0,667), quindi le importazioni non possono coprire la differenza.

**Dove le tavole non bastano.** L'aumento della parte «dal consumo previsto» (74.086 → 91.365) mescola tre cambiamenti fra le origini
2016 e 2017: le previsioni R0, la tecnologia L, D, s delle tavole dell'anno d'origine, e il passaggio delle quote dei codici suddivisi
dal benchmark 2012 al 2017 (P2 (d)). Separarli richiederebbe chiusure incrociate (tecnologia di un'origine con la domanda dell'altra)
su basi di prezzo diverse: non sono nelle tavole e non sono state calcolate. Anche la ripartizione per colonna della parte da f^exo
attraverso la chiusura non è nelle tavole; sopra si riporta solo il livello diretto del prodotto OTR.

Il raccordo osservato di OTR cresce dell'8,2% dal dicembre 2016 al dicembre 2017 (384.516 → 416.167), proprio nell'anno in cui il
piano dell'origine 2016 ferma capacità e non investe: l'economia osservata ha espanso la capacità che il piano ha lasciato ferma
(confronto fra proxy, basi di prezzo diverse).

### B3. Lavoro

Ore usate / H nel primo anno dell'ultimo livello (`plan_aggregates.csv`; H previsto con la regola del par. 3):

| Configurazione | 2015 | 2016 | 2017 | 2018 | 2019 |
|---|---|---|---|---|---|
| `central` | 0,956 | 0,971 | 0,961 | 0,877 | 0,805 |
| `w1` | 0,956 | 0,970 | 0,949 | 0,783 | 0,730 |
| `logic_pp1` | 0,948 | 0,864 | 0,831 | 0,650 | 0,556 |

V7 non è limitante in nessuna soluzione L1 (prezzo ombra nullo); l'unico prezzo ombra non nullo di V7 è nel terzo anno della finestra
di `w3` all'origine 2015, all'ultimo livello. Nel 2018 e nel 2019 la centrale lascia libere 35.907 e 58.154 milioni di ore (12% e 19%
di H).

**Perché le ore libere non diventano investimento** (attribuzione e tavole della F2): nel primo anno della finestra delle origini 2017
e 2018 V3b è limitante in **tutti** gli 11 settori J* e V8cap è saturo per gli stessi prodotti. L'investimento di ogni settore usa una
composizione fissa π (F2) che pone circa il 51% della domanda d'investimento su prodotti di settori J* (aritmetica: somma dei
coefficienti π sui prodotti con V3b limitante, sul totale): più investimento richiede più produzione proprio dove capacità e
importazioni sono già al limite, e la capacità che produce arriva solo l'anno dopo (V5). Le ore non sono la risorsa scarsa, e nessun
livello premia l'uso delle ore (par. 5, par. 11 punto 5): restano inutilizzate. H costante alle origini 2014–2015 (persistenza) non
ha effetto in quelle origini, dove λ = 1 e V7 ha scarto o prezzo ombra nullo.

### B4. Variante priority

λ_P e λ_R dagli obiettivi L1a e L1b, affiancati alla λ comune della centrale. L'ultima colonna è **aritmetica**: la quota garantita
ai gruppi R se P fosse sostenuto per intero e la λ comune misurasse una quota del valore totale, (λ − q_P)/(1 − q_P), con q_P il peso
di P nel consumo previsto del primo anno (F5).

| Origine | q_P | λ_P | λ_R | λ comune | (λ − q_P)/(1 − q_P) |
|---|---|---|---|---|---|
| 2014 | 0,4966 | 1 | 1 | 1 | 1 |
| 2015 | 0,4975 | 1 | 1 | 1 | 1 |
| 2016 | 0,4996 | 1 | 1 | 1 | 1 |
| 2017 | 0,4953 | 1 | 0,8037 | 0,9012 | 0,8042 |
| 2018 | 0,4959 | 1 | 0,6424 | 0,8112 | 0,6255 |

L'aritmetica è solo un riferimento: λ comune è la quota minima garantita a ogni gruppo, non una quota del valore, e la catena di
`priority` ha capacità diverse da quelle della centrale dal 2017 in poi. **La classificazione dell'esito su λ_P (preregistrata)
descrive solo i gruppi P:** alle origini 2017 e 2018 l'esito è «previsione sostenuta» mentre la quota non sostenuta dei gruppi R è
il 19,6% e il 35,8%. La scelta dei gruppi P è una decisione del committente (par. 11), che il modello misura e non giustifica.

### B5. Informatività di L3

| Configurazioni | 2014 | 2015 | 2016 | 2017 | 2018 |
|---|---|---|---|---|---|
| `central`, `w3`, `phi025`, `dF_half`, `reactivation`, `priority` | informativo | informativo | informativo | non informativo | non informativo |
| `w1` | informativo | informativo | non informativo | non informativo | non informativo |

Dove L3 è informativo (s* fra 0,016 e 0,036; in `w1` 2015 0,0026) le righe al minimo sono le importazioni (il totale B^est e da 23 a
55 righe di prodotto), tutte le righe della capacità dell'anno (22 nella centrale) e da 5 a 9 righe della capacità lasciata: il
margine minimo è comune a importazioni e capacità. Dove L3 non è informativo (s* ≈ 10⁻¹², s₀ ≈ −2·10⁻⁸) un vincolo di margine è
necessariamente attivo per raggiungere λ* e la scelta fra i piani equivalenti è di L4. Negli anni di carenza (2017–2018) il terzo
livello, quindi, non orienta il piano; la protezione della capacità futura viene solo da L4.

### B6. Settori con S < 0 sulla capacità complessiva (V3a)

Capacità in più che riduce λ: con la capacità satura altrove, ogni unità di capacità in più in questi settori costa manutenzione
(attiva o ferma) senza alzare λ.

| Configurazione | Origine | Settori (S) |
|---|---|---|
| `central`, `reactivation` | 2017 | MIN −8,5·10⁻⁵; MET −2,5·10⁻⁵ |
| `central`, `reactivation` | 2018 | MIN −8,8·10⁻⁵ |
| `dF_half` | 2017; 2018 | MIN −9,1·10⁻⁵, MET −2,6·10⁻⁵; MIN −9,7·10⁻⁵ |
| `phi025` | 2017; 2018 | MIN −4,3·10⁻⁵, MET −1,2·10⁻⁵; MIN −4,4·10⁻⁵ |
| `w3` | 2017 | MIN −9,7·10⁻⁵ |
| `w1` | 2016 | MIN −8,4·10⁻⁴; MET −1,4·10⁻⁴; MAC −1,3·10⁻⁴; ELC −7,0·10⁻⁵; OTR −6,7·10⁻⁵ |
| `w1` | 2017 | MIN −3,2·10⁻⁵; CHE −2,8·10⁻⁵; FAB −1,8·10⁻⁵; MET −1,1·10⁻⁵; MOT −1,1·10⁻⁵; ELT −1,7·10⁻⁶ |
| `w1` | 2018 | CHE −2,7·10⁻⁴; MIN −2,5·10⁻⁴; MET −1,5·10⁻⁴; ELT −2,2·10⁻⁵ |

Gli ordini di grandezza vanno da 10⁻⁶ a 10⁻³, quattro o cinque ordini sotto S di OTR (circa 2,8). Alle origini 2014–2015
nessun settore ha S < 0: λ = 1 e nessun vincolo di capacità è limitante. Con φ = 0,25 i valori si dimezzano, come atteso se il costo è
la manutenzione della capacità ferma.

---

## Parte C — Capacità esplicativa (valutatore, solo descrittivo)

**Errore della previsione R0** (WAPE sui 33 gruppi e componenti, ai prezzi 2017 con i deflatori centrali della F1; quote dell'ultimo
benchmark ≤ origine):

| Origine | h = 1 | h = 2 | h = 3 | h = 4 |
|---|---|---|---|---|
| 2014 | 2,35% | 3,53% | 4,65% | 5,55% |
| 2015 | 1,55% | 1,97% | 2,94% | 4,21% |
| 2016 | 0,97% | 1,49% | 2,83% | — |
| 2017 | 1,35% | 2,88% | — | — |
| 2018 | 1,47% | — | — | — |

**Consumo degli anni applicati** (milioni ai prezzi 2017): osservato meno pianificato = (osservato − previsto) + (previsto −
pianificato). La previsione sottostima il consumo osservato in tutti gli anni applicati (errore fra −256.522 nel 2015 e −40.572 nel 2017; −88.486
nel 2018, −77.176 nel 2019). Lo **scarto
dal consumo previsto** (gap_from_forecast) è nullo fino al 2017 nella centrale e vale:

| Configurazione | 2018 | 2019 |
|---|---|---|
| `central` | 1.612.536 | 3.158.592 |
| `w1` | 3.659.802 | 4.880.194 |
| `w3` | 1.518.181 | 3.147.586 |
| `dF_half` | 1.384.863 | 2.879.618 |
| `priority` | 1.616.641 | 3.033.238 |
| `logic_pp1` | 6.642.801 | 9.032.830 |

Nel 2018 e nel 2019 la differenza fra consumo osservato e pianificato della centrale viene quasi tutta dallo scarto dal consumo
previsto (1,61 e 3,16 milioni di milioni), non dall'errore della previsione (−0,09 e −0,08).

**Ore.** Ore pianificate della centrale contro H osservato: 0,949 (2015), 0,953 (2016), 0,961 (2017), 0,869 (2018), 0,811 (2019).
L'H previsto differisce dall'osservato di −2.162 (2015, persistenza), −5.392 (2016, persistenza), +57 (2017), −2.666 (2018) e +2.271
(2019) milioni di ore.

**Importazioni** (piano ai prezzi dell'origine contro valori correnti; totale sulle chiavi pubblicate numeriche, 8–9 chiavi non
numeriche escluse): centrale 2.353.215 contro 2.213.398 (2015), 2.280.545 contro 2.145.877 (2016), 2.219.117 contro 2.292.982 (2017),
2.413.420 contro 2.476.174 (2018), 2.573.896 contro 2.451.788 (2019). Le differenze maggiori per prodotto nel 2018–2019 sono MANR
(piano circa −76.000 e −80.000), MIN (piano +101.822 nel 2019), il padre 5412OP (piano +72.000 circa) e CHE (piano −44.906 nel 2019).

**Capacità** (capacità lasciata dal primo anno contro il raccordo osservato di dicembre dello stesso anno, somma sugli 11 settori,
basi di prezzo diverse): 1,014 (2015), 0,951 (2016), 0,885 (2017), 0,819 (2018), 0,813 (2019). Nel 2018–2019 il piano tiene in tutti
i settori una capacità fra il 76% (NMM, MET) e l'89% (MAC) del raccordo osservato. Il rapporto scende da 1,014 a 0,813 dal 2015 al
2019; le tavole non separano l'effetto delle regole del piano da quello della domanda osservata diversa dalla prevista e di f^exo
congelato nella finestra.

---

## Confronto con S32-PP1 (solo descrittivo)

| Anno | λ S32-PP1 | λ centrale S32-PP2 | λ `logic_pp1` S32-PP2 | consumo pianificato S32-PP1 | consumo pianificato centrale S32-PP2 | ore S32-PP1 | ore centrale S32-PP2 |
|---|---|---|---|---|---|---|---|
| 2018 | 1 | 0,901 | 0,593 | 16.316.988 | 14.704.454 | 278.146 | 255.545 |
| 2019 | 0,884 | 0,811 | 0,460 | 14.787.960 | 13.574.113 | 258.133 | 240.430 |

**Avvertenza:** modelli, dati e catena differiscono. S32-PP1 parte nel 2018 dalla capacità osservata con la tecnologia Detail del 2017
e le previsioni ai prezzi 2017; S32-PP2 parte dal raccordo del 2014 e porta la capacità lungo cinque origini con le tavole Summary
dell'anno d'origine. Le λ dei due contratti non sono confrontabili come effetto del modello. Il confronto valido entro S32-PP2 è
`logic_pp1` (la regola di S32-PP1 sugli stessi dati e la stessa catena) contro le configurazioni con capacità ferma (sezione B1).

---

## Limiti

1. **Prova di scala non superata** (fallimento numerico preregistrato) e residui non salvati: difetto di progetto del codice
   preregistrato (scrittura della certificazione); la robustezza alla scala non è dimostrata.
2. **H costante alle origini 2014–2015** (persistenza con 4 e 5 osservazioni): nessun effetto osservabile, perché V7 non è limitante.
3. **Coefficienti B^d negativi** (scheda L-04, origini 2016 e 2018): limite dichiarato; la diagnostica della F2 dà un effetto sulla
   produzione richiesta di MAC sotto lo 0,1%.
4. **Annate riviste** (L-02): Fixed Assets e tavole I-O sono dell'annata 2025 anche per le origini 2014–2018.
5. **f^exo costante nella finestra** (par. 3): un livello transitorio dell'anno d'origine, come la variazione delle scorte, si
   propaga a tutta la finestra (sezione B2).
6. **Previsione del consumo pubblico** in calo alle origini 2014–2015, proprietà di R0 (nota di approvazione della F1): entra in ĉ e
   in x̂^cons; il valutatore la registra come errore della previsione, distinto dagli effetti del piano.
7. **Valutatore**: importazioni e capacità sono confrontate a basi di prezzo diverse; la capacità osservata è un proxy (raccordo
   G.17–Fixed Assets), non una misura.
8. **Classificazione di `priority` su λ_P**: non descrive l'esito per i gruppi R.

## Questioni aperte per un contratto successivo

1. f^exo dell'anno d'origine va tenuto costante nella finestra, o le sue componenti transitorie (scorte, investimento dei settori non
   coperti) richiedono una regola di previsione come il consumo?
2. Un piano che vede capacità in eccesso all'origine (OTR nel 2016) deve conservare un margine di capacità, o un fabbisogno
   terminale che tenga conto dell'errore delle previsioni, prima di fermare capacità e azzerare l'investimento?
3. Il tetto s̄* come massimo storico, uguale a tutte le origini, è adeguato quando è saturo nel prodotto che limita λ (OTR)?
4. Con L3 non informativo negli anni di carenza, serve un terzo livello diverso, o un criterio che usi le ore libere per
   l'accumulazione senza minimizzarle?
5. La composizione fissa π dell'investimento è la ragione per cui le ore libere non diventano capacità: va ammessa una composizione
   variabile entro limiti osservati?
6. La prova di scala va ripetuta con la certificazione salvata per ogni esecuzione, e con quali tolleranze per le unità originali?
7. Nella variante a priorità, l'esito va classificato separatamente per P e per R?
8. Il confronto fra piano e capacità osservata richiede un indice di prezzo della capacità per riportare piano e raccordo alla stessa
   base?
9. Il terzo livello min-max non dà valore ai margini sopra il minimo e li riduce a s* per alzare il margine limitante: serve una
   protezione esplicita della capacità futura (min-max lessicografico sulle righe successive, peso sui margini terminali, margine
   minimo per settore)?

---

Tavole derivate per questo rapporto (aritmetica): `data/evaluation/f6_rapporto/lambda_e_capacita_primo_anno.csv`, `OTR_catena.csv`,
`OTR_produzione_richiesta.csv`, `lavoro_e_vincoli_primo_anno.csv`, `priority_aritmetica.csv`, `L3_righe_al_minimo.csv`.
Nessuna ottimizzazione eseguita per il rapporto. In attesa dell'esame del committente.
