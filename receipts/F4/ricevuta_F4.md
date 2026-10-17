# Ricevuta della fase F4 — screening del 2015 all'origine 2014 (diagnostico)

Contratto S32-PP2, par. 9. **Stato: consegnata, in attesa di approvazione.** Solo diagnostico: nessuna ottimizzazione (0 risoluzioni), nessun effetto su parametri, limiti o schede, nessun esito classificato (solo il LP classifica, par. 8).  
Costruita il 2026-10-17T10:04:31 UTC · commit `90f3a5b83f96`.

## Confronto

Produzione richiesta nel 2015 dalla previsione piena (λ = 1, R0 all'origine 2014, ai prezzi del 2014) contro ū · C di dicembre 2014 (raccordo L-03) sugli 11 settori con capacità. Domanda f = ĉ(2015) + f^exo(2014) + Σ_j (m_j + π_j d_j κ_j) C_j: tutta la capacità attiva con manutenzione piena e reintegro dell'ammortamento, come nei requisiti terminali. Due letture, come nella F4 di S32-PP1:

- **a** — struttura d'importazione dell'anno d'origine: x = (I − D·Bᵈ)⁻¹·D·(1 − s)·f;
- **b** — importazioni al tetto per quota s̄* su ogni impiego: x = (I − D·diag(1 − s̄*)·B)⁻¹·D·diag(1 − s̄*)·f, limite inferiore diagnostico senza B^est, V7 ed espansione.

| # | S32 | ū | ū·C dic. 2014 | x 2014 / ū·C | x richiesta (a) | (a) / ū·C | esito (a) | x richiesta (b) | (b) / ū·C | esito (b) |
|---|---|---|---|---|---|---|---|---|---|---|
| 1 | MIN | 0,918 | 803.932 | 0,905 | 616.122 | 0,766 | entro | 568.827 | 0,708 | entro |
| 2 | MET | 0,893 | 318.439 | 0,832 | 245.513 | 0,771 | entro | 246.247 | 0,773 | entro |
| 3 | FAB | 0,903 | 383.217 | 0,938 | 348.867 | 0,91 | entro | 348.439 | 0,909 | entro |
| 4 | MAC | 0,862 | 439.938 | 0,934 | 377.956 | 0,859 | entro | 401.252 | 0,912 | entro |
| 5 | ELC | 0,843 | 409.591 | 0,849 | 339.801 | 0,83 | entro | 344.661 | 0,841 | entro |
| 6 | ELT | 0,883 | 139.774 | 0,912 | 116.909 | 0,836 | entro | 125.455 | 0,898 | entro |
| 7 | MOT | 0,84 | 647.570 | 0,924 | 596.563 | 0,921 | entro | 593.266 | 0,916 | entro |
| 8 | OTR | 0,844 | 322.042 | 0,996 | 299.347 | 0,93 | entro | 311.704 | 0,968 | entro |
| 9 | NMM | 0,847 | 149.603 | 0,758 | 110.779 | 0,74 | entro | 108.702 | 0,727 | entro |
| 10 | CHE | 0,813 | 925.735 | 0,895 | 827.698 | 0,894 | entro | 788.228 | 0,851 | entro |
| 11 | PLR | 0,885 | 249.373 | 0,928 | 234.606 | 0,941 | entro | 227.119 | 0,911 | entro |

Superamenti: lettura a 0 su 11; lettura b 0 su 11.

## Aggregati

| Voce | Valore | Unità |
|---|---|---|
| `ore_richieste_lettura_a` | 265.275 | milioni di ore |
| `H_2015_origine_2014` | 277.007 | milioni di ore; ramo persistence |
| `rapporto_H_su_ore_lettura_a` | 1,0442 |  |
| `ore_richieste_lettura_b` | 262.752 | milioni di ore |
| `rapporto_H_su_ore_lettura_b` | 1,0543 |  |
| `H52_2015_diagnostico` | 312.967 | milioni di ore |
| `ore_implicite_2014_ell_x` | 265.969 | milioni di ore (x dell'origine 2014) |
| `importazioni_lettura_a` | 2.510.898 | milioni di $ 2014 |
| `B_est_origine_2014` | 2.440.089 | milioni di $ 2014 |
| `importazioni_lettura_a_meno_B_est` | 70.809 | milioni di $ 2014 |
| `prodotti_lettura_a_sopra_sbar_star` | 11 | FAB;MAC;ELC;ELT;OTR;ITS;ENG;EHS;AER;OTHR;GOV |
| `rapporto_massimo_quota_a_su_sbar_star` | 1,5643 | OTHR |
| `importazioni_lettura_b` | 2.694.838 | milioni di $ 2014 |
| `importazioni_lettura_b_meno_B_est` | 254.749 | milioni di $ 2014 |
| `produzione_totale_lettura_a` | 31.537.969 | milioni di $ 2014 |
| `produzione_totale_lettura_b` | 31.162.221 | milioni di $ 2014 |
| `produzione_totale_origine_2014` | 31.784.622 | milioni di $ 2014 |
| `consumo_previsto_2015` | 14.647.387 | milioni di $ 2014 |
| `f_exo_2014` | 5.302.643 | milioni di $ 2014 |
| `residuo_massimo_sistema_lettura_a` | 0,0 | milioni di $ |
| `residuo_massimo_sistema_lettura_b` | 0,0 | milioni di $ |

## Lettura

- **Ore**: con la lettura a il piano pieno del 2015 richiede 265.275 milioni di ore contro H = 277.007 (rapporto H / ore 1,0442); H del 2015 è la persistenza del 2014 (4 osservazioni, par. 3), il limite già segnalato nell'approvazione della F2 per V7 nelle prime finestre.
- **Importazioni**: la lettura a implica 2.510.898 milioni contro B^est = 2.440.089 (differenza 70.809); prodotti con quota implicita sopra s̄*: 11 (FAB, MAC, ELC, ELT, OTR, ITS, ENG, EHS, AER, OTHR, GOV), con rapporto massimo quota / s̄* = 1,5643 (OTHR). Ordine dei rapporti in `screening_2015_products.csv`. La lettura a applica la quota s a tutta la domanda finale e le quote di cella dell'origine agli impieghi intermedi, con manutenzione e reintegro su tutta la capacità: quando la composizione della domanda differisce da quella del 2014 la quota implicita non riproduce quella osservata. Lo screening non scompone la differenza. Nel LP V8 limita queste importazioni: produzione interna o λ devono compensare.
- Un superamento segnala che λ = 1 è probabilmente insostenibile per quel settore; non lo dimostra, perché il LP può importare entro i tetti, usare la capacità con un utilizzo fino a ū e scegliere J. Un valore entro ū·C non garantisce λ = 1, perché ore e importazioni sono vincoli congiunti.

Limiti dichiarati: la produzione è una media annua contro la capacità d'apertura di dicembre 2014; la domanda considera tutta la capacità attiva (nessuna capacità ferma); lo screening non vede la finestra di 2 anni né il terminale V6.

## File

`data/plan/f4/`: `screening_2015_capacity.csv`, `screening_2015_aggregates.csv`, `screening_2015_products.csv`, `provenance.csv`.  
`receipts/F4/`: `manifest_F4.toml`, `impronte_F4.csv`, `registro_esecuzione_F4.json`, questa ricevuta.

In attesa di approvazione del committente. Nessuna ottimizzazione eseguita.
