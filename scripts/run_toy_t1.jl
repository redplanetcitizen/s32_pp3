# Prove T1 del contratto S32-PP3-T sull'economia giocattolo (al piu 20 risoluzioni, registro persistente; si rifiuta se il
# registro contiene gia risoluzioni): julia --project=. scripts/run_toy_t1.jl
using S32PP2
r = S32PP2.run_toy_t1()
println("risoluzioni registrate: ", r["solves"])
for x in r["cmp"]; println(join(string.(x), " | ")); end
for x in r["writer"]; println(join(string.(x), " | ")); end
