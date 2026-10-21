# Receipt of phase F1 of contract S32-PP3: manifest with source, unit and SHA-256 of every output, and the Italian receipt.
# Pending approval; the tag s32-pp3-F1 is created only after the approval of the committente.

const PP3F1_OUTPUT_META = Dict(
    "chat_riuso.csv" => ("previsioni R0 di c-cappello della F1 di S32-PP2, riusate", "milioni di dollari ai prezzi dell'origine"),
    "quota_J_star_investimento.csv" => ("Fixed Assets 3.7E e 3.7S (pacchetto F0) e colonne F02E, F02S della Use Summary (F0 di S32-PP2)", "milioni di dollari correnti; quota"),
    "pesi_suddivisione.csv" => ("regola della F2 di S32-PP2 (split_weights), Use Detail dell'ultimo benchmark <= origine", "pesi"),
    "deflatori.csv" => ("indice di c-cappello (L08 della F1 di S32-PP2) o indice della produzione lorda (scheda L-PP3-F1-DEFL)", "rapporto P_origine / P_anno"),
    "serie_prezzi_origine.csv" => ("pacchetto F0 di S32-PP3, suddivisione e deflatori sopra", "milioni di dollari ai prezzi dell'origine"),
    "previsioni_componenti.csv" => ("R0 della F1 di S32-PP2 (stesso ripiego); scorte: media tau-2..tau", "milioni di dollari ai prezzi dell'origine"),
    "fexo_C0.csv" => ("registro f^exo della F2 di S32-PP2, invariato", "milioni di dollari correnti dell'origine (= prezzi dell'origine)"),
    "fexo_C1.csv" => ("regola del par. 3, con l'investimento E+S dei gruppi privati di J°", "milioni di dollari ai prezzi dell'origine"),
    "fexo_C2_C3.csv" => ("regola del par. 3, senza l'investimento E+S dei gruppi privati di J°", "milioni di dollari ai prezzi dell'origine"),
    "valutazione_a_posteriori.csv" => ("previsioni contro valori osservati sulla stessa base, anni obiettivo fino al 2018", "milioni di dollari ai prezzi dell'origine"),
    "valutazione_wape.csv" => ("WAPE per componente e orizzonte, solo descrittiva", "rapporto"),
    "input_PP2.csv" => ("repository s32_pp2, commit 9505ebf", "-"),
    "schede_aperte.csv" => ("schede della fase", "-"),
    "controlli.csv" => ("controlli della fase", "-"))

function write_receipt_pp3_f1(R; repo::AbstractString = REPO_ROOT)
    cfg = TOML.parsefile(joinpath(repo, "config", "pp3", "f1.toml")); out = joinpath(repo, cfg["paths"]["out"])
    rdir = joinpath(repo, cfg["paths"]["receipt"]); mkpath(rdir)
    files = sort(readdir(out))
    all(f -> haskey(PP3F1_OUTPUT_META, f), files) || error("output without metadata: $(join(setdiff(files, keys(PP3F1_OUTPUT_META)), ", "))")
    outs = [Dict("path" => "$(cfg["paths"]["out"])/$f", "sha256" => sha256_file(joinpath(out, f)), "fonte" => PP3F1_OUTPUT_META[f][1],
                 "unita" => PP3F1_OUTPUT_META[f][2]) for f in files]
    code = ["src/pp3_f1.jl", "src/pp3_f1_receipt.jl", "src/S32PP2.jl", "scripts/build_pp3_f1.jl", "config/pp3/f1.toml",
            "config/pp3/schede/L-PP3-F1-DEFL.toml", "test/runtests_pp3_f1.jl"]
    m = Dict{String,Any}("contract" => "S32-PP3", "phase" => "F1", "status" => "delivered_pending_approval",
        "contract_sha256" => cfg["meta"]["contract_sha256"], "note_sha256" => cfg["meta"]["note_sha256"], "git_head_at_build" => R["commit"],
        "optimizations" => 0, "outputs" => outs, "code" => Dict(f => sha256_file(joinpath(repo, f)) for f in code),
        "fexo_sets" => Dict(s => sha256_file(joinpath(out, "fexo_$(s).csv")) for s in ("C0", "C1", "C2_C3")),
        "started_utc" => R["started_utc"], "finished_utc" => R["finished_utc"])
    open(io -> TOML.print(io, m; sorted = true), joinpath(rdir, "manifest_F1.toml"), "w")
    write_csv(joinpath(rdir, "impronte_F1.csv"), ["kind", "path", "sha256"],
              vcat([Any["output", o["path"], o["sha256"]] for o in outs], [Any["code", f, sha256_file(joinpath(repo, f))] for f in code]))
    rd(f) = read_csv_dicts(joinpath(out, f))
    C = rd("controlli.csv"); K = rd("schede_aperte.csv"); Wp = rd("valutazione_wape.csv"); Fc = rd("previsioni_componenti.csv")
    D = rd("deflatori.csv"); c1 = rd("fexo_C1.csv"); c2 = rd("fexo_C2_C3.csv"); c0 = rd("fexo_C0.csv")
    g(x; d = 3) = x == "" ? "—" : string(round(parse(Float64, x); sigdigits = d))
    io = IOBuffer(); w(x...) = println(io, x...)
    w("# Ricevuta della fase F1 — previsioni (contratto S32-PP3)")
    w()
    w("**Stato: consegnata, in attesa di approvazione; nessun tag.** Nessuna ottimizzazione. Nessun parametro e nessuna capacità: sono della F2.")
    w()
    w("- Contratto SHA-256 `$(cfg["meta"]["contract_sha256"])`; nota interpretativa n. 1 SHA-256 `$(cfg["meta"]["note_sha256"])` (la F1 non applica ",
      "sezioni della nota: il §3 è della F2, i §2, §4, §5, §6 della F3, il §7 del rapporto finale).")
    w("- Costruita dal commit `$(R["commit"][1:12])`. Pacchetto F0 (tag `s32-pp3-F0`) verificato contro il suo manifest; input di S32-PP2 uguali al ",
      "repository chiuso (`9505ebf`).")
    w("- Origini $(join(cfg["years"]["origins"], ", ")); storia $(cfg["years"]["first"])–τ; orizzonti di f^exo $(join(cfg["years"]["horizons"], ", ")).")
    w()
    w("## 1. Consumo previsto ĉ")
    w()
    w("Riuso delle previsioni R0 della F1 di S32-PP2, senza ricalcolo: `data/plan/f1/forecasts_R0.csv` e `forecasts_R0_units.csv`, ",
      "impronte uguali al manifest F1 di PP2 e al repository chiuso (`data/pp3/f1/chat_riuso.csv`). Origini 2014–2018, orizzonti 1–4, prezzi di τ.")
    w()
    w("## 2. Componenti di f^exo")
    w()
    w("| Componente | Colonne | Regola |")
    w("|---|---|---|")
    for (c, cols) in (("scorte", cfg["components"]["scorte"]), ("esportazioni", cfg["components"]["esportazioni"]),
                      ("investimento pubblico", cfg["components"]["investimento_pubblico"]), ("abitativo", cfg["components"]["abitativo"]),
                      ("IPP privati", cfg["components"]["IPP_privati"]), ("investimento E+S dei gruppi privati di J°", cfg["components"]["investimento_ES_J0_privati"]))
        w("| $c | $(join(cols, ", ")) | $(c == "scorte" ? "media degli anni τ−2, τ−1, τ ai prezzi di τ, costante sugli orizzonti" : "R0 di S32-PP2 sulla serie 1997–τ ai prezzi di τ, stesso ripiego") |")
    end
    w()
    w("**Come si applica la regola:**")
    w("- *Prezzi.* Ogni valore annuo si porta ai prezzi di τ prima della media o di R0. Indice di ĉ (L08 della F1 di PP2: indici T20404 con i pesi del ",
      "ponte PCE) per tutti i prodotti, salvo SPLIT_23, BMR, CONR (indice della produzione lorda del codice 23) e ITS (codice 5415), come la ",
      "scheda L-PP3-F1-DEFL. L'indice esiste per ogni anno e prodotto con un valore non nullo: nessuna fermata. Rapporti in `deflatori.csv`.")
    w("- *Codici suddivisi.* SPLIT_23, SPLIT_5412OP e SPLIT_81 si dividono fra i gruppi con la regola della F2 di PP2 (`split_weights` sul blocco ",
      "della Use Detail dell'ultimo benchmark ≤ τ, per colonna). Gli stessi pesi dell'origine τ si applicano a ogni anno della storia, ",
      "perché la regola richiede un benchmark ≤ τ e prima del 2007 non ce n'è; i valori di τ così divisi coincidono con il registro della F2 ",
      "(controllo in sezione 4). Pesi in `pesi_suddivisione.csv`.")
    w("- *R0 per componente e prodotto.* Le colonne di una componente (per esempio le nove dell'investimento pubblico) si sommano per ",
      "gruppo ai prezzi di τ, poi R0 si applica alla serie della componente. R0 tronca a zero, come in PP2; le scorte, una media, possono essere negative.")
    w("- *Investimento E+S dei 21 gruppi senza capacità in PP2.* **Interpretazione del committente**: il §3 del contratto non nomina questa ",
      "componente. È la componente `J_scoperti` del registro della F2 di PP2: (1 − s_E) F02E + (1 − s_S) F02S, con s_E e s_S quote ",
      "dell'investimento E e S di J\\* (Fixed Assets 3.7E e 3.7S del pacchetto F0) sul totale delle colonne. Prevista con R0 per prodotto; entra ",
      "solo in C1, mentre in C2 e C3 è zero perché diventa investimento endogeno. F02E e F02S per prodotto vengono dalla F0 di PP2 (input ",
      "riusato e verificato in F0), perché il pacchetto F0 di PP3 contiene solo le colonne esogene.")
    w()
    w("## 3. Tre insiemi di f^exo")
    w()
    w("| Insieme | File | SHA-256 | Contenuto |")
    w("|---|---|---|---|")
    for (s, f, txt) in (("C0", "fexo_C0.csv", "registro della F2 di PP2, invariato, costante nella finestra come in PP2"),
                        ("C1", "fexo_C1.csv", "regola della sezione 2, compreso l'investimento E+S dei gruppi privati di J°"),
                        ("C2 e C3", "fexo_C2_C3.csv", "regola della sezione 2, senza l'investimento E+S dei gruppi privati di J°"))
        w("| $s | `data/pp3/f1/$f` | `$(sha256_file(joinpath(out, f)))` | $txt |")
    end
    w()
    tot(rows, col, tau, h) = sum(parse(Float64, r[col]) for r in rows if r["origin"] == string(tau) && r["horizon"] == string(h))
    w("Totali per origine, orizzonte 1 (milioni di dollari ai prezzi dell'origine):")
    w()
    w("| Origine | C0 | C1 | C2 e C3 | C1 − C2 |")
    w("|---|---|---|---|---|")
    for tau in cfg["years"]["origins"]
        a = tot(c0, "f_exo_million", tau, 1); b = tot(c1, "f_exo_million_origin_prices", tau, 1); c = tot(c2, "f_exo_million_origin_prices", tau, 1)
        w("| $tau | $(round(a; digits = 0)) | $(round(b; digits = 0)) | $(round(c; digits = 0)) | $(round(b - c; digits = 0)) |")
    end
    w()
    w("## 4. Controlli")
    w()
    w("| Controllo | Esito | Dettaglio |")
    w("|---|---|---|")
    for c in C; w("| $(c["check"]) | $(c["passed"] == "true" ? "superato" : "**NON superato**") | $(c["detail"]) |"); end
    w()
    w("## 5. Valutazione a posteriori (solo descrittiva)")
    w()
    w("Previsioni contro valori osservati sulla stessa base (prezzi di τ, suddivisione di τ), per gli anni obiettivo presenti nel pacchetto F0, ",
      "cioè fino al 2018. Nessuna regola si sceglie o si cambia guardando questa tavola. Dettaglio per gruppo in `valutazione_a_posteriori.csv`.")
    w()
    w("| Componente | Orizzonte | Origini | WAPE |")
    w("|---|---|---|---|")
    for r in Wp; w("| $(r["component"]) | $(r["horizon"]) | $(r["n_origins"]) | $(g(r["wape"])) |"); end
    w()
    w("## 6. Schede")
    w()
    w("| Scheda | Oggetto | Dettaglio | Stato |"); w("|---|---|---|---|")
    for k in K; w("| $(k["card"]) | $(k["object"]) | $(k["detail"]) | $(k["rule"]) |"); end
    w()
    w("Nessun dato mancante è stato convertito in zero.")
    w()
    w("## 7. File")
    w()
    w("- `data/pp3/f1/`: ", join(["`$(basename(o["path"]))`" for o in outs], ", "), ".")
    w("- `receipts/PP3/F1/`: `manifest_F1.toml` (fonte, unità e impronta di ogni file, impronte dei tre insiemi), `impronte_F1.csv`, questa ricevuta.")
    w("- Codice: `src/pp3_f1.jl`, `src/pp3_f1_receipt.jl`, `scripts/build_pp3_f1.jl`, `config/pp3/f1.toml`, `config/pp3/schede/L-PP3-F1-DEFL.toml`, `test/runtests_pp3_f1.jl`.")
    w()
    w("In attesa di approvazione del committente. Nessun tag; la F2 richiede una nuova riga di approvazione.")
    write(joinpath(rdir, "ricevuta_F1.md"), String(take!(io)))
    return m
end
