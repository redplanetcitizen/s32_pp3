# Prove T1 sull'economia giocattolo della F3: ogni risoluzione certificata per intero e registrata, esiti confrontati con quelli
# registrati nella F3 di S32-PP2, certify_full confrontata con certify di S32-PP1 sullo stesso modello. Al piu 20 risoluzioni,
# registro persistente; si rifiuta se il registro contiene gia risoluzioni.

function run_toy_t1(; repo::AbstractString = REPO_ROOT)
    cfg = TOML.parsefile(joinpath(repo, "config", "t1.toml")); toy = TOML.parsefile(joinpath(repo, "config", "f3_toy.toml"))
    cm = toy["common"]; reg = joinpath(repo, cfg["toy_budget"]["register"]); cpath = joinpath(repo, cfg["certification"]["table"])
    isfile(reg) && error("T1 toy register already holds solves: a new run needs the approval of the committente")
    cfg["budget"]["planned_solves"] <= cfg["toy_budget"]["max_solves"] || error("planned toy solves above the T1 budget")
    head, dirty = git_state(repo); isempty(dirty) || error("toy run refused: uncommitted code changes ($(join(dirty, ", ")))")
    outdir = dirname(cpath); rm(outdir; force = true, recursive = true); mkpath(outdir); mkpath(dirname(reg))
    write(joinpath(outdir, "toy_run_commit.txt"), head * "\n")
    f3 = Dict((r["case"], r["level"]) => r for r in read_csv_dicts(joinpath(repo, "data", "toy", "f3", "toy_levels.csv")))
    tol = cfg["tolerances"]; mt = cfg["budget"]["objective_match_relative"]
    cmp = Vector{Vector{Any}}()
    for run in cfg["run"]
        case = only(c for c in toy["case"] if c["id"] == run["case"]); o = toy_options(cm, case); inst = toy_window(cm, case)
        anchors = Dict{Symbol,Float64}()
        for level in levels_of(o)
            id = "$(case["id"])_$(level)"
            model, cons, v, cert = solve_level_certified!(inst, o, level, copy(anchors), cfg, id; register_path = reg, cert_path = cpath)
            old = certify(model, tol)                                   # S32-PP1 certification on the same model, no new solve
            same = old["ok"] == cert["ok"] && old["status"] == cert["status"] &&
                   all(k -> !haskey(old, k) || isapprox(old[k], cert[k]; rtol = 1e-12, atol = 1e-300),
                       ("primal_residual_scaled", "dual_residual_scaled", "relative_gap", "complementarity_scaled"))
            ref = get(f3, (case["id"], string(level)), nothing)
            zf = ref === nothing || ref["objective"] == "" ? missing : parse(Float64, ref["objective"])
            z = cert["objective"]
            match = ref !== nothing && cert["status"] == ref["status"] && string(cert["ok"]) == ref["certified"] &&
                    (ismissing(zf) ? ismissing(z) || cert["status"] != "OPTIMAL" : abs(z - zf) <= mt * max(1.0, abs(zf)))
            push!(cmp, Any[id, cert["status"], cert["ok"], z, ref === nothing ? missing : ref["status"], ref === nothing ? missing : ref["certified"],
                           zf, ismissing(zf) || ismissing(z) ? missing : z - zf, match, same])
            cert["ok"] || break
            anchors[level] = cert["objective"]
        end
    end
    wrows = Vector{Vector{Any}}()
    for wt in cfg["writer_test"]
        case = only(c for c in toy["case"] if c["id"] == wt["case"]); o = toy_options(cm, case); inst = toy_window(cm, case)
        model, cons, v, cert = solve_level_certified!(inst, o, Symbol(wt["level"]), Dict{Symbol,Float64}(), cfg, wt["id"];
                                                      register_path = reg, cert_path = cpath, options_override = Dict{String,Any}(wt["options"]))
        push!(wrows, Any[wt["id"], cert["status"], wt["expected_status"], cert["ok"], cert["status"] == wt["expected_status"] && cert["ok"] == false])
    end
    write_csv(joinpath(outdir, "confronto_con_F3.csv"), ["run_id", "status", "certified", "objective", "status_F3", "certified_F3", "objective_F3",
                                                          "difference", "same_outcome_as_F3", "certify_full_equals_certify_PP1"], cmp)
    write_csv(joinpath(outdir, "prova_scrittore.csv"), ["id", "status", "expected_status", "certified", "as_expected"], wrows)
    return Dict("cmp" => cmp, "writer" => wrows, "solves" => length(read_csv_dicts(reg)), "commit" => head)
end
