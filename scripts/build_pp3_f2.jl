# Fase F2 del contratto S32-PP3: parametri per origine e ricevuta. Nessuna ottimizzazione.
using S32PP2
R = S32PP2.build_pp3_f2()
S32PP2.write_receipt_pp3_f2(R)
println("F2: ", count(c -> c[2] === true, R["checks"]), "/", length(R["checks"]), " controlli superati; schede P3: ", count(c -> c[1] == "P3", R["cards"]))
