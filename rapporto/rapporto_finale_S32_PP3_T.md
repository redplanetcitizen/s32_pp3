# Rapporto finale del contratto S32-PP3-T

**Stato: contratto chiuso** con l'approvazione del committente del 20 ottobre 2026. Nessuna ulteriore esecuzione o modifica senza un nuovo contratto.

- Fasi chiuse:
  - T1, tag `s32-pp3-T1` sul commit `28607f3`;
  - T2, tag `s32-pp3-T2` sul commit `fc57f2a`.
- La fase T3 non è stata eseguita (sezione 3).
- Repository `motore_piano/s32_pp3`, creato da `s32_pp2` al tag `s32-pp2-F6` (commit `9505ebf`, registrato in `config/origine_S32PP2.toml`).
- `s32_pp2` è rimasto in sola lettura.

## 1. Che cosa è stato corretto nella certificazione (T1)

**Difetto di S32-PP2.** La certificazione restituiva i residui solo in memoria e, per un esito non OPTIMAL, solo lo stato. Il motore della F6 li scriveva solo per le catene, quindi la prova di scala, OPTIMAL ma non certificata, non aveva lasciato i residui che l'avevano fatta fallire.

**Correzione** (`src/t1_certification.jl`, commit `dbc20b5`):
- `certify_full` calcola gli stessi residui scalati di `certify` di S32-PP1 e prende la stessa decisione. In più dà:
  - i residui nelle unità originali;
  - i nomi della riga e della colonna con il residuo massimo;
  - gli stati primale e duale.
- `solve_level_certified!` scrive una riga nella tavola persistente prima di restituire il risultato, qualunque sia l'esito, anche quando la certificazione stessa genera un errore. La riga contiene stato, obiettivo, residui, gap, complementarità, scale di riga e di colonna, opzioni del risolutore e soglie.
- Formule e soglie di S32-PP2 non sono cambiate.

**Prova sul giocattolo della F3**: 17 risoluzioni su 20.
- I 16 esiti dei casi T1, T2, T5, T7 e T8 coincidono con la F3: stesso stato, stessa decisione, stesso obiettivo con differenza 0.
- `certify_full` coincide con `certify` su ogni modello.
- Sono scritti anche gli esiti non certificati: T8 inammissibile e la prova dello scrittore con limite di iterazioni.

**Estensione nella T2** (commit `3493799`): per le esecuzioni della T2 la certificazione registra anche le prime 10 righe per residuo primale, le prime 10 colonne per residuo duale e le prime 10 righe per violazione di segno del duale. È uno scostamento dal contratto (sezione 5).

**Limite scoperto nella T2.** La certificazione corretta calcola ancora il residuo primale dalle attività di riga restituite dal risolutore, non dai valori delle colonne (a·x). La T1 non lo ha corretto; passa come requisito al contratto PP3 (sezione 4).

## 2. Perché la prova di scala falliva e quale rimedio funziona (T2)

Istanze: centrale di S32-PP2, origini 2017 e 2018, livello L1. Preregistrazione `config/t2_preregistrazione.toml` (commit `923b85d`, SHA-256 `3deee42bdcbcb7305eb1597ed7838465d0a56030020df1735478c6291bac783c`). Sono state eseguite 18 ottimizzazioni su 18, tutte OPTIMAL, un tentativo ciascuna (esecuzione dal commit `3189b42`).

**Perché falliva.** Le 4 esecuzioni senza rimedi riproducono gli esiti della F6. In milioni, con righe V9 non normalizzate, l'unico criterio sopra soglia è il **gap relativo**: 1,79·10⁻⁷ nel 2017 e 1,78·10⁻⁷ nel 2018, contro 10⁻⁷. Residuo primale, residuo duale e complementarità restano sotto soglia. Nel 2017 la soluzione in milioni ha anche λ diverso da quello certificato in miliardi, con differenza relativa 3,2·10⁻⁵.

**Quale rimedio funziona.**

| Rimedio | Definizione | Esecuzioni superate | Esito |
|---|---|---|---|
| R1 | equilibratura geometrica di righe e colonne | 0 su 4 | non accettato |
| R2 | presolve e scala forzata di HiGHS (due opzioni insieme) | 3 su 4 | non accettato |
| R3 | punto interno ipx con crossover | 4 su 4 | **accettato** |

- R3 è l'unico rimedio accettato: certifica in entrambe le unità con λ entro 10⁻⁶ relativo da PP2.
- R2 certifica nel 2017 in milioni con λ diverso da PP2 di 3,2·10⁻⁵: le soglie di PP2 non bastano a fissare λ.

**Scala estrema e difetto della certificazione su a·x.**
- Con R3, designato prima dal criterio preregistrato, l'origine 2018 in unità fisiche (fattori fra 10⁻³ e 10³) risulta certificata, ma λ differisce da PP2 di 1,1·10⁻⁴: prova non superata.
- Il modello in unità fisiche ha 40 voci della matrice ≤ 10⁻⁹. HiGHS 1.15.1 le tratta come zero (`small_matrix_value`) e risolve un modello diverso da quello scritto.
- La certificazione non se ne accorge, perché calcola il residuo primale dalle attività di riga del risolutore. Lo stesso punto, riportato al modello in denaro, viola righe fino a 183 milioni, e le 10 righe più violate contengono tutte voci ≤ 10⁻⁹.
- Nei modelli in miliardi e in milioni, con o senza R1, non ci sono voci fuori dai limiti di HiGHS.

Il difetto ha fermato la fase; nessun rimedio non preregistrato è stato provato. Dettagli nella ricevuta T2, sezioni 2–5.

## 3. Dati: fase T3 non eseguita

La fase T3 (pacchetto dati esteso: Fixed Assets per i 32 gruppi, G.17, componenti di f^exo, ore per settore, importazioni, tavole descrittive) **non è stata eseguita**. Per decisione del committente il pacchetto dati esteso passa alla fase F0 del contratto S32-PP3.

Questo contratto non lascia dati del pacchetto esteso né schede aperte.

## 4. Requisiti trasmessi al contratto PP3

Sono le raccomandazioni 1–5 della ricevuta T2 (sezione 6), trasmesse come requisiti.

1. **Risolutore**: punto interno ipx con crossover (R3), l'unico rimedio che certifica in entrambe le unità con λ uguale a PP2 entro 10⁻⁶.
2. **Certificazione**:
   - residuo primale ricalcolato dai valori delle colonne (a·x), non dalle attività di riga del risolutore;
   - prima di ogni risoluzione, rifiuto di un modello con voci ≤ `small_matrix_value` o ≥ `large_matrix_value` del risolutore.
3. **Archivio**: punto primale e duale completo di ogni esecuzione, per poter ricertificare senza risolvere di nuovo.
4. **Unità**:
   - in miliardi e in milioni, con o senza R1, le voci della matrice restano fra 10⁻⁹ e 10¹⁵, dentro i limiti di HiGHS;
   - le unità fisiche con fattori fino a 10³ per gruppo portano voci sotto 10⁻⁹ e non vanno usate senza il controllo del punto 2.
5. **Confronto fra unità**: la certificazione con le soglie di PP2 non fissa λ entro 10⁻⁶ (R2 in milioni nel 2017), quindi il confronto di λ fra due scale resta una prova necessaria.

## 5. Scostamenti dal contratto

### 5.1 Prime 10 righe e colonne nella certificazione

Il contratto (par. 3) chiede la riga e la colonna con il residuo massimo. Su richiesta del revisore, all'avvio della T2 la certificazione è stata estesa:
- prime 10 righe per residuo primale e prime 10 colonne per residuo duale, con nome, famiglia e valore scalato e nelle unità originali;
- in più, le prime 10 righe per violazione di segno del duale.

Commit:
- codice `src/t2_ranking.jl`: `3493799`; `certify_full` della T1 invariata;
- prova: `447d51e`.

La prova è di 3 risoluzioni del giocattolo eseguite durante la T2, dentro il budget residuo della T1 (17 + 3 = 20). Gli esiti provati sono certificato, inammissibile e limite di iterazioni, e danno le stesse certificazioni della T1. Nel giocattolo nessuna esecuzione ha più di 2 residui positivi per tipo, quindi il taglio a 10 è stato esercitato solo sulle esecuzioni reali.

### 5.2 Controllo d'identità prima della T2

Non era previsto dal contratto. È stato aggiunto come condizione a dell'approvazione della preregistrazione T2, registrata in `config/t2_autorizzazione.toml`. Prima della prima ottimizzazione, i termini noti e i coefficienti delle righe V3a, V6, V8cap, V8bal e V9 delle istanze 2017 e 2018 in miliardi si confrontano con `data/plan/f6/reports.csv`.

`reports.csv` non contiene coefficienti; con la conferma del committente i coefficienti si sono controllati tramite l'attività delle righe nella soluzione L4 certificata di PP2.

**Il criterio sull'attività è stato corretto dopo averne visto l'esito.**

| Commit | Criterio sull'attività | Esito |
|---|---|---|
| `0f33b3b`, arresto in `300de10` | 10⁻⁹ · max(1, \|attività\|) | 23 righe V8cap fuori soglia; fase fermata |
| `33161a4`, autorizzazione aggiornata in `3189b42` | 10⁻⁹ · Σ_j \|a_ij · x_j\| | **402 righe su 402**; massima differenza relativa 6,3·10⁻¹² |

- Per i termini noti il criterio è rimasto |a − b| ≤ 10⁻⁹ |b|.
- Nessuna esecuzione è stata consumata.

### 5.3 Fase correttiva T2-bis

Proposta dal revisore al committente il 20/10/2026 e ritirata prima di essere trasmessa all'esecutore; nessun file né commit. I difetti della certificazione emersi nella T2 non si correggono in questo contratto e passano come requisiti al contratto PP3 (sezione 4).

### 5.4 Prove modificate dopo l'esecuzione

- **T1** (commit `3335c80`), dopo l'esecuzione del giocattolo e senza risoluzioni nuove:
  - la prova sui nomi accetta un nome vuoto quando il residuo massimo è esattamente zero;
  - la prova ereditata della F5 sull'impronta del codice si controlla sui file del commit d'origine `9505ebf`, perché in `s32_pp3` il codice è esteso.
- **T2** (commit `fc57f2a`): dopo l'esecuzione il codice della ricevuta cambia l'impronta. La prova del guardiano ora verifica:
  - che il codice del commit d'esecuzione `3189b42` abbia l'impronta autorizzata;
  - che una seconda esecuzione sia rifiutata.
- **Preregistrazione T2** (commit `300de10`): la prova che richiedeva l'assenza dell'autorizzazione ora verifica che l'autorizzazione citi la preregistrazione.

### 5.5 Codice della ricevuta T2 scritto dopo l'esecuzione

Il codice della ricevuta T2 (`src/t2_receipt.jl`, commit `9428ae8`) è stato scritto dopo l'esecuzione. Comprende un'analisi delle voci della matrice sui modelli ricostruiti, senza risolvere, che ha documentato le 40 voci ≤ 10⁻⁹. Non cambia nessun esito.

### 5.6 Asimmetria della certificazione fra R1 e gli altri rimedi

Come preregistrato (commit `923b85d`), per R1 la certificazione si fa sul modello come scritto, con il punto ritrasformato: le attività di riga si ricalcolano dai valori delle colonne. Per le esecuzioni senza trasformazione si usa invece `certify_full`, che prende le attività di riga restituite da HiGHS.

L'asimmetria è stata dichiarata nella ricevuta T2 (commit `fc57f2a`). Il confronto fra R1 e R2–R3 va letto con questa differenza di metodo.
