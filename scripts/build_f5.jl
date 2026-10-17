# Preregistrazione della F5 di S32-PP2 (nessuna ottimizzazione): julia --project=. scripts/build_f5.jl
# 1) lato piano (src/f5_prereg.jl); 2) valutatore a vuoto su tavole fittizie, caricato qui e non dal codice del piano, con le
# impronte dell'area osservata; 3) manifest, impronte, ricevuta e bozza dell'autorizzazione F6.
using S32PP2
const R0 = S32PP2.REPO_ROOT
R = S32PP2.build_f5_plan()
Base.include(S32PP2, joinpath(R0, "evaluator", "f6_evaluator.jl"))
fict = S32PP2.fictitious_f6_tables(R0, mktempdir())
outrel = "data/evaluation/f5_prova_a_vuoto"
out = joinpath(R0, outrel); rm(out; force = true, recursive = true)
E = S32PP2.evaluate_f6(R0, fict, out)
obsdir = joinpath(R0, S32PP2.OBSERVED_DIR)
ev = Dict{String,Any}("outdir_rel" => outrel, "outputs" => sort(readdir(out)), "missing_units" => E["missing_observed_units"],
                      "pp1_fingerprints" => E["pp1_fingerprints"],
                      "observed_inputs" => [(replace(S32PP2.OBSERVED_DIR, "\\" => "/") * "/" * f, S32PP2.sha256_file(joinpath(obsdir, f))) for f in sort(readdir(obsdir))])
R["finished_utc"] = string(S32PP2.now(S32PP2.UTC))
msha, cfp = S32PP2.write_receipt_f5(R0, R, ev)
println("F5: ", length(R["runs"]), " esecuzioni preregistrate; manifest ", msha, "; codice ", cfp)
