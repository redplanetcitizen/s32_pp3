# Fase T2 — arresto al controllo d'identità (condizione a)

**Stato: fermata prima della prima ottimizzazione. Esecuzioni consumate: 0 su 18. Nessun tag.**

Codice d'esecuzione al commit `0f33b3b` (impronta del codice `e4b9f5e7…4266`); preregistrazione approvata `config/t2_preregistrazione.toml` (SHA-256 `3deee42b…783c`), invariata. Le condizioni dell'approvazione sono registrate alla lettera in `config/t2_autorizzazione.toml`; il guardiano resta chiuso (`applicazione_confermata = false`).

## Che cosa si è controllato

Istanze 2017 e 2018 in miliardi, ricostruite come da preregistrazione (capacità d'apertura dalla catena centrale della F6), righe V3a, V6, V8cap, V8bal, V9lo e V9hi: 201 righe per origine, 402 in tutto.

- **Termini noti**: confrontati con la colonna `rhs` di `data/plan/f6/reports.csv` (central, L1), |a − b| ≤ 10⁻⁹ |b|.
- **Coefficienti**: `reports.csv` non contiene coefficienti, solo attività, termine noto, scarto e prezzo ombra della soluzione; l'attività a L1 non si può ricalcolare perché la soluzione L1 di PP2 non è archiviata. Ho quindi calcolato l'attività delle stesse righe con i coefficienti del modello ricostruito nella soluzione L4 certificata di PP2 (tavole `plan_capacity`, `plan_consumption`, `plan_imports`, `plan_aggregates` della F6, stesse righe a L1 e a L4) e l'ho confrontata con l'attività di `reports.csv` (central, L4), |a − b| ≤ 10⁻⁹ max(1, |b|). È un controllo indiretto: verifica i coefficienti lungo la soluzione di PP2, non uno per uno. Questa applicazione della condizione richiede la tua conferma.

## Esito

| Origine | Famiglia | Righe | Termini noti uguali | Attività uguali |
|---|---|---|---|---|
| 2017 | V3a | 22 | 22 | 22 |
| 2017 | V6 | 11 | 11 | 11 |
| 2017 | V8bal | 2 | 2 | 2 |
| 2017 | V8cap | 54 | 54 | 42 |
| 2017 | V9hi | 56 | 56 | 56 |
| 2017 | V9lo | 56 | 56 | 56 |
| 2018 | V3a | 22 | 22 | 22 |
| 2018 | V6 | 11 | 11 | 11 |
| 2018 | V8bal | 2 | 2 | 2 |
| 2018 | V8cap | 54 | 54 | 43 |
| 2018 | V9hi | 56 | 56 | 56 |
| 2018 | V9lo | 56 | 56 | 56 |

I termini noti coincidono in tutte le 402 righe, con differenza esattamente 0. Il controllo dei coefficienti non è superato in 23 righe, tutte V8cap (vincolo m − s̄(q + m) ≤ 0, attivo, con attività 0 in `reports.csv`):

| Origine | Riga | Attività calcolata (milioni) | Attività in reports.csv | Differenza |
|---|---|---|---|---|
| 2017 | 1|FAB | -1.3145e-09 | 0 | -1.31e-09 |
| 2017 | 1|MAC | -7.11964e-09 | 0 | -7.12e-09 |
| 2017 | 1|MOT | 7.56017e-09 | 0 | 7.56e-09 |
| 2017 | 1|CHE | -5.01927e-08 | 0 | -5.02e-08 |
| 2017 | 1|PLR | 4.9517e-07 | 0 | 4.95e-07 |
| 2017 | 1|MANR | -2.67505e-07 | 0 | -2.68e-07 |
| 2017 | 1|ITS | -3.65574e-09 | 0 | -3.66e-09 |
| 2017 | 1|ENG | -1.86215e-08 | 0 | -1.86e-08 |
| 2017 | 2|AGR | 4.84732e-08 | 0 | 4.85e-08 |
| 2017 | 2|MIN | -4.86153e-08 | 0 | -4.86e-08 |
| 2017 | 2|MOT | -2.38458e-08 | 0 | -2.38e-08 |
| 2017 | 2|CHE | -1.14824e-08 | 0 | -1.15e-08 |
| 2018 | 1|MIN | -5.11591e-09 | 0 | -5.12e-09 |
| 2018 | 1|MET | -3.38929e-09 | 0 | -3.39e-09 |
| 2018 | 1|ELT | -2.68585e-09 | 0 | -2.69e-09 |
| 2018 | 1|MOT | -1.25056e-09 | 0 | -1.25e-09 |
| 2018 | 1|NMM | -5.8975e-09 | 0 | -5.9e-09 |
| 2018 | 1|CHE | -7.32427e-08 | 0 | -7.32e-08 |
| 2018 | 1|PLR | 3.45892e-08 | 0 | 3.46e-08 |
| 2018 | 1|ITS | -1.98952e-09 | 0 | -1.99e-09 |
| 2018 | 1|ENG | -1.42448e-07 | 0 | -1.42e-07 |
| 2018 | 1|OTHR | -2.45501e-08 | 0 | -2.46e-08 |
| 2018 | 2|MIN | -1.23066e-08 | 0 | -1.23e-08 |

## Lettura, senza conseguenze sulla regola

Le differenze vanno da 1,3·10⁻⁹ a 4,95·10⁻⁷ milioni di dollari. Rispetto alla grandezza dei termini della riga (m + q, dell'ordine di 10⁴–10⁶ milioni) sono al più 1,9·10⁻¹² relativo. `reports.csv` riporta l'attività di riga restituita da HiGHS, che per una riga attiva è 0, mentre il valore ricalcolato somma i valori di colonna archiviati (moltiplicati per 1000 nella scrittura delle tavole). La differenza massima del 2017 (4,95·10⁻⁷, riga 1|PLR) è uguale al residuo primale della soluzione L4 di PP2 (4,95·10⁻¹⁰ in miliardi, `levels.csv`). L'andamento è quello di arrotondamenti, non di un coefficiente diverso; ma con `reports.csv` da solo non si può dimostrare, e la condizione dice di fermarsi.

Le differenze riga per riga sono in `data/plan/t2/controllo_identita.csv`.

## Decisione richiesta

Per riprendere serve una tua riga che:

- confermi il modo in cui applico la condizione a ai coefficienti (attività nella soluzione L4 di PP2), oppure ne indichi un altro;
- dica se le 23 differenze V8cap sono accettabili così o con quale criterio vanno giudicate (per esempio la differenza relativa alla grandezza dei termini della riga).

Finché non scrivi questa riga non eseguo nessuna ottimizzazione e non cambio il codice. Se cambia il criterio, la modifica del codice, il nuovo commit e la nuova impronta vengono registrati prima della prima esecuzione.
