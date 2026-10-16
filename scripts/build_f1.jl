# Rigenera la fase F1 di S32-PP2 (previsioni R0, nessuna ottimizzazione): julia --project=. scripts/build_f1.jl
using S32PP2
r = S32PP2.build_f1()
println("F1 costruita: ", r["finished_utc"], " - anno massimo letto: ", r["max_read"])
