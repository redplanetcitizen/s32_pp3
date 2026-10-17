# Prova aggiuntiva della F3 (approvazione del 17 ottobre 2026), senza risoluzioni: soluzioni a mano con la stessa epsilon
# di ogni livello contro i risultati registrati del giocattolo. julia --project=. scripts/check_toy_eps_f3.jl
using S32PP2
rows = S32PP2.toy_eps_check(S32PP2.REPO_ROOT)
out = joinpath(S32PP2.REPO_ROOT, "data", "toy", "f3_eps"); mkpath(out)
S32PP2.write_csv(joinpath(out, "toy_hand_eps_check.csv"), S32PP2.EPS_HEADER, rows)
println("superate ", count(r -> r[8], rows), " su ", length(rows), "; scarto relativo massimo ", maximum(r[7] for r in rows))
