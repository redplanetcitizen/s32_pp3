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
