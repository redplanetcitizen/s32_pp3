# Receipt of phase F4 of contract S32-PP3: reproduction of the preliminary verification, recalculation with the inputs of PP3,
# tables of lambda_max and the comparison by input. Descriptive; no reading proposes parameter changes. Pending approval; no tag.

const PP3F4_CODE = ["src/pp3_f4.jl", "src/pp3_f4_receipt.jl", "src/S32PP2.jl", "scripts/build_pp3_f4.jl", "config/pp3/f4.toml", "test/runtests_pp3_f4.jl",
                    "test/runtests.jl"]

const INPUT_LABEL = Dict("f_exo" => "f^exo", "u_bar" => "ū", "capacita" => "capacità", "nessuna_differenza" => "nessuna differenza")

function write_receipt_pp3_f4(R; repo::AbstractString = REPO_ROOT)
    cfg4 = TOML.parsefile(joinpath(repo, "config", "pp3", "f4.toml")); out = joinpath(repo, cfg4["paths"]["out"])
    rdir = joinpath(repo, cfg4["paths"]["receipt"]); mkpath(rdir); prelim = normpath(joinpath(repo, cfg4["paths"]["preliminari"]))
    files = sort(readdir(out))
    outs = [Dict("path" => "$(cfg4["paths"]["out"])/$f", "sha256" => sha256_file(joinpath(out, f))) for f in files]
    inputs = vcat([Dict("path" => f, "sha256" => sha256_file(joinpath(repo, f))) for f in vcat(F4_PP2_TABLES, F4_PP3_TABLES)],
                  [Dict("path" => "s32_pp3_preliminari@$(cfg4["meta"]["preliminari_commit"][1:7])/$f", "sha256" => sha256_file(joinpath(prelim, f)))
                   for f in ("scripts/comune.jl", cfg4["paths"]["preliminari_script"], cfg4["paths"]["preliminari_table"], cfg4["paths"]["preliminari_minima"],
                             "data/passo1/fixed_assets_per_gruppo.csv", "data/passo1/g17_UTL.csv", "data/passo1/g17_utilizzo_industria_totale.csv")])
    m = Dict{String,Any}("contract" => "S32-PP3", "phase" => "F4", "status" => "delivered_pending_approval", "git_head_at_build" => R["commit"],
        "optimizations" => 0, "outputs" => outs, "inputs" => inputs, "code" => Dict(f => sha256_file(joinpath(repo, f)) for f in PP3F4_CODE),
        "preliminari_commit" => cfg4["meta"]["preliminari_commit"], "pp2_commit" => cfg4["meta"]["pp2_commit"],
        "started_utc" => R["started_utc"], "finished_utc" => R["finished_utc"])
    open(io -> TOML.print(io, m; sorted = true), joinpath(rdir, "manifest_F4.toml"), "w")
    write_csv(joinpath(rdir, "impronte_F4.csv"), ["kind", "path", "sha256"],
              vcat([Any["output", o["path"], o["sha256"]] for o in outs], [Any["input", i["path"], i["sha256"]] for i in inputs],
                   [Any["code", f, sha256_file(joinpath(repo, f))] for f in PP3F4_CODE]))
    rd(f) = read_csv_dicts(joinpath(out, f)); num(x) = parse(Float64, x)
    rep = rd("passo0_riproduzione.csv"); C = rd("controlli.csv"); rows = rd("lambda_per_gruppo.csv"); mins = rd("minimi_lambda.csv")
    comp = rd("confronto_preliminare.csv"); dinp = rd("differenze_input_per_gruppo.csv")
    f3(x) = x == "" ? "—" : string(round(num(x); digits = 3)); e(x) = x == "" ? "—" : (v = num(x); abs(v) < 5e-4 ? (v == 0 ? "0" : "≈0") : string(round(v; digits = 3)))
    years = cfg4["origins"]["years"] .+ 1
    io = IOBuffer(); w(x...) = println(io, x...)
    w("# Ricevuta della fase F4 — verifica preliminare senza ottimizzazioni (contratto S32-PP3)")
    w()
    w("**Stato: consegnata, in attesa di approvazione; nessun tag.** Nessuna ottimizzazione: solo aritmetica. La fase è descrittiva e nessuna ",
      "lettura propone cambiamenti di parametri. Costruita dal commit `$(R["commit"][1:12])`; pacchetti F1 e F2 verificati contro i loro manifest; ",
      "tavole di S32-PP2 uguali al repository chiuso (`$(cfg4["meta"]["pp2_commit"][1:7])`, `input_PP2.csv`).")
    w()
    w("## 0. Controllo di riproduzione")
    w()
    w("Lo script dei passi 2–3 della verifica preliminare (`$(cfg4["paths"]["preliminari_script"])` con `scripts/comune.jl`, commit ",
      "`$(cfg4["meta"]["preliminari_commit"][1:7])`) è stato eseguito senza modifiche, con i suoi input e l'ambiente di S32-PP2, in una copia temporanea ",
      "del commit (estratta con `git show`; accanto, un collegamento in sola lettura a `s32_pp2`). Le tavole ricostruite dallo script si confrontano con ",
      "quelle committate e con i valori di controllo del committente; tolleranza $(cfg4["reproduction"]["tolerance"]). Il repository della verifica ",
      "preliminare non è stato toccato. Tempo dello script: $(round(R["reproduction_seconds"]; digits = 1)) s.")
    w()
    w("| Controllo | Voce | Gruppo (riprodotto / riferimento) | Valore | Scarto | Esito |"); w("|---|---|---|---|---|---|")
    for r in rep
        w("| $(r["check"]) | $(r["item"]) | $(r["group_reproduced_vs_reference"]) | $(r["value"] == "" ? "—" : string(round(num(r["value"]); digits = 4))) | ",
          "$(r["abs_difference"] == "" ? "—" : string(round(num(r["abs_difference"]); sigdigits = 3))) | $(r["reproduced"] == "true" ? "riprodotto" : "**NON riprodotto**") |")
    end
    w()
    w("## 1. Ricalcolo con gli input di S32-PP3")
    w()
    w("Per ogni origine τ = 2014–2018, anno τ+1 e gruppo: x_req = L·D·(1 − s)·(ĉ + f^exo + mr) = a + b, con la costruzione della verifica ",
      "preliminare (`closure_parts`, portata in `src/pp3_f4.jl`); a è la parte dal consumo, b la parte fissa (f^exo e mr).")
    w("- L, D, s: F2 di S32-PP2 per origine.")
    w("- ĉ: F1, orizzonte 1 (le previsioni R0 di PP2 riusate dalla F1 di PP3).")
    w("- f^exo: insieme C1 della F1, orizzonte 1; comprende l'investimento previsto E+S dei gruppi privati di J°, che qui sostituisce l'investimento endogeno.")
    w("- mr: manutenzione e reintegro di J\\* con la capacità della catena centrale di PP2 (righe V3a del L1), come nella verifica preliminare.")
    w("- Capacità dell'anno τ+1:")
    w("  - J°: capacità d'apertura 2014 della F2 per τ = 2014; per τ = 2015–2018 la capacità di riferimento della F2 dell'origine τ ",
      "(`C_reference_tau_plus_1`, x_τ · Kq(fine τ)/Kq(fine τ−1) / u), sostituto dichiarato della catena; ū = 1;")
    w("  - UTL: capacità e ū della F2 (G.17 G2211A2), uguali nelle due varianti;")
    w("  - J\\*: ū di PP2 per il raccordo osservato della F2 di PP2 (scheda PP3-06) e, in parallelo, per la capacità d'apertura della catena centrale di PP2.")
    w("- λ_max = (ū·C − b) / a, variante (i), usi esogeni fissi. Importabile: s > 0 e s̄\\* > s (F2 di PP2).")
    w()
    w("| Controllo | Esito | Dettaglio |"); w("|---|---|---|")
    for c in C; startswith(c["check"], "passo 0") && continue; w("| $(c["check"]) | $(c["passed"] == "true" ? "superato" : "**NON superato**") | $(c["detail"]) |"); end
    w()
    w("## 2. Tavole")
    w()
    w("### Minimo di λ_max per anno")
    w()
    w("| Anno | Variante | Capacità di J\\* | Minimo, tutti i gruppi | Gruppo | Minimo, non importabili | Gruppo | Non importabili |"); w("|---|---|---|---|---|---|---|---|")
    for r in mins
        w("| $(r["year"]) | $(r["variant"]) | $(r["jstar_capacity"]) | $(f3(r["min_all_groups"])) | $(r["group_all"]) | $(f3(r["min_non_importable"])) | ",
          "$(r["group_non_importable"]) | $(r["n_non_importable"]) |")
    end
    w()
    w("### λ_max per gruppo e anno (capacità di J\\*: raccordo)")
    w()
    w("| Gruppo | Classe | ", join(["$y prud." for y in years], " | "), " | ", join(["$y ampia" for y in years], " | "), " |")
    w("|---|---|", repeat("---|", 2 * length(years)))
    grp = unique(r["s32"] for r in rows)
    L(g, y, v, jc) = only(r for r in rows if r["s32"] == g && r["year"] == string(y) && r["variant"] == v && r["jstar_capacity"] == jc)
    for g in grp
        w("| $g | $(L(g, years[1], "prudente", "raccordo")["class"]) | ", join([f3(L(g, y, "prudente", "raccordo")["lambda_max_i"]) for y in years], " | "), " | ",
          join([f3(L(g, y, "ampia", "raccordo")["lambda_max_i"]) for y in years], " | "), " |")
    end
    w()
    w("### λ_max dei settori J\\* con la capacità della catena centrale di PP2 (uguale nelle due varianti)")
    w()
    w("| Gruppo | ", join(string.(years), " | "), " |"); w("|---|", repeat("---|", length(years)))
    for g in grp
        L(g, years[1], "prudente", "catena")["class"] == "J*" || continue
        w("| $g | ", join([f3(L(g, y, "prudente", "catena")["lambda_max_i"]) for y in years], " | "), " |")
    end
    w()
    w("Rapporto x_req / (ū·C), produzione x_τ, capacità nelle due varianti, a, b e x_req per gruppo e anno: `lambda_per_gruppo.csv` ",
      "($(length(rows)) righe: 32 gruppi × 5 anni × 2 varianti × 2 capacità di J\\*).")
    w()
    w("## 3. Confronto con la verifica preliminare")
    w()
    w("Base: la tavola della verifica preliminare riprodotta al passo 0 (per la catena di J\\*, la sua colonna diagnostica). Ogni input si sostituisce da ",
      "solo con quello di PP3 (capacità, ū, f^exo, cioè b); l'effetto è la variazione del minimo; l'input che spiega la differenza è quello con l'effetto ",
      "assoluto maggiore, il resto è l'interazione (regola di `config/pp3/f4.toml`, fissata prima del calcolo).")
    w()
    w("| Anno | Variante | Capacità di J\\* | Ambito | Preliminare | PP3 | Differenza | Capacità | ū | f^exo | Interazione | Input |"); w("|---|---|---|---|---|---|---|---|---|---|---|---|")
    for r in comp
        w("| $(r["year"]) | $(r["variant"]) | $(r["jstar_capacity"]) | $(replace(r["scope"], "_" => " ")) | $(f3(r["min_preliminary"])) $(r["group_preliminary"]) | ",
          "$(f3(r["min_PP3"])) $(r["group_PP3"]) | $(e(r["difference"])) | $(e(r["effect_capacita"])) | $(e(r["effect_u_bar"])) | $(e(r["effect_f_exo"])) | ",
          "$(e(r["interaction"])) | $(get(INPUT_LABEL, r["main_input"], r["main_input"])) |")
    end
    w()
    z = cfg4["comparison"]["zero"]; rel(a, b) = abs(a - b) / max(abs(b), 1.0)
    rC = [rel(num(r["C_PP3"]), num(r["C_preliminary"])) for r in dinp]; rU = [rel(num(r["u_bar_PP3"]), num(r["u_bar_preliminary"])) for r in dinp]
    rF = [rel(num(r["f_exo_C1"]), num(r["f_exo_PP2"])) for r in dinp]
    w("Input per gruppo (`differenze_input_per_gruppo.csv`, capacità di J\\* del raccordo, $(length(dinp)) righe), scarto relativo oltre $(z): ",
      "capacità $(count(>(z), rC)) righe (scarto massimo $(round(maximum(rC); sigdigits = 2)), arrotondamento di ū·C / ū), ",
      "ū $(count(>(z), rU)) righe, f^exo $(count(>(z), rF)) righe.")
    w()
    w("## 4. File e impronte")
    w()
    w("- `$(cfg4["paths"]["out"])/`: ", join(["`$f`" for f in files], ", "), ".")
    w("- `receipts/PP3/F4/`: `manifest_F4.toml` (uscite, input, codice), `impronte_F4.csv`, questa ricevuta.")
    w("- Script: `scripts/build_pp3_f4.jl` (`julia --project=. scripts/build_pp3_f4.jl`); passo 0: `$(cfg4["paths"]["preliminari_script"])` della verifica preliminare.")
    w()
    w("In attesa di approvazione del committente. Nessun tag; la F5 richiede una nuova riga di approvazione.")
    write(joinpath(rdir, "ricevuta_F4.md"), String(take!(io)))
    return m
end
