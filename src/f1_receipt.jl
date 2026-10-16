# Receipt of F1 (S32-PP2): manifest with fingerprints, run record and the Italian receipt. Pending approval.

fmt_p(v; d = 2) = ismissing(v) ? "—" : replace(string(round(100 * v; digits = d)), "." => ",") * "%"

function write_receipt_f1(repo, f1cfg, R)
    rdir = joinpath(repo, "receipts", "F1"); mkpath(rdir)
    outdir = joinpath(repo, "data", "plan", "f1")
    head, dirty = git_state(repo)
    outs = [(joinpath("data/plan/f1", f), filesize(joinpath(outdir, f)), sha256_file(joinpath(outdir, f))) for f in sort(readdir(outdir))]
    code = [(f, filesize(joinpath(repo, f)), sha256_file(joinpath(repo, f))) for f in code_files_pp2(repo)]
    vend = "src/vendor/s15/DemandForecast.jl"
    inputs = [(f, sha256_file(joinpath(repo, f))) for f in ("config/f1.toml", "config/f0.toml", "config/sources.toml",
              "config/s32_classification.toml", "config/provenienza_S32PP1.toml", "receipts/F0/manifest_F0.toml", vend)]
    write_csv(joinpath(rdir, "impronte_F1.csv"), ["kind", "path", "bytes", "sha256"],
              vcat([Any["input", f, filesize(joinpath(repo, f)), h] for (f, h) in inputs],
                   [Any["source", s["path"], get(s, "bytes", missing), get(s, "sha256", missing)] for s in R["sources"]],
                   [Any["code", f, b, h] for (f, b, h) in code], [Any["plan_output", f, b, h] for (f, b, h) in outs]))
    manifest = Dict{String,Any}("contract" => "S32-PP2", "phase" => "F1", "status" => "delivered_pending_approval",
        "built_utc" => R["finished_utc"], "git_head_at_build" => head, "git_uncommitted_code_changes_at_build" => String.(dirty),
        "lp_solves" => 0, "rule" => "R0", "rule_reselected" => false, "max_year_read" => R["max_read"],
        "inputs" => Dict(f => h for (f, h) in inputs), "code" => Dict(f => h for (f, _, h) in code),
        "plan_outputs" => [Dict("path" => f, "bytes" => b, "sha256" => h) for (f, b, h) in outs])
    open(io -> TOML.print(io, manifest; sorted = true), joinpath(rdir, "manifest_F1.toml"), "w")
    vers, jv = manifest_versions(repo)
    open(io -> JSON.json(io, Dict("phase" => "F1", "started_utc" => R["started_utc"], "finished_utc" => R["finished_utc"], "git_head" => head,
        "git_uncommitted" => String.(dirty), "julia" => string(VERSION), "packages" => vers, "read_log_entries" => length(READ_LOG),
        "max_year_read" => R["max_read"], "lp_solves" => 0); pretty = true), joinpath(rdir, "registro_esecuzione_F1.json"), "w")
    write(joinpath(rdir, "ricevuta_F1.md"), receipt_text_f1(f1cfg, R, head, dirty))
end

function receipt_text_f1(f1cfg, R, head, dirty)
    io = IOBuffer(); p(x...) = println(io, x...); y = f1cfg["years"]
    p("# Ricevuta della fase F1 — contratto S32-PP2")
    p()
    p("Previsioni R0 per origine $(first(y["origins"]))–$(last(y["origins"])) e orizzonte $(first(y["horizons"]))–$(last(y["horizons"])), ai prezzi dell'origine; ",
      "valutazione a posteriori degli orizzonti 3 e 4, solo descrittiva. **Stato: consegnata, in attesa di approvazione. Nessuna ottimizzazione; R0 non si riseleziona.**  ")
    p("Costruita il $(R["finished_utc"][1:19]) UTC · commit `$(head[1:min(end, 12)])`", isempty(dirty) ? "" : " · codice non committato al momento della build", ". Anno massimo letto: **$(R["max_read"])**.")
    p()
    p("## Regole ereditate e input")
    p()
    p("- **R0 congelata** (par. 3): c_τ + h · mediana(g3, g5, g10), con i ripieghi di S32-PP1 (6–10 osservazioni: media di D3 e D5; meno di 6: persistenza). Codice `src/pp1/f1_rules.jl` e `src/pp1/f1_forecast.jl` copiato invariato da S32-PP1 (commit b1260fb).")
    p("- **Deflatori**: regola L08 di S32-PP1, invariata (`src/pp1/f1_data.jl`): prezzi dell'origine dagli indici PCE T20404 con i pesi del ponte PCE Summary; pubblico T30904.")
    p("- **Serie**: famiglie F010 per i 32 gruppi; pubblico sola serie GOV (L03 di S32-PP1, confermata il 16 ottobre 2026).")
    p("- **Valori nominali**: dal pacchetto F0 di S32-PP2 (impronte verificate sul manifest F0), colonna `value_under_P2_proposal`, cioè con i punti (a) e (d) di P2 approvati.")
    p()
    nb = length(R["brows"]); okb = count(r -> r[6] == true, R["brows"])
    pp1fail = count(v -> !v, values(R["pp1b"]))
    p("**Condizione (b) di L02 negli anni benchmark** (P2, approvata): $(okb) celle \"...\" su $(nb) delle colonne di consumo nei benchmark 2007, 2012 e 2017 hanno tutti i figli Detail vuoti. ",
      "Lettura più stretta di S32-PP1 (ogni cella \"...\" di ogni anno $(y["first"])–$(y["last_read"]) con i figli Detail vuoti in tutti e tre i benchmark): ",
      "$(count(r -> r[4] == true, R["strict"])) celle su $(length(R["strict"])) la soddisfano",
      all(r -> r[4] == true, R["strict"]) ? ": le due letture danno lo stesso esito." : "; le altre sono in `condition_b_strict_reading.csv`.")
    p()
    p("**Quote dei codici suddivisi** (P2 (d), ultimo benchmark ≤ origine: 2012 per le origini 2014–2016, 2017 per 2017–2018), componente famiglie:")
    p()
    p("| Benchmark | Padre | Gruppo | Valore figli | Valore padre | Quota |")
    p("|---|---|---|---|---|---|")
    for r in R["shrows"]; r[1] == 2007 && continue; p("| $(r[1]) | $(r[2]) | $(r[4]) | $(fmt_n(r[5])) | $(fmt_n(r[6])) | $(r[8] == "quota" ? fmt_p(r[7]) : "padre nullo") |"); end
    p()
    br = Dict{String,Int}(); for r in R["urows"]; br[r[9]] = get(br, r[9], 0) + 1; end
    p("Rami di R0 usati (unità × origine × orizzonte): ", join(["$k $v" for (k, v) in sort(collect(br))], "; "), ". Con le serie dal 1997 ogni origine ha almeno 18 osservazioni.")
    p()
    p("## Previsioni (milioni di dollari ai prezzi dell'origine)")
    p()
    p("| Origine | Componente | h = 1 | h = 2 | h = 3 | h = 4 |")
    p("|---|---|---|---|---|---|")
    for t in y["origins"], c in ("households", "government")
        vals = [sum(r[7] for r in R["frows"] if r[2] == t && r[3] == h && r[6] == c) for h in y["horizons"]]
        p("| $t | $c | ", join(fmt_n.(vals), " | "), " |")
    end
    p()
    p("Le previsioni per gruppo S32, componente, origine e orizzonte sono in `data/plan/f1/forecasts_R0.csv`; per unità di previsione in `forecasts_R0_units.csv`.")
    p()
    p("## Valutazione a posteriori (solo descrittiva)")
    p()
    p("WAPE di S32-PP1 su previsto e osservato alla stessa base (prezzi dell'origine r, quote dell'ultimo benchmark ≤ r), origini r ≥ $(y["validation_origin_first"]) con r + h ≤ $(y["last_read"]) (solo dati dell'area del piano). ",
      "La persistenza P è riportata come riferimento ingenuo: nessuna regola si seleziona.")
    p()
    p("| Regola | Orizzonte | Coppie serie × origine | WAPE |")
    p("|---|---|---|---|")
    for r in R["wape"]; p("| $(r[2]) | $(r[3]) | $(r[4]) | $(fmt_p(r[7])) |"); end
    p()
    p("WAPE degli orizzonti 3 e 4 con le sole coppie disponibili a ciascuna origine (r + h ≤ τ, par. 9):")
    p()
    p("| Origine τ | Regola | Orizzonte | Origini r usate | WAPE |")
    p("|---|---|---|---|---|")
    for r in R["cutoff"]; r[3] in y["evaluated_horizons"] || continue; p("| $(r[1]) | $(r[2]) | $(r[3]) | $(r[4]) | $(fmt_p(r[7])) |"); end
    p()
    early = [r for r in R["cutoff"] if r[3] in y["evaluated_horizons"]]
    worse = [(r[1], r[3]) for r in early if r[2] == "R0" && any(q -> q[1] == r[1] && q[3] == r[3] && q[2] != "R0" && !ismissing(q[7]) && q[7] < r[7], early)]
    p("Lettura: su tutte le origini r da $(y["validation_origin_first"]) a $(y["last_read"]) − h, R0 ha WAPE minore della persistenza a ogni orizzonte. ",
      isempty(worse) ? "" : "Con le sole coppie disponibili alle origini più vicine la persistenza ha WAPE minore negli orizzonti " *
      join(["$(h) all'origine $(t)" for (t, h) in worse], ", ") * ": è il limite dichiarato del par. 3 (gli orizzonti oltre 2 non erano validati).")
    p()
    p("La valutazione non ha effetto sulla regola: R0 resta la regola di tutte le origini e di tutti gli orizzonti.")
    return String(take!(io))
end
