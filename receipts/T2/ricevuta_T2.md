# Ricevuta della fase T2 — diagnosi della prova di scala e rimedi preregistrati (contratto S32-PP3-T)

**Stato: consegnata, in attesa di approvazione; nessun tag.** Ottimizzazioni: **18 su 18**, un tentativo ciascuna, nessun rilancio, tutte terminate OPTIMAL; tempo massimo di risoluzione 0.36 s. Preregistrazione `config/t2_preregistrazione.toml` (commit `923b85d`, SHA-256 `3deee42bdcbcb7305eb1597ed7838465d0a56030020df1735478c6291bac783c`), invariata. Codice d'esecuzione al commit `33161a46af0d`, impronta `ee809a81244fdee3a044d64dab45a864c869e1d855be469be4df1a058dff03e4`; esecuzione dal commit `3189b42445a0` (stesso codice, autorizzazione registrata). Ricevuta compilata dal commit `9428ae8df513`.

## 1. Arresto al controllo d'identità e criterio corretto

Condizione a dell'approvazione: prima della prima ottimizzazione, termini noti e coefficienti delle righe V3a, V6, V8cap, V8bal e V9 delle istanze 2017 e 2018 in miliardi a confronto con `data/plan/f6/reports.csv`. `reports.csv` non contiene coefficienti; con la tua conferma i coefficienti si controllano tramite l'attività delle righe nella soluzione L4 certificata di PP2.

- **Primo controllo** (codice `0f33b3b`), criterio originale |differenza| ≤ 10⁻⁹ · max(1, |attività|): termini noti uguali in 402 righe su 402, attività fuori soglia in 23 righe V8cap (attive, attività 0 in `reports.csv`), differenza massima 4,95·10⁻⁷ milioni (2017, riga 1|PLR). Fermata senza consumare esecuzioni; dettaglio in `receipts/T2/arresto_controllo_identita.md`.
- **Criterio corretto** dal committente: |differenza| ≤ 10⁻⁹ · Σ_j |a_ij x_j| (somma dei valori assoluti dei termini della riga nella soluzione di PP2); per i termini noti resta |a − b| ≤ 10⁻⁹ |b|. Codice aggiornato e committato (`33161a46af0d`), nuova impronta registrata prima della prima ottimizzazione.
- **Secondo controllo**, eseguito dal motore prima della prima ottimizzazione: termini noti 402/402 (differenza massima 0.0), attività 402/402; **massima differenza relativa trovata: 6.3e-12** della somma dei termini della riga.

## 2. Diagnosi: perché la prova di scala di PP2 non è passata

Le 4 esecuzioni senza rimedi riproducono gli esiti della F6: `T2.D.2017.miliardi.L1` riprodotta, `T2.D.2017.milioni.L1` riprodotta, `T2.D.2018.miliardi.L1` riprodotta, `T2.D.2018.milioni.L1` riprodotta.

| Esecuzione | Certificata | Primale | Duale | Gap relativo | Complementarità | Criteri oltre 10⁻⁷ | λ | Differenza relativa da PP2 |
|---|---|---|---|---|---|---|---|---|
| T2.D.2017.miliardi.L1 | true | 0.0 | 4.12e-13 | 5.05e-14 | 0.0 | — | 0.9011745201 | 0.0 |
| T2.D.2017.milioni.L1 | false | 0.0 | 5.28e-10 | 1.79e-7 | 0.0 | gap | 0.9011455228 | -3.22e-5 |
| T2.D.2018.miliardi.L1 | true | 0.0 | 2.21e-13 | 1.6e-13 | 0.0 | — | 0.8112318971 | 0.0 |
| T2.D.2018.milioni.L1 | false | 0.0 | 1.12e-12 | 1.78e-7 | 0.0 | gap | 0.8112318971 | -5.1e-13 |

**Criterio che ha fatto fallire la prova in PP2**: in milioni (righe V9 non normalizzate) e solo il **gap relativo** supera la soglia, 1.79e-7 in `T2.D.2017.milioni.L1` e 1.78e-7 in `T2.D.2018.milioni.L1` contro 10⁻⁷. Residuo primale, residuo duale e complementarità restano sotto soglia. Il gap è una misura globale (obiettivo primale contro obiettivo duale) e non ha una riga propria. Le prime colonne per residuo duale, la parte del duale che concorre al gap, sono:

- `T2.D.2017.milioni.L1` (209 colonne con residuo positivo): `m1_1` (m, 5.28e-10), `J2[6]` (J, 9.79e-12), `J1[6]` (J, 8.97e-12), `x2[24]` (x, 4.54e-13), `m2_24` (m, 4.53e-13), `x1[3]` (x, 2.06e-13), `m2_7` (m, 1.94e-13), `x2[7]` (x, 1.79e-13), `x1[27]` (x, 1.76e-13), `m1_27` (m, 1.61e-13).
- `T2.D.2018.milioni.L1` (213 colonne con residuo positivo): `J2[10]` (J, 1.12e-12), `J1[10]` (J, 9.97e-13), `m2_32` (m, 4.86e-14), `x2[32]` (x, 3.54e-14), `x1[32]` (x, 3.15e-14), `m1_32` (m, 3.15e-14), `x2[19]` (x, 1.85e-14), `q2[19]` (q, 1.83e-14), `x1[10]` (x, 1.72e-14), `m2_1` (m, 1.56e-14).

In milioni la soluzione OPTIMAL ha λ diverso da quello certificato in miliardi: 0.9011455228 nel 2017 (differenza relativa -3.22e-5). Nel 2018 la differenza è -5.1e-13.

## 3. Rimedi

| Esecuzione | Stato | Certificata | Criteri oltre 10⁻⁷ | Rapporto peggiore | λ | Differenza relativa da PP2 | Superata |
|---|---|---|---|---|---|---|---|
| T2.R1.2017.miliardi.L1 | OPTIMAL | false | duale | 1.17 | 0.9011745201 | -2.71e-15 | no |
| T2.R1.2017.milioni.L1 | OPTIMAL | false | primale, duale | 12.8 | 0.8901622779 | -0.0122 | no |
| T2.R1.2018.miliardi.L1 | OPTIMAL | false | gap | 2.84 | 0.8112318971 | -3.31e-14 | no |
| T2.R1.2018.milioni.L1 | OPTIMAL | false | primale, duale, gap | 11.0 | 0.8028009475 | -0.0104 | no |
| T2.R2.2017.miliardi.L1 | OPTIMAL | true | — | 1.44e-7 | 0.9011745201 | -1.61e-14 | sì |
| T2.R2.2017.milioni.L1 | OPTIMAL | true | — | 0.00528 | 0.9011455228 | -3.22e-5 | no |
| T2.R2.2018.miliardi.L1 | OPTIMAL | true | — | 1.55e-8 | 0.8112318971 | -3.05e-14 | sì |
| T2.R2.2018.milioni.L1 | OPTIMAL | true | — | 5.55e-9 | 0.8112318971 | -3.48e-14 | sì |
| T2.R3.2017.miliardi.L1 | OPTIMAL | true | — | 4.44e-9 | 0.9011745201 | -3.1e-14 | sì |
| T2.R3.2017.milioni.L1 | OPTIMAL | true | — | 0.0565 | 0.9011741858 | -3.71e-7 | sì |
| T2.R3.2018.miliardi.L1 | OPTIMAL | true | — | 2.56e-7 | 0.8112318971 | -1.82e-14 | sì |
| T2.R3.2018.milioni.L1 | OPTIMAL | true | — | 0.0687 | 0.8112318971 | -3.09e-14 | sì |

| Rimedio | Accettato | Esecuzioni superate | Rapporto peggiore | Posto |
|---|---|---|---|---|
| R3 | sì | 4 su 4 | 0.0687 | 1 |
| R2 | no | 3 su 4 | 0.00528 | 2 |
| R1 | no | 0 su 4 | 12.8 | 3 |

- **R3** (punto interno ipx con crossover) è l'unico accettato: 4 esecuzioni su 4 certificate, con λ entro 10⁻⁶ relativo da PP2.
- **R2**: 3 esecuzioni su 4. `T2.R2.2017.milioni.L1` è **certificata** ma con λ 0.9011455228, lo stesso valore dell'esecuzione in milioni senza rimedi: la certificazione con le soglie di PP2 non basta a fissare λ entro 10⁻⁶. **Condizione b**: R2 cambia due opzioni insieme (presolve e scala forzata), quindi un suo esito non è attribuibile a una sola delle due.
- **R1** (equilibratura geometrica): nessuna esecuzione certificata; in milioni λ si allontana di oltre l'1% da PP2. Le tolleranze di HiGHS (10⁻⁹) agiscono sul modello trasformato, con fattori di colonna fino a 2⁻²², quindi nel modello come scritto i residui duali possono crescere di altrettanto. **Asimmetria da dichiarare**: per R1, come preregistrato, la certificazione ricalcola le attività delle righe dai valori delle colonne ritrasformati. Per le esecuzioni senza trasformazione usa invece le attività di riga restituite da HiGHS (certify_full).

Rimedio migliore designato dal criterio preregistrato prima della scala estrema: **R3** (`receipts/T2/rimedio_migliore.toml`).

## 4. Scala estrema

| Esecuzione | Modello certificato | Certificata | Primale | Duale | Gap | Complementarità | λ | Differenza relativa da PP2 | Superata |
|---|---|---|---|---|---|---|---|---|---|
| T2.E.2018.miliardi.L1 | unità fisiche (come scritto) | true | 0.0 | 2.05e-12 | 7.77e-16 | 0.0 | 0.8113221898 | 0.000111 | no |
| T2.E.2018.miliardi.L1 | lo stesso punto nel modello in denaro | false | 0.183 | 7.39e-8 | 7.77e-16 | 2.45e-5 | 0.8113221898 | 0.000111 | — |
| T2.E.2018.milioni.L1 | unità fisiche (come scritto) | true | 0.0 | 1.05e-10 | 2.11e-10 | 0.0 | 0.8113219643 | 0.000111 | no |
| T2.E.2018.milioni.L1 | lo stesso punto nel modello in denaro | false | 183.0 | 1.05e-8 | 1.2e-6 | 2.45e-5 | 0.8113219643 | 0.000111 | — |

**Prova a scala estrema non superata.** Con R3 entrambe le esecuzioni sono certificate sul modello in unità fisiche, ma λ differisce da PP2 di 0.000111 relativo. Lo stesso punto, riportato al modello in denaro, viola righe V4, V2 e V1: residuo primale scalato 0.183 (riga `V4|2|AVM|MAC`, 183.0 milioni), massimo nelle unità originali 255.0 milioni. Il residuo primale 0 del modello in unità fisiche viene dalle attività di riga restituite da HiGHS.

**Difetto scoperto in questa fase.** Il modello in unità fisiche ha 40 voci della matrice con valore assoluto ≤ 10⁻⁹ in 30 righe (`data/plan/t2/voci_sotto_small_matrix_value.csv`). HiGHS 1.15.1 tratta come zero le voci ≤ `small_matrix_value` (10⁻⁹, valore predefinito), quindi ha risolto un modello diverso da quello scritto. La certificazione (certify_full, ereditata da PP1 e approvata in T1) calcola il residuo primale dalle attività di riga restituite dal risolutore e non lo vede. Le prime 10 righe violate nel modello in denaro contengono tutte voci ≤ 10⁻⁹: 10 su 10. Nei modelli in denaro, con o senza R1, non ci sono voci ≤ 10⁻⁹ né ≥ 10¹⁵ (`data/plan/t2/voci_matrice.csv`), quindi questo meccanismo non riguarda la diagnosi né i rimedi. Che le attività restituite da HiGHS coincidano con quelle ricalcolate dalle colonne non si può però verificare: i punti completi non sono stati archiviati (non era preregistrato). Il difetto ferma la fase. Nessun rimedio è stato provato: abbassare `small_matrix_value` o ricalcolare le attività non è preregistrato.

| Origine | Unità | Trasformazione | Voci | min | max | Voci ≤ 10⁻⁹ | Righe con voci ≤ 10⁻⁹ |
|---|---|---|---|---|---|---|---|
| 2017 | miliardi | nessuna | 4113 | 2.79e-7 | 527.0 | 0 | 0 |
| 2017 | miliardi | R1 | 4113 | 0.00139 | 1020.0 | 0 | 0 |
| 2017 | milioni | nessuna | 4113 | 2.79e-7 | 3.06e6 | 0 | 0 |
| 2017 | milioni | R1 | 4113 | 0.000897 | 512.0 | 0 | 0 |
| 2018 | miliardi | nessuna | 4113 | 2.69e-7 | 563.0 | 0 | 0 |
| 2018 | miliardi | R1 | 4113 | 0.000989 | 1020.0 | 0 | 0 |
| 2018 | miliardi | unita_fisiche | 4113 | 6.62e-12 | 164000.0 | 40 | 30 |
| 2018 | miliardi | unita_fisiche+R1 | 4113 | 0.000936 | 512.0 | 0 | 0 |
| 2018 | milioni | nessuna | 4113 | 2.69e-7 | 3.2e6 | 0 | 0 |
| 2018 | milioni | R1 | 4113 | 0.0013 | 1020.0 | 0 | 0 |
| 2018 | milioni | unita_fisiche | 4113 | 6.62e-12 | 2.13e9 | 40 | 30 |
| 2018 | milioni | unita_fisiche+R1 | 4113 | 0.000936 | 512.0 | 0 | 0 |

## 5. Indeterminazione (senza soglia)

Differenze del primo anno del piano rispetto a `T2.D.<origine>.miliardi.L1`, la stessa origine senza rimedi in miliardi, che riproduce la centrale certificata di PP2. Valori in milioni di dollari ai prezzi dell'origine; tavola completa in `data/plan/t2/indeterminazione.csv`.

| Esecuzione | Certificata | max \|ΔJ\| | max \|ΔF\| | max \|Δm\| | Δλ |
|---|---|---|---|---|---|
| T2.D.2017.miliardi.L1 | true | 0.0 | 0.0 | 0.0 | 0.0 |
| T2.D.2017.milioni.L1 | false | 3.28 | 62800.0 | 54900.0 | -2.9e-5 |
| T2.D.2018.miliardi.L1 | true | 0.0 | 0.0 | 0.0 | 0.0 |
| T2.D.2018.milioni.L1 | false | 3.35e-7 | 1.79e-6 | 1.39e-6 | -4.14e-13 |
| T2.R1.2017.miliardi.L1 | false | 2.19e-7 | 3.79e-5 | 2.51e-5 | -2.44e-15 |
| T2.R1.2017.milioni.L1 | false | 1750.0 | 155000.0 | 103000.0 | -0.011 |
| T2.R1.2018.miliardi.L1 | false | 3.43e-7 | 1.73e-6 | 1.42e-6 | -2.69e-14 |
| T2.R1.2018.milioni.L1 | false | 592.0 | 188000.0 | 99300.0 | -0.00843 |
| T2.R2.2017.miliardi.L1 | true | 5.25e-9 | 3.8e-5 | 2.52e-5 | -1.45e-14 |
| T2.R2.2017.milioni.L1 | true | 3.28 | 62800.0 | 54900.0 | -2.9e-5 |
| T2.R2.2018.miliardi.L1 | true | 3.45e-7 | 1.73e-6 | 1.43e-6 | -2.48e-14 |
| T2.R2.2018.milioni.L1 | true | 3.48e-7 | 1.73e-6 | 1.43e-6 | -2.82e-14 |
| T2.R3.2017.miliardi.L1 | true | 7.12e-9 | 3.79e-5 | 2.52e-5 | -2.8e-14 |
| T2.R3.2017.milioni.L1 | true | 4.23 | 0.513 | 0.284 | -3.34e-7 |
| T2.R3.2018.miliardi.L1 | true | 3.43e-7 | 1.71e-6 | 1.44e-6 | -1.48e-14 |
| T2.R3.2018.milioni.L1 | true | 3.44e-7 | 1.73e-6 | 1.43e-6 | -2.51e-14 |
| T2.E.2018.miliardi.L1 | true | 154.0 | 423.0 | 75.9 | 9.03e-5 |
| T2.E.2018.milioni.L1 | true | 154.0 | 423.0 | 76.0 | 9.01e-5 |

## 6. Raccomandazione per PP3

Proposta dell'esecutore: le scelte spettano al contratto PP3.

1. **Risolutore**: punto interno ipx con crossover (R3), l'unico rimedio che certifica in entrambe le unità con λ uguale a PP2 entro 10⁻⁶.
2. **Certificazione**: residuo primale ricalcolato dai valori delle colonne (a·x) e non dalle attività di riga del risolutore. In più, prima di ogni risoluzione, il rifiuto di un modello con voci ≤ `small_matrix_value` o ≥ `large_matrix_value` del risolutore.
3. **Archivio**: punto primale e duale completo di ogni esecuzione, per poter ricertificare senza risolvere di nuovo.
4. **Unità**: in miliardi e in milioni, con o senza R1, le voci della matrice restano fra 10⁻⁹ e 10¹⁵, cioè dentro i limiti di HiGHS. Le unità fisiche con fattori fino a 10³ per gruppo portano voci sotto 10⁻⁹ e non vanno usate senza il controllo del punto 2.
5. **Confronto fra unità**: la certificazione con le soglie di PP2 non fissa λ entro 10⁻⁶ (R2 in milioni nel 2017); il confronto di λ fra due scale resta una prova necessaria.

## 7. File

- `data/plan/t2/`: `certificazioni.csv`, `controllo_identita.csv`, `esecuzione.toml`, `esecuzioni.csv`, `fattori.csv`, `indeterminazione.csv`, `prime10.csv`, `rimedio_migliore.csv`, `riproduzione_diagnosi.csv`, `run_commit.txt`, `voci_matrice.csv`, `voci_sotto_small_matrix_value.csv`.
- `receipts/T2/`: `registro_esecuzioni_T2.csv`, `rimedio_migliore.toml`, `arresto_controllo_identita.md`, `manifest_T2.toml`, `impronte_T2.csv`, questa ricevuta.
- `config/t2_autorizzazione.toml`: le righe di approvazione e di conferma del committente, alla lettera, con le condizioni a e b.

In attesa di approvazione del committente. Nessun tag.
