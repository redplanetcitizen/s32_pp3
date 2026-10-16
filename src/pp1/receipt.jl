# F0 receipt: manifest of outputs with fingerprints, run record (JSON) and the Italian receipt.

function git_state(repo)
    head = try readchomp(`git -C $repo rev-parse HEAD`) catch; "no_commit" end
    dirty = try
        lines = split(readchomp(`git -C $repo status --porcelain`), '\n'; keepempty = false)
        [l for l in lines if !occursin(r"^.. (data/|receipts/)", l)]
    catch
        ["git_unavailable"]
    end
    return head, dirty
end

function manifest_versions(repo)
    m = TOML.parsefile(joinpath(repo, "Manifest.toml"))
    proj = TOML.parsefile(joinpath(repo, "Project.toml"))
    deps = m["deps"]
    out = Dict{String,String}()
    for name in keys(proj["deps"])
        e = deps[name][1]
        out[name] = string(get(e, "version", "stdlib"))
    end
    return out, get(m, "julia_version", string(VERSION))
end

fmt_musd(v) = ismissing(v) ? "—" : replace(string(round(Int, v)), r"(?<=\d)(?=(\d{3})+$)" => ".")
fmt_pct(v) = ismissing(v) ? "—" : replace(string(round(v; digits = 2)), "." => ",")

function write_receipt(repo, cfg, cls, R)
    rdir = joinpath(repo, "receipts", "F0"); mkpath(rdir)
    outdir = joinpath(repo, "data", "derived", "f0")
    head, dirty = git_state(repo)
    versions, julia_v = manifest_versions(repo)
    cfgfiles = vcat(["Project.toml", "Manifest.toml", "config/f0.toml", "config/sources.toml",
                     "config/s32_classification.toml", "config/g17_capacity.toml"],
                    ["config/lacune/" * f for f in sort(readdir(joinpath(repo, "config", "lacune"))) if endswith(f, ".toml")],
                    ["src/" * f for f in sort(readdir(joinpath(repo, "src"))) if endswith(f, ".jl")],
                    ["scripts/build_f0.jl", "test/runtests.jl"])
    cfg_hashes = [(f, sha256_file(joinpath(repo, f))) for f in cfgfiles]
    outputs = [(joinpath("data/derived/f0", f), filesize(joinpath(outdir, f)), sha256_file(joinpath(outdir, f)))
               for f in sort(readdir(outdir))]
    srcs = R["sources"]; cons = R["consumption"]; cards = R["cards"]

    # Fingerprints: sources, zip entries, configuration, outputs.
    imp = Vector{Vector{Any}}()
    for s in srcs
        push!(imp, Any[s["kind"], s["id"], s["path"], get(s, "bytes", missing), get(s, "sha256", missing), s["status"]])
    end
    for (e, b, h) in R["zip_entries"]
        push!(imp, Any["zip_entry", "BEA_IO_MUI_ZIP", e, b, h, "computed"])
    end
    for (f, h) in cfg_hashes
        push!(imp, Any[startswith(f, "src/") || startswith(f, "scripts/") || startswith(f, "test/") ? "code" : "config",
                       basename(f), f, filesize(joinpath(repo, f)), h, "computed"])
    end
    for (f, b, h) in outputs
        push!(imp, Any["derived", basename(f), f, b, h, "computed"])
    end
    write_csv(joinpath(rdir, "impronte_F0.csv"), ["kind", "id", "path", "bytes", "sha256", "status"], imp)

    by_comp = cons["by_comp"]
    tot = cons["column_totals"]; consv = cons["conservation"]; bench = cons["benchmark"]
    consumption_cols = Set(c for cc in cfg["component"] for c in cc["columns"])
    tot_cons = [r for r in tot if r[2] in consumption_cols]
    bench_status = Dict{String,Int}()
    for r in bench; bench_status[r[end]] = get(bench_status, r[end], 0) + 1; end

    manifest = Dict{String,Any}(
        "phase" => "F0", "contract" => "S32-PP1",
        "status" => "delivered_pending_approval",
        "built_utc" => R["finished_utc"], "git_head_at_build" => head,
        "git_uncommitted_code_changes_at_build" => String.(dirty),
        "julia_version" => julia_v, "packages" => versions,
        "lp_solves" => 0, "plan_parameters_changed" => 0,
        "data_release_statement" => "Release revisionate archiviate nel 2026; non sono le edizioni disponibili all'epoca.",
        "max_year_sheet_read" => R["max_year_sheet_read"],
        "config" => Dict(f => h for (f, h) in cfg_hashes),
        "sources" => [Dict("id" => s["id"], "status" => s["status"], "sha256" => get(s, "sha256", ""), "path" => s["path"]) for s in srcs],
        "outputs" => [Dict("path" => f, "bytes" => b, "sha256" => h) for (f, b, h) in outputs],
        "checks" => Dict(
            "unattributed_codes" => length(R["correspondence"]["unattributed"]),
            "g17_incomplete_series" => length(R["g17_incomplete"]),
            "column_totals_fail" => count(r -> r[end] == "FAIL", tot),
            "column_totals_checked" => count(r -> r[end] in ("pass", "FAIL"), tot),
            "conservation_fail" => count(r -> r[end] == "FAIL", consv),
            "benchmark_status_counts" => bench_status),
        "gap_cards" => [Dict("id" => c["id"], "titolo" => c["titolo"], "approvata" => c["approvazione"]["approvata"]) for c in cards])
    open(joinpath(rdir, "manifest_F0.toml"), "w") do io
        TOML.print(io, manifest; sorted = true)
    end
    run_record = Dict{String,Any}(
        "run" => "F0_build", "started_utc" => R["started_utc"], "finished_utc" => R["finished_utc"],
        "commit" => head, "uncommitted_code_changes" => String.(dirty), "julia_version" => julia_v, "packages" => versions,
        "config_sha256" => Dict(f => h for (f, h) in cfg_hashes),
        "sources" => [Dict("id" => s["id"], "sha256" => get(s, "sha256", ""), "status" => s["status"]) for s in srcs],
        "solver_status" => "not_applicable_no_LP_in_F0", "residuals" => "not_applicable_no_LP_in_F0",
        "read_log_entries" => length(READ_LOG), "max_year_sheet_read" => R["max_year_sheet_read"])
    open(joinpath(rdir, "registro_esecuzione_F0.json"), "w") do io
        JSON.json(io, run_record; pretty = true)
    end

    write_receipt_md(joinpath(rdir, "ricevuta_F0.md"), repo, cfg, cls, R, head, dirty, julia_v, versions, tot_cons, consv, bench_status)
end

function coverage_by_group(by_comp, groups, comp)
    out = Dict{String,Tuple{Int,Int,Int,Vector{String}}}()
    for g in groups
        rs = [r for r in by_comp if r[2] == g && r[3] == comp]
        obs = count(r -> !(r[6] in ("blocked", "rule_parent_share_F1")), rs)
        rule = count(r -> r[6] == "rule_parent_share_F1", rs)
        gaps = sort(unique(vcat([split(r[7], ";"; keepempty = false) for r in rs]...)))
        out[g] = (obs, rule, length(rs), String.(gaps))
    end
    return out
end

fmt_share(v) = ismissing(v) ? "n.a." : replace(string(round(100 * v; digits = 2)), "." => ",") * "%"

function approval_note(repo)
    f = joinpath(repo, "receipts", "F0", "approvazione_F0.toml")
    return isfile(f) ? TOML.parsefile(f) : nothing
end

function write_receipt_md(path, repo, cfg, cls, R, head, dirty, julia_v, versions, tot_cons, consv, bench_status)
    srcs = R["sources"]; cons = R["consumption"]; cards = R["cards"]; by_comp = cons["by_comp"]
    accounts = vcat(cls.groups, collect(SPECIAL_ACCOUNTS))
    hh = coverage_by_group(by_comp, accounts, "households")
    gv = coverage_by_group(by_comp, accounts, "government")
    v2017 = Dict((r[2], r[3]) => (r[5], r[6]) for r in by_comp if r[1] == 2017)
    io = IOBuffer()
    p(x...) = println(io, x...)
    p("# Ricevuta della fase F0 — Pacchetto dati S32")
    p()
    p("Contratto S32-PP1, fase F0: fonti, impronte, corrispondenze e raccordo dei consumi 1997–2019.  ")
    note = approval_note(repo)
    if note !== nothing && get(note, "stato", "") == "chiusa"
        p("**Stato: F0 chiusa.** Ricevuta approvata dal committente sul commit `$(note["commit_approvato"])` (tag `$(note["tag"])`). ",
          "Questa versione è rigenerata dopo le approvazioni puntuali delle schede; la versione approvata resta al tag. La fase F1 non è iniziata.  ")
    else
        p("**Stato: consegnata, in attesa di approvazione del committente.** La fase F1 non è iniziata.  ")
    end
    p("Costruita il $(R["finished_utc"][1:19]) UTC · commit `$(head[1:min(end, 12)])`",
      isempty(dirty) ? "" : " · **codice non committato al momento della build**", "  ")
    p("Julia $(julia_v) · ", join(sort(["$k $(v)" for (k, v) in versions]), " · "))
    p()
    p("Nessun LP è stato costruito o risolto; nessun parametro del piano è stato calcolato o modificato. ",
      "I dati sono le release revisionate archiviate nel 2026, non le edizioni disponibili all'epoca. ",
      "Le lacune sono registrate come schede (§7) in `config/lacune/`. Un valore mancante è sostituito solo da una regola approvata ",
      "dal committente, con le condizioni ricontrollate a ogni build; le schede aperte non riempiono alcun valore.")
    p()
    p("## 1. Fonti e impronte")
    p()
    p("Ogni file è letto dall'archivio `dati_economici` (o dalla cartella di lavoro) e la sua impronta SHA-256 è confrontata con il manifest d'archivio prima della lettura. ",
      "Le impronte complete, comprese le 12 cartelle di lavoro interne allo zip I-O, la configurazione e le tavole derivate, sono in `receipts/F0/impronte_F0.csv`.")
    p()
    p("| Fonte | Riga del §3 | Release dei contenuti | Esito | SHA-256 (inizio) |")
    p("|---|---|---|---|---|")
    for s in srcs
        s["kind"] == "source" || continue
        p("| `$(s["id"])` | $(s["contract_row"]) | $(s["content_release"]) | $(s["status"] == "verified" ? "verificata" : s["status"]) | `$(first(get(s, "sha256", ""), 16))` |")
    end
    p()
    p("Documenti di riferimento (impronta registrata, nessun manifest d'archivio):")
    p()
    for s in srcs
        s["kind"] == "reference" || continue
        p("- `$(s["id"])` — $(s["used_in_f0"]) — `$(first(get(s, "sha256", "mancante"), 16))`")
    end
    ca = [s for s in srcs if s["id"] in ("DOC_CONTRACT_ATTACHED", "DOC_CONTRACT_WORKSPACE")]
    if length(ca) == 2 && ca[1]["sha256"] != ca[2]["sha256"]
        p()
        p("**Nota:** il contratto allegato e la copia `output/S32_PP1_Contratto_finale.docx` hanno impronte diverse. ",
          "La consegna assume come riferimento l'allegato (copiato in `contract/`).")
    end
    p()
    st = R["correspondence"]
    p("## 2. Corrispondenze S32")
    p()
    p("Codici esaminati in tutte le tavole Make, Use e Import (Summary 1997–2019, Detail 2007, 2012, 2017): ",
      "$(st["summary_product_codes"]) prodotti e $(st["summary_industry_codes"]) industrie Summary; ",
      "$(st["detail_product_codes"]) prodotti e $(st["detail_industry_codes"]) industrie Detail; ",
      "$(st["final_use_codes"]) codici di domanda finale. **Codici non attribuiti: $(length(st["unattributed"])).** ",
      "Used e Other restano conti separati e non sono attribuiti a nessun gruppo.")
    p()
    p("| S32 | Gruppo | Codici Summary interi | Parti di codici suddivisi | Attribuzione |")
    p("|---|---|---|---|---|")
    grp = read_csv_dicts(joinpath(repo, "data", "derived", "f0", "corr_s32_groups.csv"))
    for r in grp
        lab = Dict("approved_capacity_match" => "approvata (raccordo G.17)", "approved_capacity_residual" => "approvata (MANR)",
                   "S15_inherited" => "da S15", "derived_pending" => "**derivata, da confermare (L01)**")[r["attribution"]]
        p("| $(r["s32"]) | $(r["name_it"]) | $(replace(r["summary_codes_whole"], ";" => ", ")) | $(replace(r["split_parts"], ";" => ", ")) | $lab |")
    end
    p()
    p("Serie G.17 delle 11 corrispondenze con capacità attiva e delle 9 componenti di MANR: ",
      isempty(R["g17_incomplete"]) ? "tutte presenti con 12 mesi per ogni anno 1997–2017." : "**incomplete: $(join(R["g17_incomplete"], ", "))**",
      " Le colonne di domanda finale hanno un ruolo dichiarato in `corr_final_use.csv`; la loro quantificazione appartiene a F2.")
    p()
    p("## 3. Raccordo dei consumi 1997–2019")
    p()
    p("Fonte: tavola Use Summary ai prezzi alla produzione, prima delle ridefinizioni, milioni di dollari correnti; ",
      "Detail per i tre benchmark. Famiglie = colonna F010; pubblico = F06C + F07C + F10C, cioè la sola serie GOV (L03). ",
      "Una cella vuota vale zero secondo la nota della fonte (\"Selected data with zero values are not shown\"). ",
      "Una cella \"...\" vale zero solo se L02 è approvata e la build verifica per quella cella le condizioni (a) e (b); ",
      "altrimenti il valore del gruppo resta mancante. La conversione ai prezzi dell'origine non è eseguita in F0 (L08).")
    p()
    nd = cons["dots"]
    p("**Condizioni di L02** (`l02_dots_conditions.csv`): $(count(r -> r[7], nd)) celle \"...\" su $(length(nd)) soddisfano (a) e (b) e contano zero; ",
      "$(count(r -> !r[4], nd)) non soddisfano (a) e $(count(r -> !r[5], nd)) non soddisfano (b). ",
      "Per (b) si richiede che nei tre benchmark tutti i figli Detail della stessa cella esistano e siano vuoti.")
    p()
    p("**Gruppi suddivisi** (BMR, CONR, ENG, PBSR, AVM, EPM, IMM, OTHR): nei benchmark il valore è osservato nel Detail. ",
      "Negli altri anni vale la regola approvata L04–L06 e il valore non è un dato di F0: la previsione si costruisce in F1 sulla serie del padre ",
      "(`split_parents_by_component.csv`) e si ripartisce con le quote dell'ultimo benchmark non successivo all'origine (`split_benchmark_shares.csv`), ",
      "senza interpolazione.")
    p()
    p("| S32 | Famiglie: osservati / regola F1 / bloccati | Famiglie 2017 | Pubblico: osservati / regola F1 / bloccati | Pubblico 2017 | Schede che bloccano |")
    p("|---|---|---|---|---|---|")
    for g in accounts
        h = hh[g]; q = gv[g]
        vh = v2017[(g, "households")]; vg = v2017[(g, "government")]
        bl = unique(vcat(h[4], q[4]))
        p("| $g | $(h[1]) / $(h[2]) / $(h[3] - h[1] - h[2]) | $(fmt_musd(vh[1])) | $(q[1]) / $(q[2]) / $(q[3] - q[1] - q[2]) | $(fmt_musd(vg[1])) | $(isempty(bl) ? "—" : join(bl, ", ")) |")
    end
    p()
    nall = length(by_comp)
    nrule = count(r -> r[6] == "rule_parent_share_F1", by_comp)
    nblk = count(r -> r[6] == "blocked", by_comp)
    p("Celle gruppo × componente × anno: $nall; con valore: $(nall - nrule - nblk); da costruire in F1 con la regola L04–L06: $nrule; bloccate: $nblk.")
    p()
    p("### Serie dei padri e quote di benchmark (L04–L06)")
    p()
    par = cons["parents"]
    p("Serie dei padri 23, 5412OP e 81 per componente, 1997–2019: $(count(r -> r[6] == "observed", par)) valori su $(length(par)); bloccati: $(count(r -> r[6] == "blocked", par)).")
    p()
    sh = cons["shares"]
    p("| Padre | Componente | Gruppo | Quota 2007 | Quota 2012 | Quota 2017 |")
    p("|---|---|---|---|---|---|")
    for k in unique((r[2], r[3], r[4]) for r in sh)
        rs = Dict(r[1] => r for r in sh if (r[2], r[3], r[4]) == k)
        p("| $(k[1]) | $(k[2]) | $(k[3]) | ", join([fmt_share(rs[y][7]) for y in cfg["years"]["benchmark"]], " | "), " |")
    end
    p()
    p("Quota = valore del gruppo / somma dei figli Detail del padre. n.a. = padre nullo nel benchmark: la quota non è definita e il padre è zero.")
    p()
    zb = cons["zero_in_benchmarks"]
    for comp in ("households", "government")
        lab = comp == "households" ? "famiglie" : "pubblico"
        gs = [k[3] for k in zb if k[2] == comp]
        p("- Gruppi con consumo nullo in tutti e tre i benchmark, $lab: ", isempty(gs) ? "nessuno" : join(gs, ", "), ".")
    end
    p()
    p("## 4. Controlli")
    p()
    nfail = count(r -> r[end] == "FAIL", tot_cons); nchk = count(r -> r[end] in ("pass", "FAIL"), tot_cons)
    p("- **Totali di colonna** (consumi, 1997–2019): somma delle celle numeriche contro la riga di totale della tavola, tolleranza di arrotondamento 0,5 × celle + 0,5 milioni: $(nchk - nfail)/$nchk superati.",
      " Le celle \"...\" non contribuiscono al totale pubblicato in nessun caso: è la prova principale di L02.")
    p("- **Conservazione** dell'attribuzione (ogni codice Summary contato una volta, somma esatta): ",
      "$(count(r -> r[end] == "pass", consv))/$(length(consv)) superati.")
    p("- **Benchmark Summary contro Detail** (celle di consumo): ", join(["$k $v" for (k, v) in sort(collect(bench_status))], "; "), ".")
    indep = R["independent"]
    absd = [abs(r[9]) for r in indep if !ismissing(r[9])]
    p("- **Totali pubblicati indipendenti** (NIPA T20405 e T30905, release di agosto 2026) contro i totali di colonna I-O (settembre 2025): ",
      "$(length(absd)) confronti, scarto assoluto massimo $(fmt_musd(maximum(absd))) milioni di dollari ",
      "(massimo relativo $(replace(string(round(maximum(abs(r[10]) for r in indep if !ismissing(r[10])); sigdigits = 2)), "." => ","))%). ",
      "Informativo: nulla è stato aggiustato (L09).")
    p("- **Muro temporale F0:** l'ultimo foglio annuale letto è il $(R["max_year_sheet_read"]); nessun dato posteriore al 2019 entra nel pacchetto.")
    p()
    p("## 5. Raccordi di prezzo 2017–2018 (§6.6)")
    p()
    p("| Fonte | Voce | Anno | Disponibile | Trovati / attesi |")
    p("|---|---|---|---|---|")
    for r in R["availability"]
        p("| `$(r[1])` | $(r[2]) | $(r[3]) | $(r[4] ? "sì" : "**no**") | $(r[5]) / $(ismissing(r[6]) ? "—" : r[6]) |")
    end
    p()
    p("Le due linee di U20404/U20405 senza valore annuale (157 Tenant-occupied stationary homes, 158 Tenant landlord durables) non hanno valori annuali nella fonte. ")
    p()
    p("Le fonti per costruire i raccordi 2017–2018 esistono. Non esiste un deflatore diretto per gruppo S32 e componente: ",
      "la costruzione è una proxy da approvare (L08), e gli indici NIPA hanno una release diversa dalle tavole I-O (L09).")
    p()
    p("## 6. Used e Other: destinazione e segno (§6.2)")
    p()
    reg = cons["registry"]
    p("| Conto | Colonna | Ruolo | 2017 (mln \$) | Segni 1997–2019 | Destinazione proposta |")
    p("|---|---|---|---|---|---|")
    for acc in SPECIAL_ACCOUNTS
        cols = unique(r[3] for r in reg if r[2] == acc)
        for c in cols
            rs = [r for r in reg if r[2] == acc && r[3] == c]
            any(r -> r[5] == "numeric" && r[6] != 0, rs) || continue
            r17 = only(r for r in rs if r[1] == 2017)
            sg = Set(r[7] for r in rs if r[5] == "numeric" && r[6] != 0)
            sgs = join([s > 0 ? "+" : "−" for s in sort(collect(sg); rev = true)], "/")
            dest = only(unique([r[9] for r in rs if !isempty(r[9])]))
            p("| $acc | $c | $(r17[4]) | $(fmt_musd(r17[6])) | $sgs | $dest |")
        end
    end
    p()
    p("Destinazioni proposte, non approvate: scheda L07. Nessun bene nuovo e nessuna risorsa gratuita sono creati.")
    p()
    p("## 7. Schede di lacuna")
    p()
    p("| Scheda | Titolo | Tipo | Approvazione | Fase |")
    p("|---|---|---|---|---|")
    for c in cards
        ap = c["approvazione"]
        p("| $(c["id"]) | $(c["titolo"]) | $(c["tipo"]) | $(ap["approvata"] === true ? "approvata il $(ap["data"])" : "**aperta**") | $(c["fase_di_risoluzione"]) |")
    end
    p()
    p("Ogni scheda contiene evidenza, proxy proposta, fonte, sensibilità preregistrata e approvazione puntuale. ",
      "Le schede aperte non riempiono alcun valore e bloccano solo le istanze che indicano; le indicazioni del committente ",
      "per le schede aperte sono nel campo `indicazione_committente`.")
    p()
    p("## 8. Approvazioni")
    p()
    if note === nothing
        p("Nessuna nota di approvazione registrata.")
    else
        for d in get(note, "decisione", [])
            p("- $(d["data"]): «$(d["testo"])». $(d["effetto"])")
        end
        p("- Schede approvate: ", isempty(note["schede_approvate"]) ? "nessuna" : join(note["schede_approvate"], ", "),
          "; schede aperte: ", isempty(note["schede_aperte"]) ? "nessuna" : join(note["schede_aperte"], ", "), ".")
    end
    p()
    p("## 9. File della consegna")
    p()
    p("- `data/derived/f0/`: corrispondenze (`corr_*.csv`), celle sorgente e raccordo (`consumption_*.csv`, `s32_consumption_*.csv`), condizioni di L02, serie dei padri e quote di benchmark (`split_*.csv`), registro Used/Other, controlli (`check_*.csv`), disponibilità dei prezzi, registro delle letture.")
    p("- `receipts/F0/manifest_F0.toml`, `impronte_F0.csv`, `registro_esecuzione_F0.json`, questa ricevuta.")
    p("- `config/`: fonti, classificazione, componenti, corrispondenze G.17, schede di lacuna.")
    p("- Rigenerazione: `julia --project=. scripts/build_f0.jl`; prove: `julia --project=. -e \"using Pkg; Pkg.test()\"`.")
    write(path, String(take!(io)))
end
