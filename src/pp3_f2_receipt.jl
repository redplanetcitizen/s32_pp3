# Receipt of phase F2 of contract S32-PP3: manifest, provenance of every parameter, Italian receipt with the parameter tables,
# the formula of the terminal parts, the checks, the open cards and the proposal of card E1. Pending approval; no tag.

const PP3F2_PROVENANCE = [
    ("capacita_J0.csv", "capacita d'apertura 2014 e di riferimento dei 20 gruppi; UTL", "C = x_tau x Kq(fine tau)/Kq(fine tau-1) / u; in servizio x_tau / u; UTL: regola della F2 di PP2 su G2211A2",
     ["data/plan/f2/s32_vectors_by_origin.csv", "data/pp3/f0/fixed_assets_s32.csv", "data/pp3/f0/g17_annuale.csv", "data/pp3/f0/g17_mensile.csv", "data/plan/f0/published_totals.csv"]),
    ("utl_g17.csv", "UTL: scala, capacita di dicembre, u_bar", "capacity_origin della F2 di PP2 sulla serie G2211A2", ["data/pp3/f0/g17_mensile.csv", "data/plan/f0/published_totals.csv"]),
    ("kappa_d_J0.csv", "kappa e d dei 21 gruppi, per variante", "metodo delle coppie della F2 di PP2 (config/f2.toml, capital)", ["data/pp3/f0/fixed_assets_s32.csv"]),
    ("pi_J0.csv", "pi dei gruppi privati di J°", "maintenance_and_investment della F2 di PP2: F02E, F02S e quote E, S dell'industria", ["data/pp3/f0/fixed_assets_s32.csv"]),
    ("fisher_J0.csv", "fattori di Fisher dei 21 gruppi", "capacity_price_factors di PP2; figli con l'indice del padre e la produzione assegnata (decisione 1)",
     ["data/plan/f0/go_price_index_summary.csv"]),
    ("produzione_assegnata_figli.csv", "produzione assegnata ai figli dei codici suddivisi", "split_weights della F2 di PP2 sulla riga Make del padre", String[]),
    ("terminale_parti.csv", "parti del terminale T1-T5 per insieme di f^exo e finestra", "formula della sezione 4 della ricevuta",
     ["data/plan/f2/matrices_by_origin.csv", "data/plan/f2/s32_vectors_by_origin.csv", "data/plan/f2/maintenance_m_by_origin.csv", "data/plan/f2/investment_pi_by_origin.csv",
      "data/plan/f2/kappa_d_pairs_by_origin.csv", "data/plan/f1/forecasts_R0.csv", "data/pp3/f1/fexo_C0.csv", "data/pp3/f1/fexo_C1.csv", "data/pp3/f1/fexo_C2_C3.csv"]),
    ("pilota_quote_utl.csv", "quote di divisione di UTL", "decisione 3 del committente, Detail 2017", ["data/pp3/f0/detail_2017_utl.csv"]),
    ("pilota_parametri.csv", "x, q, m, s, s_bar, s_bar*, ore e l di ELE e UTR", "quote Detail 2017; s_bar del padre (config/f2.toml di PP2); ore NAICS",
     ["data/plan/f2/import_caps_by_origin.csv", "data/pp3/f0/ore_naics_utl_pilota.csv", "data/plan/f2/labor_intensity_by_origin.csv"]),
    ("pilota_ripieghi_con_peso.csv", "celle del pilota con ripiego e valore Summary non nullo", "conteggio della decisione 3", String[]),
    ("pilota_prezzi_eia.csv", "p_bar e prezzi per settore 2017 e 2018", "ricavi / vendite: migliaia di dollari per MWh = miliardi di dollari per TWh", ["data/pp3/f0/eia_vendite_ricavi_usa.csv"]),
    ("concordanza_E1_proposta.csv", "scheda E1, proposta", "par. 7 del contratto", String[])]

function write_receipt_pp3_f2(R; repo::AbstractString = REPO_ROOT)
    cfg = TOML.parsefile(joinpath(repo, "config", "pp3", "f2.toml")); out = joinpath(repo, cfg["paths"]["out"])
    rdir = joinpath(repo, cfg["paths"]["receipt"]); mkpath(rdir)
    files = sort(readdir(out))
    outs = [Dict("path" => "$(cfg["paths"]["out"])/$f", "sha256" => sha256_file(joinpath(out, f))) for f in files]
    code = ["src/pp3_f2.jl", "src/pp3_f2_receipt.jl", "src/S32PP2.jl", "scripts/build_pp3_f2.jl", "config/pp3/f2.toml", "test/runtests_pp3_f2.jl"]
    prov = Vector{Vector{Any}}()
    for (f, what, rule, srcs) in PP3F2_PROVENANCE
        push!(prov, Any[f, what, rule, join(["$s:$(first(sha256_file(joinpath(repo, s)), 16))" for s in srcs], "; "), sha256_file(joinpath(out, f))])
    end
    write_csv(joinpath(rdir, "provenienza_F2.csv"), ["file", "parameter", "rule", "sources_sha256_prefix", "sha256"], prov)
    m = Dict{String,Any}("contract" => "S32-PP3", "phase" => "F2", "status" => "delivered_pending_approval", "git_head_at_build" => R["commit"],
        "optimizations" => 0, "outputs" => outs, "code" => Dict(f => sha256_file(joinpath(repo, f)) for f in code),
        "started_utc" => R["started_utc"], "finished_utc" => R["finished_utc"])
    open(io -> TOML.print(io, m; sorted = true), joinpath(rdir, "manifest_F2.toml"), "w")
    write_csv(joinpath(rdir, "impronte_F2.csv"), ["kind", "path", "sha256"],
              vcat([Any["output", o["path"], o["sha256"]] for o in outs], [Any["code", f, sha256_file(joinpath(repo, f))] for f in code]))
    rd(f) = read_csv_dicts(joinpath(out, f))
    C = rd("controlli.csv"); K = rd("schede_aperte.csv"); kd = rd("kappa_d_J0.csv"); cap = rd("capacita_J0.csv"); fis = rd("fisher_J0.csv")
    pp = rd("pilota_parametri.csv"); pe = rd("pilota_prezzi_eia.csv"); e1 = rd("concordanza_E1_proposta.csv"); qs = rd("pilota_quote_utl.csv"); ug = rd("utl_g17.csv")
    g(x; d = 4) = x == "" ? "—" : string(round(parse(Float64, x); sigdigits = d))
    origins = cfg["years"]["origins"]; groups = unique(r["s32"] for r in kd)
    io = IOBuffer(); w(x...) = println(io, x...)
    w("# Ricevuta della fase F2 — parametri per origine (contratto S32-PP3)")
    w()
    w("**Stato: consegnata, in attesa di approvazione; nessun tag.** Nessuna ottimizzazione. Costruita dal commit `$(R["commit"][1:12])`; pacchetti F0 e F1 ",
      "verificati contro i loro manifest; input di S32-PP2 uguali al repository chiuso (`9505ebf`). Gli 11 settori J\\* tengono i parametri della F2 di ",
      "S32-PP2 (contratto, par. 3: «come PP2»), riusati e verificati; questa fase calcola quelli dei 21 gruppi di J°, il terminale esteso e il pilota.")
    w()
    w("## 1. Decisioni del committente (21/10/2026)")
    w()
    w("Registrate come decisioni del committente, prima di ogni calcolo; nessuna diverge dalla proposta dell'esecutore:")
    w("1. **Fattori di Fisher dei gruppi figli** dei codici suddivisi (23, 5412OP, 81): indice di prezzo della produzione lorda del codice padre; nel Fisher il ",
      "peso è la produzione assegnata al figlio dalla regola di divisione della F2 di PP2 (`produzione_assegnata_figli.csv`). Per i figli di un solo padre ",
      "il fattore è il rapporto dell'indice del padre; per PBSR entrano 5411, 55, 561, 562 con la produzione lorda e 5412OP con la produzione assegnata.")
    w("2. **Orizzonte di f^exo nel terminale**: quello dell'anno terminale τ+W+1 della F1 (3 con W = 2, 2 con W = 1); per C0 il registro di PP2, costante.")
    w("3. **Divisione di UTL nel pilota** (Detail 2017): ogni cella Summary che coinvolge il codice 22 si divide con le quote delle celle Detail ",
      "corrispondenti (righe di prodotto nella colonna dell'utilizzatore, colonne d'industria nella riga dell'input, blocco 2 × 2 per 22 × 22; Make, ",
      "importazioni e domanda finale con le stesse regole); se le celle Detail sono vuote, quota del totale di riga o di colonna del codice. ",
      "**Celle Summary con il ripiego: $(R["nfall"]) su $(R["ncells"]); di queste, con valore Summary non nullo: ",
      join(["$(t): $(R["nzfall"][t])" for t in sort(collect(keys(R["nzfall"])))], "; "), "** (nelle altre il ripiego non ha peso, perché la cella Summary è zero). Le celle con peso sono in `pilota_ripieghi_con_peso.csv`: ",
      join(["$(r["origin"]) $(r["table"]) $(r["summary_row"]) × $(r["summary_col"]) ($(r["summary_value_million"]) milioni)" for r in read_csv_dicts(joinpath(out, "pilota_ripieghi_con_peso.csv"))], "; "), ".")
    w()
    w("## 2. Capacità e (κ, d) di J°")
    w()
    w("Capacità d'apertura di fine 2014 (milioni di dollari ai prezzi del 2014, come la capacità di J\\* in PP2) e κ, d per origine. UTL: regola della F2 ",
      "di PP2 sulla serie G2211A2, uguale nelle due varianti; u della variante ampia = B50001 media annua / 100.")
    w()
    for v in cfg["variants"]["names"]
        w("**Variante $(v)**")
        w()
        w("| Gruppo | C d'apertura 2014 | ", join(["κ $t" for t in origins], " | "), " | ", join(["d $t" for t in origins], " | "), " |")
        w("|---|---|", repeat("---|", 2 * length(origins)))
        for gg in groups
            c14 = only(r["C_opening_end_2014"] for r in cap if r["s32"] == gg && r["variant"] == v && r["origin"] == string(origins[1]))
            ks = [g(only(r["kappa"] for r in kd if r["s32"] == gg && r["variant"] == v && r["origin"] == string(t))) for t in origins]
            ds = [g(only(r["d"] for r in kd if r["s32"] == gg && r["variant"] == v && r["origin"] == string(t))) for t in origins]
            w("| $gg | $(g(c14; d = 7)) | ", join(ks, " | "), " | ", join(ds, " | "), " |")
        end
        w()
    end
    w("UTL: ", join(["$(r["origin"]) ū = $(g(r["ubar"])) (picco $(r["ubar_peak_year"]))" for r in ug], "; "), ".")
    w()
    w("## 3. π e fattori di Fisher")
    w()
    w("π dei 19 gruppi privati di J° (GOV e HSG esclusi) per origine in `pi_J0.csv`; il metodo riproduce il π della F2 di PP2 per J\\* (sezione 6).")
    w()
    w("| Gruppo | ", join(["$(t-1)→$t" for t in origins[2:end]], " | "), " |")
    w("|---|", repeat("---|", length(origins) - 1))
    for gg in groups
        w("| $gg | ", join([g(only(r["fisher"] for r in fis if r["s32"] == gg && r["origin"] == string(t)); d = 6) for t in origins[2:end]], " | "), " |")
    end
    w()
    w("## 4. Terminale x̂ esteso")
    w()
    w("Per origine τ, finestra W ∈ {1, 2}, insieme di f^exo e capacità di riferimento C_ref (capacità d'apertura della finestra, data dalla catena in F6):")
    w()
    w("```")
    w("x̂(W) = x_exo(W) + Σ_{k ∈ K} G_k · C_ref,k  +  λ · x_cons(W)")
    w("x_exo(W)  = L D (1 − s) f^exo(insieme, τ, h = W + 1)        parte fissa: f^exo della F1, con l'investimento esogeno di GOV e HSG")
    w("G_k       = L D (1 − s) (m_k + π_k d_k κ_k)                 J*: m, π, d, κ della F2 di PP2; J°: m_k = 0 (manutenzione dentro B)")
    w("G_GOV = G_HSG = 0                                            investimento esogeno, già nel f^exo; nessuna capacità ferma in J°")
    w("x_cons(W) = L D (1 − s) ĉ(τ + W + 1)                        parte proporzionale a λ")
    w("K = J* per C0 e C1; K = J* ∪ J° per C2 (κ, d prudenti) e C3 (κ, d ampi)")
    w("```")
    w()
    w("L, D e s sono quelli della F2 di PP2 per l'origine. Parti in `terminale_parti.csv`; le prove d'identità sono della F3 (nota n. 1, §5).")
    w()
    w("## 5. Pilota (origini 2017 e 2018)")
    w()
    w("Quote di divisione: $(length(qs)) quote per $(R["ncells"]) celle Summary in `pilota_quote_utl.csv` (Use, Make, Import, compresa la domanda finale); ripiego in $(R["nfall"]) celle. ",
      "Le colonne delle industrie 2211xx della matrice import Detail 2017 non erano nel taglio della F0: lette qui dalla stessa tavola d'archivio. ",
      "Le celle vuote della Detail valgono zero (nota BEA), come nelle somme della F0 di PP2.")
    w()
    w("| Origine | Gruppo | x | quota di UTL | q | m | s(τ) | s̄ (di UTL) | s̄* | ore | ℓ |")
    w("|---|---|---|---|---|---|---|---|---|---|---|")
    for r in pp
        w("| $(r["origin"]) | $(r["s32"]) | $(g(r["x_million"]; d = 7)) | $(g(r["output_share_of_UTL"])) | $(g(r["q_million"]; d = 7)) | $(g(r["imports_million"])) | ",
          "$(g(r["import_share_tau"])) | $(g(r["sbar_parent_UTL"])) | $(g(r["sbar_star"])) | $(g(r["hours_million"])) | $(g(r["l_hours_per_thousand_usd"])) |")
    end
    w()
    w("Prezzi EIA (miliardi di dollari per TWh): ", join(["$(r["year"]) $(lowercase(r["sector"])) $(g(r["price_billion_usd_per_TWh"]))" for r in pe], "; "), ".")
    w()
    w("**Scheda E1 — concordanza EIA–S32, da approvare** (`concordanza_E1_proposta.csv`):")
    w()
    w("| Voce | Settore EIA | Base |"); w("|---|---|---|")
    for r in e1; w("| $(r["item"]) | $(r["eia_sector"]) | $(r["basis"]) |"); end
    w()
    w("Le righe marcate «proposta» (consumo pubblico, altre colonne d'investimento) non sono scritte nel par. 7: le propongo, decide il committente.")
    w()
    w("## 6. Controlli")
    w()
    w("| Controllo | Esito | Dettaglio |"); w("|---|---|---|")
    for c in C; w("| $(c["check"]) | $(c["passed"] == "true" ? "superato" : "**NON superato**") | $(c["detail"]) |"); end
    w()
    w("## 7. Schede")
    w()
    w("| Scheda | Oggetto | Dettaglio |"); w("|---|---|---|")
    for k in K; w("| $(k["card"]) | $(k["object"]) | $(k["detail"]) |"); end
    w()
    w("Una violazione di dominio apre la scheda P3 per quel parametro e non ferma la fase (nota n. 1, §3). Nessun dato mancante è stato convertito in zero.")
    w()
    w("## 8. Provenienza e file")
    w()
    w("Per ogni file di parametri: regola, fonti con impronta e impronta del file in `receipts/PP3/F2/provenienza_F2.csv`; manifest `manifest_F2.toml`, ",
      "impronte `impronte_F2.csv`. Parametri di J\\* riusati dalla F2 di PP2: `kappa_d_pairs_by_origin.csv`, `investment_pi_by_origin.csv`, ",
      "`maintenance_m_by_origin.csv`, `capacity_price_factors_by_origin.csv`, `import_caps_by_origin.csv`, `s32_vectors_by_origin.csv`, `matrices_by_origin.csv`.")
    w()
    w("In attesa di approvazione del committente, compresa la scheda E1. Nessun tag; la F3 richiede una nuova riga di approvazione.")
    write(joinpath(rdir, "ricevuta_F2.md"), String(take!(io)))
    return m
end
