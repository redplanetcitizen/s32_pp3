# Receipt of F0 (S32-PP2): manifest with fingerprints of sources, code and outputs (plan and observed areas apart),
# run record and the Italian receipt. Delivered pending approval: no approval is written here.

fmt_n(v) = ismissing(v) ? "—" : replace(string(round(Int, v)), r"(?<=\d)(?=(\d{3})+$)" => ".")
fmt_f(v; d = 4) = ismissing(v) ? "—" : replace(string(round(v; digits = d)), "." => ",")

code_files_pp2(repo) = sort(vcat(["Project.toml", "Manifest.toml"],
    ["src/" * f for f in readdir(joinpath(repo, "src")) if endswith(f, ".jl")],
    ["src/pp1/" * f for f in readdir(joinpath(repo, "src", "pp1")) if endswith(f, ".jl")],
    ["scripts/" * f for f in readdir(joinpath(repo, "scripts")) if endswith(f, ".jl")]))

function write_receipt_f0(repo, cfg, R)
    rdir = joinpath(repo, "receipts", "F0"); mkpath(rdir)
    head, dirty = git_state(repo)
    contract = "contract/S32_PP2_Contratto.md"
    files(area) = (d = joinpath(repo, cfg["areas"][area]); [(joinpath(cfg["areas"][area], f), filesize(joinpath(d, f)), sha256_file(joinpath(d, f))) for f in sort(readdir(d))])
    outp = files("plan"); outo = files("observed")
    code = [(f, filesize(joinpath(repo, f)), sha256_file(joinpath(repo, f))) for f in code_files_pp2(repo)]
    cfgs = [(f, filesize(joinpath(repo, f)), sha256_file(joinpath(repo, f))) for f in sort(vcat(
        ["config/" * f for f in readdir(joinpath(repo, "config")) if endswith(f, ".toml")],
        ["config/schede/" * f for f in readdir(joinpath(repo, "config", "schede")) if endswith(f, ".toml")]))]
    write_csv(joinpath(rdir, "impronte_F0.csv"), ["kind", "path", "bytes", "sha256"],
              vcat([Any["contract", contract, filesize(joinpath(repo, contract)), sha256_file(joinpath(repo, contract))]],
                   [Any["source", s["path"], get(s, "bytes", missing), get(s, "sha256", missing)] for s in R["sources"]],
                   [Any["code", f, b, h] for (f, b, h) in code], [Any["config", f, b, h] for (f, b, h) in cfgs],
                   [Any["plan_output", f, b, h] for (f, b, h) in outp], [Any["observed_output", f, b, h] for (f, b, h) in outo]))
    manifest = Dict{String,Any}("contract" => "S32-PP2", "phase" => "F0", "status" => "delivered_pending_approval",
        "contract_sha256" => sha256_file(joinpath(repo, contract)), "built_utc" => R["finished_utc"], "git_head_at_build" => head,
        "git_uncommitted_code_changes_at_build" => String.(dirty), "lp_solves" => 0, "plan_parameters" => 0,
        "max_year_read_for_plan" => R["max_plan_read"], "pp1_origin_commit" => R["origin_commit"],
        "sources" => Dict(s["id"] => Dict("path" => s["path"], "sha256" => get(s, "sha256", ""), "status" => s["status"]) for s in R["sources"]),
        "code" => Dict(f => h for (f, _, h) in code), "config" => Dict(f => h for (f, _, h) in cfgs),
        "plan_outputs" => [Dict("path" => f, "bytes" => b, "sha256" => h) for (f, b, h) in outp],
        "observed_outputs" => [Dict("path" => f, "bytes" => b, "sha256" => h) for (f, b, h) in outo])
    open(io -> TOML.print(io, manifest; sorted = true), joinpath(rdir, "manifest_F0.toml"), "w")
    vers, jv = manifest_versions(repo)
    open(io -> JSON.json(io, Dict("phase" => "F0", "started_utc" => R["started_utc"], "finished_utc" => R["finished_utc"],
        "git_head" => head, "git_uncommitted" => String.(dirty), "julia" => string(VERSION), "manifest_julia" => jv, "packages" => vers,
        "read_log_entries" => length(READ_LOG), "max_year_read_for_plan" => R["max_plan_read"], "lp_solves" => 0); pretty = true),
        joinpath(rdir, "registro_esecuzione_F0.json"), "w")
    write(joinpath(rdir, "ricevuta_F0.md"), receipt_text(repo, cfg, R, head, dirty, manifest))
end

function receipt_text(repo, cfg, R, head, dirty, manifest)
    io = IOBuffer(); p(x...) = println(io, x...)
    y = cfg["years"]
    p("# Ricevuta della fase F0 — contratto S32-PP2")
    p()
    p("Piano pluriennale con capacità ferma e orizzonte mobile. Contratto `contract/S32_PP2_Contratto.md`, SHA-256 `$(manifest["contract_sha256"])`. ",
      "**Stato: consegnata, in attesa di approvazione. Nessuna ottimizzazione, nessun parametro del piano.**  ")
    p("Costruita il $(R["finished_utc"][1:19]) UTC · commit `$(head[1:min(end, 12)])`", isempty(dirty) ? "" : " · codice non committato al momento della build", ".")
    p()
    p("## Aree separate e vincolo temporale")
    p()
    p("- `$(cfg["areas"]["plan"])`: dati per le origini $(first(y["origins"]))–$(last(y["origins"])), solo anni ≤ $(y["plan_last"]). Ogni origine legge solo gli anni ≤ origine (`inputs_by_origin.csv`). Anno massimo letto per il piano: **$(R["max_plan_read"])**.")
    p("- `$(cfg["areas"]["observed"])`: dati osservati $(first(y["observed"]))–$(last(y["observed"])) per il valutatore, archiviati a parte; il codice del piano non legge questa cartella (prova automatica).")
    p("- Nessun dato mancante diventa zero: un valore di gruppo che contiene una cella \"...\" resta vuoto; il valore che avrebbe con la proposta della scheda P2 è in una colonna distinta, mai attivata.")
    p()
    p("## Codice riusato da S32-PP1")
    p()
    p("Copiati da git al commit `$(R["origin_commit"])` (tag `s32-pp1-F6`), byte per byte, con impronta verificata a ogni build (`config/provenienza_S32PP1.toml`). Unica modifica dichiarata: nome e uuid del pacchetto in `Project.toml`; `Manifest.toml` e versioni invariati.")
    p()
    p("| Origine | Destinazione | SHA-256 | Modifica |")
    p("|---|---|---|---|")
    for r in R["provenance"]; p("| `$(r[1])` | `$(r[2])` | `$(first(r[3], 16))…` | $(r[5]) |"); end
    p()
    p("## Fonti")
    p()
    p("| Fonte | File d'archivio | SHA-256 | Verifica | Uso |")
    p("|---|---|---|---|---|")
    for s in R["sources"]
        p("| `$(s["id"])` | `$(replace(s["path"], cfg["paths"]["archive_root"] => "dati_economici"))` | `$(first(get(s, "sha256", ""), 16))…` | $(s["status"]) | $(s["used_in_f0"]) |")
    end
    p()
    p("Tutte le tavole BEA sono dell'aggiornamento di settembre 2025: per ogni origine si usano anni ≤ origine, ma nella versione pubblicata nel 2025, non nella versione disponibile all'epoca (scheda L-02).")
    p()
    p("## Tavole Make, Use e matrici import aggregate a S32")
    p()
    p("Summary a 71 industrie, $(y["series_first"])–$(y["plan_last"]), aggregate a S32 con la concordanza approvata in F0 di S32-PP1; i codici 23, 5412OP e 81 restano interi (`SPLIT_…`, scheda P2). Una cella \"...\" non è mai zero.")
    p()
    p("| Tavola | Anno | Valori S32 | Completi | Con \"...\" in righe verificate | Con \"...\" non verificati |")
    p("|---|---|---|---|---|---|")
    for t in ("use", "make", "import")
        rows = R[t]
        for yy in y["origins"]
            rs = [r for r in rows if r[1] == yy]
            p("| $t | $yy | $(length(rs)) | $(count(r -> r[5] == "completa", rs)) | $(count(r -> r[5] == "puntini_P2_verificati", rs)) | $(count(r -> r[5] == "puntini_P2_non_verificati", rs)) |")
        end
    end
    p()
    lc = R["lines"]
    p("Controllo delle righe di totale (evidenza per la scheda P2, `line_checks.csv`): su $(length(lc)) linee $(y["series_first"])–$(y["plan_last"]), ",
      "$(count(r -> r[13] == true, lc)) hanno il totale pubblicato uguale alla somma delle celle numeriche entro l'arrotondamento; ",
      "$(count(r -> r[13] != true && r[10] == "numeric", lc)) no; $(count(r -> r[10] != "numeric", lc)) senza totale numerico.")
    p()
    p("Totali pubblicati, senza celle \"...\" (`published_totals.csv`): produzione per industria (Use, Total Industry Output), produzione per prodotto (Make, Total Commodity Output), importazioni (−F050).")
    p()
    p("| Anno | Produzione per industria x | Produzione per prodotto q | Importazioni m | Voci non numeriche |")
    p("|---|---|---|---|---|")
    for yy in y["origins"]
        tt(item) = sum((r[4] for r in R["totals"] if r[1] == yy && r[2] == item && !ismissing(r[4])); init = 0.0)
        nn = count(r -> r[1] == yy && ismissing(r[4]), R["totals"])
        p("| $yy | $(fmt_n(tt("industry_output_x"))) | $(fmt_n(tt("commodity_output_q"))) | $(fmt_n(tt("imports_m"))) | $nn |")
    end
    p()
    p("## Serie dei consumi")
    p()
    p("Famiglie = F010; pubblico = F06C + F07C + F10C, per prodotto S32, $(y["series_first"])–$(y["plan_last"]) (`consumption_s32.csv`). La definizione della serie pubblica (sola GOV in S32-PP1, scheda L03 di quel contratto) si conferma in F1.")
    p()
    p("| Anno | Componente | Valori completi | Con \"...\" verificati | Non verificati | Totale dei completi + verificati (milioni) |")
    p("|---|---|---|---|---|---|")
    for yy in y["origins"], c in ("households", "government")
        rs = [r for r in R["cons"] if r[1] == yy && r[3] == c]
        tot = sum((r[9] for r in rs if !ismissing(r[9])); init = 0.0)
        p("| $yy | $c | $(count(r -> r[6] == "completa", rs)) | $(count(r -> r[6] == "puntini_P2_verificati", rs)) | $(count(r -> r[6] == "puntini_P2_non_verificati", rs)) | $(fmt_n(tot)) |")
    end
    p()
    p("## Capacità d'apertura: dicembre 2014")
    p()
    p("Raccordo G.17 di F2 di S32-PP1, con la produzione Summary dell'anno al posto della Make Detail 2017 (scheda L-03). Solo dati del 2014.")
    p()
    p("| Settore | Serie G.17 | Produzione 2014 | Indice medio 2014 | Scala | Capacità G.17 dicembre | C dicembre 2014 (milioni) |")
    p("|---|---|---|---|---|---|---|")
    for r in R["cap14"]; p("| $(r[2]) | $(r[3]) | $(fmt_n(r[4])) | $(fmt_f(r[5]; d = 2)) | $(fmt_f(r[6]; d = 1)) | $(fmt_f(r[7]; d = 2)) | $(fmt_n(r[8])) |"); end
    p()
    p("## Fattori di conversione della capacità fra origini (par. 6)")
    p()
    p("P_j(τ+1)/P_j(τ) dagli indici dei prezzi della produzione lorda (GDP by Industry, tavola 18) dei codici Summary del settore, con pesi della produzione lorda nominale (tavola 15). Tre aggregazioni proposte, nessuna adottata (scheda L-01).")
    p()
    p("| Settore | Da | A | Laspeyres | Paasche | Fisher |")
    p("|---|---|---|---|---|---|")
    for r in R["factors"]; p("| $(r[1]) | $(r[2]) | $(r[3]) | $(fmt_f(r[5])) | $(fmt_f(r[6])) | $(fmt_f(r[7])) |"); end
    p()
    p("## Offerta di lavoro H")
    p()
    p("Serie archiviata di L12 di S32-PP1 (`dati_economici/bls/2026-10-15`), milioni di ore; piano $(y["H_first"])–$(y["plan_last"]). Le origini 2014 e 2015 hanno 4 e 5 osservazioni (par. 3: persistenza).")
    p()
    p("| Anno | Forza lavoro | Ore settimanali | Settimane | H | H a 52 settimane |")
    p("|---|---|---|---|---|---|")
    for r in R["H"]; p("| $(r[1]) | $(fmt_n(r[2])) | $(fmt_f(r[3]; d = 1)) | $(fmt_f(r[4]; d = 2)) | $(fmt_n(r[5])) | $(fmt_n(r[6])) |"); end
    p()
    p("## Copertura degli input di F1 e F2")
    p()
    p("| Fonte | Ruolo | Primo anno | Ultimo anno | Stato |")
    p("|---|---|---|---|---|")
    for r in R["avail"]; p("| `$(r[1])` | $(r[2]) | $(ismissing(r[3]) ? "—" : r[3]) | $(ismissing(r[4]) ? "—" : r[4]) | $(r[5]) |"); end
    p()
    p("## Area dei dati osservati (valutatore)")
    p()
    p("Anni $(first(y["observed"]))–$(last(y["observed"])): consumi per prodotto e componente, totali pubblicati (produzione, importazioni per prodotto), ",
      "raccordo G.17 della capacità a dicembre di ogni anno (confronto fra proxy, par. 8) e H osservato. Elenco e impronte nel manifest (`observed_outputs`).")
    p()
    p("## Schede")
    p()
    for c in R["cards"]; p("- **$(c["id"])** — $(c["titolo"]): $(c["stato"]); approvazione: $(c["approvazione"]["approvata"] === true ? "sì" : "da dare").") end
    p()
    p("Nessuna scheda è approvata da questa consegna. La scheda P1 (gruppi prioritari) è una decisione del committente prima della F5 e non riguarda la F0.")
    return String(take!(io))
end
