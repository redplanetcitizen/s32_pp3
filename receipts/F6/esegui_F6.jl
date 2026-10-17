# Esecuzione della F6 di S32-PP2 (autorizzazione config/f6_autorizzazione.toml del 17 ottobre 2026).
# Chiama solo il codice preregistrato (S32PP2.run_f6, write_f6_tables, valutatore evaluator/f6_evaluator.jl): questo file sta
# fuori dalle cartelle dell'impronta del codice e non contiene regole di piano. Registro e risultati si salvano anche se
# l'esecuzione si interrompe. julia --project=. receipts/F6/esegui_F6.jl
using S32PP2, JSON
const R0 = S32PP2.REPO_ROOT
const DIR = joinpath(R0, "data", "plan", "f6")
rm(DIR; force = true, recursive = true); mkpath(DIR)
W(f, h, r) = S32PP2.write_csv(joinpath(DIR, f), h, r)
head = readchomp(`git -C $R0 rev-parse HEAD`)
dump_register() = W("run_register.csv", ["n", "run_id", "utc", "seconds", "termination", "primal", "dual"],
    [Any[k, e["run_id"], e["utc"], get(e, "seconds", missing), e["termination"], get(e, "primal", missing), get(e, "dual", missing)]
     for (k, e) in enumerate(S32PP2.F6_REGISTER)])
out = try
    S32PP2.run_f6()
catch e
    dump_register()
    write(joinpath(DIR, "errore_esecuzione.txt"), sprint(showerror, e, catch_backtrace()))
    rethrow()
end
dump_register()
S32PP2.write_f6_tables(DIR, out["tables"])
W("bridge.csv", ["year", "lambda", "lambda_expected", "L2", "L2_expected", "L3_billion_hours", "L3_expected", "result"], out["bridge"])
if out["bridge_passed"]
    W("scale_test.csv", ["origin", "level", "z_central", "z_original_units", "difference", "max_plan_difference", "result", "plan"], out["scale"])
    W("duals_sample.csv", ["run_id", "origin", "level", "parameter", "key", "S", "predicted_S_theta", "z_base", "z_perturbed", "observed_change",
                           "result", "status"], out["duals"])
    W("multiple_optima.csv", ["origin", "rank", "s32", "J_central", "J_min", "J_max", "width", "width_relative", "flag", "statuses"], out["optima"])
end
st = out["statuses"]
W("run_statuses.csv", ["run_id", "group", "configuration", "origin", "level", "status", "reason"],
  [Any[r["run_id"], r["group"], r["configuration"], r["origin"], r["level"], st[r["run_id"]][1], st[r["run_id"]][2]] for r in out["ctx"][:planned]])
open(joinpath(DIR, "esecuzione.json"), "w") do io
    JSON.json(io, Dict("git_head_at_execution" => head, "started_utc" => out["started_utc"], "finished_utc" => out["finished_utc"],
        "bridge_passed" => out["bridge_passed"], "optimizations" => length(S32PP2.F6_REGISTER),
        "budget" => out["ctx"][:prereg]["budget"]["total"], "julia" => string(VERSION)); pretty = true)
end
println("prova ponte: ", out["bridge_passed"] ? "superata" : "NON SUPERATA", "; ottimizzazioni: ", length(S32PP2.F6_REGISTER))
if out["bridge_passed"]
    Base.include(S32PP2, joinpath(R0, "evaluator", "f6_evaluator.jl"))
    E = S32PP2.evaluate_f6(R0, DIR, joinpath(R0, "data", "evaluation", "f6"))
    println("valutatore: ", length(E["forecast_error"]), " righe di errore della previsione")
end
