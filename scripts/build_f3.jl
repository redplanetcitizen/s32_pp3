# Prove senza risoluzione della F3 di S32-PP2 sui dati reali e ricevuta (il giocattolo si esegue prima, una sola volta,
# con scripts/run_toy_f3.jl): julia --project=. scripts/build_f3.jl
using S32PP2
r = S32PP2.build_f3()
println("F3 costruita: ", r["finished_utc"])
