# Manifest della F6 del contratto S32-PP3, scritto dopo l'esecuzione (autorizzazione consumata): impronte delle tavole, dell'archivio per
# esito, del registro, del log, della preregistrazione e dell'autorizzazione. Non risolve nulla. julia --project=. scripts/manifest_pp3_f6.jl
using S32PP2, TOML, Dates
const S = S32PP2
repo = S.REPO_ROOT
pr = TOML.parsefile(joinpath(repo, S.PP3_PREREG)); au = TOML.parsefile(joinpath(repo, S.PP3_AUTH))
au["stato"] == "consumata" || error("the F6 authorization is not consumed")
files = String[]
for d in (pr["paths"]["out"],), (root, _, fs) in walkdir(joinpath(repo, d)), f in fs
    push!(files, replace(relpath(joinpath(root, f), repo), '\\' => '/'))
end
append!(files, [pr["paths"]["register"], "receipts/PP3/F6/log_esecuzione_F6.txt", S.PP3_PREREG, S.PP3_AUTH])
reg = S.read_csv_dicts(joinpath(repo, pr["paths"]["register"]))
m = Dict{String,Any}("contract" => "S32-PP3", "phase" => "F6", "status" => "executed_report_pending_approval", "execution_commit" => au["commit_esecuzione"],
    "preregistration_sha256" => S.sha256_file(joinpath(repo, S.PP3_PREREG)), "solves" => length(reg), "preregistered_max" => au["massimo_preregistrato"],
    "budget" => au["budget"], "first_solve_utc" => first(reg)["utc"], "last_solve_utc" => last(reg)["utc"],
    "outputs" => [Dict("path" => f, "sha256" => S.sha256_file(joinpath(repo, f))) for f in sort(files)], "written_utc" => string(now(UTC)))
mkpath(joinpath(repo, "receipts", "PP3", "F6"))
open(io -> TOML.print(io, m; sorted = true), joinpath(repo, "receipts", "PP3", "F6", "manifest_F6.toml"), "w")
S.write_csv(joinpath(repo, "receipts", "PP3", "F6", "impronte_F6.csv"), ["path", "sha256"], [Any[o["path"], o["sha256"]] for o in m["outputs"]])
println("manifest F6: ", length(files), " file; ", length(reg), " risoluzioni")
