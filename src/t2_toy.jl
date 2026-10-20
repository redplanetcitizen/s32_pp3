# Prova T2 (punto 1) sul giocattolo: tre esecuzioni della T1 ripetute con l'elenco delle prime 10 righe e colonne per
# residuo. Al piu 3 risoluzioni (budget residuo della T1), registro persistente; si rifiuta se il registro esiste gia.

function run_toy_t2(; repo::AbstractString = REPO_ROOT)
    cfg = TOML.parsefile(joinpath(repo, "config", "t2_giocattolo.toml")); toy = TOML.parsefile(joinpath(repo, "config", "f3_toy.toml"))
    cm = toy["common"]; tb = cfg["toy_budget"]; reg = joinpath(repo, tb["register"])
    cpath = joinpath(repo, cfg["certification"]["table"]); rpath = joinpath(repo, cfg["certification"]["ranking"])
    isfile(reg) && error("T2 toy register already holds solves: a new run needs the approval of the committente")
    n1 = length(read_csv_dicts(joinpath(repo, tb["t1_register"])))
    n1 + tb["max_solves"] <= tb["contract_max_with_t1"] || error("T2 toy budget above the residual T1 budget")
    cfg["budget"]["planned_solves"] <= tb["max_solves"] || error("planned toy solves above the T2 toy budget")
    head, dirty = git_state(repo); isempty(dirty) || error("toy run refused: uncommitted code changes ($(join(dirty, ", ")))")
    outdir = dirname(cpath); rm(outdir; force = true, recursive = true); mkpath(outdir); mkpath(dirname(reg))
    write(joinpath(outdir, "toy_run_commit.txt"), head * "\n")
    t1 = Dict(r["run_id"] => r for r in read_csv_dicts(joinpath(repo, tb["t1_table"])))
    keys_ = ("status", "certified", "objective", "primal_residual_scaled", "dual_residual_scaled", "relative_gap", "complementarity_scaled",
             "primal_row_max", "dual_column_max", "dual_sign_row_max")
    cmp = Vector{Vector{Any}}()
    for run in cfg["run"]
        case = only(c for c in toy["case"] if c["id"] == run["case"]); o = toy_options(cm, case); inst = toy_window(cm, case)
        solve_level_ranked!(inst, o, Symbol(run["level"]), Dict{Symbol,Float64}(), cfg, run["id"]; register_path = reg, cert_path = cpath,
                            ranking_path = rpath, options_override = Dict{String,Any}(run["options"]), top = cfg["certification"]["top"])
        now_ = only(r for r in read_csv_dicts(cpath) if r["run_id"] == run["id"]); old = t1[run["id"]]
        push!(cmp, Any[run["id"], now_["status"], now_["certified"], all(k -> now_[k] == old[k], keys_)])
    end
    write_csv(joinpath(outdir, "confronto_con_T1.csv"), ["run_id", "status", "certified", "same_certification_as_T1"], cmp)
    return Dict("cmp" => cmp, "solves" => length(read_csv_dicts(reg)), "commit" => head)
end
