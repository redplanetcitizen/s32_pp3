# Screening del 2015 all'origine 2014 (F4 di S32-PP2, solo diagnostico, nessuna ottimizzazione): julia --project=. scripts/build_f4.jl
using S32PP2
r = S32PP2.build_f4()
println("F4 costruita: ", r["finished_utc"], " - risoluzioni: ", r["solves"])
