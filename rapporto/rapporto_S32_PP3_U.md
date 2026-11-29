# Rapporto S32-PP3-U — curva di λ rispetto all'utilizzo della capacità nei servizi

**Stato: in attesa di approvazione del committente.** Linea separata da S32-PP3: nessun risultato si attribuisce a PP3, e viceversa. Esecuzione U3 del 29/11/2026 dal commit `70d71a3`, autorizzata dal committente (`receipts/PP3U/U3/autorizzazione_U3.toml`), con la preregistrazione sigillata in U2 (`config/pp3u/u2_preregistrazione.toml`) e le sue 130 impronte verificate all'avvio. Nessun parametro è cambiato dopo gli esiti.

## 1. Domanda e lettura

La proposta non dice quale utilizzo della capacità nei servizi sia plausibile: misura **quanto λ dipende da u**. Per i 20 gruppi di J° (UTL esclusa) u_τ(s) = 1 − s·(1 − u^G17_τ): s = 0 è C2 (u = 1), s = 1 è C3 (utilizzo dell'industria totale); s è la frazione del margine di capacità dell'industria totale attribuita ai 20 gruppi, uniforme fra di essi. Letture preregistrate (par. 5): la curva descrive la sensibilità a u, non stabilisce quale u sia plausibile; la monotonia di λ in s non è assunta; nessun parametro cambia dopo gli esiti; una catena interrotta rende non valutabili per dipendenza le origini a valle.

## 2. Esecuzione

- **370 risoluzioni su un massimo di 440**, un tentativo ciascuna, nessuna ripetuta né riallocata; 367 livelli certificati, 3 non certificati. Stato delle 440 esecuzioni pianificate: INFEASIBLE 2, OPTIMAL 368, non_valutabile_per_dipendenza 70.
- Piattaforma: Ubuntu 24.04, Julia 1.12.7, HiGHS_jll 1.15.1+3 (dichiarata in U2); PP3 era stata eseguita su Windows.
- Catene interrotte da un livello successivo al L1 non certificato (il L1, cioè λ, è certificato a quell'origine; le origini successive della catena sono non valutabili per dipendenza):
  - `U_s0.2.2015.L3r5`: esito «inammissibile» (stato INFEASIBLE); residuo primale scalato 5,41e-10, duale scalato 3,64e-06, gap relativo 7,47e-03. IPX non restituisce il certificato di Farkas (limite ereditato): l'esito resta non certificato.
  - `U_s0.4.2014.L3r1`: esito «ottimo» (stato OPTIMAL); residuo primale scalato 2,32e-11, duale scalato 1,65e-07, gap relativo 5,13e-16. Il residuo duale scalato supera la soglia di 1e-7: livello non certificato.
  - `U_s0.6.2017.L4`: esito «inammissibile» (stato INFEASIBLE); residuo primale scalato 3,27e-10, duale scalato 8,35e-07, gap relativo 2,01e-01. IPX non restituisce il certificato di Farkas (limite ereditato): l'esito resta non certificato.

## 3. Prova ponte (anche prova di piattaforma)

s = 0 contro C2 e s = 1 contro C3 delle tavole F6, λ e L2 entro 10⁻⁶ relativo, a ogni origine:

| s | Rif. | Origine | λ U3 | λ F6 | Scarto λ | L2 U3 | L2 F6 | Scarto L2 | Certificati U3 / F6 | Esito |
|---|---|---|---|---|---|---|---|---|---|---|
| 0 | C2 | 2014 | 0,983598 | 0,983598 | 0 | 55,1532 | 55,1532 | 0 | true / true | superata |
| 0 | C2 | 2015 | 0,926927 | 0,926927 | 7,42e-10 | 52,3685 | 52,3685 | 9,03e-10 | true / true | superata |
| 0 | C2 | 2016 | 0,850526 | 0,850526 | 8,27e-10 | 47,6793 | 47,6793 | 5,34e-10 | true / true | superata |
| 0 | C2 | 2017 | 0,772049 | 0,772049 | 8,97e-10 | 43,3368 | 43,3368 | 1,06e-09 | true / true | superata |
| 0 | C2 | 2018 | 0,717167 | 0,717167 | 9,68e-10 | 40,2671 | 40,2671 | 7,17e-10 | true / true | superata |
| 1 | C3 | 2014 | 1,000000 | 1,000000 | 0 | 56,0000 | 56,0000 | 0 | true / true | superata |
| 1 | C3 | 2015 | 1,000000 | 1,000000 | 0 | 56,0000 | 56,0000 | 0 | true / true | superata |
| 1 | C3 | 2016 | 1,000000 | 1,000000 | 0 | 56,0000 | 56,0000 | 0 | true / true | superata |
| 1 | C3 | 2017 | 1,000000 | 1,000000 | 0 | 56,0000 | 56,0000 | 0 | true / true | superata |
| 1 | C3 | 2018 | 1,000000 | 1,000000 | 0 | 56,0000 | 56,0000 | 0 | true / true | superata |

**Superata** a tutte le 10 coppie. Scarto massimo 9,68e-10 su λ e 1,06e-09 su L2: la piattaforma Linux riproduce la F6 entro la tolleranza. Nessun esito certificato in F6 è non certificato nelle catene di ponte.

## 4. λ per s e origine

![λ in funzione di s](grafici/lambda_s_U3.svg)

Tutti i valori di s e tutte le origini, senza selezione. «—»: λ non disponibile (origine non valutabile per dipendenza). Un asterisco segnalerebbe una λ non certificata: non ce ne sono.

| s | 2014 | 2015 | 2016 | 2017 | 2018 |
|---|---|---|---|---|---|
| 0,0 | 0,983598 | 0,926927 | 0,850526 | 0,772049 | 0,717167 |
| 0,1 | 1,000000 | 0,957893 | 0,881051 | 0,801239 | 0,744778 |
| 0,2 | 1,000000 | 0,992397 | — | — | — |
| 0,3 | 1,000000 | 1,000000 | 0,962990 | 0,877699 | 0,816504 |
| 0,4 | 1,000000 | — | — | — | — |
| 0,5 | 1,000000 | 1,000000 | 1,000000 | 0,934630 | 0,870126 |
| 0,6 | 1,000000 | 1,000000 | 1,000000 | 0,960359 | — |
| 0,7 | 1,000000 | 1,000000 | 1,000000 | 0,986982 | 0,918963 |
| 0,8 | 1,000000 | 1,000000 | 1,000000 | 1,000000 | 0,979747 |
| 0,9 | 1,000000 | 1,000000 | 1,000000 | 1,000000 | 1,000000 |
| 1,0 | 1,000000 | 1,000000 | 1,000000 | 1,000000 | 1,000000 |

## 5. Intervallo di griglia in cui λ raggiunge 1 (entro 10⁻⁶, senza interpolazione)

- **2014**: [0; 0,1] intervallo.
- **2015**: [0,2; 0,3] intervallo; [0,3; 0,4] non_determinabile; [0,4; 0,5] non_determinabile.
- **2016**: [0,1; 0,2] non_determinabile; [0,2; 0,3] non_determinabile; [0,3; 0,4] non_determinabile; [0,4; 0,5] non_determinabile.
- **2017**: [0,1; 0,2] non_determinabile; [0,2; 0,3] non_determinabile; [0,3; 0,4] non_determinabile; [0,4; 0,5] non_determinabile; [0,7; 0,8] intervallo.
- **2018**: [0,1; 0,2] non_determinabile; [0,2; 0,3] non_determinabile; [0,3; 0,4] non_determinabile; [0,4; 0,5] non_determinabile; [0,5; 0,6] non_determinabile; [0,6; 0,7] non_determinabile; [0,8; 0,9] intervallo.

Dove la tavola dà «non_determinabile», un valore adiacente della griglia manca per un'interruzione di catena: la regola preregistrata non assegna l'intervallo e non interpola. Fatti della tavola del par. 4, senza altra lettura: nel 2016 λ(0,3) < 1, λ(0,4) manca, λ(0,5) = 1.

## 6. Monotonia (registrata, non assunta)

- 2014: 11 valori; non decrescente = true; diminuzioni 0.
- 2015: 10 valori; non decrescente = true; diminuzioni 0; 1 valori mancanti.
- 2016: 9 valori; non decrescente = true; diminuzioni 0; 2 valori mancanti.
- 2017: 9 valori; non decrescente = true; diminuzioni 0; 2 valori mancanti.
- 2018: 8 valori; non decrescente = true; diminuzioni 0; 3 valori mancanti.

## 7. Riga limitante del L1 e S_i

Prima riga di classe «limitante» dell'attribuzione del L1 (|S| decrescente; etichetta anno\|gruppo). Le S di tutte le righe, per ogni s e origine, sono in `data/pp3u/u3/attribuzione.csv`.

| s | 2014 | 2015 | 2016 | 2017 | 2018 |
|---|---|---|---|---|---|
| 0,0 | V3o 1\|OTHR (S = 0,967) | V3o 1\|CONR (S = 0,426) | V3o 1\|ITS (S = 1,189) | V3o 1\|ITS (S = 1,189) | V3o 1\|ITS (S = 1,016) |
| 0,1 | nessuna | V3o 1\|CONR (S = 0,427) | V3o 1\|ITS (S = 1,178) | V3o 1\|ITS (S = 1,186) | V3o 1\|ITS (S = 1,033) |
| 0,2 | nessuna | V3o 1\|CONR (S = 0,432) | — | — | — |
| 0,3 | nessuna | nessuna | V3o 1\|ITS (S = 1,170) | V3o 1\|IMM (S = 0,855) | V3o 1\|ITS (S = 1,050) |
| 0,4 | nessuna | — | — | — | — |
| 0,5 | nessuna | nessuna | nessuna | V3o 1\|IMM (S = 0,907) | V3o 1\|ITS (S = 1,017) |
| 0,6 | nessuna | nessuna | nessuna | V3o 1\|IMM (S = 0,904) | — |
| 0,7 | nessuna | nessuna | nessuna | V3o 1\|IMM (S = 0,911) | V3o 1\|ITS (S = 1,008) |
| 0,8 | nessuna | nessuna | nessuna | nessuna | V3o 1\|INF (S = 1,039) |
| 0,9 | nessuna | nessuna | nessuna | nessuna | nessuna |
| 1,0 | nessuna | nessuna | nessuna | nessuna | nessuna |

Cambi della riga limitante fra valori adiacenti della griglia (`cambio_riga.csv`):

- **2014**: 0 → 0,1: V3o|1|OTHR → nessuna.
- **2015**: 0,2 → 0,3: V3o|1|CONR → nessuna; 0,3 → 0,4: nessuna → non_determinabile; 0,4 → 0,5: non_determinabile → nessuna.
- **2016**: 0,1 → 0,2: V3o|1|ITS → non_determinabile; 0,2 → 0,3: non_determinabile → V3o|1|ITS; 0,3 → 0,4: V3o|1|ITS → non_determinabile; 0,4 → 0,5: non_determinabile → nessuna.
- **2017**: 0,1 → 0,2: V3o|1|ITS → non_determinabile; 0,2 → 0,3: non_determinabile → V3o|1|IMM; 0,3 → 0,4: V3o|1|IMM → non_determinabile; 0,4 → 0,5: non_determinabile → V3o|1|IMM; 0,7 → 0,8: V3o|1|IMM → nessuna.
- **2018**: 0,1 → 0,2: V3o|1|ITS → non_determinabile; 0,2 → 0,3: non_determinabile → V3o|1|ITS; 0,3 → 0,4: V3o|1|ITS → non_determinabile; 0,4 → 0,5: non_determinabile → V3o|1|ITS; 0,5 → 0,6: V3o|1|ITS → non_determinabile; 0,6 → 0,7: non_determinabile → V3o|1|ITS; 0,7 → 0,8: V3o|1|ITS → V3o|1|INF; 0,8 → 0,9: V3o|1|INF → nessuna.

**ITS** (questione aperta 2 di PP3): limita il L1 a s = 0 nel 2016, 2017 e 2018, come in C2. Smette di limitare: nel 2016 fra s = 0,3 e s = 0,5 (λ = 1, nessuna riga limitante; s = 0,4 non valutabile); nel 2017 fra s = 0,1 e s = 0,3 (s = 0,2 non valutabile), sostituita dalla capacità di IMM fino a s = 0,7; nel 2018 fra s = 0,7 e s = 0,8, sostituita dalla capacità di INF, poi nessuna riga a s = 0,9. Nel 2014 limita OTHR a s = 0, nel 2015 CONR fino a s = 0,2.

## 8. Valutatore

- **Produzione pianificata / osservata** (`valutatore_produzione.csv`, 32 gruppi, primo anno applicato). Derivazione, dichiarata come chiede l'approvazione U1b: la produzione osservata e gli indici di prezzo della F6 di PP3 vengono dall'archivio BEA, che non è nel repository; il riferimento sono le tavole F6 di C2. Pianificata a prezzi 2017 = pianificata di C2 a prezzi 2017 × x_U / x_C2 (stesso gruppo, origine e anno), cioè lo stesso livello di prezzo di C2; rapporto = pianificata / osservata della tavola F6. Prima delle impronte (U2) la regola ha riprodotto i rapporti della F6 di C2 (s = 0) e C3 (s = 1) in 320 confronti su 320, scarto massimo 2,8e-16. La tavola ha solo pianificata e rapporto, senza livelli osservati (condizione 3); l'osservata si ricaverebbe come pianificata / rapporto.
- **Capacità di J° passata / riferimento F2** della stessa variante s (`valutatore_capacita_J0.csv`), come in PP3, con le capacità di riferimento della F2 della linea U.
- Nessuna misura di sintesi aggiunta dopo gli esiti: le tavole sono la misura.

## 9. Limiti

- Ereditati (par. 8): PP3-01…08, in particolare PP3-07; L3 sempre troncato al quinto round; IPX senza certificato di Farkas; il confronto fra unità del 2017 non valutabile in PP3.
- Della linea U: u uniforme fra i 20 gruppi; griglia di passo 0,1, senza interpolazione; tre catene interrotte da livelli successivi al L1 (s = 0,2, 0,4, 0,6), che lasciano non valutabili 70 esecuzioni e rendono non determinabili alcuni intervalli; esecuzione su Linux, verificata dalla prova ponte.
- La misura esterna dell'utilizzo nei servizi resta fuori perimetro (par. 7, scheda distinta).

## 10. Questioni aperte

1. Quale fonte esterna dell'utilizzo della capacità nei servizi permetterebbe di collocare un valore di s fra 0 e 1, origine per origine?
2. Le tre interruzioni (L3r5, L3r1, L4) si ripetono con lo stesso risolutore su Windows, o dipendono dalla piattaforma?
3. Con utilizzo per gruppo invece che uniforme, la riga che sostituisce ITS (IMM nel 2017, INF nel 2018) resterebbe la stessa?
