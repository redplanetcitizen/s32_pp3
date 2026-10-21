# Fase F4 del contratto S32-PP3: verifica preliminare senza ottimizzazioni (riproduzione, ricalcolo, tavole), ricevuta.
using S32PP2
R = S32PP2.build_pp3_f4()
S32PP2.write_receipt_pp3_f4(R)
println("F4: ", count(c -> c[2] === true, R["checks"]), "/", length(R["checks"]), " controlli superati")
