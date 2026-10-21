# Receipt of phase F0 of contract S32-PP3: manifest with source, vintage, unit and SHA-256 of every output, fingerprints, and the
# Italian receipt. Pending approval; the tag s32-pp3-F0 is created only after the approval of the committente.

const PP3F0_OUTPUT_META = Dict(
    "fixed_assets_s32.csv" => ("BEA Fixed Assets, tavole 3.1, 3.2, 3.4, 3.7 (E, S, I), 5.1, 5.2, 5.4, 5.7, 7.1, 7.2, 7.3, 7.5", "annual update BEA settembre 2025 (archivio bea/2026-09-23)",
                               "milioni di dollari correnti; indice di quantita a catena di Fisher, 2013 = 100"),
    "fixed_assets_righe_usate.csv" => ("BEA Fixed Assets, descrizioni delle righe", "come sopra", "-"),
    "g17_mensile.csv" => ("Federal Reserve G.17, capacita e utilizzo (G2211A2, B50001)", "release scaricata il 2026-09-18 (archivio fed_g17/2026-09-18)",
                          "indici 2017 = 100; utilizzo in percento; produzione = capacita x utilizzo / 100"),
    "g17_annuale.csv" => ("come g17_mensile.csv, medie annue e dicembre", "come sopra", "come sopra"),
    "fexo_componenti_s32.csv" => ("BEA Use Summary prima delle ridefinizioni, aggregazione S32 della F0 di S32-PP2 (valore con la scheda P2)",
                                  "annual update BEA settembre 2025 (archivio bea/2026-09-22, M1)", "milioni di dollari correnti"),
    "importazioni_s32.csv" => ("BEA Import Matrices e Make Summary, regola import_share_history della F2 di S32-PP2", "annual update BEA settembre 2025", "milioni di dollari correnti; quota m/(q+m)"),
    "importazioni_totali.csv" => ("somma di importazioni_s32.csv per anno", "come sopra", "milioni di dollari correnti"),
    "ore_s32.csv" => ("BLS ore lavorate per industria dettagliata (All workers) e BEA Use Detail/Summary per BMR e HSG (regola L10-L11)",
                      "BLS: release non verificata (manifest S15); BEA: annual update settembre 2025", "milioni di ore"),
    "ore_naics_utl_pilota.csv" => ("BLS ore lavorate, NAICS 2211, 2212, 2213", "come sopra", "milioni di ore"),
    "detail_2017_utl.csv" => ("BEA Detail 2017 Make, Use e Import prima delle ridefinizioni", "annual update BEA settembre 2025 (benchmark 2017)", "milioni di dollari correnti 2017"),
    "eia_vendite_ricavi_usa.csv" => ("EIA-861, Annual sales to ultimate customers by state and sector (HS861 2010-), Stati Uniti", "release del 2026-10-07 (archivio eia/2026-10-21)",
                                     "ricavi in migliaia di dollari; vendite in MWh; clienti; prezzo in centesimi per kWh"),
    "documenti_progetto.csv" => ("motore_piano/documenti_progetto", "21/10/2026", "-"),
    "input_PP2.csv" => ("repository s32_pp2, commit 9505ebf", "-", "-"),
    "controlli.csv" => ("controlli della fase", "-", "-"),
    "schede_aperte.csv" => ("schede aperte dalla fase", "-", "-"),
    "fonti_archivio.csv" => ("file d'archivio letti, verificati contro MANIFEST_RELEASE.json", "-", "-"))

function write_receipt_pp3_f0(R; repo::AbstractString = REPO_ROOT)
    cfg = TOML.parsefile(joinpath(repo, "config", "pp3", "f0.toml")); out = joinpath(repo, cfg["paths"]["out"])
    rdir = joinpath(repo, cfg["paths"]["receipt"]); mkpath(rdir)
    files = sort(readdir(out))
    all(f -> haskey(PP3F0_OUTPUT_META, f), files) || error("output without metadata: $(join(setdiff(files, keys(PP3F0_OUTPUT_META)), ", "))")
    outs = [Dict("path" => "$(cfg["paths"]["out"])/$f", "sha256" => sha256_file(joinpath(out, f)), "fonte" => PP3F0_OUTPUT_META[f][1],
                 "annata" => PP3F0_OUTPUT_META[f][2], "unita" => PP3F0_OUTPUT_META[f][3]) for f in files]
    code = ["src/pp3_f0.jl", "src/pp3_f0_receipt.jl", "src/S32PP2.jl", "scripts/build_pp3_f0.jl", "config/pp3/f0.toml", "config/pp3/mappatura_fa.toml",
            "test/runtests_pp3_f0.jl"]
    srcs = read_csv_dicts(joinpath(out, "fonti_archivio.csv"))
    m = Dict{String,Any}("contract" => "S32-PP3", "phase" => "F0", "status" => "delivered_pending_approval",
        "contract_sha256" => cfg["meta"]["contract_sha256"], "git_head_at_build" => R["commit"], "optimizations" => 0,
        "outputs" => outs, "code" => Dict(f => sha256_file(joinpath(repo, f)) for f in code),
        "sources" => [Dict("release" => s["release"], "path" => s["path"], "bytes" => s["bytes"], "sha256" => s["sha256"]) for s in srcs],
        "started_utc" => R["started_utc"], "finished_utc" => R["finished_utc"])
    open(io -> TOML.print(io, m; sorted = true), joinpath(rdir, "manifest_F0.toml"), "w")
    write_csv(joinpath(rdir, "impronte_F0.csv"), ["kind", "path", "sha256"],
              vcat([Any["output", o["path"], o["sha256"]] for o in outs], [Any["code", f, sha256_file(joinpath(repo, f))] for f in code],
                   [Any["source", "$(s["release"])/$(s["path"])", s["sha256"]] for s in srcs]))
    rd(f) = read_csv_dicts(joinpath(out, f))
    C = rd("controlli.csv"); K = rd("schede_aperte.csv"); D = rd("documenti_progetto.csv"); P = rd("input_PP2.csv")
    hr = rd("ore_s32.csv")
    io = IOBuffer(); w(x...) = println(io, x...)
    w("# Ricevuta della fase F0 — pacchetto dati esteso (contratto S32-PP3)")
    w()
    w("**Stato: consegnata, in attesa di approvazione; nessun tag.** Nessuna ottimizzazione. Nessun parametro, regola di previsione o capacità ",
      "calcolati: sono della F1 e della F2.")
    w()
    w("- Contratto `contract/S32_PP3_Contratto.md`, SHA-256 `$(cfg["meta"]["contract_sha256"])`, registrato nel commit `90504d5`.")
    w("- Pacchetto costruito dal commit `$(R["commit"][1:12])`. `s32_pp2` (`9505ebf`) e `s32_pp3_preliminari` (`71d43f6`) letti in sola lettura e ",
      "controllati puliti a ogni lettura.")
    w("- Anni: $(cfg["years"]["first"])–$(cfg["years"]["last"]) (EIA dal $(cfg["years"]["eia_first"])). Nessun dato del 2019 o successivo entra ",
      "nel pacchetto. L'annata è quella delle release archiviate (regola L-02 di S32-PP2).")
    w()
    w("## 1. Contenuto")
    w()
    w("| File (`data/pp3/f0/`) | Contenuto | Fonte | Unità |")
    w("|---|---|---|---|")
    desc = Dict(
        "fixed_assets_s32.csv" => "32 gruppi × anni: stock netto a costo corrente, indice di quantità, investimento e ammortamento per E, S, N e per E+S ed E+S+N",
        "fixed_assets_righe_usate.csv" => "righe delle tavole FA per gruppo e tipo (mappatura della verifica preliminare, invariata)",
        "g17_mensile.csv" => "G2211A2 (UTL) e B50001 (industria totale): capacità, utilizzo e produzione mensili",
        "g17_annuale.csv" => "medie annue e valore di dicembre delle stesse serie",
        "fexo_componenti_s32.csv" => "componenti di f^exo per prodotto S32 e anno: F030, F040, F06S/E/N, F07S/E/N, F10S/E/N, F02R, F02N",
        "importazioni_s32.csv" => "importazioni, produzione per prodotto e quota d'importazione per prodotto S32 e anno",
        "importazioni_totali.csv" => "importazioni totali per anno",
        "ore_s32.csv" => "ore lavorate per gruppo S32 e anno, con la regola della F2 di PP2",
        "ore_naics_utl_pilota.csv" => "ore lavorate NAICS 2211, 2212, 2213 (per ℓ di ELE e UTR nel pilota)",
        "detail_2017_utl.csv" => "celle Detail 2017 di Make, Use e Import nelle righe e colonne 221100, 221200, 221300, colonne di domanda finale comprese",
        "eia_vendite_ricavi_usa.csv" => "Stati Uniti, 2010–2018: ricavi, vendite, clienti e prezzo per settore",
        "documenti_progetto.csv" => "impronte dei tre documenti del §13",
        "input_PP2.csv" => "input di S32-PP2 riusati, confrontati con il repository chiuso",
        "controlli.csv" => "esito dei controlli (sezione 2)",
        "schede_aperte.csv" => "schede aperte (sezione 3)",
        "fonti_archivio.csv" => "file d'archivio letti, con impronta")
    for o in outs
        f = basename(o["path"]); w("| `$f` | $(desc[f]) | $(o["fonte"]) | $(o["unita"]) |")
    end
    w()
    w("**Note sul contenuto:**")
    w("- *Fixed Assets.* N è il tipo IPP delle tavole BEA (variante I). HSG ha solo E+S: le tavole 5.x non separano E e S e non hanno IPP; ",
      "le righe E, S, N, E+S+N di HSG sono vuote con lo stato `non_separato_nella_fonte` o `non_pertinente`, non zero. GOV usa le righe 2 (E), 3 (S), 18 (N) delle tavole 7.x.")
    w("- *f^exo.* I valori sono quelli della F0 di S32-PP2 con la scheda P2, per chiave S32: i codici suddivisi (23, 5412OP, 81) restano nelle chiavi ",
      "`SPLIT_*`, perché la loro divisione fra gruppi è una regola della F1 e della F2. F06, F07 e F10 sono le colonne S, E e N dell'investimento ",
      "pubblico; le colonne C sono consumo pubblico e restano fuori, come nella F2 di PP2.")
    nb = count(r -> r["rule"] == "non_separabile_senza_benchmark_Detail", hr) ÷ 2
    w("- *Ore.* Per gli anni dal 2007 la regola L11 separa BMR e CONR con la Use Detail dell'ultimo benchmark; per i $(nb) anni 1997–2006 i benchmark ",
      "1997 e 2002 non sono nell'archivio: BMR e CONR sono vuoti e si registra il totale NAICS 23 (`SPLIT_23`), scheda L-PP3-F0-ORE.")
    w("- *Detail 2017.* Le celle vuote restano vuote (nota BEA: i valori nulli non sono mostrati); nessuna è convertita in zero.")
    w("- *EIA.* File `HS861 2010-.xlsx` scaricato il 21/10/2026 da www.eia.gov e archiviato in `dati_economici/eia/2026-10-21`, con ",
      "`MANIFEST_RELEASE.json` e `NOTE.md`; foglio Total Electric Industry, riga US.")
    w()
    w("## 2. Controlli")
    w()
    w("| Controllo | Esito | Dettaglio |")
    w("|---|---|---|")
    for c in C; w("| $(c["check"]) | $(c["passed"] == "true" ? "superato" : "**NON superato**") | $(c["detail"]) |"); end
    w()
    w("Il controllo su f^exo confronta, per origine e colonna, i gruppi senza suddivisioni uno per uno. Per le famiglie dei codici suddivisi ",
      "confronta il totale: il registro della F2 di PP2 divide il codice fra i gruppi, il pacchetto F0 lo lascia nella chiave `SPLIT_*`.")
    w()
    w("## 3. Schede aperte")
    w()
    if isempty(K)
        w("Nessuna.")
    else
        w("| Scheda | Oggetto | Dettaglio | Regola |"); w("|---|---|---|---|")
        for k in K; w("| $(k["card"]) | $(k["object"]) | $(k["detail"]) | $(k["rule"]) |"); end
        w()
        w("Le schede nuove sono descritte in `config/pp3/schede/`; nessuna è approvata. Nessun dato mancante è stato convertito in zero.")
    end
    w()
    w("## 4. Input di S32-PP2 e documenti")
    w()
    w("Input riusati, stessi byte del repository `s32_pp2` al commit `9505ebf`: ", join(["`$(p["path"])`" for p in P if p["equal"] == "true"], ", "), ".")
    w()
    w("| Documento (§13) | SHA-256 |"); w("|---|---|")
    for d in D; w("| `$(d["file"])` | `$(d["sha256"])` |"); end
    w()
    w("## 5. File")
    w()
    w("- `data/pp3/f0/`: i $(length(outs)) file della sezione 1.")
    w("- `receipts/PP3/F0/`: `manifest_F0.toml` (fonte, annata, unità e impronta di ogni file), `impronte_F0.csv`, questa ricevuta.")
    w("- Codice: `src/pp3_f0.jl`, `src/pp3_f0_receipt.jl`, `scripts/build_pp3_f0.jl`, `config/pp3/f0.toml`, `config/pp3/mappatura_fa.toml`, `test/runtests_pp3_f0.jl`.")
    w()
    w("In attesa di approvazione del committente. Nessun tag; la F1 richiede una nuova riga di approvazione.")
    write(joinpath(rdir, "ricevuta_F0.md"), String(take!(io)))
    return m
end
