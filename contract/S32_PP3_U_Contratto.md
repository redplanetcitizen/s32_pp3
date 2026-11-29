# Proposta S32-PP3-U — curva di λ rispetto all'utilizzo della capacità nei servizi

Bozza del 29/11/2026 · da sottoporre al committente · **non autorizza alcuna esecuzione**.

Il contratto S32-PP3 è chiuso (tag `s32-pp3-F6`). Una nuova esecuzione richiede un emendamento approvato o un nuovo contratto (§12 del contratto PP3): questa bozza è la proposta di quel contratto. Linea separata: nessun risultato si attribuisce a S32-PP3, e viceversa. Repository proposto: `motore_piano\s32_pp3_u`, a partire da `s32-pp3-F6` (`ef89bf8`); `s32_pp3` resta in sola lettura.

## 1. Domanda

Questione aperta 1 del rapporto PP3: quale utilizzo della capacità nei servizi è plausibile fra u = 1 (C2) e l'utilizzo dell'industria totale (C3)? Questa proposta **non risponde a quale u sia plausibile**: misura quanto λ dipende da u, cioè quanto serve saperlo. La misura esterna dell'utilizzo nei servizi è una scheda distinta (§7).

## 2. Parametrizzazione

Nel codice attuale (`src/pp3_f2.jl`, riga 123) per i 20 gruppi di J° la capacità d'apertura e la capacità in servizio sono C^rif = (x_τ/u_τ)·Kq(fine τ)/Kq(fine τ−1) e x_τ/u_τ, con u_τ = 1 (prudente) oppure u_τ = media annua di G.17 B50001 / 100 (ampia, varia con l'origine τ). UTL usa la propria serie G.17 e resta fuori.

Si introduce un parametro s ∈ [0, 1]:

u_τ(s) = 1 − s · (1 − u^G17_τ)

- s = 0 coincide con C2, s = 1 con C3, per costruzione e per ogni origine.
- s è la frazione del margine di capacità dell'industria totale attribuita ai 20 gruppi.
- u è uniforme fra i 20 gruppi: limite dichiarato (come PP3-07).
- s > 1 non si esegue: in C3 λ = 1 a ogni origine e il minimo è già raggiunto.

Griglia: s ∈ {0, 0,1, …, 1} (11 valori).

## 3. Cosa cambia nel codice

Tutto il resto è identico a C2 e C3: W = 2, coppie centrali, insieme f^exo C2/C3, L3 lessicografico a cinque round, risolutore R3, soglie e certificazione di PP3.

- `src/pp3_f2.jl`: `u_of(v, y)` generalizzata a s (riga 123); le varianti diventano un elenco di valori di s (`config/pp3/f2.toml`, sezione `[variants]`).
- `src/pp3_f2.jl` riga 297: `v = setname == "C2" ? "prudente" : "ampia"` va sostituita con la variante di s della configurazione.
- (κ, d), capacità d'apertura, capacità di riferimento, terminale G_k si ricalcolano per ogni s: la variazione di u agisce insieme su tutti e quattro.
- Tutti i punti di accesso a "prudente" e "ampia" in `pp3_f3`, `pp3_f6` e nell'evaluatore vanno cercati ed elencati prima di modificare.

## 4. Prove e esecuzioni

**Prova ponte** (prima di ogni altra esecuzione): s = 0 e s = 1 devono riprodurre λ e L2 di C2 e C3 (tavole F6) entro 10⁻⁶ relativo, e le tavole F2 devono coincidere entro 10⁻¹². Se fallisce, si ferma.

Esecuzioni: catena completa per ogni s (5 origini × fino a 8 risoluzioni = 40; la capacità trasferita dipende dal piano lessicografico intero, quindi non basta L1).
- 11 valori × 40 = **440 risoluzioni al massimo**, un tentativo ciascuna; round non usati non si riallocano.

## 5. Uscite

- λ per (s, origine), con certificazione.
- Riga limitante di L1 e S_i per ogni s: da quale s ITS smette di limitare e quale vincolo lo sostituisce.
- Per ogni origine, l'**intervallo di griglia** [s_k, s_{k+1}] in cui λ raggiunge 1 entro 10⁻⁶. Nessuna interpolazione fra i punti.
- Produzione pianificata / osservata e capacità di J° / riferimento F2, come in PP3.

Letture preregistrate:
- la curva descrive la sensibilità a u, non stabilisce quale u sia plausibile;
- la monotonia di λ in s non è assunta: (κ, d), capacità e terminale cambiano insieme e la catena propaga; se λ non è monotona si registra come esito;
- nessun parametro cambia dopo gli esiti; una catena interrotta rende non valutabili per dipendenza le origini a valle.

## 6. Fasi (approvazione scritta del committente per ciascuna)

| Fase | Contenuto |
|---|---|
| U0 | Approvazione di questa proposta come contratto |
| U1 | Codice e prove senza solve sui dati reali: identità F2 a s = 0 e s = 1, inventario dei punti di accesso a "prudente"/"ampia" |
| U2 | Preregistrazione TOML (griglia, esecuzioni, impronte) e autorizzazione |
| U3 | Prova ponte, catene, rapporto con il grafico di λ(s) |

## 7. Fuori perimetro

- La misura esterna dell'utilizzo nei servizi: scheda distinta, fonte da individuare (non è stata verificata l'esistenza di una serie).
- Utilizzo per gruppo, W = 1, d^F = d/2, pilota in unità fisiche.
- Shock e tempi di risposta (tesi di adattamento).

## 8. Limiti ereditati

PP3-01…08 del contratto PP3, in particolare PP3-07; L3 sempre troncato al quinto round; IPX senza certificato di Farkas; il confronto fra unità del 2017 non valutabile in PP3.
