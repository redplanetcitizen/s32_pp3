# Rigenera la fase F2 di S32-PP2 (parametri per origine, nessuna ottimizzazione): julia --project=. scripts/build_f2.jl
using S32PP2
r = S32PP2.build_f2()
println("F2 costruita: ", r["finished_utc"], " - anno massimo letto: ", r["max_read"])
