# Esegue l'economia giocattolo della F3 di S32-PP2 (al massimo 40 risoluzioni in tutta la fase, registro persistente):
# julia --project=. scripts/run_toy_f3.jl. Si rifiuta se il registro contiene gia risoluzioni.
using S32PP2
r = S32PP2.run_toy_f3()
println("risoluzioni registrate: ", r["solves"])
for x in r["levels"]; println(join(string.(x[1:9]), " | ")); end
for x in r["perturbations"]; println(join(string.(x), " | ")); end
for x in r["attribution"]; println(join(string.(x), " | ")); end
for x in r["outcomes"]; println(join(string.(x), " | ")); end
