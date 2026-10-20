# Rapporto finale del contratto S32-PP3-T — bozza

**Stato: bozza.** Il contratto non è chiuso: la fase T2 è consegnata e in attesa di approvazione (ricevuta `receipts/T2/ricevuta_T2.md`, commit `fc57f2a`, nessun tag `s32-pp3-T2`); la fase T3 non è iniziata. Le tre parti del rapporto previste dal par. 6 del contratto si scrivono alla chiusura. La sezione «Scostamenti dal contratto» è stata richiesta dal committente il 20 ottobre 2026 e si scrive ora.

## 1. Che cosa è stato corretto nella certificazione

Da scrivere alla chiusura del contratto.

## 2. Perché la prova di scala falliva e quale rimedio funziona

Da scrivere alla chiusura del contratto.

## 3. Quali dati sono pronti e quali schede restano aperte

Da scrivere dopo la fase T3.

## Scostamenti dal contratto

### 1. Prime 10 righe e colonne nella certificazione

Il contratto (par. 3) chiede di registrare, per ogni ottimizzazione, la riga e la colonna con il residuo massimo. Su richiesta del revisore, all'avvio della T2 la certificazione è stata estesa alle prime 10 righe per residuo primale e alle prime 10 colonne per residuo duale, con nome, famiglia e valore scalato e nelle unità originali. Si sono aggiunte anche le prime 10 righe per violazione di segno del duale, l'altra componente del residuo duale.

- Codice: `src/t2_ranking.jl` (commit `3493799`). La funzione `certify_full` della T1 è rimasta invariata.
- Prova: 3 risoluzioni del giocattolo eseguite durante la T2 (commit `447d51e`). Gli esiti coperti sono certificato (T5 a L1), inammissibile (T8 a L1) e limite di iterazioni (T5 a L1 con limite 0). Le 3 risoluzioni rientrano nel budget residuo della T1 (17 + 3 = 20 sul giocattolo) e sono registrate in `receipts/T2/registro_risoluzioni_giocattolo_T2.csv`. Le certificazioni coincidono con quelle della T1 per le stesse esecuzioni.
- Limite: nel giocattolo nessuna esecuzione ha più di 2 residui positivi per tipo, quindi il taglio a 10 elementi è stato esercitato solo sulle esecuzioni reali della T2.

### 2. Controllo d'identità prima della T2

Il contratto non lo prevede. È stato aggiunto come condizione a dell'approvazione della preregistrazione T2, registrata alla lettera in `config/t2_autorizzazione.toml`: prima della prima ottimizzazione, i termini noti e i coefficienti delle righe V3a, V6, V8cap, V8bal e V9 delle istanze 2017 e 2018 in miliardi si confrontano con `data/plan/f6/reports.csv`, senza risolvere.

- `reports.csv` non contiene coefficienti. Con la conferma del committente i coefficienti si sono controllati tramite l'attività delle righe nella soluzione L4 certificata di PP2.
- **Il criterio sull'attività è stato corretto dopo averne visto l'esito.** Con il criterio originale, |differenza| ≤ 10⁻⁹ · max(1, |attività|), i termini noti coincidevano in 402 righe su 402 e l'attività usciva dalla soglia in 23 righe V8cap, con differenza massima 4,95·10⁻⁷ milioni (codice `0f33b3b`). La fase si è fermata senza consumare esecuzioni (`receipts/T2/arresto_controllo_identita.md`).
- Il committente ha poi corretto il criterio in |differenza| ≤ 10⁻⁹ · Σ_j |a_ij · x_j|. Per i termini noti è rimasto |a − b| ≤ 10⁻⁹ |b|.
- Con il criterio corretto (codice `33161a4`, impronta registrata prima della prima ottimizzazione) il controllo è superato in **402 righe su 402**, con massima differenza relativa 6,3·10⁻¹².
- **Nessuna delle 18 esecuzioni della T2 è stata consumata dal controllo né dall'arresto.**

### 3. Fase correttiva T2-bis

Una fase correttiva T2-bis è stata proposta e poi ritirata; non è stata eseguita. Nel repository `s32_pp3` non ci sono file né commit che la riguardino.

I difetti della certificazione emersi nella T2 non si correggono in questo contratto: passano come requisiti al contratto PP3. Sono quelli della ricevuta T2 (sezioni 3, 4 e 6):

1. **Residuo primale dalle attività del risolutore.** `certify_full`, ereditata da PP1 e approvata in T1, calcola il residuo primale dalle attività di riga restituite dal risolutore. Non vede quindi un modello risolto diverso da quello scritto. Nella prova a scala estrema 40 voci della matrice ≤ 10⁻⁹ sono state trattate come zero da HiGHS (`small_matrix_value`). La certificazione in unità fisiche è risultata superata, mentre lo stesso punto nel modello in denaro viola righe fino a 183 milioni. Requisito: residuo primale ricalcolato dai valori delle colonne (a·x).
2. **Nessun controllo della matrice prima della risoluzione.** Requisito: rifiutare un modello con voci ≤ `small_matrix_value` o ≥ `large_matrix_value` del risolutore.
3. **Punti non archiviati.** Senza il punto primale e duale completo una certificazione non si può rifare senza risolvere di nuovo. Per questo non si è potuto verificare se, nei modelli in miliardi e in milioni, le attività restituite da HiGHS coincidano con quelle ricalcolate dalle colonne. Requisito: archiviare il punto completo di ogni esecuzione.
4. **Le soglie di PP2 non fissano λ.** `T2.R2.2017.milioni.L1` è certificata con λ diverso da PP2 di 3,2·10⁻⁵ relativo. Requisito: il confronto di λ fra due scale resta una prova necessaria.
