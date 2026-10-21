# Receipt of phase F3 of contract S32-PP3: code changes, decisions of the committente, tests, inventory of the F6 models, toy
# solves, open cards. Pending approval; no tag.

const PP3F3_CODE = ["src/pp3_model.jl", "src/pp3_assemble.jl", "src/pp3_engine.jl", "src/pp3_analysis.jl", "src/pp3_evaluator.jl", "src/pp3_pilot.jl",
                    "src/pp3_f3.jl", "src/pp3_f3_build.jl", "src/pp3_f3_receipt.jl", "src/S32PP2.jl", "scripts/build_pp3_f3.jl", "config/pp3/f3.toml",
                    "config/pp3/f3_toy.toml", "test/runtests_pp3_f3.jl", "test/runtests.jl"]

function write_receipt_pp3_f3(R; repo::AbstractString = REPO_ROOT)
    cfg3 = TOML.parsefile(joinpath(repo, "config", "pp3", "f3.toml")); out = joinpath(repo, cfg3["paths"]["out"])
    rdir = joinpath(repo, cfg3["paths"]["receipt"]); mkpath(rdir)
    files = sort([f for f in readdir(out) if isfile(joinpath(out, f))]); arch = sort(readdir(joinpath(out, "archivio_giocattolo")))
    outs = vcat([Dict("path" => "$(cfg3["paths"]["out"])/$f", "sha256" => sha256_file(joinpath(out, f))) for f in files],
                [Dict("path" => "$(cfg3["paths"]["out"])/archivio_giocattolo/$f", "sha256" => sha256_file(joinpath(out, "archivio_giocattolo", f))) for f in arch])
    reg = cfg3["paths"]["toy_register"]
    m = Dict{String,Any}("contract" => "S32-PP3", "phase" => "F3", "status" => "delivered_pending_approval", "git_head_at_build" => R["commit"],
        "real_data_solves" => 0, "toy_solves" => R["toy_solves"], "toy_solves_max" => cfg3["toy_budget"]["max_solves"], "outputs" => outs,
        "toy_register" => Dict("path" => reg, "sha256" => sha256_file(joinpath(repo, reg))),
        "code" => Dict(f => sha256_file(joinpath(repo, f)) for f in PP3F3_CODE), "started_utc" => R["started_utc"], "finished_utc" => R["finished_utc"])
    open(io -> TOML.print(io, m; sorted = true), joinpath(rdir, "manifest_F3.toml"), "w")
    write_csv(joinpath(rdir, "impronte_F3.csv"), ["kind", "path", "sha256"],
              vcat([Any["output", o["path"], o["sha256"]] for o in outs], [Any["code", f, sha256_file(joinpath(repo, f))] for f in PP3F3_CODE],
                   [Any["register", reg, sha256_file(joinpath(repo, reg))]]))
    rd(f) = read_csv_dicts(joinpath(out, f))
    C = rd("controlli.csv"); K = rd("schede_aperte.csv"); inv = rd("inventario_modelli_F6.csv"); te = rd("giocattolo_esiti.csv"); gap = rd("pilota_scarto_di_chiusura.csv")
    ie = rd("iexo_GOV_HSG.csv"); rounds = rd("giocattolo_round_L3.csv")
    g(x; d = 4) = x == "" ? "—" : (v = tryparse(Float64, x); v === nothing ? x : string(round(v; sigdigits = d)))
    io = IOBuffer(); w(x...) = println(io, x...)
    w("# Ricevuta della fase F3 — codice e prove (contratto S32-PP3)")
    w()
    w("**Stato: consegnata, in attesa di approvazione; nessun tag.** Nessuna risoluzione sui dati reali: il guardiano le rifiuta finché la F6 non è ",
      "autorizzata (prova in sezione 4). Risoluzioni del giocattolo: **$(R["toy_solves"]) su $(cfg3["toy_budget"]["max_solves"])**, una sola esecuzione, ",
      "registro `$(reg)`. Costruita dal commit `$(R["commit"][1:12])`.")
    w()
    w("## 1. Decisioni del committente (21/10/2026)")
    w()
    w("1. **I^exo di GOV**: previsione F1 dell'investimento pubblico sommata sui prodotti, per la quota E+S (colonne S ed E di F06, F07, F10 sul totale ",
      "delle nove) dell'anno d'origine; la componente intera resta in f^exo come domanda. **HSG**: previsione F1 di F02R sommata sui prodotti. Nell'anno t ",
      "della finestra l'orizzonte t della F1. Valori in `iexo_GOV_HSG.csv`.")
    w("2. **Valutatore a prezzi 2017**: produzione con l'indice della produzione lorda dei codici Summary, Fisher con i pesi della decisione 1 della F2; ",
      "investimento con il prezzo implicito dei Fixed Assets per gruppo e tipo (valore corrente / indice di quantità), per osservato e pianificato. ",
      "Le tavole 3.8E, 3.8S, 5.8 e 7.6 sono nell'archivio: nessuna scheda.")
    w("3. **Pilota, componenti aggregate**: investimento pubblico e consumo pubblico (F06C, F07C, F10C) divisi con la quota delle celle Detail sommate sulle loro colonne.")
    w("4. **Inventario della F6 senza risoluzione** con valori sostitutivi dichiarati: J\\* dalla catena centrale di PP2; J° dalla capacità di riferimento ",
      "della F2 della variante; ancoraggi λ, L2 (e s del L3 per il L4) dai valori centrali di PP2. Il controllo infinite_bound sui termini noti è indicativo.")
    w("5. **Milioni** nel confronto fra unità: divisore 1, righe V9 non normalizzate (come la T2 e la prova di scala di PP2).")
    w("6. **Attribuzione della capacità**: forma canonica di PP2, S = y · ∂rhs/∂θ.")
    w()
    w("**Note di applicazione** (nessuna cambia una decisione):")
    w("- *Decisione 6.* Nel modello C_j di J° entra in due righe del primo anno: la capacità, x ≤ ū C, e la dinamica, con termine noto (1 − d) C + I^exo/κ. ",
      "La forma canonica somma le due, S = y₁ · ū C_j + y₂ · (1 − d) C_j, perché S sia la derivata intera come per la riga V3a di J\\* in PP2. Il primo ",
      "termine è y · C_j per i 20 gruppi con ū = 1 e y · ū · C_j per UTL; il giocattolo TJ2 lo verifica contro una perturbazione (sezione 5).")
    w("- *Valutatore, produzione osservata.* La regola P2 di PP2 non risolve una cella della tavola import Summary 2019 (riga 42); la produzione per ",
      "industria non ne ha bisogno. Si calcola dalle righe Make con la regola di divisione della F2 (la costruzione di `tech.x`): coincide con x della F2 ",
      "di PP2 nel 2015–2018 (sezione 4) e vale anche per il 2019.")
    w()
    w("## 2. Modifiche al codice")
    w()
    w("Codice nuovo, committato prima dell'esecuzione (commit `$(R["commit"][1:12])`):")
    w("- `src/pp3_model.jl`: modello di finestra di PP3. J° con x ≤ ū C e C' = (1 − d) C + J/κ + I^exo/κ (J = 0 per GOV e HSG, m = 0), f^exo per anno, ",
      "V6 per J°, L3 max-min lessicografico troncato a cinque round (righe fissate se |yᵢ| / max_h |y_h| > 10⁻⁹, conservate entro ε), L4 sulle righe ",
      "libere con i pesi rinormalizzati. Con J° vuoto e il L3 di PP2 scrive lo stesso modello di `build_window` (prova in sezione 4).")
    w("- `src/pp3_assemble.jl`: istanze per configurazione e origine (J\\* da PP2; f^exo, terminale, J° dalla F1 e F2 di PP3; I^exo della decisione 1); ",
      "passaggio della capacità fra origini con i fattori di Fisher di J\\* e di J°; valori sostitutivi dell'inventario.")
    w("- `src/pp3_engine.jl`: controllo preventivo dei limiti di HiGHS 1.15.1, guardiano (giocattolo nel registro, dati reali rifiutati), risolutore R3, ",
      "certificazione con a·x e differenza dalle attività del risolutore, tavola persistente con le prime 10 righe e colonne, archivio per esito, sequenza ",
      "lessicografica, catena.")
    w("- `src/pp3_analysis.jl`: attribuzione della capacità di J°, istanze perturbate del campione dei duali, ottimi multipli con le righe fissate nei ",
      "round del L3, informatività del primo round (regola s₀).")
    w("- `src/pp3_evaluator.jl`: valutatore esteso (produzione dei 32 gruppi, capacità di J° contro riferimento, investimento a prezzi 2017, C0 contro la ",
      "catena centrale di PP2).")
    w("- `src/pp3_pilot.jl`: pilota a 33 gruppi (tavole con il codice 22 diviso, istanza (r), trasformazioni (a) e (b), scarto di chiusura).")
    w("- `src/pp3_f3.jl`, `src/pp3_f3_build.jl`, `src/pp3_f3_receipt.jl`, `scripts/build_pp3_f3.jl`, `config/pp3/f3.toml` (configurazioni C0–C3, varianti, ",
      "risolutore, limiti), `config/pp3/f3_toy.toml`, `test/runtests_pp3_f3.jl`.")
    w("- Modificati: `src/S32PP2.jl` (inclusioni), `test/runtests.jl` (fase F3). Il codice di S32-PP2 e di S32-PP3-T non è cambiato.")
    w()
    w("## 3. Inventario dei modelli della F6 (senza risoluzione)")
    w()
    w("| Blocco | Modelli | Righe | Colonne | Coefficiente minimo | Coefficiente massimo | Modelli fuori limite |")
    w("|---|---|---|---|---|---|---|")
    for b in unique(r["block"] for r in inv)
        R2 = [r for r in inv if r["block"] == b]; f(c) = [parse(Float64, r[c]) for r in R2]
        w("| $b | $(length(R2)) | $(Int(minimum(f("rows"))))–$(Int(maximum(f("rows")))) | $(Int(minimum(f("columns"))))–$(Int(maximum(f("columns")))) | ",
          "$(g(string(minimum(f("min_abs_coefficient")))))| $(g(string(maximum(f("max_abs_coefficient"))))) | $(count(r -> r["out_of_limits"] != "0", R2)) |")
    end
    w()
    nb(b) = count(r -> r["block"] == b, inv); nout = count(r -> r["out_of_limits"] != "0", inv); nvoci = length(rd("voci_fuori_limite.csv"))
    w("Totale: $(length(inv)) modelli: prova ponte $(nb("ponte")) (C0 contro `t2_instance`, L1 e L2), catene $(nb("catena")) (8 configurazioni × ",
      "$(length(cfg3["origins"]["years"])) origini × L1–L4, il L3 al primo round), confronto fra unità $(nb("unita")) (milioni), pilota $(nb("pilota")) ",
      "(casi r, a, b). ", nout == 0 ? "Nessun modello ha valori fuori dai limiti di HiGHS." : "**$(nout) modelli hanno valori fuori dai limiti** ($(nvoci) voci): ",
      nout == 0 ? "" : "si registrano e non portano a cambiare parametri o unità.",
      " Dettaglio in `inventario_modelli_F6.csv`, voci in `voci_fuori_limite.csv`. Valori sostitutivi della decisione 4 dove la catena reale userebbe ",
      "i risultati delle origini precedenti (colonna `inputs`). Il controllo infinite_bound sui termini noti è indicativo. Il campione dei duali e gli ",
      "ottimi multipli usano modelli della stessa forma delle catene.")
    w()
    w("## 4. Prove senza risoluzione sui dati reali")
    w()
    w("| Controllo | Esito | Dettaglio |"); w("|---|---|---|")
    for c in C; w("| $(c["check"]) | $(c["passed"] == "true" ? "superato" : "**NON superato**") | $(c["detail"]) |"); end
    w()
    w("Pilota, scarto di chiusura del bilancio dell'elettricità nell'anno d'origine (TWh): ",
      join(["$(r["origin"]) $(g(r["gap_TWh"])) ai prezzi per settore, $(g(r["gap_TWh_single_price"])) al prezzo unico" for r in gap], "; "), ".")
    w()
    w("## 5. Giocattolo")
    w()
    w("| Caso | Voce | Risultato | Atteso o a mano | Coincide |"); w("|---|---|---|---|---|")
    for r in te; w("| $(r["case"]) | $(r["item"]) | $(g(r["result"]; d = 10)) | $(g(r["hand_or_expected"]; d = 10)) | $(r["matches"] == "true" ? "sì" : "**no**") |"); end
    w()
    regr = read_csv_dicts(joinpath(repo, reg)); nrif = count(r -> r["outcome"] == "RIFIUTATO_LIMITI", regr)
    w("Esecuzioni registrate: $(length(regr)) su $(cfg3["toy_budget"]["max_solves"]) ($(length(regr) - nrif) risoluzioni, $(nrif) modello rifiutato dal ",
      "controllo preventivo, che conta come esecuzione consumata).")
    w()
    w("Round del L3 in TJ1: ", join(["round $(r["round"]): s = $(g(r["s"])), fissate $(r["fixed_now"]) su $(r["free_before"])" for r in rounds], "; "), ".")
    w()
    w("Le 2 prove della F3 di S32-PP2 (`test/runtests_f3.jl`, righe 77 e 78) restano registrate come fallite.")
    w()
    w("## 6. Schede")
    w()
    if isempty(K)
        w("Nessuna scheda aperta.")
    else
        w("| Scheda | Oggetto | Dettaglio |"); w("|---|---|---|"); for k in K; w("| $(k["card"]) | $(k["object"]) | $(k["detail"]) |"); end
    end
    w()
    w("## 7. File")
    w()
    w("- `$(cfg3["paths"]["out"])/`: ", join(["`$f`" for f in files], ", "), "; `archivio_giocattolo/` ($(length(arch)) file).")
    w("- `receipts/PP3/F3/`: `manifest_F3.toml`, `impronte_F3.csv`, `registro_risoluzioni_giocattolo_F3.csv`, questa ricevuta.")
    w()
    w("In attesa di approvazione del committente. Nessun tag; la F4 richiede una nuova riga di approvazione.")
    write(joinpath(rdir, "ricevuta_F3.md"), String(take!(io)))
    return m
end
