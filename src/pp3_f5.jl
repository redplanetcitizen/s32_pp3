# The F5 of contract S32-PP3 (par. 9): preregistration and authorization of the F6, no solve. It checks the rules of
# config/pp3/f6_preregistrazione.toml against the approved F3 configuration, generates the complete list of the runs with their
# dependencies, seals the preregistration with the fingerprints (code commit, Manifest.toml, HiGHS, manifests F0-F4, configurations,
# contract, note n. 1), writes config/pp3/f6_autorizzazione.toml with approvata = false and proves that the executor then stops
# before building the first model.

const F5_SAME_AS_F3 = ["limits", "tolerances", "lex", "scale", "units", "origins", "configuration", "iexo", "pilot", "real_data"]

"""Order checks of the planned runs (instruction 2): every dependency precedes; bridge first; C0 before C1; the groups after their chains."""
function order_checks_pp3(pr, runs)
    pos = Dict(r["run_id"] => i for (i, r) in enumerate(runs)); bad = String[]
    lastpos(prefix) = maximum((i for (i, r) in enumerate(runs) if startswith(r["run_id"], prefix)); init = 0)
    for (i, r) in enumerate(runs)
        d = r["depends_on"]
        d in ("", "prova_ponte") && continue
        p = endswith(d, ".ultimo_livello") ? lastpos(d[1:end - length("ultimo_livello")]) :
            endswith(d, ".L3_ultimo_round") ? lastpos(d[1:end - length("_ultimo_round")] * "r") : get(pos, d, 0)
        (p > 0 && p < i) || push!(bad, "$(r["run_id"]) <- $(d)")
    end
    nb = count(r -> r["group"] == "prova_ponte", runs)
    bridge_first = all(r -> r["group"] == "prova_ponte", runs[1:nb])
    c0_before_c1 = lastpos("C0.") < minimum(i for (i, r) in enumerate(runs) if r["configuration"] == "C1" && r["group"] == "catene")
    chains_end = maximum(i for (i, r) in enumerate(runs) if r["group"] == "catene")
    after = all(i > chains_end for (i, r) in enumerate(runs) if r["group"] in ("confronto_unita", "pilota", "campione_duali", "ottimi_multipli"))
    return bad, bridge_first, c0_before_c1, after
end

function build_pp3_f5(; repo::AbstractString = REPO_ROOT)
    started = now(UTC)
    pre = joinpath(repo, PP3_PREREG); text = read(pre, String)
    occursin(PP3_SEAL, text) && error("F5: the preregistration is already sealed; a new seal needs the approval of the committente")
    pr = TOML.parse(text)
    sha256_file(joinpath(repo, "contract", "S32_PP3_Contratto.md")) == pr["meta"]["contract_sha256"] || error("contract differs: F5 stopped")
    sha256_file(joinpath(repo, "contract", "S32_PP3_nota_interpretativa_01.md")) == pr["meta"]["note_sha256"] || error("note differs: F5 stopped")
    head, dirty = git_state(repo); isempty(dirty) || error("F5 refused: uncommitted changes ($(join(dirty, ", ")))")
    isfile(joinpath(repo, PP3_AUTH)) && error("F5: the authorization of the F6 exists already")
    for m in PP3_PHASE_MANIFESTS; verify_outputs(repo, m, "outputs"); end
    checks = Vector{Vector{Any}}(); chk!(name, ok, detail = "") = (push!(checks, Any[name, ok, detail]); ok)
    chk!("manifest delle fasi F0-F4 verificati contro le loro uscite", true, join(PP3_PHASE_MANIFESTS, ", "))
    f3 = TOML.parsefile(joinpath(repo, "config", "pp3", "f3.toml"))
    for k in F5_SAME_AS_F3; chk!("sezione [$k] uguale a config/pp3/f3.toml approvato", pr[k] == f3[k]); end
    chk!("risolutore R3 uguale a config/pp3/f3.toml (opzioni e limite di tempo); un tentativo",
         pr["solver"]["highs_options"] == f3["solver"]["highs_options"] && pr["solver"]["time_limit_seconds"] == f3["solver"]["time_limit_seconds"] &&
         pr["solver"]["attempts"] == 1)
    chk!("tavole del rapporto: ogni tavola dell'esecutore e nella preregistrazione", Set(keys(pr["tables"])) == Set(PP3_F6_TABLE_NAMES),
         join(sort(collect(keys(pr["tables"]))), ", "))
    wbad = [k for k in PP3_F6_TABLE_NAMES if length(pr["tables"][k]) != PP3_F6_TABLE_WIDTHS[k]]
    chk!("tavole del rapporto: colonne della preregistrazione uguali alle righe scritte dall'esecutore", isempty(wbad), join(wbad, ", "))
    runs = planned_runs_pp3(pr); bud = planned_budget_pp3(pr, runs)
    for b in bud; chk!("budget: $(b[1]) preregistrate $(b[2]) <= $(b[3])", b[4]); end
    bad, bf, c01, aft = order_checks_pp3(pr, runs)
    chk!("dipendenze: ognuna precede l'esecuzione che ne dipende", isempty(bad), isempty(bad) ? "$(length(runs)) esecuzioni" : join(bad, "; "))
    chk!("ordine: la prova ponte va per prima", bf)
    chk!("ordine: la catena C0 prima della catena C1", c01)
    chk!("ordine: confronto fra unita, pilota, campione dei duali e ottimi multipli dopo le catene", aft)
    chk!("identificativi delle esecuzioni unici", length(unique(r["run_id"] for r in runs)) == length(runs))
    fp = fingerprints_pp3(repo, head)
    sealed = text * (endswith(text, "\n") ? "" : "\n") * "\n" * PP3_SEAL * "\n" * sprint(io -> TOML.print(io, Dict{String,Any}("fingerprints" => fp, "run" => runs)))
    write(pre, sealed)
    pr2 = TOML.parsefile(pre)
    chk!("preregistrazione sigillata: regole invariate, elenco e impronte leggibili",
         all(k -> pr2[k] == pr[k], keys(pr)) && length(pr2["run"]) == length(runs) && pr2["fingerprints"] == fp && startswith(read(pre, String), text))
    chk!("impronte del sigillo verificate contro il repository e il risolutore", isempty(check_fingerprints_pp3(repo, pr2["fingerprints"])),
         "HiGHS $(fp["highs_runtime"]) (HiGHS.jl $(fp["highs_jl"]), HiGHS_jll $(fp["highs_jll"])); $(length(fp["code"])) file di codice; $(length(fp["configs"])) configurazioni")
    psha = sha256_file(pre)
    auth = Dict{String,Any}("contratto" => "S32-PP3", "fase" => "F6", "approvata" => false, "stato" => "bozza", "data" => "",
        "committente" => "", "preregistration_sha256" => psha, "code_commit" => head, "budget" => pr["budget"]["total"],
        "massimo_preregistrato" => sum(r["max_solves"] for r in runs), "limite_secondi" => pr["solver"]["time_limit_seconds"],
        "tentativi_per_esecuzione" => pr["solver"]["attempts"],
        "nota" => "Bozza scritta dalla F5. approvata = true si imposta solo su riga del committente che approva la F5; senza, la F6 si rifiuta di partire.")
    open(joinpath(repo, PP3_AUTH), "w") do io
        println(io, "# Autorizzazione della F6 del contratto S32-PP3 (istruzione 6 della F5). Bozza: approvata = false.")
        TOML.print(io, auth; sorted = true)
    end
    # Refusal without solve (instruction 6): with approvata = false the executor stops at its first statement.
    out6 = joinpath(repo, pr["paths"]["out"]); reg6 = joinpath(repo, pr["paths"]["register"])
    msg = try
        run_pp3_f6(; repo); "nessun errore"
    catch e
        sprint(showerror, e)
    end
    first_stmt = let lines = [rstrip(l, '\r') for l in split(read(joinpath(repo, "src", "pp3_f6.jl"), String), '\n')]
        i = findfirst(l -> startswith(l, "function run_pp3_f6("), lines)
        i !== nothing && occursin("pp3_f6_authorization(repo)", lines[i + 1])
    end
    chk!("con approvata = false l'esecutore della F6 si ferma prima di costruire il primo modello",
         occursin("approvata = false", msg) && first_stmt && !isdir(out6) && !isfile(reg6),
         "messaggio: «$(msg)»; prima istruzione di run_pp3_f6: controllo dell'autorizzazione; nessuna tavola e nessun registro della F6")
    out = joinpath(repo, "data", "pp3", "f5"); rm(out; force = true, recursive = true); mkpath(out)
    write_csv(joinpath(out, "esecuzioni_preregistrate.csv"), PP3_RUNS_HEADER, [Any[r[k] for k in PP3_RUNS_HEADER] for r in runs])
    write_csv(joinpath(out, "budget.csv"), ["group", "preregistered_max_solves", "budget", "within"], bud)
    fprows = vcat([Any["codice", f, h] for (f, h) in sort(collect(fp["code"]))], [Any["configurazione", f, h] for (f, h) in sort(collect(fp["configs"]))],
                  [Any["manifest_fase", f, h] for (f, h) in sort(collect(fp["phase_manifests"]))],
                  [Any[k, "", fp[k]] for k in ("code_commit", "manifest_toml_sha256", "highs_runtime", "highs_jl", "highs_jll", "julia", "contract_sha256", "note_sha256")])
    write_csv(joinpath(out, "impronte_preregistrate.csv"), ["kind", "path", "value"], fprows)
    write_csv(joinpath(out, "controlli.csv"), ["check", "passed", "detail"], checks)
    return Dict{String,Any}("started_utc" => string(started), "finished_utc" => string(now(UTC)), "commit" => head, "checks" => checks,
                            "preregistration_sha256" => psha, "runs" => runs, "budget" => bud, "fingerprints" => fp, "refusal_message" => msg)
end
