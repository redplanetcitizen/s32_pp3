# Prova T2 (punto 1) sul giocattolo: al piu 3 risoluzioni, una sola volta.
using S32PP2
r = S32PP2.run_toy_t2()
println("giocattolo T2: ", r["solves"], " risoluzioni dal commit ", r["commit"][1:12])
for c in r["cmp"]; println(join(string.(c), "  ")); end
