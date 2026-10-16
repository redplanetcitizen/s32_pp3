# Ricevuta della fase F3 — contratto S32-PP2

Codice del modello a finestra con capacità ferma, L3–L4, catena mobile, varianti del par. 7, attribuzione e sensibilità del par. 8. Prove senza risoluzione sui dati reali ed economia giocattolo con soluzioni calcolate a mano. **Stato: consegnata, in attesa di approvazione. Nessuna risoluzione sui dati reali; 36 risoluzioni del giocattolo su 40.**  
Costruita il 2026-10-16T19:05:26 UTC · commit `1701cac0097f`. Giocattolo eseguito una sola volta dal commit `61c88371811f`, registro persistente `receipts/F3/registro_risoluzioni_giocattolo.csv`.

## 1. Codice

- **Riusato invariato da S32-PP1** (commit b1260fb, impronte in `config/provenienza_S32PP1.toml`): `src/pp1/f3_lp.jl` (modello annuale e biennale, certificato di Farkas, prezzo ombra), `src/pp1/f3_toy.jl` (requisiti terminali T2–T5). Estratti testuali invariati, con l'impronta del testo estratto: `set_rhs` e `certify` (src/f6_engine.jl, righe 210–249), `scaled_instance` (src/pref5.jl, righe 188–193).
- **Nuovo**: `src/f3_window.jl` (modello a finestra, guardiano, livelli, rapporti, attribuzione, sensibilità per livello, perturbazioni, ottimi multipli, passaggio della capacità), `src/f3_instances.jl` (istanze reali dalle uscite F1–F2 approvate, istanze della prova ponte dagli input approvati di S32-PP1, confronto strutturale, catena sui dati reali), `src/f3_toy_pp2.jl` (giocattolo), `src/f3_build.jl` (prove senza risoluzione), questa ricevuta.

## 2. Modello (par. 4–7)

- **V1–V9 in ogni anno** t = τ+1 … τ+W, con un solo λ per finestra. **V3**: A + F = C (C del primo anno parametro, poi C(t) del piano); x ≤ ū A. **V4**: M = m (A + φ F). **V5**: C(t+1) = (1−d) A + (1−d^F) F + J/κ. **V6** solo alla fine della finestra: ū C(T+1) − λ x̂^cons ≥ x̂^fix, con x̂^fix = x_exo + Σ_k G_k C_k calcolato prima del solve con la capacità d'apertura della finestra. Nessuna dismissione: F resta e si deteriora al tasso d^F.
- **Livelli**: L1 max λ; L2 max Σ c/ĉ su gruppi, componenti e anni con ĉ > 0; L3 max s con margine ≥ s × riferimento fisso per importazioni totali (B^est), per prodotto (s̄*_p × offerta di τ), capacità dell'anno (ū_j C_{j,τ+1}) e capacità lasciata (x̂^fix + λ* x̂^cons); L4 media dei margini normalizzati, pesi uguali per famiglia e per riga dentro la famiglia. Ogni livello conserva i precedenti entro ε = max(10⁻⁹, 10⁻⁷|z*|). Righe con riferimento nullo fuori da L3–L4, vincolo mantenuto. Le ore non entrano in alcun livello.
- **Modalità S32-PP1** (prova ponte e `logic_pp1`): A + S = C, M = m A, C(t+1) = (1−d) A + J/κ, L3 = minimo delle ore, nessun L4, W = 1.
- **Varianti**: `w1`, `w3` (W), `phi025` (φ = 0,25), `dF_half` (d^F = d/2), `reactivation` (stock K^A e K^F, A = K^A − D + R, F = K^F + D − R, 0 ≤ D ≤ K^A, 0 ≤ R ≤ K^F, K^A(t+1) = (1−d) A + J/κ, K^F(t+1) = (1−d^F) F, manutenzione + ρ m R), `priority` (λ_P e λ_R, livelli L1a, L1b, L2–L4; non valutabile senza la scheda P1).
- **Catena (par. 6)**: l'origine successiva parte da C(t+1) del primo anno del piano precedente (ultimo livello), convertita settore per settore con i fattori Fisher della F2; nella variante `reactivation` passano K^A e K^F. Un'origine non certificata rende le successive non valutabili per dipendenza. Dopo il 2014 la capacità osservata non entra.
- **Certificazione (par. 8)**: HiGHS simplex, presolve spento, tolleranze 10⁻⁹, seme 0, un thread, 60 s; residui scalati, gap e complementarità ≤ 10⁻⁷ (funzione `certify` di S32-PP1); inammissibilità solo con certificato di Farkas verificato. **Attribuzione**: S_i = prezzo ombra × ∂(termine noto)/∂θ_i nella riga canonica (C, ū_j A_j*, x̂^fix ridotto, s̄*_p (q*+m*), B^est, H), indipendente dalla scala; attivo se scarto ≤ 10⁻⁷ G_i in unità originali, limitante se anche |S_i| > 10⁻⁶; righe con G_i < 1 milione a parte. **Sensibilità per livello**: somma sulle righe che contengono p_i (a L3 anche le righe di margine), riferimenti di L3–L4 fissi nella perturbazione.
- **Guardiano**: le istanze `real` e `bridge` sono rifiutate prima della F6; le risoluzioni del giocattolo si scrivono nel registro persistente prima di partire e si fermano a 40.

## 3. Prove senza risoluzione sui dati reali

- **Prova ponte strutturale**: con gli input approvati di S32-PP1 (12 file, impronte uguali al manifest F5 di S32-PP1), il nuovo codice in modalità S32-PP1 scrive per il 2018 e il 2019, a L1, L2 e L3, gli stessi vincoli, limiti e obiettivo di `build_plan` di S32-PP1: righe identiche sì, limiti sì, obiettivo sì (482 righe a L1). La riproduzione numerica (λ 2018 = 1, λ 2019 = 0,88377583) resta alla F6.
- **Istanze reali**: 135 modelli costruiti (7 configurazioni × 5 origini × livelli; `priority` non valutabile senza P1), senza risoluzione. Capacità d'apertura del 2014 dal raccordo; per il 2015–2018 un segnaposto strutturale (dicembre 2014 × fattori Fisher), mai input di un piano. Coefficienti in scala: da 2.69e-7 a 2590.0 (10.0 ordini al massimo).
- **Vincolo temporale**: ogni istanza legge solo righe della propria origine; previsioni e H per τ+1 … τ+W, terminale τ+W+1: sì.
- **Unità e scale**: istanze centrali in milioni e in miliardi confrontate riga per riga e variabile per variabile: coefficienti al massimo 2.5e-16, termini noti 0.0 (scarto relativo).
- **Identità all'anno d'origine**: quote_di_mercato_D_colonne_somma_1 3.3e-16; V2_x_uguale_D_q_relativo 2.4e-16; V5_C_apertura_da_A_uguale_C_in_servizio_F0_J 0.0; V4_M_uguale_m_C_in_servizio_acquisti 1.9e-16; x_fix_2014_istanza_uguale_F2 0.0 (2014; le altre origini in `identities.csv`). Diagnostica: x/(ū C in servizio) massimo 0.997.
- **Nessuna risoluzione sui dati reali**: il guardiano rifiuta le istanze reali e della prova ponte, risolutore non chiamato: sì.

## 4. Economia giocattolo

Un solo bene con capacità, soluzioni calcolate a mano in `config/f3_toy.toml` prima di ogni risoluzione e verificate senza risolvere (il punto a mano soddisfa ogni livello e ne raggiunge l'obiettivo). Risoluzioni: 36 su 40 (36 previste).

| Caso | Livello | Valore | A mano | Certificata | Coincide |
|---|---|---|---|---|---|
| T1_ferma | L1 | 0.94375 | 0.94375 | sì | sì |
| T1_ferma | L2 | 0.94375 | 0.94375 | sì | sì |
| T1_ferma | L3 | 7.55e-7 | 0.0 | sì | sì |
| T1_ferma | L4 | 0.453642812 | 0.453642384 | sì | sì |
| T2_dismissione | L1 | 0.987804878 | 0.987804878 | sì | sì |
| T2_dismissione | L2 | 0.987804892 | 0.987804878 | sì | sì |
| T2_dismissione | L3 | 4.499999605 | 4.5 | sì | sì |
| T3_catena_ferma | L1 | 1.0 | 1.0 | sì | sì |
| T3_catena_ferma | L2 | 1.0 | 1.0 | sì | sì |
| T3_catena_ferma | L3 | 0.091919273 | 0.091919192 | sì | sì |
| T3_catena_ferma | L4 | 0.436959691 | 0.436959596 | sì | sì |
| T4_catena_dismissione | L1 | 0.611204207 | 0.611204268 | sì | sì |
| T4_catena_dismissione | L2 | 0.611204207 | 0.611204268 | sì | sì |
| T4_catena_dismissione | L3 | 5.432925743 | 5.432926829 | sì | **NO** |
| T5_margine_minimo | L1 | 1.0 | 1.0 | sì | sì |
| T5_margine_minimo | L2 | 1.0 | 1.0 | sì | sì |
| T5_margine_minimo | L3 | 0.050000087 | 0.05 | sì | sì |
| T5_margine_minimo | L4 | 0.140000064 | 0.14 | sì | sì |
| T6_finestra_2 | L1 | 0.94375 | 0.94375 | sì | sì |
| T6_finestra_2 | L2 | 1.94375 | 1.94375 | sì | sì |
| T6_finestra_2 | L3 | 7.55e-7 | 0.0 | sì | sì |
| T6_finestra_2 | L4 | 0.368873885 | 0.368874172 | sì | sì |
| T6b_catena_finestra_2 | L1 | 1.0 | 1.0 | sì | sì |
| T6b_catena_finestra_2 | L2 | 2.0 | 2.0 | sì | sì |
| T6b_catena_finestra_2 | L3 | 0.044550852 | 0.044550771 | sì | sì |
| T6b_catena_finestra_2 | L4 | 0.366380749 | 0.366380649 | sì | sì |
| T7_riattivazione | L1 | 0.950625 | 0.950625 | sì | sì |
| T7_riattivazione | L2 | 0.950625 | 0.950625 | sì | sì |
| T7_riattivazione | L3 | 8.5e-8 | 0.0 | sì | sì |
| T7_riattivazione | L4 | 0.352071099 | 0.352071006 | sì | sì |
| T8_inammissibile | L1 | — | — | INFEASIBLE | — |

- **Piani**: 48 valori su 57 (A, F, J, C(t+1), c, ore, importazioni) coincidono con le soluzioni a mano.
- **Capacità ferma contro dismissione** (T1–T4): con le stesse ore la modalità S32-PP1 sostiene di più nel primo anno (λ 0,9878 contro 0,94375) perché dismette 4,51 di capacità e risparmia manutenzione; nell'anno dopo, con c_hat = 8, parte da 5,43 invece che da 9,9 e scende a λ 0,6112, mentre il piano con capacità ferma sostiene λ = 1.
- **Margine minimo** (T5): s* = 0,05 con le righe del totale delle importazioni e della capacità dell'anno entrambe sature; L4 = 0,14.
- **Catena**: T3, T4 e T6b partono da C(t+1) del primo anno del caso precedente × 1,1, come nei dati: T3_catena_ferma C = 9.9; T4_catena_dismissione C = 5.432926; T6b_catena_finestra_2 C = 9.9.
- **Attribuzione** (T1, L1): V7 S = 1.06875 (limitante); V3b S = 0.05625 (limitante); V3a S = -0.125 (limitante); V6 S = 0.0 (riga_piccola): coincide con il calcolo a mano: **NO**. La capacità in più ha S negativo perché, con le ore sature, costa manutenzione ferma.
- **Campione dei duali** (θ = 10⁻³, livelli precedenti ancorati): D1_T1_L1_H osservato 0.00106875, previsto S·θ 0.00106875; D2_T1_L1_C osservato -0.000125, previsto S·θ -0.000125; D3_T5_L3_Best osservato 0.00025, previsto S·θ 0.00025; conformi: sì.
- **Ottimi multipli** (T6b): J del primo anno fra 0.468947319 e 0.468947413, atteso 0.468947368.
- **Inammissibilità** (T8): esito inammissibile, certificato di Farkas valido: sì.

### Scostamenti dalle soluzioni a mano (criterio preregistrato: 10⁻⁶)

Coincidono entro 10⁻⁶: livelli 29 su 30; piani 48 su 57; attribuzione 3 su 4; perturbazioni e ottimi multipli tutti. Non coincidono:

| Caso | Voce | Risultato | A mano | Scarto |
|---|---|---|---|---|
| T4_catena_dismissione | L3 | 5.432925742682981 | 5.432926829268293 | -1.0865853123931402e-6 |
| T1_ferma | A anno 1 | 4.500007549999996 | 4.5 | 7.54999999585948e-6 |
| T1_ferma | F anno 1 | 5.499992450000004 | 5.5 | -7.54999999585948e-6 |
| T4_catena_dismissione | hours anno — | 5.432925742682981 | 5.432926829268293 | -1.0865853123931402e-6 |
| T4_catena_dismissione | A anno 1 | 5.432925742682982 | 5.432926829268293 | -1.0865853115049617e-6 |
| T6_finestra_2 | hours anno — | 13.49999245999993 | 13.5 | -7.5400000696390634e-6 |
| T6_finestra_2 | A anno 1 | 4.500007549999995 | 4.5 | 7.5499999949713015e-6 |
| T6_finestra_2 | J anno 2 | 0.09999325999993047 | 0.1 | -6.740000069532792e-6 |
| T6_finestra_2 | Cn anno 2 | 8.19999325999993 | 8.2 | -6.74000006917197e-6 |
| T6_finestra_2 | F anno 1 | 5.499992450000005 | 5.5 | -7.5499999949713015e-6 |
| T1_ferma | classe di V6 | riga_piccola | non_attivo | S = 0 in entrambi |

**Causa, verificata a posteriori senza nuove risoluzioni.** Le soluzioni a mano sono esatte con ε = 0; il par. 5 conserva ogni livello entro ε = max(10⁻⁹, 10⁻⁷|z*|), e il piano dei livelli successivi usa quel margine. In T1 (e nel primo anno di T6) c scende di 4ε₁ = 3.775e-7: le ore liberate tengono attiva capacità in più, A − x = 20 · 4ε₁ e s* = 2 · 4ε₁ = 7.55e-7 contro 7.54999999585948e-7 osservato; A e F si spostano di 7.55e-6. In T4 la catena porta lo scarto di T2: C d'apertura = 1,1 × C(t+1) di T2 = 5.432926285976 (a mano, con ε = 0, 5,432926829268), λ = 0,9 C/8 e ore minime = 8 (λ − ε)/0,9 = 5.432925742683 contro 5.432925742682981 osservato. La classe di V6 in T1 è `riga_piccola` perché x̂^fix = 0 dà G < 1 (regola del par. 8); la classe `non_attivo` scritta a mano era un mio errore, S = 0 coincide. Nessun difetto del codice; il criterio di 10⁻⁶ sui piani era troppo stretto per gli effetti di ε, che arrivano a 1,1·10⁻⁵. Le prove della F3 che applicano il criterio preregistrato a queste voci falliscono; non le ho modificate dopo gli esiti.

## 5. Scelte dichiarate e limiti

- **Soluzione che passa alla catena**: quella dell'ultimo livello (L4; L3 in `logic_pp1`), come in S32-PP1 (L3).
- **L4**: le famiglie senza righe (per esempio le importazioni nel giocattolo) non entrano nella media; i pesi sono uguali fra le famiglie presenti.
- **Riferimento della capacità dell'anno**: ū_j C_{j,τ+1} per tutti gli anni della finestra (par. 5); dal 2015 C_{τ+1} viene dalla catena.
- **Perturbazioni del par. 8**: cambia solo il termine che contiene p_i (anche nelle righe di margine di L3), i riferimenti di L3–L4 restano fissi.
- **Variante priority**: codice presente e costruito su un'istanza giocattolo senza risolvere; sui dati reali non valutabile finché la scheda P1 non è approvata.
- **Prova ponte**: solo strutturale in F3; le soglie di riproduzione (λ, L2, L3 entro 10⁻⁶) sono in `config/f3.toml` per la F5–F6.
- **Errore trovato e corretto in F3 prima di ogni risoluzione**: nella prima stesura la riga della variante `reactivation` era A − D + R = K^A; la verifica a mano del caso T7 l'ha segnalata e la riga è ora A + D − R = K^A (par. 7).

## 6. File

`data/plan/f3/`: `bridge_inputs.csv`, `bridge_structure.csv`, `identities.csv`, `instance_audit.csv`, `scale_identity.csv`, `solve_refusal.csv`, `structural_placeholder_capacity.csv`, `temporal_wall.csv`.  
`data/toy/f3/`: `toy_attribution.csv`, `toy_hand_checks.csv`, `toy_levels.csv`, `toy_multiple_optima.csv`, `toy_outcomes.csv`, `toy_perturbations.csv`, `toy_plans.csv`, `toy_run_commit.txt`.  
`receipts/F3/`: `manifest_F3.toml`, `impronte_F3.csv`, `registro_esecuzione_F3.json`, `registro_risoluzioni_giocattolo.csv`, questa ricevuta.

In attesa di approvazione del committente. Nessuna risoluzione sui dati reali.
