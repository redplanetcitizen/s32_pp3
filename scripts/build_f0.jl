# Rigenera la fase F0 di S32-PP2 (nessuna ottimizzazione): julia --project=. scripts/build_f0.jl
using S32PP2
r = S32PP2.build_f0()
println("F0 costruita: ", r["finished_utc"], " - anno massimo letto per il piano: ", r["max_plan_read"])
