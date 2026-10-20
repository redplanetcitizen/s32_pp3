# Contratto tecnico S32-PP3-T — certificazione, prova di scala, pacchetto dati esteso

20/10/2026. Committente: Francesco Murano. Esecutore: Code.

## 1. Oggetto

Due lavori preparatori a qualunque versione di S32-PP3. Nessuna scelta economica del futuro contratto PP3 è presa qui.

- **A. Certificazione e prova di scala.** Ogni esecuzione deve lasciare i propri residui. Si spiega perché in S32-PP2 la prova di scala non è passata e si verificano rimedi preregistrati.
- **B. Pacchetto dati esteso.** Serie storiche che servono alle decisioni di PP3, senza applicarle:
  - capitale e capacità per tutti i gruppi;
  - componenti di f^exo;
  - ore per settore;
  - importazioni.

Esclusi: nuove configurazioni del piano, nuovi parametri economici, regole di previsione di f^exo, nuovi vincoli di capacità. Sono decisioni del contratto PP3.

## 2. Repository e regole

- **Repository nuovo:** `motore_piano\s32_pp3`, creato da una copia di `s32_pp2` al tag `s32-pp2-F6` (`9505ebf`). La ricevuta registra commit d'origine e impronte del codice copiato.
- **`s32_pp2` resta chiuso:** si legge soltanto, nessun commit.
- **Riuso dei dati della verifica preliminare:** i dati di `s32_pp3_preliminari` (commit `71d43f6`) si possono riusare dopo averne verificato le impronte.
- **Fasi:** una alla volta. Nessuna inizia senza una riga di approvazione scritta dal committente. Ogni fase chiusa ha un commit con tag annotato `s32-pp3-T<n>`.
- **Divieti:** nessun parametro, tolleranza o rimedio si sceglie o si cambia guardando i risultati. Un difetto scoperto durante una fase la ferma.
- **Lingua e terminologia:** documentazione in italiano, codice in inglese. Si scrive «quota non sostenuta» e «scarto dal consumo previsto», mai «razionamento».

## 3. Fase T1 — Certificazione completa (nessuna ottimizzazione su dati reali)

1. La certificazione di ogni ottimizzazione scrive in una tavola persistente:
   - stato del solutore;
   - valore dell'obiettivo;
   - residuo primale e duale, scalati e nelle unità originali;
   - gap relativo e complementarità;
   - i nomi della riga e della colonna con il residuo massimo;
   - le scale di riga e di colonna usate e le opzioni del solutore.
2. Si scrive anche quando la certificazione fallisce: è il difetto di PP2 da correggere.
3. Prove sull'economia giocattolo della F3 (al più 20 ottimizzazioni):
   - le tavole si scrivono per esiti certificati e non certificati;
   - con le soglie di PP2 il giocattolo dà gli stessi esiti.

Consegna: ricevuta T1, test, tag `s32-pp3-T1`.

## 4. Fase T2 — Diagnosi della prova di scala e rimedi preregistrati

**Istanze:** centrale di S32-PP2, origini 2017 e 2018, livello L1, input di PP2 invariati.

**Preregistrazione**, prima della prima ottimizzazione e con impronta SHA-256 comunicata al committente:
- l'elenco delle esecuzioni;
- al più tre rimedi, per esempio:
  - equilibratura di righe e colonne con media geometrica;
  - opzioni di scala e di presolve di HiGHS;
  - metodo a punto interno con crossover invece del simplesso;
- i criteri di accettazione.

**Esecuzioni** (budget 18, limite di 60 secondi ciascuna, un tentativo, nessun rilancio):

| Blocco | Contenuto | Ottimizzazioni |
|---|---|---|
| Diagnosi | 2 origini × {miliardi, milioni}, senza rimedi | 4 |
| Rimedi | 3 rimedi × 2 origini × {miliardi, milioni} | 12 |
| Scala estrema | 1 origine, righe e colonne riscalate con fattori fissi fra 10⁻³ e 10³, come simulazione di unità fisiche, con il rimedio migliore dichiarato prima | 2 |

**Criterio di accettazione di un rimedio:**
- entrambe le unità sono certificate con le soglie di PP2;
- λ coincide con il valore certificato di PP2 entro 10⁻⁶ relativo.

Le differenze di J, F e importazioni per settore nel primo anno si pubblicano senza soglia, come misura dell'indeterminazione. Un rimedio non preregistrato non si prova.

Consegna: ricevuta T2. Contiene quale criterio ha fatto fallire la prova in PP2 e in quali righe, l'esito di ogni rimedio e la raccomandazione per PP3. Tag `s32-pp3-T2`.

## 5. Fase T3 — Pacchetto dati esteso (nessuna ottimizzazione)

Si usano dati pubblicati archiviati, con manifest e impronte, anni 1997–2018. I dati 2019 si usano solo nell'area osservata, per il valutatore. Ogni dato mancante apre una scheda e non diventa zero.

1. **Fixed Assets per i 32 gruppi:**
   - stock netto (indice di quantità e costo corrente), investimento e ammortamento;
   - E, S e N separati, con E+S come aggregato di riferimento;
   - mappatura di `s32_pp3_preliminari`, con controllo dell'aggregazione Fisher sulla tavola 3.2ESI.
2. **G.17:** capacità, produzione e utilizzo di UTL; utilizzo dell'industria totale.
3. **Componenti di f^exo** per prodotto e anno, dalle tavole Use Summary annuali:
   - scorte (F030), esportazioni (F040), investimento pubblico, abitativo, dei settori non coperti, IPP;
   - valori nominali e ai prezzi dell'anno con i deflatori di F1.
   - Controllo: per le origini 2014–2018 devono coincidere con il registro F2 di PP2.
4. **Ore per settore S32**, con la stessa fonte e la stessa regola di F2.
5. **Importazioni** totali e per prodotto, e quote d'importazione.
6. **Tavole solo descrittive:** media, deviazione standard e numero di inversioni di segno della variazione delle scorte per prodotto; crescita annua massima delle ore per settore. Nessuna regola si sceglie in questa fase.

Consegna: ricevuta T3, manifest, schede aperte, tag `s32-pp3-T3`.

## 6. Chiusura

Rapporto finale breve in tre parti:
- che cosa è stato corretto nella certificazione;
- perché la prova di scala falliva e quale rimedio funziona;
- quali dati sono pronti e quali schede restano aperte.

Il contratto si chiude con l'approvazione del committente. Il contratto PP3 completo si scrive dopo, e usa questi risultati come input approvati.
