# Ricevuta della fase T1 (contratto S32-PP3-T): manifest, impronte e ricevuta in italiano. In attesa di approvazione.

function write_receipt_t1(; repo::AbstractString = REPO_ROOT)
    cfg = TOML.parsefile(joinpath(repo, "config", "t1.toml")); rdir = joinpath(repo, "receipts", "T1"); mkpath(rdir)
    head, dirty = git_state(repo)
    tdir = joinpath(repo, dirname(cfg["certification"]["table"]))
    outs = [(joinpath(relpath(tdir, repo), f), sha256_file(joinpath(tdir, f))) for f in sort(readdir(tdir))]
    reg = cfg["toy_budget"]["register"]
    code = ["src/t1_certification.jl", "src/t1_toy.jl", "src/t1_receipt.jl", "src/S32PP2.jl", "scripts/run_toy_t1.jl", "scripts/build_t1.jl",
            "config/t1.toml", "test/runtests_t1.jl", "test/runtests.jl", "test/runtests_f5.jl"]
    inputs = ["contract/S32_PP3_T_Contratto.md", "config/origine_S32PP2.toml", "config/f3_toy.toml", "data/toy/f3/toy_levels.csv", reg]
    cert = read_csv_dicts(joinpath(repo, cfg["certification"]["table"]))
    cmp = read_csv_dicts(joinpath(tdir, "confronto_con_F3.csv")); wr = read_csv_dicts(joinpath(tdir, "prova_scrittore.csv"))
    nreg = length(read_csv_dicts(joinpath(repo, reg)))
    write_csv(joinpath(rdir, "impronte_T1.csv"), ["kind", "path", "sha256"],
              vcat([Any["input", f, sha256_file(joinpath(repo, f))] for f in inputs], [Any["code", f, sha256_file(joinpath(repo, f))] for f in code],
                   [Any["output", replace(f, "\\" => "/"), h] for (f, h) in outs]))
    m = Dict{String,Any}("contract" => "S32-PP3-T", "phase" => "T1", "status" => "delivered_pending_approval", "git_head_at_build" => head,
        "git_uncommitted_code_changes_at_build" => String.(dirty), "real_data_solves" => 0, "toy_solves" => nreg,
        "toy_solves_max" => cfg["toy_budget"]["max_solves"], "toy_run_commit" => strip(read(joinpath(tdir, "toy_run_commit.txt"), String)),
        "origin_commit_S32PP2" => TOML.parsefile(joinpath(repo, "config", "origine_S32PP2.toml"))["origine_commit"],
        "inputs" => Dict(f => sha256_file(joinpath(repo, f)) for f in inputs), "code" => Dict(f => sha256_file(joinpath(repo, f)) for f in code),
        "outputs" => [Dict("path" => replace(f, "\\" => "/"), "sha256" => h) for (f, h) in outs])
    open(io -> TOML.print(io, m; sorted = true), joinpath(rdir, "manifest_T1.toml"), "w")
    io = IOBuffer(); p(x...) = println(io, x...)
    yes(b) = b ? "sì" : "**NO**"
    f(x) = x == "" ? "—" : string(round(parse(Float64, x); sigdigits = 3))
    p("# Ricevuta della fase T1 — certificazione completa (contratto S32-PP3-T)")
    p()
    p("**Stato: consegnata, in attesa di approvazione; nessun tag.** Nessuna ottimizzazione su dati reali; $(nreg) risoluzioni del giocattolo su ",
      "$(cfg["toy_budget"]["max_solves"]) ($(cfg["budget"]["planned_solves"]) preregistrate in `config/t1.toml`). Build dal commit `$(head[1:12])`",
      isempty(dirty) ? "" : " con modifiche non committate", "; giocattolo eseguito una volta dal commit `$(m["toy_run_commit"][1:12])`.")
    p()
    p("## 1. Repository")
    p()
    p("`motore_piano/s32_pp3` è una copia di `s32_pp2` al tag `s32-pp2-F6` (commit `$(m["origin_commit_S32PP2"])`), senza remoto; `s32_pp2` è rimasto ",
      "in sola lettura e pulito. Le impronte dei 77 file di codice e configurazione d'origine sono in `config/origine_S32PP2.toml`; il contratto è in ",
      "`contract/S32_PP3_T_Contratto.md` (SHA-256 `329c16d7…bfe0`, verificata prima di iniziare). Il pacchetto Julia conserva il nome `S32PP2`.")
    p()
    p("## 2. Che cosa cambia nella certificazione")
    p()
    p("- **Difetto di S32-PP2**: la certificazione restituiva i residui solo in memoria e, per un esito non OPTIMAL, solo lo stato; il motore della F6 ",
      "li scriveva solo per le catene. La prova di scala (OPTIMAL ma non certificata) non ha lasciato i residui che l'hanno fatta fallire.")
    p("- **Nuovo** (`src/t1_certification.jl`): `certify_full` calcola gli stessi residui scalati e la stessa decisione di `certify` di S32-PP1 e in più ",
      "i residui nelle unità originali (primale: violazione × fattore della riga; duale: stazionarietà / fattore della colonna; complementarità ",
      "invariante), la riga del residuo primale massimo, la colonna del residuo duale massimo, la riga della violazione di segno e della ",
      "complementarità massime, gli stati primale e duale. `record_certification!` aggiunge una riga alla tavola persistente con anche le regole di ",
      "scala di righe e colonne, le opzioni del risolutore e le soglie. `solve_level_certified!` scrive la riga **prima** di restituire il risultato, ",
      "qualunque sia l'esito; anche un errore nella certificazione viene scritto.")
    p("- Le formule e le soglie della certificazione di S32-PP2 non cambiano: nessuna tolleranza è stata scelta in questa fase.")
    p()
    p("## 3. Prove sul giocattolo")
    p()
    p("| Esecuzione | Stato | Certificata | Obiettivo | Stato F3 | Certificata F3 | Stesso esito della F3 | certify_full = certify |")
    p("|---|---|---|---|---|---|---|---|")
    for r in cmp
        p("| $(r["run_id"]) | $(r["status"]) | $(r["certified"]) | $(r["objective"] == "" ? "—" : string(round(parse(Float64, r["objective"]); digits = 10))) | ",
          "$(r["status_F3"]) | $(r["certified_F3"]) | $(yes(r["same_outcome_as_F3"] == "true")) | $(yes(r["certify_full_equals_certify_PP1"] == "true")) |")
    end
    p()
    p("Con le soglie di S32-PP2 il giocattolo dà gli stessi esiti della F3: $(yes(all(r -> r["same_outcome_as_F3"] == "true", cmp))) ",
      "(stato, decisione e obiettivo entro $(cfg["budget"]["objective_match_relative"]) × max(1, |z|)); `certify_full` coincide con `certify` su ogni modello: ",
      "$(yes(all(r -> r["certify_full_equals_certify_PP1"] == "true", cmp))).")
    p()
    p("**Esiti non certificati scritti**: ", join(["$(r["run_id"]) ($(r["status"]))" for r in cert if r["certified"] == "false"], "; "), ". ",
      "Prova dello scrittore: ", join(["$(r["id"]) stato $(r["status"]), atteso $(r["expected_status"]), non certificato: $(yes(r["as_expected"] == "true"))" for r in wr], "; "), ".")
    p()
    p("**Tavola delle certificazioni** (`$(cfg["certification"]["table"])`, $(length(cert)) righe; massimi sulle esecuzioni certificate):")
    p()
    ok = [r for r in cert if r["certified"] == "true"]
    mx(k) = maximum(parse(Float64, r[k]) for r in ok)
    p("| Residuo | Massimo scalato | Massimo nelle unità originali |")
    p("|---|---|---|")
    p("| primale | $(round(mx("primal_residual_scaled"); sigdigits = 3)) | $(round(mx("primal_residual_original"); sigdigits = 3)) |")
    p("| duale | $(round(mx("dual_residual_scaled"); sigdigits = 3)) | $(round(mx("dual_residual_original"); sigdigits = 3)) |")
    p("| complementarità | $(round(mx("complementarity_scaled"); sigdigits = 3)) | $(round(mx("complementarity_original"); sigdigits = 3)) |")
    p("| gap relativo | $(round(mx("relative_gap"); sigdigits = 3)) | — |")
    p()
    nz = [r for r in cert if r["primal_row_max"] != ""]
    p("Ogni riga riporta la riga e la colonna del residuo massimo, le regole di scala (`", ok[1]["row_scale_rule"], "`) e le opzioni (`", ok[1]["solver_options"], "`). ",
      "Il nome resta vuoto solo quando il residuo massimo è esattamente zero, cioè nessuna riga ha un residuo positivo: è il caso del residuo primale in tutte ",
      "le $(length(ok)) esecuzioni certificate del giocattolo; la colonna del residuo duale massimo è indicata dove il residuo è positivo (per esempio `",
      first(r for r in ok if r["dual_column_max"] != "")["run_id"], "`: colonna `", first(r for r in ok if r["dual_column_max"] != "")["dual_column_max"], "`). ",
      "Negli esiti non certificati i nomi sono presenti: ", join(["`$(r["run_id"])` riga `$(r["primal_row_max"])`" for r in nz], ", "), ".")
    p()
    p("**Prove ereditate da S32-PP2**: la prova della F5 sull'impronta del codice citata dall'autorizzazione F6 ora si controlla sui file del commit d'origine ",
      "9505ebf, perché in s32_pp3 il codice è esteso; le 2 prove della F3 registrate come fallite con l'approvazione della F3 restano fallite.")
    p()
    p("## 4. File")
    p()
    p("- Codice nuovo: `src/t1_certification.jl`, `src/t1_toy.jl`, `src/t1_receipt.jl`, `scripts/run_toy_t1.jl`, `scripts/build_t1.jl`, `config/t1.toml`, ",
      "`test/runtests_t1.jl`; modificati: `src/S32PP2.jl` (inclusioni), `test/runtests.jl` (fase T1), `test/runtests_f5.jl` (impronta sul commit d'origine). Il resto del codice è quello di S32-PP2.")
    p("- Uscite: ", join(["`$(replace(f, "\\" => "/"))`" for (f, _) in outs], ", "), "; registro `$(reg)`.")
    p("- `receipts/T1/`: `manifest_T1.toml`, `impronte_T1.csv`, questa ricevuta.")
    p()
    p("In attesa di approvazione del committente. Nessun tag.")
    write(joinpath(rdir, "ricevuta_T1.md"), String(take!(io)))
    return m
end
