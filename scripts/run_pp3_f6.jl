# Fase F6 del contratto S32-PP3: esecuzione preregistrata. Si ferma prima di costruire il primo modello se config/pp3/f6_autorizzazione.toml
# non e approvata o se una impronta della preregistrazione non coincide.
using S32PP2
R = S32PP2.run_pp3_f6()
println("F6: ", R["solves"], " risoluzioni registrate; prova ponte ", R["bridge_passed"] === true ? "superata" : "NON superata")
