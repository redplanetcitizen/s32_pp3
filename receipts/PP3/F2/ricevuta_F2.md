# Ricevuta della fase F2 — parametri per origine (contratto S32-PP3)

**Stato: approvata dal committente il 21/10/2026 (sezione 9); tag `s32-pp3-F2`.** Nessuna ottimizzazione. Costruita dal commit `771ce541027e`; pacchetti F0 e F1 verificati contro i loro manifest; input di S32-PP2 uguali al repository chiuso (`9505ebf`). Gli 11 settori J\* tengono i parametri della F2 di S32-PP2 (contratto, par. 3: «come PP2»), riusati e verificati; questa fase calcola quelli dei 21 gruppi di J°, il terminale esteso e il pilota.

## 1. Decisioni del committente (21/10/2026)

Registrate come decisioni del committente, prima di ogni calcolo; nessuna diverge dalla proposta dell'esecutore:
1. **Fattori di Fisher dei gruppi figli** dei codici suddivisi (23, 5412OP, 81): indice di prezzo della produzione lorda del codice padre; nel Fisher il peso è la produzione assegnata al figlio dalla regola di divisione della F2 di PP2 (`produzione_assegnata_figli.csv`). Per i figli di un solo padre il fattore è il rapporto dell'indice del padre; per PBSR entrano 5411, 55, 561, 562 con la produzione lorda e 5412OP con la produzione assegnata.
2. **Orizzonte di f^exo nel terminale**: quello dell'anno terminale τ+W+1 della F1 (3 con W = 2, 2 con W = 1); per C0 il registro di PP2, costante.
3. **Divisione di UTL nel pilota** (Detail 2017): ogni cella Summary che coinvolge il codice 22 si divide con le quote delle celle Detail corrispondenti (righe di prodotto nella colonna dell'utilizzatore, colonne d'industria nella riga dell'input, blocco 2 × 2 per 22 × 22; Make, importazioni e domanda finale con le stesse regole); se le celle Detail sono vuote, quota del totale di riga o di colonna del codice. **Celle Summary con il ripiego: 230 su 469; di queste, con valore Summary non nullo: 2017: 1; 2018: 1** (nelle altre il ripiego non ha peso, perché la cella Summary è zero). Le celle con peso sono in `pilota_ripieghi_con_peso.csv`: 2017 import 22 × 335 (3 milioni); 2018 import 22 × 335 (3 milioni).

## 2. Capacità e (κ, d) di J°

Capacità d'apertura di fine 2014 (milioni di dollari ai prezzi del 2014, come la capacità di J\* in PP2) e κ, d per origine. UTL: regola della F2 di PP2 sulla serie G2211A2, uguale nelle due varianti; u della variante ampia = B50001 media annua / 100.

**Variante prudente**

| Gruppo | C d'apertura 2014 | κ 2014 | κ 2015 | κ 2016 | κ 2017 | κ 2018 | d 2014 | d 2015 | d 2016 | d 2017 | d 2018 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| AGR | 522576.8 | 1.19 | 1.378 | 1.519 | 1.482 | 1.54 | 0.08324 | 0.08263 | 0.08036 | 0.07959 | 0.07764 |
| UTL | 644663.0 | 3.44 | 3.687 | 3.975 | 4.036 | 4.025 | 0.05701 | 0.06121 | 0.05258 | 0.0479 | 0.05452 |
| BMR | 209564.9 | 1.369 | 1.264 | 1.21 | 1.527 | 1.514 | 0.1261 | 0.129 | 0.1293 | 0.1293 | 0.1285 |
| CONR | 1.076581e6 | 0.2665 | 0.2461 | 0.2356 | 0.2231 | 0.2212 | 0.1261 | 0.129 | 0.1293 | 0.1293 | 0.1285 |
| MANR | 2.427173e6 | 0.3421 | 0.391 | 0.4132 | 0.4073 | 0.396 | 0.07409 | 0.07444 | 0.0745 | 0.0746 | 0.07359 |
| WHL | 1.906844e6 | 0.2674 | 0.2692 | 0.2756 | 0.2708 | 0.2702 | 0.08837 | 0.08859 | 0.08766 | 0.08616 | 0.08486 |
| RET | 1.590046e6 | 0.7738 | 0.7401 | 0.7225 | 0.7177 | 0.718 | 0.0568 | 0.05732 | 0.05726 | 0.05901 | 0.05864 |
| TRN | 1.165261e6 | 1.085 | 1.114 | 1.158 | 1.127 | 1.091 | 0.05901 | 0.06088 | 0.06035 | 0.06211 | 0.06171 |
| INF | 1.582397e6 | 0.859 | 0.8331 | 0.7997 | 0.8114 | 0.8133 | 0.06853 | 0.07059 | 0.0711 | 0.07382 | 0.07391 |
| FIRR | 3.969547e6 | 0.4069 | 0.4003 | 0.4028 | 0.3979 | 0.3947 | 0.1011 | 0.1035 | 0.1045 | 0.1054 | 0.1048 |
| HSG | 1.843263e6 | 9.936 | 9.956 | 10.2 | 10.32 | 10.47 | 0.02329 | 0.02339 | 0.02286 | 0.02686 | 0.02555 |
| ITS | 383587.3 | 0.1403 | 0.1334 | 0.122 | 0.1125 | 0.1055 | 0.1513 | 0.1484 | 0.141 | 0.131 | 0.1296 |
| ENG | 303296.7 | 0.8485 | 0.8322 | 0.8424 | 0.8505 | 0.8592 | 0.103 | 0.1024 | 0.09915 | 0.09665 | 0.09737 |
| PBSR | 2.616e6 | 0.3352 | 0.323 | 0.3165 | 0.3094 | 0.3073 | 0.07774 | 0.07832 | 0.07787 | 0.07736 | 0.07776 |
| EHS | 2.434006e6 | 0.7806 | 0.7609 | 0.7444 | 0.7457 | 0.7635 | 0.05422 | 0.05478 | 0.05514 | 0.05588 | 0.0532 |
| AER | 1.23887e6 | 0.7333 | 0.7089 | 0.714 | 0.7108 | 0.7165 | 0.05189 | 0.05183 | 0.05069 | 0.05206 | 0.05023 |
| AVM | 121118.3 | 4.853 | 4.781 | 4.747 | 4.698 | 4.678 | 0.04237 | 0.04305 | 0.04297 | 0.04296 | 0.04229 |
| EPM | 22880.1 | 25.69 | 25.2 | 24.96 | 30.15 | 30.12 | 0.04237 | 0.04305 | 0.04297 | 0.04296 | 0.04229 |
| IMM | 37308.18 | 15.75 | 15.56 | 15.42 | 15.02 | 14.97 | 0.04237 | 0.04305 | 0.04297 | 0.04296 | 0.04229 |
| OTHR | 445542.0 | 1.319 | 1.299 | 1.29 | 1.278 | 1.274 | 0.04237 | 0.04305 | 0.04297 | 0.04296 | 0.04229 |
| GOV | 3.513607e6 | 3.453 | 3.432 | 3.453 | 3.502 | 3.505 | 0.02774 | 0.02765 | 0.02708 | 0.02685 | 0.02681 |

**Variante ampia**

| Gruppo | C d'apertura 2014 | κ 2014 | κ 2015 | κ 2016 | κ 2017 | κ 2018 | d 2014 | d 2015 | d 2016 | d 2017 | d 2018 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| AGR | 664543.5 | 0.9358 | 1.063 | 1.146 | 1.132 | 1.221 | 0.08324 | 0.08263 | 0.08036 | 0.07959 | 0.07764 |
| UTL | 644663.0 | 3.44 | 3.687 | 3.975 | 4.036 | 4.025 | 0.05701 | 0.06121 | 0.05258 | 0.0479 | 0.05452 |
| BMR | 266496.7 | 1.077 | 0.9751 | 0.9129 | 1.167 | 1.2 | 0.1261 | 0.129 | 0.1293 | 0.1293 | 0.1285 |
| CONR | 1.369053e6 | 0.2096 | 0.1898 | 0.1777 | 0.1704 | 0.1752 | 0.1261 | 0.129 | 0.1293 | 0.1293 | 0.1285 |
| MANR | 3.086555e6 | 0.269 | 0.3015 | 0.3117 | 0.3111 | 0.3137 | 0.07409 | 0.07444 | 0.0745 | 0.0746 | 0.07359 |
| WHL | 2.42487e6 | 0.2103 | 0.2076 | 0.2078 | 0.2069 | 0.2141 | 0.08837 | 0.08859 | 0.08766 | 0.08616 | 0.08486 |
| RET | 2.022008e6 | 0.6085 | 0.5708 | 0.545 | 0.5482 | 0.5689 | 0.0568 | 0.05732 | 0.05726 | 0.05901 | 0.05864 |
| TRN | 1.481824e6 | 0.853 | 0.8591 | 0.8732 | 0.861 | 0.8645 | 0.05901 | 0.06088 | 0.06035 | 0.06211 | 0.06171 |
| INF | 2.012281e6 | 0.6755 | 0.6425 | 0.6032 | 0.6199 | 0.6444 | 0.06853 | 0.07059 | 0.0711 | 0.07382 | 0.07391 |
| FIRR | 5.047941e6 | 0.32 | 0.3087 | 0.3038 | 0.304 | 0.3128 | 0.1011 | 0.1035 | 0.1045 | 0.1054 | 0.1048 |
| HSG | 2.344016e6 | 7.813 | 7.678 | 7.696 | 7.881 | 8.293 | 0.02329 | 0.02339 | 0.02286 | 0.02686 | 0.02555 |
| ITS | 487795.2 | 0.1103 | 0.1028 | 0.092 | 0.08596 | 0.08359 | 0.1513 | 0.1484 | 0.141 | 0.131 | 0.1296 |
| ENG | 385692.3 | 0.6673 | 0.6418 | 0.6354 | 0.6497 | 0.6808 | 0.103 | 0.1024 | 0.09915 | 0.09665 | 0.09737 |
| PBSR | 3.32668e6 | 0.2636 | 0.2491 | 0.2387 | 0.2363 | 0.2435 | 0.07774 | 0.07832 | 0.07787 | 0.07736 | 0.07776 |
| EHS | 3.095245e6 | 0.6138 | 0.5868 | 0.5615 | 0.5696 | 0.605 | 0.05422 | 0.05478 | 0.05514 | 0.05588 | 0.0532 |
| AER | 1.57543e6 | 0.5766 | 0.5467 | 0.5386 | 0.543 | 0.5677 | 0.05189 | 0.05183 | 0.05069 | 0.05206 | 0.05023 |
| AVM | 154022.1 | 3.816 | 3.687 | 3.581 | 3.589 | 3.706 | 0.04237 | 0.04305 | 0.04297 | 0.04296 | 0.04229 |
| EPM | 29095.86 | 20.2 | 19.43 | 18.82 | 23.03 | 23.87 | 0.04237 | 0.04305 | 0.04297 | 0.04296 | 0.04229 |
| IMM | 47443.57 | 12.39 | 12.0 | 11.63 | 11.47 | 11.86 | 0.04237 | 0.04305 | 0.04297 | 0.04296 | 0.04229 |
| OTHR | 566580.9 | 1.037 | 1.002 | 0.9729 | 0.976 | 1.009 | 0.04237 | 0.04305 | 0.04297 | 0.04296 | 0.04229 |
| GOV | 4.468137e6 | 2.715 | 2.647 | 2.604 | 2.675 | 2.777 | 0.02774 | 0.02765 | 0.02708 | 0.02685 | 0.02681 |

UTL: 2014 ū = 0.9426 (picco 2000); 2015 ū = 0.9426 (picco 2000); 2016 ū = 0.9426 (picco 2000); 2017 ū = 0.9426 (picco 2000); 2018 ū = 0.9426 (picco 2000).

## 3. π e fattori di Fisher

π dei 19 gruppi privati di J° (GOV e HSG esclusi) per origine in `pi_J0.csv`; il metodo riproduce il π della F2 di PP2 per J\* (sezione 6).

| Gruppo | 2014→2015 | 2015→2016 | 2016→2017 | 2017→2018 |
|---|---|---|---|---|
| AGR | 0.902348 | 0.901472 | 1.02592 | 1.00215 |
| UTL | 0.953392 | 0.970682 | 1.04186 | 1.03847 |
| BMR | 1.01516 | 1.01657 | 1.03402 | 1.03787 |
| CONR | 1.01516 | 1.01657 | 1.03402 | 1.03787 |
| MANR | 0.876216 | 0.945046 | 1.05742 | 1.06475 |
| WHL | 1.00703 | 1.00473 | 1.0222 | 1.02817 |
| RET | 1.00899 | 0.996416 | 1.00204 | 1.01029 |
| TRN | 0.989184 | 0.995379 | 1.02254 | 1.0425 |
| INF | 0.986963 | 0.995034 | 0.989237 | 0.995093 |
| FIRR | 1.02213 | 1.02842 | 1.03042 | 1.04053 |
| HSG | 1.03077 | 1.0335 | 1.03456 | 1.03403 |
| ITS | 0.986394 | 0.987927 | 0.983981 | 0.97786 |
| ENG | 1.01904 | 1.00685 | 1.01622 | 1.01531 |
| PBSR | 1.01865 | 1.01226 | 1.01549 | 1.01363 |
| EHS | 1.01116 | 1.01544 | 1.01705 | 1.01774 |
| AER | 1.02875 | 1.02458 | 1.02225 | 1.02779 |
| AVM | 1.01932 | 1.01994 | 1.02024 | 1.02333 |
| EPM | 1.01932 | 1.01994 | 1.02024 | 1.02333 |
| IMM | 1.01932 | 1.01994 | 1.02024 | 1.02333 |
| OTHR | 1.01932 | 1.01994 | 1.02024 | 1.02333 |
| GOV | 1.00212 | 1.00354 | 1.02355 | 1.03512 |

## 4. Terminale x̂ esteso

Per origine τ, finestra W ∈ {1, 2}, insieme di f^exo e capacità di riferimento C_ref (capacità d'apertura della finestra, data dalla catena in F6):

```
x̂(W) = x_exo(W) + Σ_{k ∈ K} G_k · C_ref,k  +  λ · x_cons(W)
x_exo(W)  = L D (1 − s) f^exo(insieme, τ, h = W + 1)        parte fissa: f^exo della F1, con l'investimento esogeno di GOV e HSG
G_k       = L D (1 − s) (m_k + π_k d_k κ_k)                 J*: m, π, d, κ della F2 di PP2; J°: m_k = 0 (manutenzione dentro B)
G_GOV = G_HSG = 0                                            investimento esogeno, già nel f^exo; nessuna capacità ferma in J°
x_cons(W) = L D (1 − s) ĉ(τ + W + 1)                        parte proporzionale a λ
K = J* per C0 e C1; K = J* ∪ J° per C2 (κ, d prudenti) e C3 (κ, d ampi)
```

L, D e s sono quelli della F2 di PP2 per l'origine. Parti in `terminale_parti.csv`; le prove d'identità sono della F3 (nota n. 1, §5).

## 5. Pilota (origini 2017 e 2018)

Quote di divisione: 944 quote per 469 celle Summary in `pilota_quote_utl.csv` (Use, Make, Import, compresa la domanda finale); ripiego in 230 celle. Le colonne delle industrie 2211xx della matrice import Detail 2017 non erano nel taglio della F0: lette qui dalla stessa tavola d'archivio. Le celle vuote della Detail valgono zero (nota BEA), come nelle somme della F0 di PP2.

| Origine | Gruppo | x | quota di UTL | q | m | s(τ) | s̄ (di UTL) | s̄* | ore | ℓ |
|---|---|---|---|---|---|---|---|---|---|---|
| 2017 | ELE | 389428.6 | 0.8214 | 455762.0 | 2432.0 | 0.005308 | 0.006793 | 0.006793 | 806.7 | 2.072 |
| 2017 | UTR | 84690.36 | 0.1786 | 161181.0 | 0.0 | 0.0 | 0.006793 | 0.006793 | 319.6 | 3.774 |
| 2018 | ELE | 423413.8 | 0.8214 | 492878.6 | 2434.0 | 0.004914 | 0.006793 | 0.006793 | 809.9 | 1.913 |
| 2018 | UTR | 92081.22 | 0.1786 | 174307.4 | 0.0 | 0.0 | 0.006793 | 0.006793 | 310.9 | 3.376 |

Prezzi EIA (miliardi di dollari per TWh): 2018 residential 0.1287; 2018 commercial 0.1067; 2018 industrial 0.06917; 2018 transportation 0.09702; 2018 total 0.1053; 2017 residential 0.1289; 2017 commercial 0.1066; 2017 industrial 0.06877; 2017 transportation 0.09684; 2017 total 0.1048.

**Scheda E1 — concordanza EIA–S32, da approvare** (`concordanza_E1_proposta.csv`):

| Voce | Settore EIA | Base |
|---|---|---|
| AGR | INDUSTRIAL | industriale (par. 7) |
| MIN | INDUSTRIAL | industriale (par. 7) |
| BMR | INDUSTRIAL | industriale (par. 7) |
| CONR | INDUSTRIAL | industriale (par. 7) |
| MET | INDUSTRIAL | industriale (par. 7) |
| FAB | INDUSTRIAL | industriale (par. 7) |
| MAC | INDUSTRIAL | industriale (par. 7) |
| ELC | INDUSTRIAL | industriale (par. 7) |
| ELT | INDUSTRIAL | industriale (par. 7) |
| MOT | INDUSTRIAL | industriale (par. 7) |
| OTR | INDUSTRIAL | industriale (par. 7) |
| NMM | INDUSTRIAL | industriale (par. 7) |
| CHE | INDUSTRIAL | industriale (par. 7) |
| PLR | INDUSTRIAL | industriale (par. 7) |
| MANR | INDUSTRIAL | industriale (par. 7) |
| WHL | COMMERCIAL | commerciale, gruppo dei servizi (par. 7) |
| RET | COMMERCIAL | commerciale, gruppo dei servizi (par. 7) |
| TRN | TRANSPORTATION | trasporti (par. 7) |
| INF | COMMERCIAL | commerciale, gruppo dei servizi (par. 7) |
| FIRR | COMMERCIAL | commerciale, gruppo dei servizi (par. 7) |
| HSG | COMMERCIAL | commerciale, gruppo dei servizi (par. 7) |
| ITS | COMMERCIAL | commerciale, gruppo dei servizi (par. 7) |
| ENG | COMMERCIAL | commerciale, gruppo dei servizi (par. 7) |
| PBSR | COMMERCIAL | commerciale, gruppo dei servizi (par. 7) |
| EHS | COMMERCIAL | commerciale, gruppo dei servizi (par. 7) |
| AER | COMMERCIAL | commerciale, gruppo dei servizi (par. 7) |
| AVM | COMMERCIAL | commerciale, gruppo dei servizi (par. 7) |
| EPM | COMMERCIAL | commerciale, gruppo dei servizi (par. 7) |
| IMM | COMMERCIAL | commerciale, gruppo dei servizi (par. 7) |
| OTHR | COMMERCIAL | commerciale, gruppo dei servizi (par. 7) |
| GOV | COMMERCIAL | commerciale, GOV (par. 7) |
| ELE | INDUSTRIAL | industriale (par. 7) |
| UTR | INDUSTRIAL | industriale (par. 7) |
| F010 (consumo delle famiglie, c-cappello) | RESIDENTIAL | residenziale (par. 7) |
| F06C (consumo pubblico) | COMMERCIAL | proposta: come GOV, gruppo commerciale |
| F07C (consumo pubblico) | COMMERCIAL | proposta: come GOV, gruppo commerciale |
| F10C (consumo pubblico) | COMMERCIAL | proposta: come GOV, gruppo commerciale |
| F030 | TOTAL (p_bar) | par. 7: scorte, esportazioni e importazioni con p_bar |
| F040 | TOTAL (p_bar) | par. 7: scorte, esportazioni e importazioni con p_bar |
| F050 | TOTAL (p_bar) | par. 7: scorte, esportazioni e importazioni con p_bar |
| altre colonne di investimento (F02E, F02S, F02R, F02N, F06-F10 S, E, N) | TOTAL (p_bar) | proposta: come la produzione, con p_bar |
| produzione di ELE | TOTAL (p_bar) | par. 7 |

Le righe marcate «proposta» (consumo pubblico, altre colonne d'investimento) non sono scritte nel par. 7: le propongo, decide il committente.

## 6. Controlli

| Controllo | Esito | Dettaglio |
|---|---|---|
| input di S32-PP2 uguali al repository chiuso | superato | 15 file su 15 |
| UTL: capacita d'apertura e u_bar uguali alla verifica preliminare | superato | scarto relativo massimo 0.0 |
| 20 gruppi: capacita di riferimento uguali alla verifica preliminare (prudente e ampia) | superato | 200 confronti, scarto relativo massimo 2.1540084780900727e-16 |
| pi: il metodo riproduce il pi della F2 di PP2 per J* | superato | scarto massimo 0.0 |
| Fisher: il metodo riproduce i fattori della F2 di PP2 per J* | superato | scarto massimo 2.220446049250313e-16 |
| terminale: G_k di J*, x_cons e x_exo di C0 ricalcolati uguali alla F2 di PP2 | superato | scarto relativo massimo 3.2755239604107766e-16 |
| pilota: ore NAICS 2211 + 2212 + 2213 uguali alle ore di UTL della F2 di PP2 | superato | scarto massimo 2.2737367544323206e-13 milioni di ore |
| controlli di dominio eseguiti (nota n. 1, par. 3) | superato | 0 parametri fuori dominio, schede P3 aperte |
| pilota: celle della Detail 2017 lette | superato | 6150 celle dal pacchetto F0, 1206 celle delle colonne 2211xx della matrice import; celle con ripiego: 230 su 469; con valore Summary non nullo: 2017 1, 2018 1 |

## 7. Schede

| Scheda | Oggetto | Dettaglio |
|---|---|---|
| E1 | concordanza EIA-S32 | proposta in concordanza_E1_proposta.csv, da approvare |

Una violazione di dominio apre la scheda P3 per quel parametro e non ferma la fase (nota n. 1, §3). Nessun dato mancante è stato convertito in zero.

## 8. Provenienza e file

Per ogni file di parametri: regola, fonti con impronta e impronta del file in `receipts/PP3/F2/provenienza_F2.csv`; manifest `manifest_F2.toml`, impronte `impronte_F2.csv`. Parametri di J\* riusati dalla F2 di PP2: `kappa_d_pairs_by_origin.csv`, `investment_pi_by_origin.csv`, `maintenance_m_by_origin.csv`, `capacity_price_factors_by_origin.csv`, `import_caps_by_origin.csv`, `s32_vectors_by_origin.csv`, `matrices_by_origin.csv`.


## 9. Approvazione (21/10/2026)

La ricevuta F2 (commit `a8c5718`, manifest `fa637d59…ce2a`) è approvata dal committente; testo alla lettera in `receipts/PP3/F2/approvazione_F2.toml`.

- **Scheda E1** approvata come proposta, comprese le due righe aggiunte: «consumo pubblico (F06C, F07C, F10C) al prezzo commerciale, come GOV; altre colonne d'investimento convertite con p̄». Registrata in `config/pp3/schede/E1.toml`.
- **Scostamento dichiarato** approvato: «l'uso delle colonne 2211xx della matrice import Detail 2017, lette dalla stessa tavola d'archivio fuori dal taglio della F0».

Dati e manifest invariati.

Approvata dal committente il 21/10/2026; tag `s32-pp3-F2`. La F3 richiede una nuova riga di approvazione.
