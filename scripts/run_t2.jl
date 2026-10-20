# Fase T2: le 18 esecuzioni preregistrate, una sola volta, solo con config/t2_autorizzazione.toml approvata e confermata.
using S32PP2
out = S32PP2.run_t2()
println("T2: ", out["solves"], " ottimizzazioni dal commit ", out["commit"][1:12], out["stopped"] == "" ? "" : ", fermata: " * out["stopped"])
