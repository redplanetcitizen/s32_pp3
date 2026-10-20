# Ricevuta della fase T1 di S32-PP3-T (dopo scripts/run_toy_t1.jl): julia --project=. scripts/build_t1.jl
using S32PP2
m = S32PP2.write_receipt_t1()
println("ricevuta T1: ", m["toy_solves"], " risoluzioni del giocattolo")
