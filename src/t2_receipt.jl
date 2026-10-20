# Ricevuta della fase T2 (contratto S32-PP3-T): legge le tavole dell'esecuzione, aggiunge un'analisi dei modelli senza
# risolvere (voci della matrice sotto la soglia small_matrix_value di HiGHS) e scrive ricevuta, manifest e impronte.
# Scritta dopo l'esecuzione: non cambia nessun esito.

"""Matrix entries of each model variant of the T2 (rebuilt, not solved): range and entries <= small or >= large."""
function matrix_entries_t2(repo, p; small = 1e-9, large = 1e15)
    summary = Vector{Vector{Any}}(); smallrows = Vector{Vector{Any}}()
    for tau in p["instances"]["origins"], u in ("miliardi", "milioni")
        inst, o = t2_instance(repo, p, tau, u)
        for case in ("nessuna", "R1", "unita_fisiche", "unita_fisiche+R1")
            (startswith(case, "unita") && tau != p["extreme_scale"]["origin"]) && continue
            mo, co, vo = build_window(inst, :L1, o); m, c, v = build_window(inst, :L1, o)
            ra, rs, va, vs = align(mo, co, m, c); sm = Dict(zip(ra, rs)); vm = Dict(zip(va, vs))
            rw = Dict(k => 1.0 for k in ra if !(constraint_object(k).func isa VariableRef)); cw = Dict(z => 1.0 for z in va)
            startswith(case, "unita") && ((rw, cw) = physical_factors(mo, co, vo, p["extreme_scale"]["exponents"]))
            rt, ct = rw, cw
            if endswith(case, "R1")
                rem = only(r for r in p["remedy"] if r["id"] == "R1")
                r1, c1 = geometric_factors(mo; passes = rem["passes"], r0 = rw, c0 = cw, round_pow2 = rem["round_to_power_of_two"])
                rt = Dict(k => rw[k] * r1[k] for k in keys(rw)); ct = Dict(z => cw[z] * c1[z] for z in va)
            end
            case == "nessuna" || scale_model!(m, Dict(sm[k] => f for (k, f) in rt), Dict(vm[z] => f for (z, f) in ct))
            nm = row_names(m, c)
            E = [(nm[con], JuMP.name(z), a) for con in model_rows(m) if !(constraint_object(con).func isa VariableRef)
                 for (z, a) in constraint_object(con).func.terms if a != 0]
            sm_ = [e for e in E if abs(e[3]) <= small]; lg = [e for e in E if abs(e[3]) >= large]
            push!(summary, Any[tau, u, case, length(E), minimum(abs(e[3]) for e in E), maximum(abs(e[3]) for e in E), length(sm_),
                               length(unique(first.(sm_))), length(lg)])
            for (r, z, a) in sm_; push!(smallrows, Any[tau, u, case, r, z, a]); end
        end
    end
    return summary, smallrows
end
const MATRIX_HEADER = ["origin", "units", "transformation", "entries", "min_abs", "max_abs", "entries_le_small_matrix_value",
                       "rows_with_small_entries", "entries_ge_large_matrix_value"]
const SMALL_HEADER = ["origin", "units", "transformation", "row", "column", "coefficient"]

function write_receipt_t2(; repo::AbstractString = REPO_ROOT)
    p = t2_prereg(repo); dir = joinpath(repo, "data", "plan", "t2"); rdir = joinpath(repo, "receipts", "T2"); mkpath(rdir)
    au = TOML.parsefile(joinpath(repo, "config", "t2_autorizzazione.toml"))
    msum, msmall = matrix_entries_t2(repo, p)
    write_csv(joinpath(dir, "voci_matrice.csv"), MATRIX_HEADER, msum)
    write_csv(joinpath(dir, "voci_sotto_small_matrix_value.csv"), SMALL_HEADER, msmall)
    rd(f) = read_csv_dicts(joinpath(dir, f))
    E = rd("esecuzioni.csv"); C = rd("certificazioni.csv"); K = rd("prime10.csv"); I = rd("controllo_identita.csv")
    RB = rd("rimedio_migliore.csv"); D = rd("riproduzione_diagnosi.csv"); IND = rd("indeterminazione.csv")
    reg = read_csv_dicts(joinpath(rdir, "registro_esecuzioni_T2.csv"))
    run_commit = strip(read(joinpath(dir, "run_commit.txt"), String)); head, dirty = git_state(repo)
    num(x) = x == "" ? missing : parse(Float64, x)
    g(x; d = 3) = (v = x isa AbstractString ? num(x) : x; ismissing(v) ? "—" : isinf(v) ? "∞" : string(round(v; sigdigits = d)))
    tol = p["tolerances"]; crit = ("primal_residual_scaled" => "primale", "dual_residual_scaled" => "duale", "relative_gap" => "gap",
                                    "complementarity_scaled" => "complementarità")
    failing(r) = [lab for (k, lab) in crit if r[k] == "" || parse(Float64, r[k]) > tol[k]]
    cert(id) = only(r for r in C if r["run_id"] == id)
    io = IOBuffer(); w(x...) = println(io, x...)
    w("# Ricevuta della fase T2 — diagnosi della prova di scala e rimedi preregistrati (contratto S32-PP3-T)")
    w()
    w("**Stato: consegnata, in attesa di approvazione; nessun tag.** Ottimizzazioni: **$(length(reg)) su $(p["budget"]["total"])**, un tentativo ciascuna, ",
      "nessun rilancio, tutte terminate $(join(unique(r["termination"] for r in reg), ", ")); tempo massimo di risoluzione ",
      "$(g(maximum(parse(Float64, r["seconds"]) for r in reg))) s. Preregistrazione `config/t2_preregistrazione.toml` (commit `923b85d`, SHA-256 ",
      "`$(T2_PREREG_SHA256)`), invariata. Codice d'esecuzione al commit `$(au["code_commit"][1:12])`, impronta `$(au["code_fingerprint"])`; ",
      "esecuzione dal commit `$(run_commit[1:12])` (stesso codice, autorizzazione registrata). Ricevuta compilata dal commit `$(head[1:12])`",
      isempty(dirty) ? "" : " con modifiche non committate", ".")
    w()
    w("## 1. Arresto al controllo d'identità e criterio corretto")
    w()
    w("Condizione a dell'approvazione: prima della prima ottimizzazione, termini noti e coefficienti delle righe V3a, V6, V8cap, V8bal e V9 ",
      "delle istanze 2017 e 2018 in miliardi a confronto con `data/plan/f6/reports.csv`. `reports.csv` non contiene coefficienti; con la tua ",
      "conferma i coefficienti si controllano tramite l'attività delle righe nella soluzione L4 certificata di PP2.")
    w()
    w("- **Primo controllo** (codice `0f33b3b`), criterio originale |differenza| ≤ 10⁻⁹ · max(1, |attività|): termini noti uguali in 402 righe su 402, ",
      "attività fuori soglia in 23 righe V8cap (attive, attività 0 in `reports.csv`), differenza massima 4,95·10⁻⁷ milioni (2017, riga 1|PLR). ",
      "Fermata senza consumare esecuzioni; dettaglio in `receipts/T2/arresto_controllo_identita.md`.")
    tb = count(r -> r["rhs_ok"] == "true", I); ta = count(r -> r["coefficients_ok"] == "true", I)
    mrel = maximum(skipmissing(num(r["relative_to_row_terms"]) for r in I)); mrhs = maximum(abs(parse(Float64, r["rhs_difference"])) for r in I)
    w("- **Criterio corretto** dal committente: |differenza| ≤ 10⁻⁹ · Σ_j |a_ij x_j| (somma dei valori assoluti dei termini della riga nella ",
      "soluzione di PP2); per i termini noti resta |a − b| ≤ 10⁻⁹ |b|. Codice aggiornato e committato (`$(au["code_commit"][1:12])`), nuova impronta ",
      "registrata prima della prima ottimizzazione.")
    w("- **Secondo controllo**, eseguito dal motore prima della prima ottimizzazione: termini noti $(tb)/$(length(I)) (differenza massima $(g(mrhs))), ",
      "attività $(ta)/$(length(I)); **massima differenza relativa trovata: $(g(mrel))** della somma dei termini della riga.")
    w()
    w("## 2. Diagnosi: perché la prova di scala di PP2 non è passata")
    w()
    w("Le 4 esecuzioni senza rimedi riproducono gli esiti della F6: ", join(["`$(r["run_id"])` $(r["reproduced"] == "true" ? "riprodotta" : "**non riprodotta**")" for r in D], ", "), ".")
    w()
    w("| Esecuzione | Certificata | Primale | Duale | Gap relativo | Complementarità | Criteri oltre 10⁻⁷ | λ | Differenza relativa da PP2 |")
    w("|---|---|---|---|---|---|---|---|---|")
    for x in p["run"]
        x["block"] == "diagnosi" || continue
        c = cert(x["id"]); e = only(r for r in E if r["run_id"] == x["id"])
        w("| $(x["id"]) | $(c["certified"]) | $(g(c["primal_residual_scaled"])) | $(g(c["dual_residual_scaled"])) | $(g(c["relative_gap"])) | ",
          "$(g(c["complementarity_scaled"])) | $(isempty(failing(c)) ? "—" : join(failing(c), ", ")) | $(g(e["lambda"]; d = 10)) | $(g(e["lambda_relative_difference"])) |")
    end
    w()
    dm = [x["id"] for x in p["run"] if x["block"] == "diagnosi" && x["units"] == "milioni"]
    w("**Criterio che ha fatto fallire la prova in PP2**: in milioni (righe V9 non normalizzate) e solo il **gap relativo** supera la soglia, ",
      join(["$(g(cert(id)["relative_gap"])) in `$(id)`" for id in dm], " e "), " contro 10⁻⁷. Residuo primale, residuo duale e complementarità ",
      "restano sotto soglia. Il gap è una misura globale (obiettivo primale contro obiettivo duale) e non ha una riga propria. Le prime colonne per ",
      "residuo duale, la parte del duale che concorre al gap, sono:")
    w()
    for id in dm
        L = [r for r in K if r["run_id"] == id && r["kind"] == "colonna_duale"]
        w("- `$(id)` ($(isempty(L) ? 0 : L[1]["positive_count"]) colonne con residuo positivo): ",
          join(["`$(r["name"])` ($(r["family"]), $(g(r["value_scaled"])))" for r in L[1:min(10, length(L))]], ", "), ".")
    end
    w()
    e17 = only(r for r in E if r["run_id"] == "T2.D.2017.milioni.L1")
    w("In milioni la soluzione OPTIMAL ha λ diverso da quello certificato in miliardi: $(g(e17["lambda"]; d = 10)) nel 2017 ",
      "(differenza relativa $(g(e17["lambda_relative_difference"]))). Nel 2018 la differenza è $(g(only(r for r in E if r["run_id"] == "T2.D.2018.milioni.L1")["lambda_relative_difference"])).")
    w()
    w("## 3. Rimedi")
    w()
    w("| Esecuzione | Stato | Certificata | Criteri oltre 10⁻⁷ | Rapporto peggiore | λ | Differenza relativa da PP2 | Superata |")
    w("|---|---|---|---|---|---|---|---|")
    for x in p["run"]
        x["block"] == "rimedi" || continue
        c = cert(x["id"]); e = only(r for r in E if r["run_id"] == x["id"])
        w("| $(x["id"]) | $(c["status"]) | $(c["certified"]) | $(isempty(failing(c)) ? "—" : join(failing(c), ", ")) | $(g(e["worst_ratio"])) | ",
          "$(g(e["lambda"]; d = 10)) | $(g(e["lambda_relative_difference"])) | $(e["passed"] == "true" ? "sì" : "no") |")
    end
    w()
    w("| Rimedio | Accettato | Esecuzioni superate | Rapporto peggiore | Posto |")
    w("|---|---|---|---|---|")
    for r in RB; w("| $(r["remedy"]) | $(r["accepted"] == "true" ? "sì" : "no") | $(r["runs_passed"]) su 4 | $(g(r["worst_ratio"])) | $(r["rank"]) |"); end
    w()
    w("- **R3** (punto interno ipx con crossover) è l'unico accettato: 4 esecuzioni su 4 certificate, con λ entro 10⁻⁶ relativo da PP2.")
    w("- **R2**: $(only(r for r in RB if r["remedy"] == "R2")["runs_passed"]) esecuzioni su 4. `T2.R2.2017.milioni.L1` è **certificata** ma con λ ",
      "$(g(only(r for r in E if r["run_id"] == "T2.R2.2017.milioni.L1")["lambda"]; d = 10)), lo stesso valore dell'esecuzione in milioni senza rimedi: ",
      "la certificazione con le soglie di PP2 non basta a fissare λ entro 10⁻⁶. **Condizione b**: R2 cambia due opzioni insieme (presolve e ",
      "scala forzata), quindi un suo esito non è attribuibile a una sola delle due.")
    w("- **R1** (equilibratura geometrica): nessuna esecuzione certificata; in milioni λ si allontana di oltre l'1% da PP2. Le tolleranze di ",
      "HiGHS (10⁻⁹) agiscono sul modello trasformato, con fattori di colonna fino a 2⁻²², quindi nel modello come scritto i residui duali ",
      "possono crescere di altrettanto. **Asimmetria da dichiarare**: per R1, come preregistrato, la certificazione ricalcola le attività delle righe dai ",
      "valori delle colonne ritrasformati. Per le esecuzioni senza trasformazione usa invece le attività di riga restituite da HiGHS (certify_full).")
    w()
    w("Rimedio migliore designato dal criterio preregistrato prima della scala estrema: **$(TOML.parsefile(joinpath(rdir, "rimedio_migliore.toml"))["rimedio_migliore"])** ",
      "(`receipts/T2/rimedio_migliore.toml`).")
    w()
    w("## 4. Scala estrema")
    w()
    w("| Esecuzione | Modello certificato | Certificata | Primale | Duale | Gap | Complementarità | λ | Differenza relativa da PP2 | Superata |")
    w("|---|---|---|---|---|---|---|---|---|---|")
    for x in p["run"]
        x["block"] == "scala_estrema" || continue
        e = only(r for r in E if r["run_id"] == x["id"])
        for (id, lab) in ((x["id"], "unità fisiche (come scritto)"), (x["id"] * "#denaro", "lo stesso punto nel modello in denaro"))
            c = cert(id)
            w("| $(x["id"]) | $(lab) | $(c["certified"]) | $(g(c["primal_residual_scaled"])) | $(g(c["dual_residual_scaled"])) | $(g(c["relative_gap"])) | ",
              "$(g(c["complementarity_scaled"])) | $(g(e["lambda"]; d = 10)) | $(g(e["lambda_relative_difference"])) | $(id == x["id"] ? (e["passed"] == "true" ? "sì" : "no") : "—") |")
        end
    end
    w()
    phys = [r for r in msum if r[3] == "unita_fisiche"]
    pr = [r for r in K if r["run_id"] == "T2.E.2018.miliardi.L1#denaro" && r["kind"] == "riga_primale"]
    smallset = Set(r[4] for r in msmall if r[3] == "unita_fisiche")
    w("**Prova a scala estrema non superata.** Con R3 entrambe le esecuzioni sono certificate sul modello in unità fisiche, ma λ differisce da PP2 ",
      "di $(g(only(r for r in E if r["run_id"] == "T2.E.2018.miliardi.L1")["lambda_relative_difference"])) relativo. Lo stesso punto, riportato al modello in ",
      "denaro, viola righe V4, V2 e V1: residuo primale scalato $(g(cert("T2.E.2018.miliardi.L1#denaro")["primal_residual_scaled"])) (riga `$(pr[1]["name"])`, ",
      "$(g(pr[1]["value_original"])) milioni), massimo nelle unità originali $(g(cert("T2.E.2018.miliardi.L1#denaro")["primal_residual_original"])) milioni. ",
      "Il residuo primale 0 del modello in unità fisiche viene dalle attività di riga restituite da HiGHS.")
    w()
    w("**Difetto scoperto in questa fase.** Il modello in unità fisiche ha $(phys[1][7]) voci della matrice con valore assoluto ≤ 10⁻⁹ in ",
      "$(phys[1][8]) righe (`data/plan/t2/voci_sotto_small_matrix_value.csv`). HiGHS 1.15.1 tratta come zero le voci ≤ `small_matrix_value` ",
      "(10⁻⁹, valore predefinito), quindi ha risolto un modello diverso da quello scritto. La certificazione (certify_full, ereditata da PP1 e ",
      "approvata in T1) calcola il residuo primale dalle attività di riga restituite dal risolutore e non lo vede. Le prime 10 righe violate nel ",
      "modello in denaro contengono tutte voci ≤ 10⁻⁹: $(count(r -> r["name"] in smallset, pr)) su $(length(pr)). Nei modelli in denaro, con o senza R1, ",
      "non ci sono voci ≤ 10⁻⁹ né ≥ 10¹⁵ (`data/plan/t2/voci_matrice.csv`), quindi questo meccanismo non riguarda la diagnosi né i rimedi. ",
      "Che le attività restituite da HiGHS coincidano con quelle ricalcolate dalle colonne non si può però verificare: i punti completi non sono stati ",
      "archiviati (non era preregistrato). Il difetto ferma la fase. Nessun rimedio è stato provato: abbassare `small_matrix_value` o ricalcolare ",
      "le attività non è preregistrato.")
    w()
    w("| Origine | Unità | Trasformazione | Voci | min | max | Voci ≤ 10⁻⁹ | Righe con voci ≤ 10⁻⁹ |")
    w("|---|---|---|---|---|---|---|---|")
    for r in msum; w("| $(r[1]) | $(r[2]) | $(r[3]) | $(r[4]) | $(g(r[5])) | $(g(r[6])) | $(r[7]) | $(r[8]) |"); end
    w()
    w("## 5. Indeterminazione (senza soglia)")
    w()
    w("Differenze del primo anno del piano rispetto a `T2.D.<origine>.miliardi.L1`, la stessa origine senza rimedi in miliardi, che riproduce la ",
      "centrale certificata di PP2. Valori in milioni di dollari ai prezzi dell'origine; tavola completa in `data/plan/t2/indeterminazione.csv`.")
    w()
    w("| Esecuzione | Certificata | max \\|ΔJ\\| | max \\|ΔF\\| | max \\|Δm\\| | Δλ |")
    w("|---|---|---|---|---|---|")
    for x in p["run"]
        R = [r for r in IND if r["run_id"] == x["id"]]; isempty(R) && continue
        mq(q) = (v = [abs(parse(Float64, r["difference"])) for r in R if r["quantity"] == q]; isempty(v) ? "—" : g(maximum(v)))
        w("| $(x["id"]) | $(R[1]["certified"]) | $(mq("J")) | $(mq("F")) | $(mq("m")) | $(g(only(r for r in R if r["quantity"] == "lambda")["difference"])) |")
    end
    w()
    w("## 6. Raccomandazione per PP3")
    w()
    w("Proposta dell'esecutore: le scelte spettano al contratto PP3.")
    w()
    w("1. **Risolutore**: punto interno ipx con crossover (R3), l'unico rimedio che certifica in entrambe le unità con λ uguale a PP2 entro 10⁻⁶.")
    w("2. **Certificazione**: residuo primale ricalcolato dai valori delle colonne (a·x) e non dalle attività di riga del risolutore. In più, prima di ",
      "ogni risoluzione, il rifiuto di un modello con voci ≤ `small_matrix_value` o ≥ `large_matrix_value` del risolutore.")
    w("3. **Archivio**: punto primale e duale completo di ogni esecuzione, per poter ricertificare senza risolvere di nuovo.")
    w("4. **Unità**: in miliardi e in milioni, con o senza R1, le voci della matrice restano fra 10⁻⁹ e 10¹⁵, cioè dentro i limiti di HiGHS. ",
      "Le unità fisiche con fattori fino a 10³ per gruppo portano voci sotto 10⁻⁹ e non vanno usate senza il controllo del punto 2.")
    w("5. **Confronto fra unità**: la certificazione con le soglie di PP2 non fissa λ entro 10⁻⁶ (R2 in milioni nel 2017); il confronto di λ fra due ",
      "scale resta una prova necessaria.")
    w()
    w("## 7. File")
    w()
    outs = sort([f for f in readdir(dir)])
    w("- `data/plan/t2/`: ", join(["`$(f)`" for f in outs], ", "), ".")
    w("- `receipts/T2/`: `registro_esecuzioni_T2.csv`, `rimedio_migliore.toml`, `arresto_controllo_identita.md`, `manifest_T2.toml`, `impronte_T2.csv`, questa ricevuta.")
    w("- `config/t2_autorizzazione.toml`: le righe di approvazione e di conferma del committente, alla lettera, con le condizioni a e b.")
    w()
    w("In attesa di approvazione del committente. Nessun tag.")
    write(joinpath(rdir, "ricevuta_T2.md"), String(take!(io)))
    code = code_files_f5(repo)
    files = vcat([("output", "data/plan/t2/" * f) for f in sort(readdir(dir))],
                 [("register", "receipts/T2/registro_esecuzioni_T2.csv"), ("register", "receipts/T2/rimedio_migliore.toml"),
                  ("config", "config/t2_preregistrazione.toml"), ("config", "config/t2_autorizzazione.toml")], [("code", f) for f in code])
    write_csv(joinpath(rdir, "impronte_T2.csv"), ["kind", "path", "sha256"], [Any[k, f, sha256_file(joinpath(repo, f))] for (k, f) in files])
    m = Dict{String,Any}("contract" => "S32-PP3-T", "phase" => "T2", "status" => "delivered_pending_approval", "solves" => length(reg),
        "budget" => p["budget"]["total"], "preregistration_sha256" => T2_PREREG_SHA256, "code_commit" => au["code_commit"],
        "code_fingerprint" => au["code_fingerprint"], "run_commit" => run_commit, "git_head_at_build" => head,
        "git_uncommitted_code_changes_at_build" => String.(dirty),
        "outputs" => [Dict("path" => f, "sha256" => sha256_file(joinpath(repo, f))) for (k, f) in files if k != "code"])
    open(io2 -> TOML.print(io2, m; sorted = true), joinpath(rdir, "manifest_T2.toml"), "w")
    return m
end
