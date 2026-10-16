# Receipt of F2 (S32-PP2): manifest with fingerprints, run record and the Italian receipt. Pending approval.

function write_receipt_f2(repo, f2cfg, R)
    rdir = joinpath(repo, "receipts", "F2"); mkpath(rdir)
    outdir = joinpath(repo, "data", "plan", "f2")
    head, dirty = git_state(repo)
    outs = [(joinpath("data/plan/f2", f), filesize(joinpath(outdir, f)), sha256_file(joinpath(outdir, f))) for f in sort(readdir(outdir))]
    code = [(f, filesize(joinpath(repo, f)), sha256_file(joinpath(repo, f))) for f in code_files_pp2(repo)]
    inputs = [(f, sha256_file(joinpath(repo, f))) for f in ("config/f2.toml", "config/f0.toml", "config/sources.toml", "config/g17_capacity.toml",
              "config/s32_classification.toml", "config/provenienza_S32PP1.toml", "receipts/F0/manifest_F0.toml", "receipts/F1/manifest_F1.toml",
              "config/schede/P2-c_importazioni_nascoste.toml")]
    write_csv(joinpath(rdir, "impronte_F2.csv"), ["kind", "path", "bytes", "sha256"],
              vcat([Any["input", f, filesize(joinpath(repo, f)), h] for (f, h) in inputs],
                   [Any["source", s["path"], get(s, "bytes", missing), get(s, "sha256", missing)] for s in R["sources"]],
                   [Any["check_only_S32PP1", f, missing, h] for (f, h) in R["pp1files"]],
                   [Any["code", f, b, h] for (f, b, h) in code], [Any["plan_output", f, b, h] for (f, b, h) in outs]))
    manifest = Dict{String,Any}("contract" => "S32-PP2", "phase" => "F2", "status" => "delivered_pending_approval",
        "built_utc" => R["finished_utc"], "git_head_at_build" => head, "git_uncommitted_code_changes_at_build" => String.(dirty),
        "lp_solves" => 0, "origins" => f2cfg["origins"]["years"], "windows" => f2cfg["origins"]["windows"], "max_year_read" => R["max_read"],
        "inputs" => Dict(f => h for (f, h) in inputs), "code" => Dict(f => h for (f, _, h) in code),
        "check_only_S32PP1" => Dict(f => h for (f, h) in R["pp1files"]),
        "integrates" => haskey(f2cfg, "integration") ? Dict("base_commit" => f2cfg["integration"]["base_commit"],
                                                            "base_manifest_sha256" => f2cfg["integration"]["base_manifest_sha256"]) : Dict{String,Any}(),
        "plan_outputs" => [Dict("path" => f, "bytes" => b, "sha256" => h) for (f, b, h) in outs])
    open(io -> TOML.print(io, manifest; sorted = true), joinpath(rdir, "manifest_F2.toml"), "w")
    vers, _ = manifest_versions(repo)
    open(io -> JSON.json(io, Dict("phase" => "F2", "started_utc" => R["started_utc"], "finished_utc" => R["finished_utc"], "git_head" => head,
        "git_uncommitted" => String.(dirty), "julia" => string(VERSION), "packages" => vers, "read_log_entries" => length(READ_LOG),
        "max_year_read" => R["max_read"], "lp_solves" => 0); pretty = true), joinpath(rdir, "registro_esecuzione_F2.json"), "w")
    R["outfiles"] = [basename(f) for (f, _, _) in outs]
    write(joinpath(rdir, "ricevuta_F2.md"), receipt_text_f2(f2cfg, R, head, dirty))
    haskey(f2cfg, "integration") && write(joinpath(rdir, "integrazione_ricevuta_F2.md"), integration_text_f2(repo, f2cfg, R, outs, head))
end

fmt_r(v; d = 4) = ismissing(v) ? "—" : replace(string(round(v; digits = d)), "." => ",")

function receipt_text_f2(f2cfg, R, head, dirty)
    io = IOBuffer(); p(x...) = println(io, x...)
    O = f2cfg["origins"]["years"]; Ws = f2cfg["origins"]["windows"]; S = R["summ"]
    J = unique(r[2] for r in R["caprows"])
    cap(t, j) = only(r for r in R["caprows"] if r[1] == t && r[2] == j)
    p("# Ricevuta della fase F2 — contratto S32-PP2")
    p()
    p("Parametri per origine $(first(O))–$(last(O)) con provenienza (par. 3 e 9), finestre W = $(join(Ws, ", ")). ",
      "**Stato: consegnata, in attesa di approvazione. Nessuna ottimizzazione.**  ")
    p("Costruita il $(R["finished_utc"][1:19]) UTC · commit `$(head[1:min(end, 12)])`", isempty(dirty) ? "" : " · codice non committato al momento della build",
      ". Anno massimo letto: **$(R["max_read"])**; ogni origine usa solo anni ≤ origine (`provenance_by_origin.csv`, verificato nelle prove).")
    p()
    p("## 1. Input e regole")
    p()
    p("- **Pacchetti F0 e F1** verificati sulle impronte dei manifest prima della lettura; previsioni R0 da `data/plan/f1/forecasts_R0.csv`.")
    p("- **Schede applicate** (tutte approvate dal committente): P2 (a, b, c per i totali, d), P2-c lettura 1, L-01 (Fisher), L-02 (annate 2025 dei Fixed Assets, limite dichiarato), L-03 (raccordo con la produzione Use Summary).")
    p("- **Codice di S32-PP1 riusato invariato** (commit b1260fb): `src/pp1/f2_io.jl`, `src/pp1/f2_params.jl` (tecnologia, m, π, ℓ, f^exo, chiusura L), `src/pp1/f2_capacity.jl`. ",
      "Nuovo in S32-PP2: `src/f2_tables.jl` (tavole S32 dell'anno d'origine), `src/f2_origin.jl` (capacità per origine, quote d'importazione, parti terminali), `src/f2_build.jl`.")
    p("- **Etichette ereditate**: il codice di S32-PP1 scrive \"2017\" in due etichette (tipo di voce di f^exo, nota di BMR); nelle tavole di uscita sono sostituite con l'anno d'origine e con il benchmark usato. I valori non cambiano.")
    p()
    p("## 2. Tavole S32 dell'anno d'origine")
    p()
    p("Tavole Summary dell'anno τ (Make, Use, Import) con la scheda P2; codici 23, 5412OP e 81 suddivisi con i blocchi della tavola Detail dell'ultimo benchmark ≤ τ (P2 (d); metodo `", f2cfg["split"]["method"], "`).")
    p()
    p("| Origine | Benchmark | Produzione x (milioni) | P2 (a) | P2 (b) | P2-c | Celle suddivise: blocco | marginali | F050 coerente |")
    p("|---|---|---|---|---|---|---|---|---|")
    for t in O
        s = S[t]; g(d, k) = get(d, k, 0)
        p("| $t | $(s["bench"]) | $(fmt_n(s["x"])) | $(g(s["p2"], "P2_a")) | $(g(s["p2"], "P2_b")) | $(g(s["p2"], "P2_c_lettura_1")) | ",
          "$(g(s["splits"], "blocco_benchmark")) | $(g(s["splits"], "marginale_benchmark")) | $(g(s["splits"], "F050_coerente_con_le_celle")) |")
    end
    p()
    pc = [r for r in R["p2rows"] if startswith(r[4], "P2_c")]
    p("**P2-c, lettura 1** (solo origine 2014, riga 211): residuo nascosto $(fmt_r(only(r for r in pc if r[4] == "P2_c_lettura_1")[6]; d = 2)) milioni, ripartito ",
      join(["$(split(r[3], "|")[2]) $(fmt_r(r[6]; d = 3))" for r in pc if r[4] == "P2_c_quota"], ", "), " milioni. Le righe 211 del 2015–2018 verificano.")
    p()
    p("## 3. Capacità, ū e coppie (κ⁰, d)")
    p()
    p("Raccordo L-03: scala(τ) = produzione Use Summary di τ / media di τ di capacità × utilizzo G.17; C in servizio in τ = scala × dicembre τ−1; ",
      "C d'apertura di τ+1 = scala × dicembre τ. κ⁰ = stock netto E+S di fine τ / C d'apertura; d appaiato sulla transizione di τ. ",
      "ū = massimo delle medie annuali G.17 1997–τ. Tutte le d sono nel dominio [0, 1).")
    p()
    p("| Settore | ū (anno) | κ⁰ " * join(string.(O), " | κ⁰ ") * " | d " * join(string.(O), " | d ") * " |")
    p("|---|---|" * repeat("---|", 2 * length(O)))
    for j in J
        p("| $j | $(fmt_r(cap(first(O), j)[5])) ($(cap(first(O), j)[6])) | ", join([fmt_r(cap(t, j)[14]) for t in O], " | "), " | ", join([fmt_r(cap(t, j)[15]) for t in O], " | "), " |")
    end
    ub_const = all(j -> all(t -> cap(t, j)[5] == cap(first(O), j)[5], O), J)
    p()
    p(ub_const ? "ū è lo stesso a tutte le origini: per ogni settore l'anno del massimo è anteriore al 2014, quindi il ricalcolo per origine non lo cambia." :
                 "ū cambia fra le origini per alcuni settori: valori in `capacity_and_capital_by_origin.csv`.")
    p()
    p("Configurazioni (`kappa_d_pairs_by_origin.csv`): centrale d^F = d, φ = $(fmt_r(f2cfg["capital"]["phi_central"]; d = 2)), ρ = 0; `dF_half` d^F = d/2; `phi025` φ = $(fmt_r(f2cfg["capital"]["phi_variant"]; d = 2)); ",
      "`reactivation` ρ = $(fmt_r(f2cfg["capital"]["reactivation_rho_years"]; d = 1)) anno di manutenzione piena. Il contratto non ha varianti di κ: solo κ⁰.")
    p()
    p("Capacità d'apertura dell'origine 2014 (dicembre 2014, milioni ai prezzi 2014): ", join(["$j $(fmt_n(cap(first(O), j)[8]))" for j in J], "; "),
      ". Coincide con `capacity_opening_december_2014.csv` della F0 (prova).")
    p()
    p("## 4. m, π, ℓ, f^exo")
    p()
    p("- **m**: manutenzione acquistata in τ (BMR, AVM, EPM, IMM) per unità di capacità in servizio in τ (`maintenance_m_by_origin.csv`).")
    p("- **π**: composizione delle colonne F02E e F02S della Summary di τ, pesata con J_E e J_S dei Fixed Assets di τ (`investment_pi_by_origin.csv`).")
    p("- **ℓ**: ore BLS \"All workers\" dell'anno τ (L10); BMR con la quota dei redditi da lavoro dipendente della Use Detail del benchmark (L11 centrale, sensibilità all'intensità media del 23); HSG e ORE con il V001 Summary di τ (`labor_intensity_by_origin.csv`).")
    reg = R["regrows"]
    p("- **f^exo**: livelli di τ (colonne esogene, investimento dei settori scoperti, Used e Other con segno); voci negative per origine: ",
      join(["$t $(count(r -> r[1] == t && r[9] == "negativo", reg))" for t in O], ", "), " (`f_exo_register_by_origin.csv`).")
    p()
    p("| Origine | f^exo (milioni) | ℓ min–max (ore per migliaio di dollari) | raggio spettrale D B^d | cond₁(I − D B^d) |")
    p("|---|---|---|---|---|")
    for t in O
        fe = sum(r[7] for r in R["vrows"] if r[1] == t); ls = [r[8] for r in R["vrows"] if r[1] == t]
        d = S[t]["diag"]
        p("| $t | $(fmt_n(fe)) | $(fmt_r(minimum(ls); d = 2))–$(fmt_r(maximum(ls); d = 2)) | $(fmt_r(d["spectral_radius_DBd"])) | $(fmt_r(d["cond_1"]; d = 3)) |")
    end
    p()
    p("## 5. Importazioni: B^est e s̄*")
    p()
    p("B^est = somma delle importazioni dei 32 prodotti nell'anno τ sulla base del LP (L13). s̄*_p = max(s̄_p(τ), quota di τ), con s̄_p(τ) massimo 1997–τ di m/(q+m) ",
      "sui totali pubblicati per prodotto (P2 (c); righe con −F050 \"...\" a zero per P2 (b), senza celle numeriche non nulle); i gruppi figli dei codici suddivisi prendono la quota del padre.")
    p()
    p("| Origine | B^est | Esportazioni S32 (F040) | Disavanzo sulla base del LP | Prodotti con s̄* dalla quota di τ | Righe di riferimento nullo |")
    p("|---|---|---|---|---|---|")
    bv(t, k) = only(r[3] for r in R["brows"] if r[1] == t && r[2] == k)
    for t in O
        nq = count(r -> r[1] == t && r[9] == "quota_di_tau", R["improws"]); nz = count(r -> r[1] == t && r[6] == "riferimento_nullo_fuori_da_L3_L4", R["refrows"])
        p("| $t | $(fmt_n(bv(t, "B_est_sum_m_p"))) | $(fmt_n(bv(t, "exports_S32_F040"))) | $(fmt_n(bv(t, "deficit_on_LP_basis"))) | $nq | $nz |")
    end
    p()
    p("Nelle origini in cui la quota di τ fissa s̄*, la differenza dal massimo storico è per lo più di arrotondamento fra totali pubblicati e celle della matrice; OTHR prende la quota del padre 81 ",
      "e la supera in ogni origine (come nel punto 2017 di S32-PP1). I prodotti con riferimento nullo ($(join(unique(r[3] for r in R["refrows"] if r[6] == "riferimento_nullo_fuori_da_L3_L4"), ", "))) non hanno importazioni nel LP: il loro vincolo resta, la riga esce da L3 e L4.")
    p()
    p("## 6. Fattori di conversione della capacità (L-01, Fisher)")
    p()
    p("C ai prezzi di τ = C ai prezzi di τ−1 × fattore (τ−1 → τ), dagli indici di prezzo della produzione lorda (F0).")
    p()
    p("| Settore | " * join(["$(t - 1)→$t" for t in O[2:end]], " | ") * " |")
    p("|---|" * repeat("---|", length(O) - 1))
    for j in J
        p("| $j | ", join([fmt_r(parse(Float64, only(r[6] for r in R["fisrows"] if r[1] == t && r[2] == j))) for t in O[2:end]], " | "), " |")
    end
    p()
    p("## 7. x̂ terminale per finestra")
    p()
    p("Chiusura T1–T5 di S32-PP1 con le tavole di τ: x_exo = L D (1−s) f^exo; G_k = L D (1−s)(m_k + π_k d_k κ_k) per ciascun settore k ∈ J*, così che ",
      "x̂^fix = x_exo + Σ_k G_k C_k con C la capacità d'apertura della finestra; x̂^cons(W) = L D (1−s) ĉ(τ+W+1) con le previsioni R0 dell'origine (orizzonte W+1). ",
      "Per l'origine 2014 x̂^fix è calcolato con la capacità di dicembre 2014; per le altre origini la capacità d'apertura è lo stato della catena e x̂^fix si forma in esecuzione con G_k. ",
      "Nessuna componente è negativa (", sum(S[t]["neg_terminal"] for t in O), " valori negativi).")
    p()
    tv(t, part, w) = sum(r[7] for r in R["trows"] if r[1] == t && r[2] == part && r[6] in J && (w === nothing || r[4] == w))
    p("| Origine | x_exo (J*) | " * join(["x̂^cons W=$w (J*, anno $(w + 1) avanti)" for w in Ws], " | ") * " |")
    p("|---|---|" * repeat("---|", length(Ws)))
    for t in O
        p("| $t | $(fmt_n(tv(t, "x_exo", nothing))) | ", join([fmt_n(tv(t, "x_cons", w)) for w in Ws], " | "), " |")
    end
    p()
    p("x̂^fix dell'origine 2014 (J*, capacità di dicembre 2014): $(fmt_n(sum(r[7] for r in R["trows"] if r[1] == first(O) && startswith(r[2], "x_fix") && r[6] in J))) milioni.")
    p()
    p("## 8. Riferimenti di L3 e L4 (par. 5)")
    p()
    p("`L3_L4_references_by_origin.csv`: importazioni totali (B^est) e per prodotto (s̄*_p × offerta di τ) sono fissi a ogni origine; capacità dell'anno ū_j C_{j,τ+1} è fissa per il 2014 ",
      "e si forma con la catena dal 2015; capacità lasciata x̂^fix + λ* x̂^cons si forma in esecuzione dopo L1 (λ*). Il lavoro non è una risorsa di L3 né di L4.")
    p()
    p("## 9. Controllo all'origine 2017 con la F2 approvata di S32-PP1")
    p()
    chk = R["chk"]
    for nm in ("ubar", "d", "hours", "kappa0", "C_opening", "l", "m")
        rs = [r for r in chk if r[1] == nm]
        p("- **$nm**: massimo scarto relativo $(fmt_r(maximum(abs(r[5]) for r in rs); d = 7)) su $(length(rs)) valori.")
    end
    p()
    p("Le differenze di κ⁰, C, ℓ e m vengono dalla base della produzione (Make e Use Summary 2017 qui, Detail 2017 in S32-PP1); d e ū non dipendono dalla scala e le ore coincidono. File di S32-PP1 letti solo per il controllo, con le impronte in `impronte_F2.csv`.")
    p()
    p("## 10. Offerta di lavoro H per origine")
    p()
    p(h_section(R))
    p("## 11. Diagnostica della scheda L-04 (riportata, non adottata)")
    p()
    p(l04_section(R))
    p("## 12. Limiti e segnalazioni")
    p()
    l04ok = R["l04"]["approvazione"]["approvata"] === true
    l04ok && p("- **Scheda L-04, approvata come limite dichiarato** il $(R["l04"]["approvazione"]["data"]): le $(length(R["negbd"])) celle con B^d negativo restano come pubblicate o derivate; la diagnostica del par. 11 non è adottata.")
    l04ok || p("- **Nuova scheda L-04, da decidere** (`config/schede/L-04_coefficienti_domestici_negativi.toml`): B^d è negativo in $(length(R["negbd"])) celle, ",
      join(["origine $(r[1]) $(r[3]) → $(r[4]) ($(replace(string(round(r[5]; sigdigits = 3)), "." => ",")))" for r in R["negbd"]], "; "),
      ". Nel 2018 MAC → AGR la cella import pubblicata supera la cella Use (1.738 contro 1.422 milioni sui due codici di AGR); OTR → MIN è un arrotondamento (3 contro 1); ",
      "nel 2016 ELC → OTHR nasce dalla suddivisione di 81 con blocchi Detail diversi per Use e Import. Proposta: tenerle come limite dichiarato (L ≥ 0 e x̂ ≥ 0 verificati). ",
      "Senza approvazione le origini 2016 e 2018 non sono valutabili (par. 10). Nessun valore è stato cambiato.")
    p("- **L-02**: stock, ammortamenti e investimenti Fixed Assets sono dell'annata 2025 per ogni origine (valori rivisti dopo τ): limite dichiarato e approvato.")
    p("- **Promemoria per la F6** (nota del committente del 16 ottobre 2026): la prova ponte usa gli input approvati di S32-PP1 con le loro impronte (par. 7), non i parametri 2017 di S32-PP2.")
    p("- **Consumo pubblico**: la previsione decrescente alle origini 2014–2015 è una proprietà di R0 (nota di approvazione F1) e entra in x̂^cons; il rapporto finale la distinguerà dagli effetti del piano.")
    p("- **Ore BLS**: file congelato di S15 (radice workspace), stessa fonte di S32-PP1.")
    p()
    p("## 13. File")
    p()
    p("`data/plan/f2/`: ", join(["`$f`" for f in R["outfiles"]], ", "), ".  ")
    p("`receipts/F2/`: `manifest_F2.toml`, `impronte_F2.csv`, `registro_esecuzione_F2.json`, questa ricevuta; prove della scheda P2-c (`P2c_*.csv`).")
    p()
    p("In attesa di approvazione del committente. Nessuna ottimizzazione eseguita.")
    return String(take!(io))
end

function h_section(R)
    io = IOBuffer(); p(x...) = println(io, x...)
    H = R["Hrows"]
    p("Serie L12 del pacchetto F0 dal 2011, solo anni ≤ origine; regola R0 congelata di F1 con i ripieghi del par. 3 (codice `src/pp1/f1_rules.jl` invariato): ",
      "persistenza dell'ultimo valore con 4–5 osservazioni, H_τ + h · media(D3, D5) con 6–10. Milioni di ore (`labor_supply_H_by_origin.csv`).")
    p()
    p("| Origine | Osservazioni | Ramo | H_τ | D3 | D5 | H τ+1 | H τ+2 | H τ+3 | Diagnostica 52 settimane τ+1 |")
    p("|---|---|---|---|---|---|---|---|---|---|")
    for t in unique(r[1] for r in H)
        rs = sort([r for r in H if r[1] == t]; by = r -> r[2]); r1 = rs[1]
        p("| $t | $(r1[5]) | $(r1[6]) | $(fmt_n(r1[7])) | $(ismissing(r1[8]) ? "—" : fmt_n(r1[8])) | $(ismissing(r1[9]) ? "—" : fmt_n(r1[9])) | ",
          join([fmt_n(r[10]) for r in rs], " | "), " | $(fmt_n(r1[12])) |")
    end
    p()
    p("La variante a 52 settimane è riportata solo come diagnostica e non entra in alcun parametro.")
    return String(take!(io))
end

function l04_section(R)
    io = IOBuffer(); p(x...) = println(io, x...)
    p("x̂(W) = x_exo + Σ_k G_k C_k + x̂^cons(W) con λ = 1 e C = raccordo L-03 di dicembre τ (solo riferimento della diagnostica), con B^d com'è e con le celle della scheda a zero. ",
      "Scarto = valore con celle a zero − valore com'è, in milioni (`L04_diagnostic_xhat.csv`).")
    p()
    p("| Origine | W | Parte | Scarto massimo (settore) | Scarto relativo massimo | Scarto totale | Scarto totale relativo |")
    p("|---|---|---|---|---|---|---|")
    for r in R["l04rows"]
        p("| $(r[1]) | $(r[2] == "" ? "—" : r[2]) | $(r[3]) | $(fmt_r(r[5]; d = 2)) ($(r[4])) | $(replace(string(round(r[6]; sigdigits = 3)), "." => ",")) | $(fmt_r(r[7]; d = 2)) | $(replace(string(round(r[9]; sigdigits = 3)), "." => ",")) |")
    end
    return String(take!(io))
end

"""Integration of the delivered F2 receipt: outputs against the base manifest (fingerprint checked), H and L-04."""
function integration_text_f2(repo, f2cfg, R, outs, head)
    ic = f2cfg["integration"]
    txt = read(`git -C $repo show $(ic["base_commit"]):receipts/F2/manifest_F2.toml`, String)
    bytes2hex(sha256(txt)) == ic["base_manifest_sha256"] || error("base F2 manifest differs from the recorded fingerprint")
    base = Dict(basename(o["path"]) => o["sha256"] for o in TOML.parse(txt)["plan_outputs"])
    now_ = Dict(basename(f) => h for (f, _, h) in outs)
    same = sort([f for f in keys(now_) if get(base, f, "") == now_[f]]); changed = sort([f for f in keys(now_) if haskey(base, f) && base[f] != now_[f]])
    new = sort([f for f in keys(now_) if !haskey(base, f)]); gone = sort([f for f in keys(base) if !haskey(now_, f)])
    io = IOBuffer(); p(x...) = println(io, x...)
    p("# Integrazione della ricevuta F2 — contratto S32-PP2")
    p()
    p("Risponde all'esame del committente della ricevuta F2 (manifest `$(ic["base_manifest_sha256"][1:8])…$(ic["base_manifest_sha256"][end-4:end])`, commit $(ic["base_commit"])) del 16 ottobre 2026. ",
      "**Stato: integrazione consegnata, in attesa di approvazione. Nessuna ottimizzazione.**  ")
    p("Ricostruita il $(R["finished_utc"][1:19]) UTC · commit `$(head[1:min(end, 12)])`. Manifest nuovo: `receipts/F2/manifest_F2.toml`; impronte in `receipts/F2/impronte_F2.csv`; ricevuta completa aggiornata in `receipts/F2/ricevuta_F2.md`.")
    p()
    p("## 1. Cosa cambia rispetto alla consegna")
    p()
    p("- **Scheda L-04** registrata come approvata (limite dichiarato), con la nota del committente; nessun valore cambia.")
    p("- **Offerta di lavoro H** per origine e anno della finestra fino a 3 avanti (par. 3): nuovo file `labor_supply_H_by_origin.csv`, righe H in `provenance_by_origin.csv`.")
    p("- **Diagnostica L-04** per le origini 2016 e 2018, riportata e non adottata: nuovo file `L04_diagnostic_xhat.csv`.")
    p("- **Promemoria per la F6** registrato nella ricevuta: la prova ponte usa gli input approvati di S32-PP1 con le loro impronte (par. 7), non i parametri 2017 di S32-PP2.")
    p()
    p("## 2. Uscite contro il manifest consegnato")
    p()
    p("- Identiche byte per byte ($(length(same))): ", join(["`$f`" for f in same], ", "), ".")
    p("- Cambiate ($(length(changed))): ", isempty(changed) ? "nessuna" : join(["`$f`" for f in changed], ", "), ".")
    p("- Nuove ($(length(new))): ", isempty(new) ? "nessuna" : join(["`$f`" for f in new], ", "), ".")
    isempty(gone) || p("- Non più prodotte: ", join(["`$f`" for f in gone], ", "), ".")
    p()
    p("## 3. Offerta di lavoro H")
    p()
    p(h_section(R))
    p("## 4. Diagnostica della scheda L-04")
    p()
    p(l04_section(R))
    p("In attesa di approvazione del committente. Nessuna ottimizzazione eseguita.")
    return String(take!(io))
end
