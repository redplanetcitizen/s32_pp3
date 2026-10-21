# Prova dell'esecutore della F6 sul giocattolo — interruzione (21/10/2026)

**Stato: interrotta, in attesa della decisione del committente.** Nessun dato reale; l'autorizzazione della F6 resta `approvata = false`; la preregistrazione sigillata non è cambiata (`64f5757d26bdc52ca96f86c2b73d97b7414af66460225f2576fb6a8831dc74c7`).

- Esecuzione dal commit `987d310` (`julia --project=. test/prova_f6_giocattolo.jl`), una volta.
- Si è fermata nel pilota, per un difetto del **codice della prova**, non dell'esecutore: la sostituzione di `pilot_instance` per il repository giocattolo (`test/prova_f6_giocattolo.jl`) è ambigua con il metodo di `src/pp3_pilot.jl`, che tipizza `inst2::PP3Instance` (`MethodError ... is ambiguous`, in `log_interruzione_prova.txt`). L'errore è avvenuto prima di costruire il primo modello del pilota.
- **Registro perso.** Il repository giocattolo stava in una cartella temporanea (`mktempdir`), che Julia cancella alla fine del processo: il registro delle risoluzioni, le tavole e l'archivio di questa esecuzione non esistono più. Non li ricostruisco.
- **Risoluzioni consumate, dal percorso dell'esecutore** (non dal registro): il pilota parte solo se la catena C2 è completa all'origine 2, quindi prima dell'interruzione sono state eseguite la prova ponte superata (4), la catena C2 completa alle due origini (da 6 a 16; 8 secondo le soluzioni a mano), il rifiuto di TR (1), il L1 di TB (1) e il confronto fra unità (1): **da 13 a 23, 15 secondo le soluzioni a mano**. Il residuo del budget di 31 è quindi fra 8 e 18 (16 secondo le soluzioni a mano); una nuova esecuzione completa ne richiede 30.
- I risultati di queste risoluzioni non sono stati confrontati né registrati.
