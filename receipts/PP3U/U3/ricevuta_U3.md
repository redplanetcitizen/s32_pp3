# Ricevuta della fase U3 — prova ponte, catene, rapporto (linea S32-PP3-U)

**Stato: consegnata, in attesa di approvazione; nessun tag.** Esecuzione dal commit `70d71a3` con `run_pp3u_u3` (codice sigillato in U2, invariato), dopo i controlli senza risoluzioni (guardiano superato, riferimenti F6 letti, istanze reali assemblate entro i limiti). Tag `s32-pp3-F6` e `main` verificati invariati prima dell'autorizzazione.

- Risoluzioni: **370** su 440 (registro `receipts/PP3U/U3/registro_esecuzioni_U3.csv`, scritto prima e dopo ogni risoluzione); livelli certificati 367; prova ponte superata; tre catene interrotte (sezione 2 del rapporto); nessuna ripetizione, nessuna riallocazione, nessun errore del codice (`errori.csv` vuota).
- Inizio e fine delle risoluzioni (UTC): 2026-11-29T11:52:57.921 – fine 2026-11-29T11:54:09.002
- Uscite: tavole preregistrate in `data/pp3u/u3/` (con l'archivio per esito dei modelli), rapporto `rapporto/rapporto_S32_PP3_U.md` con il grafico `rapporto/grafici/lambda_s_U3.svg` (tutti i valori di s e tutte le origini), manifest `receipts/PP3U/U3/manifest_U3.toml`.
- Rapporto e grafico sono scritti da `receipts/PP3U/U3/strumenti/` (Python, fuori dal codice sigillato), che legge solo le tavole preregistrate e non aggiunge misure.
- Condizioni dell'approvazione U1b: (1) derivazione del valutatore dichiarata nel rapporto (sezione 8); (3) tavola del valutatore senza livelli osservati, spinta così; (4) grafico senza selezione.

## Push della fase

- n. 23, `refs/heads/s32-pp3-u`, 70d71a3c4b05ea92dd8a13a1f67087bd886abde0: riuscito (avanzamento rapido 814b494..70d71a3): autorizzazione approvata, prima dell'esecuzione
- n. 24, `refs/heads/s32-pp3-u`, 30673b7: riuscito (avanzamento rapido 70d71a3..30673b7): tavole, archivio, registro e log della U3; nessuna colonna di livelli osservati
- n. 25, `refs/heads/s32-pp3-u`, commit che contiene questa riga (rapporto, grafico, ricevuta e manifest della U3; figlio di 30673b7): esito confermato nel commit successivo della linea U
