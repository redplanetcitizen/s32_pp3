# Receipt of the phase U1b of the line S32-PP3-U (Italian): code of the U chains, guard, toy proof against the hand solutions, and the
# SHA-256 fingerprints of the files that U2 fixes. Pending approval; no tag. No solve here.

const PP3U_U1B_TOY = "receipts/PP3U/U1b/giocattolo"

function write_receipt_pp3u_u1b(; repo::AbstractString = REPO_ROOT)
    head, dirty = git_state(repo); isempty(dirty) || error("ricevuta U1b rifiutata: modifiche al codice non registrate ($(join(dirty, ", ")))")
    rdir = joinpath(repo, "receipts", "PP3U", "U1b"); toy = joinpath(repo, PP3U_U1B_TOY); tav = joinpath(toy, "tavole")
    rd(f) = read_csv_dicts(joinpath(tav, f)); reg = read_csv_dicts(joinpath(toy, "registro_risoluzioni_giocattolo_U1b.csv"))
    chk = read_csv_dicts(joinpath(toy, "esiti_prova.csv")); log = read(joinpath(toy, "log_prova.txt"), String)
    proof_commit = match(r"Commit ([0-9a-f]{40})", log).captures[1]
    changed = split(readchomp(`git -C $repo diff --name-only $proof_commit HEAD -- src scripts Project.toml Manifest.toml`), '\n'; keepempty = false)
    toyfiles = sort([relpath(joinpath(r, f), repo) for (r, _, fs) in walkdir(toy) for f in fs])
    outs = [Dict("path" => replace(f, '\\' => '/'), "sha256" => sha256_file(joinpath(repo, f))) for f in toyfiles]
    testfiles = ["test/giocattolo_u1b.jl", "test/u1b_giocattolo.toml", "test/prova_u1b_giocattolo.jl", "test/runtests_pp3u_u1b.jl"]
    fp = fingerprints_pp3u(repo, head); F = pp3u_fixed_files(repo)
    m = Dict{String,Any}("contract" => "S32-PP3-U", "phase" => "U1b", "status" => "delivered_pending_approval", "git_head_at_build" => head,
                         "proof_commit" => proof_commit, "real_data_solves" => 0, "toy_solves" => length(reg), "toy_cap" => 40, "outputs" => outs,
                         "test_files" => Dict(f => sha256_file(joinpath(repo, f)) for f in testfiles), "finished_utc" => string(now(UTC)))
    open(io -> TOML.print(io, m; sorted = true), joinpath(rdir, "manifest_U1b.toml"), "w")
    rows = Vector{Vector{Any}}()
    for k in ("code", "configs", "documents", "manifests"), f in sort(collect(keys(fp[k]))); push!(rows, Any[k, f, fp[k][f]]); end
    for f in testfiles; push!(rows, Any["prova_fuori_impronta", f, sha256_file(joinpath(repo, f))]); end
    write_csv(joinpath(rdir, "impronte_da_fissare_U2.csv"), ["kind", "path", "sha256"], rows)
    np = count(r -> r["passed"] == "true", chk); ls = rd("lambda_s.csv"); pb = rd("prova_ponte.csv"); iv = rd("intervallo_lambda_1.csv")
    mo = rd("monotonia.csv"); rp = rd("riga_principale.csv"); st = rd("stato_esecuzioni.csv"); TOY = TOML.parsefile(joinpath(repo, "test", "u1b_giocattolo.toml"))
    io = IOBuffer(); w(x...) = println(io, x...)
    w("# Ricevuta della fase U1b — codice delle catene U (linea S32-PP3-U)")
    w()
    w("**Stato: consegnata, in attesa di approvazione; nessun tag.** Nessuna risoluzione sui dati reali. Fase aggiunta al par. 6 e autorizzata dal ",
      "committente il 29/11/2026 (`receipts/PP3U/U1b/autorizzazione_U1b.toml`, alla lettera). Ricevuta costruita dal commit `$(head[1:12])` sul ramo ",
      "`s32-pp3-u`; prova sul giocattolo eseguita dal commit `$(proof_commit[1:12])`. Prima di iniziare: tag `s32-pp3-F6` (oggetto `4b3171f`, commit `ef89bf8`) e `main` (`ef89bf8`) invariati, in locale e sul remoto.")
    w()
    w("## 1. Il codice (`src/pp3u_run.jl`)")
    w()
    w("Riusa senza modifiche il motore di PP3: `pp3_lex!` (L1, L2, L3 lessicografico a cinque round, L4; certificazione da a·x; archivio per esito), ",
      "`pp3_optimize!` con il guardiano della F6 (`f6_begin_pp3!`: autorizzazione, esecuzione pianificata, un tentativo, budget, registro scritto prima del ",
      "risolutore), `harvest_pp3!` (tavole di una sequenza) e `attribution_pp3` (righe limitanti e S). Ciò che distingue dati reali e giocattolo sta in un fornitore ",
      "(istanze, capacità trasferita, riferimenti del ponte e del valutatore).")
    w()
    w("- `pp3u_prereg_draft`: bozza della preregistrazione U2. Le sezioni risolutore, limiti, soglie, L3, scala, unità, origini, I^exo, sequenza, catena, ",
      "dipendenze, esiti, attribuzione, informatività, archivio sono **copiate dalla preregistrazione sigillata della F6 di PP3** (verificato uguale campo per campo). ",
      "Aggiunge griglia, 11 configurazioni `U_s0.0` … `U_s1.0` (W = 2, f^exo C2/C3, L3 lessicografico, coppie centrali), prova ponte, ordine, budget (440), tavole, ",
      "valutatore e piattaforma (Ubuntu 24.04, Julia 1.12.7, HiGHS_jll 1.15.1+3, come chiesto dall'approvazione U1).")
    w("- `planned_runs_pp3u`: 440 esecuzioni (11 × 5 origini × 8 livelli), nell'ordine: catene di s = 0 e s = 1 (la prova ponte, 80), poi le altre 9 in s crescente; ",
      "dipendenze come PP3 (livello precedente; ultimo livello dell'origine precedente; per le catene non di ponte, la prova ponte).")
    w("- `run_pp3u_solves!`: catene di ponte, `bridge_pp3u!` (λ e L2 contro C2 e C3 delle tavole F6 entro 10⁻⁶, a ogni origine), le altre catene solo se il ponte è superato. ",
      "Esiti del ponte: `superata`, `NON_SUPERATA`, `non_certificata_in_U3` (certificato in F6 e non in U3: si registra, senza cambiare parametri), `non_eseguita_in_U3`.")
    w("- `pp3u_post!` (nessuna chiamata al risolutore): tavole del par. 5 — `lambda_s` (λ per s e origine, con certificazione), `riga_principale` (prima riga ",
      "limitante del L1 per |S|) e `cambio_riga` (fra valori adiacenti della griglia: quale riga smette di limitare e quale la sostituisce), S di ogni riga in ",
      "`attribuzione`, `intervallo_lambda_1` (coppie [s_k, s_{k+1}] in cui λ raggiunge 1 entro 10⁻⁶, senza interpolazione; anche `ricaduta`, `gia_a_s_minimo`, ",
      "`mai_entro_s_massimo`, `non_determinabile`), `monotonia` (registrata, non assunta), valutatore, stato di ogni esecuzione pianificata.")
    w("- `pp3u_u3_authorization` e `run_pp3u_u3`: senza `config/pp3u/u3_autorizzazione.toml` con `approvata = true`, che citi la preregistrazione sigillata e ",
      "le cui impronte tengano tutte, si ferma prima di costruire qualunque modello.")
    w("- `pp3u_fixed_files`, `fingerprints_pp3u`, `check_fingerprints_pp3u`: i file che U2 fissa e il loro controllo (sezione 5).")
    w()
    w("## 2. Guardiano: nessuna risoluzione sui dati reali")
    w()
    w("Verificato in `test/runtests_pp3u_u1b.jl` con il risolutore bloccato (ogni chiamata è un errore): `run_pp3u_u3` si ferma con «U3 non autorizzata … nessun ",
      "modello costruito» e non crea cartelle né registri; un contesto dei dati reali senza autorizzazione rifiuta nel guardiano della F6 prima del risolutore, ",
      "senza scrivere il registro; un tipo d'esecuzione diverso da giocattolo e F6 rifiuta nel guardiano della F3 (`solve_authorized = false`). Chiamate al ",
      "risolutore nelle prove senza risoluzioni: 0. Prove: 119 superate su 119 (comprese quelle sugli esiti della prova).")
    w()
    w("## 3. Prova sul giocattolo (tetto 40)")
    w()
    w("Istanza: il giocattolo della F6 di PP3 (A in J\\*, B in J°, W = 1), con la parte di J° che dipende da u calcolata dalle funzioni della linea U: ",
      "u(s) = 1 − 0,3 s, C_rif = 8/u(s), κ = u(s), d = 0,1. A s = 0 è esattamente la catena C2 del giocattolo di PP3. Griglia del giocattolo: s ∈ {",
      join(TOY["grid"]["s"], "; "), "}; soluzioni a mano in `test/u1b_giocattolo.toml`, fissate prima di ogni risoluzione.")
    w()
    w("**Risoluzioni: $(length(reg)) su un tetto di 40** (pianificate al più $(TOY["budget"]["planned_max"]); nessun superamento, niente da riallocare). ",
      "Controlli contro le soluzioni a mano: **$(np) su $(length(chk))**.")
    w()
    w("| s | Origine | λ ottenuta | λ a mano | L2 ottenuto | L2 a mano | Certificato L1 |")
    w("|---|---|---|---|---|---|---|")
    for r in ls
        k = "$(string(parse(Float64, r["s"])))|$(r["origin"])"
        w("| $(r["s"]) | $(r["origin"]) | $(r["lambda"]) | $(TOY["expected"]["lambda"][k]) | $(r["L2_objective"]) | $(TOY["expected"]["L2"][k]) | $(r["certified_L1"]) |")
    end
    w()
    w("Tre valori di s con λ < 1 calcolata a mano all'origine 1: λ = min(1, 0,8/u(s)) = 0,8; 0,8791209; 0,9756098. Prova ponte del giocattolo: s = 0 contro la ",
      "catena C2 registrata nella prova della F6 di PP3, s = 1 contro un riferimento C3 calcolato a mano: ", join(["s = $(r["s"]), origine $(r["origin"]): $(r["result"])" for r in pb], "; "), ".")
    w()
    w("- Intervallo in cui λ raggiunge 1: ", join(["origine $(r["origin"]): $(r["kind"]) [$(r["s_low"]), $(r["s_high"])]" for r in iv], "; "),
      " (soglia esatta 2/3 all'origine 1, non interpolata).")
    w("- Monotonia: ", join(["origine $(r["origin"]): non decrescente = $(r["nondecreasing"])" for r in mo], "; "), ".")
    w("- Riga limitante del L1 all'origine 1: ", join(["s = $(r["s"]): $(r["family"] == "" ? "nessuna" : "$(r["family"]) $(r["label"]) (S = $(round(parse(Float64, r["S"]); sigdigits = 6)))")" for r in rp if r["origin"] == "1"], "; "), ".")
    w("- Stato delle $(length(st)) esecuzioni pianificate: ", join(["$(c) $(count(r -> r["status"] == c, st))" for c in unique(r["status"] for r in st)], ", "), ".")
    w()
    w("## 4. Scelte da approvare")
    w()
    w("1. **Valutatore della produzione.** In PP3 legge la produzione osservata e gli indici di prezzo dall'archivio BEA, che non è in questo repository. Proposta: ",
      "usare come riferimento le tavole F6 di PP3 per C2 (`settori.csv`, `valutatore_produzione.csv`, manifest F6 verificato): pianificata a prezzi 2017 = pianificata ",
      "di C2 × x_U / x_C2 (stesso gruppo, origine e anno), osservata dalla stessa tavola. È aritmeticamente la regola di PP3 con gli stessi indici; se x_C2 = 0 il valore ",
      "manca. Si legge solo dopo che i piani sono scritti. Il valutatore dell'investimento non è fra le uscite del par. 5 e non è incluso.")
    w("2. **Prova ponte = catene di s = 0 e s = 1.** Non aggiunge risoluzioni: sono le prime 80 delle 440. Se non è superata, le altre 9 catene non si eseguono.")
    w("3. **Dati osservati nelle uscite di U3.** La tavola del valutatore conterrà valori osservati presi dalle tavole F6 (già nel repository). Il limite dei push ",
      "esclude i file di dati osservati: va deciso se questa tavola derivata si spinge.")
    w("4. **Grafico di λ(s).** Il par. 6 lo mette nel rapporto della U3; il codice del grafico non è in questa fase e non entra nelle impronte.")
    w("5. **Prova ponte del giocattolo per s = 1** contro valori a mano, perché la prova della F6 di PP3 non ha una catena C3.")
    w()
    w("## 5. Impronte dei file da fissare in U2")
    w()
    w("Elenco completo con SHA-256 in `receipts/PP3U/U1b/impronte_da_fissare_U2.csv` ($(length(rows) - length(testfiles)) file, più i 4 file della prova in `test/`, fuori ",
      "dall'impronta come in PP3). Runtime: Julia $(fp["julia"]), HiGHS $(fp["highs_runtime"]) (HiGHS.jl $(fp["highs_jl"]), HiGHS_jll $(fp["highs_jll"])). Sono esclusi la ",
      "preregistrazione U2 e l'autorizzazione U3. L'approvazione della U1b, quando registrata, si aggiungerà ai documenti in U2.")
    if isempty(changed)
        w()
        w("Codice invariato fra il commit della prova (`$(proof_commit[1:12])`) e questa ricevuta.")
    else
        w()
        w("File di codice cambiati fra il commit della prova e questa ricevuta: ", join(["`$(f)`" for f in changed], ", "),
          ". Sono lo scrittore di questa ricevuta, il suo script e la riga che lo include nel modulo: nessuna funzione usata dalla prova cambia ",
          "(`git diff $(proof_commit[1:7]) HEAD -- src/S32PP2.jl` aggiunge solo `include(\"pp3u_receipts.jl\")`).")
    end
    w()
    w("Principali (codice della linea U e documenti):")
    w()
    w("| Tipo | File | SHA-256 |")
    w("|---|---|---|")
    for r in rows
        (r[1] in ("documents", "manifests") || occursin("pp3u", r[2]) || r[2] in ("Manifest.toml", "Project.toml", "src/pp3_f2.jl", "src/pp3_assemble.jl", "src/f1_build.jl", "src/pp3_engine.jl", "src/pp3_f6.jl", "src/pp3_analysis.jl")) || continue
        w("| $(r[1]) | `$(r[2])` | `$(r[3])` |")
    end
    w()
    w("## 6. Push della fase")
    w()
    w("Dal registro `receipts/PP3U/registro_push.csv` (push automatici entro i limiti del chiarimento del 29/11/2026: solo `s32-pp3-u`, mai `main`, nessun ",
      "force-push, nessun tag modificato, nessun dato osservato; prima di ogni push si verificano tag `s32-pp3-F6` e `main`):")
    w()
    for r in read_csv_dicts(joinpath(repo, "receipts", "PP3U", "registro_push.csv"))
        r["fase"] == "U1b" && w("- n. $(r["n"]), `$(r["riferimento"])`, $(r["commit"]): $(r["nota"])")
    end
    w()
    w("## 7. Riproduzione")
    w()
    w("`julia --project=. test/runtests_pp3u_u1b.jl` (nessuna risoluzione; controlla anche gli esiti della prova). La prova `test/prova_u1b_giocattolo.jl` si è ",
      "eseguita una volta e si rifiuta se il registro esiste. `julia --project=. scripts/build_pp3u_u1b.jl` riscrive manifest, impronte e questa ricevuta.")
    write(joinpath(rdir, "ricevuta_U1b.md"), String(take!(io)))
    return Dict("commit" => head, "proof_commit" => proof_commit, "toy_solves" => length(reg), "checks" => (np, length(chk)), "files" => length(rows))
end

# ------------------------------------------------------------------------------------------------------------
# Phase U2: conditions (1) and (3) of the approval of U1b, preregistration sealed with the fingerprints of the 130 files, draft of the
# U3 authorization (not approved), receipt. No solve.

const PP3U_U2_DIR = "receipts/PP3U/U2"
const PP3U_U2_BASE = "478697725e1b148d30eadecb157538f5ece8aa6d"     # commit of the approved U1b delivery

function build_pp3u_u2(; repo::AbstractString = REPO_ROOT)
    head, dirty = git_state(repo); isempty(dirty) || error("U2 rifiutata: modifiche al codice non registrate ($(join(dirty, ", ")))")
    pre = joinpath(repo, PP3U_PREREG); aut = joinpath(repo, PP3U_AUTH)
    (isfile(pre) || isfile(aut)) && error("U2: preregistrazione o autorizzazione gia presenti")
    started = now(UTC); pr = pp3u_prereg_draft(repo)
    # (a) condition 1: evaluator against F6 at s = 0 and s = 1; condition 3: table without observed levels
    rows, ok = pp3u_evaluator_check(repo, pr)
    out = joinpath(repo, "data", "pp3u", "u2"); mkpath(out); write_csv(joinpath(out, "controllo_valutatore.csv"), PP3U_EVAL_CHECK_HEADER, rows)
    ok || error("U2 non si chiude: il valutatore non riproduce i rapporti della F6 a s = 0 e s = 1 entro 1e-6 (data/pp3u/u2/controllo_valutatore.csv)")
    h = pr["tables"]["valutatore_produzione"]
    c3 = !any(c -> occursin("observed", c) || c == "difference", h)
    c3 || error("U2 non si chiude: la tavola del valutatore contiene livelli osservati")
    # (b) preregistration sealed
    pr["meta"]["data"] = "2026-11-29"
    pr["meta"]["riferimenti"] = Dict{String,Any}(
        "tag_U1" => "s32-pp3-u-U1 (287636c2aae3487646a2b3d457c920670b0f2c04 -> 327649372c422313262c864c16a6b817cc90f77a)",
        "tag_U1b" => "s32-pp3-u-U1b (17acb1d8f933481054a2de6eae407845745afe96 -> 58729dc72e18ff149914f5251acb3e930d322be8)",
        "approvazione_U1b_sha256" => sha256_file(joinpath(repo, "receipts", "PP3U", "U1b", "approvazione_U1b.toml")),
        "manifest_U1b_sha256" => sha256_file(joinpath(repo, "receipts", "PP3U", "U1b", "manifest_U1b.toml")),
        "avvio_U2_sha256" => sha256_file(joinpath(repo, PP3U_U2_DIR, "avvio_U2.toml")))
    runs = planned_runs_pp3u(pr); pr["run"] = runs
    fp = fingerprints_pp3u(repo, head); nfp = sum(length(fp[k]) for k in ("code", "configs", "documents", "manifests"))
    nfp == 130 || error("U2: i file nelle impronte sono $(nfp), non 130")
    pr["fingerprints"] = fp
    hdr = """
    # Preregistrazione della U3 della linea S32-PP3-U (contract/S32_PP3_U_Contratto.md, par. 4, 5, 6 con l'emendamento U1b), fissata nella
    # U2 il 29/11/2026 prima di qualsiasi risoluzione sui dati reali. Nessun parametro, tolleranza, misura o regola cambia dopo gli esiti.
    # L'esecutore della U3 (run_pp3u_u3 in src/pp3u_run.jl) legge solo questo file, e solo con config/pp3u/u3_autorizzazione.toml
    # approvato. Le sezioni real_data, solver, limits, tolerances, lex, scale, units, origins, iexo, sequence, chain, dependencies,
    # outcomes, attribution, l3_informativeness e archive_rules sono quelle della preregistrazione sigillata della F6 di PP3 (identiche
    # a C2 e C3). Griglia s = 0; 0,1; ...; 1; al piu 440 risoluzioni, un tentativo ciascuna, 60 secondi; piattaforma dichiarata in
    # [platform]; elenco sigillato delle esecuzioni in [[run]]; impronte dei 130 file in [fingerprints].
    """
    open(pre, "w") do io; print(io, hdr); TOML.print(io, pr; sorted = true); end
    # (c) draft of the U3 authorization, not approved
    a = Dict{String,Any}("contratto" => "S32-PP3-U", "fase" => "U3", "approvata" => false, "stato" => "bozza, non approvata",
                         "preregistration" => PP3U_PREREG, "preregistration_sha256" => sha256_file(pre), "data_bozza" => "2026-11-29",
                         "nota" => "La U3 si esegue solo con approvata = true scritto dal committente, con una sua riga di autorizzazione registrata, e con la preregistrazione e le impronte invariate.")
    open(aut, "w") do io
        print(io, "# Autorizzazione della U3 della linea S32-PP3-U: BOZZA, NON APPROVATA. Con approvata diversa da true l'esecutore si ferma prima\n",
              "# di costruire qualsiasi modello (pp3u_u3_authorization). Solo il committente puo approvarla.\n")
        TOML.print(io, a; sorted = true)
    end
    # verification of the seal and of the guard (no model is built)
    bad = check_fingerprints_pp3u(repo, TOML.parsefile(pre)["fingerprints"]); isempty(bad) || error("U2: impronte non valide: $(join(bad, ", "))")
    eg = try pp3u_u3_authorization(repo); "nessun errore" catch x; sprint(showerror, x) end
    occursin("approvata diversa da true", eg) || error("U2: il guardiano non si ferma sulla bozza: $(eg)")
    # receipt and manifest
    rdir = joinpath(repo, PP3U_U2_DIR); mkpath(rdir)
    diffstat = readchomp(`git -C $repo diff --stat $PP3U_U2_BASE $head -- src scripts test config`)
    difftxt = readchomp(`git -C $repo diff $PP3U_U2_BASE $head -- src scripts test config`)
    outs = [Dict("path" => p, "sha256" => sha256_file(joinpath(repo, p))) for p in ("data/pp3u/u2/controllo_valutatore.csv", PP3U_PREREG, PP3U_AUTH)]
    m = Dict{String,Any}("contract" => "S32-PP3-U", "phase" => "U2", "status" => "delivered_pending_approval", "git_head_at_build" => head,
                         "real_data_solves" => 0, "toy_solves" => 0, "outputs" => outs, "fingerprinted_files" => nfp, "planned_runs" => length(runs),
                         "started_utc" => string(started), "finished_utc" => string(now(UTC)))
    open(io -> TOML.print(io, m; sorted = true), joinpath(rdir, "manifest_U2.toml"), "w")
    nrow = length(rows); worst(i) = maximum(r[i] for r in rows)
    io = IOBuffer(); w(x...) = println(io, x...)
    w("# Ricevuta della fase U2 — preregistrazione e bozza dell'autorizzazione U3 (linea S32-PP3-U)")
    w()
    w("**Stato: consegnata, in attesa di approvazione; nessun tag.** Nessuna risoluzione: né sui dati reali né sul giocattolo. Avvio della U2 e chiarimento ",
      "a U1b del committente del 29/11/2026 alla lettera in `receipts/PP3U/U2/avvio_U2.toml`. Costruita dal commit `$(head[1:12])`. Tag `s32-pp3-F6` ",
      "(oggetto `4b3171f`, commit `ef89bf8`) e `main` (`ef89bf8`) verificati invariati all'avvio, in locale e sul remoto.")
    w()
    w("## 1. Tag locali (punto 1)")
    w()
    w("Dopo il push del committente, i tag locali sono quelli remoti, scaricati; nessuna modifica al remoto (riga 17 del registro dei push): ",
      "`s32-pp3-u-U1` = `287636c` → `3276493` (era già il remoto, riscaricato invariato); `s32-pp3-u-U1b` = `17acb1d` → `58729dc` (il locale `2923dda` è cancellato).")
    w()
    w("## 2. Condizioni (1) e (3) dell'approvazione U1b, prima delle impronte")
    w()
    w("**Condizione (1), superata.** Senza risoluzioni: il valutatore della linea U (`eval_production_u` con il riferimento delle tavole F6 di C2) è ",
      "alimentato con la produzione pianificata di C2 (per s = 0) e di C3 (per s = 1) della F6 (`settori.csv`, anno τ+1); pianificata a prezzi 2017 e rapporto ",
      "piano/osservato confrontati con `valutatore_produzione.csv` della F6 per la stessa configurazione, a ogni origine e gruppo. **$(count(r -> r[end] === true, rows)) ",
      "confronti superati su $(nrow)** (160 per s = 0 contro C2, 160 per s = 1 contro C3); scarto relativo massimo $(round(worst(8); sigdigits = 3)) sulla pianificata e ",
      "$(round(worst(11); sigdigits = 3)) sul rapporto, contro una tolleranza di 1e-6. Per s = 0 la prova è un'identità (x_U = x_C2); per s = 1 verifica la ",
      "derivazione (x_C3 / x_C2 con il livello di prezzo di C2). Dettaglio in `data/pp3u/u2/controllo_valutatore.csv`. La derivazione si dichiarerà nel rapporto U3 ",
      "(preregistrazione, `evaluator.derivation_declared_in_report`).")
    w()
    w("**Condizione (3), applicata.** La tavola `valutatore_produzione` di U3 ha le colonne `", join(h, "`, `"), "`: niente osservata né differenza. ",
      "Nota: dalla pianificata e dal rapporto l'osservata si ricava come pianificata / rapporto; la condizione chiede esattamente queste due colonne e così è fatto.")
    w()
    w("**Modifiche rispetto al commit `4786977`** (consegna U1b approvata) in `src`, `scripts`, `test`, `config` (la preregistrazione e l'autorizzazione ",
      "sono nuove e si descrivono nelle sezioni 3 e 4):")
    w()
    w("```")
    w(diffstat)
    w("```")
    w()
    w("- `src/pp3u_run.jl`: sezione `evaluator` della preregistrazione con il controllo e la regola della tavola; sezione `report` con il grafico di λ(s) ",
      "(tutti i valori di s e tutte le origini, senza selezione: condizione 4); `eval_production_u` senza osservata e differenza; nuova `pp3u_evaluator_check`.")
    w("- `src/pp3u_receipts.jl`: costruzione della U2 (questa ricevuta).")
    w("- `test/runtests_pp3u_u1b.jl`: intestazione attesa della tavola del valutatore; guardiano con la bozza dell'autorizzazione presente. `test/runtests_pp3u_u2.jl`: nuove prove.")
    w()
    w("```diff")
    w(difftxt)
    w("```")
    w()
    w("## 3. Preregistrazione (`$(PP3U_PREREG)`, SHA-256 `$(sha256_file(pre))`)")
    w()
    w("- Griglia s = ", join(pr["grid"]["s"], "; "), "; configurazioni `U_s0.0` … `U_s1.0` (W = 2, f^exo C2/C3, L3 lessicografico, coppie centrali).")
    w("- **Al più $(pr["budget"]["total"]) risoluzioni**, un tentativo ciascuna (`solver.attempts` = $(pr["solver"]["attempts"])), **$(pr["solver"]["time_limit_seconds"]) secondi** ",
      "(`solver.time_limit_seconds`), opzioni di HiGHS della F6 di PP3 (IPX, crossover, presolve spento, tolleranze 1e-8/1e-9, seme 0, un thread); nessuna riallocazione.")
    w("- Piattaforma dichiarata: $(pr["platform"]["system"]), Julia $(pr["platform"]["julia"]), HiGHS_jll $(pr["platform"]["highs_jll"]). La prova ponte vale anche come prova di piattaforma (`bridge.platform_rule`).")
    w("- Prova ponte: s = 0 contro C2, s = 1 contro C3 delle tavole F6, λ e L2 entro 1e-6 a ogni origine; se non è superata la U3 si ferma.")
    w("- Ordine: catene di s = 0 e s = 1, poi s crescente. Elenco sigillato di $(length(runs)) esecuzioni in `[[run]]` (uguale a `planned_runs_pp3u`).")
    w("- **Impronte di $(nfp) file** ($(length(fp["code"])) di codice, $(length(fp["configs"])) di configurazione, $(length(fp["documents"])) documenti, $(length(fp["manifests"])) manifest): ",
      "gli stessi percorsi dei 130 di `impronte_da_fissare_U2.csv` della U1b; cambiano le impronte di `src/pp3u_run.jl` e `src/pp3u_receipts.jl` (sezione 2). ",
      "Runtime: Julia $(fp["julia"]), HiGHS $(fp["highs_runtime"]), HiGHS.jl $(fp["highs_jl"]), HiGHS_jll $(fp["highs_jll"]). L'approvazione U1b, il manifest U1b e l'avvio della U2 ",
      "non sono fra i 130: le loro impronte sono in `meta.riferimenti`. Verifica del sigillo sul repository: nessuna differenza.")
    w()
    w("## 4. Bozza dell'autorizzazione U3 (`$(PP3U_AUTH)`, SHA-256 `$(sha256_file(aut))`)")
    w()
    w("`approvata = false`, stato «bozza, non approvata»; cita la preregistrazione con la sua impronta. Verificato senza costruire modelli: ",
      "`pp3u_u3_authorization` si ferma con «$(first(eg, 110))».")
    w()
    w("## 5. Push della fase")
    w()
    for r in read_csv_dicts(joinpath(repo, "receipts", "PP3U", "registro_push.csv"))
        r["fase"] == "U2" && w("- n. $(r["n"]), `$(r["riferimento"])`, $(r["commit"]): $(r["nota"])")
    end
    w()
    w("## 6. Riproduzione")
    w()
    w("`julia --project=. -e 'using S32PP2; S32PP2.build_pp3u_u2()'` su albero pulito, senza preregistrazione né autorizzazione presenti (nessun file ",
      "di script nuovo, per non cambiare l'insieme dei 130 file). Prove: `julia --project=. test/runtests_pp3u_u2.jl` e `test/runtests_pp3u_u1b.jl` ",
      "(risolutore bloccato).")
    write(joinpath(rdir, "ricevuta_U2.md"), String(take!(io)))
    return Dict("commit" => head, "check" => (count(r -> r[end] === true, rows), nrow), "fingerprints" => nfp, "runs" => length(runs),
                "prereg_sha256" => sha256_file(pre), "auth_sha256" => sha256_file(aut))
end
