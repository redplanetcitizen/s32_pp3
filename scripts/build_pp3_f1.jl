# Fase F1 del contratto S32-PP3: previsioni e ricevuta. Nessuna ottimizzazione.
using S32PP2
R = S32PP2.build_pp3_f1()
S32PP2.write_receipt_pp3_f1(R)
println("F1: ", count(c -> c[2] === true, R["checks"]), "/", length(R["checks"]), " controlli superati")
