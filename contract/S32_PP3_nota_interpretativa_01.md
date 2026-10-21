# Contratto S32-PP3 — Nota interpretativa n. 1

21/10/2026 · Francesco Murano (committente)

Contratto: `contract/S32_PP3_Contratto.md`, SHA-256 `1a2a8f93fc939027fba1061eacb1e90a5e7f0f359a6585fcd654fb454a09f9e6`, approvato il 21/10/2026 e registrato nel commit `90504d5`.

La nota precisa il contratto e non lo modifica: non cambia parametri, regole, configurazioni, budget o fasi. Nasce da una revisione esterna della v4. Le osservazioni respinte non sono riportate.

## 1. Stato del contratto

Il testo registrato è il contratto operativo. La dicitura «Bozza, versione 4» e la frase sull'approvazione futura al §0 descrivono lo stato al momento della redazione. Non sospendono il contratto, che è approvato e operativo dal 21/10/2026.

## 2. L3 e L4 (§5) — da applicare in F3

1. **Duale.** Il criterio per fissare una riga usa il valore assoluto: |yᵢ| / max_h |y_h| > 10⁻⁹, con il massimo sulle righe libere del round. Se il massimo è zero, nessuna riga si fissa e il L3 si ferma (regola già prevista), con esito registrato `dual_identification_failed`.
2. **Pesi del L4.** Si rinormalizzano sulle famiglie che hanno ancora righe libere.
3. **Nome.** Nei rapporti il metodo si chiama «max-min lessicografico troncato a cinque round».

## 3. Domini dei parametri (§3) — da applicare in F2

Prima della costruzione dei modelli, ogni parametro stimato deve stare nel proprio dominio:
- κ > 0 e finito;
- 0 ≤ d < 1;
- π ≥ 0, con somma 1 entro 10⁻⁹ per ogni gruppo;
- fattori di prezzo di Fisher > 0;
- capacità d'apertura e di riferimento > 0.

Una violazione rende il parametro «non stimabile» e apre la scheda P3 del §10.

## 4. Archivio degli esiti (§8, requisito 3) — da applicare in F3

Si archivia ciò che l'esito produce, e i campi mancanti si segnano come tali:
- modello rifiutato dal controllo del requisito 2: inventario delle voci fuori limite e ragione del rifiuto;
- ottimo: punto primale e duale completo;
- inammissibile: raggio di Farkas, se restituito;
- altri esiti: ciò che il risolutore restituisce.

## 5. Chiusura terminale di J° (§4.1) — da applicare in F3

La ricevuta F3 scrive la formula completa di x̂ (parte fissa e parte proporzionale a λ) per J°. La formula comprende l'investimento esogeno di GOV e HSG, la manutenzione dentro B, il nuovo f^exo e la dinamica senza capacità ferma. La F3 la verifica con prove d'identità.

## 6. Valutatore (§8) — da applicare in F3

1. L'investimento pianificato e osservato si confronta ai prezzi 2017, per gruppo e anno applicato, come rapporto e come differenza.
2. Fra la catena propria di C0 e la catena centrale di PP2 si confrontano, per settore e origine, la capacità trasferita, l'investimento e le importazioni. Il confronto si fa con le tavole esistenti, senza risoluzioni.

## 7. Formulazioni nel rapporto finale

- C0 è «PP2 con il nuovo risolutore», non «PP2 riprodotta».
- f^exo fermo e L3 sono «candidati a spiegare» il taglio del 2018–2019. C0 → C1 ne misura solo l'effetto congiunto.
- C2 e C3 sono «due scenari estremi di misura». Le inversioni fra C2 e C3, per origine o per settore, si registrano.
- Il pilota (b) è uno «scenario di valutazione a prezzi differenziati», non un cambio di unità. La differenza da (r) non ha una lettura causale.
