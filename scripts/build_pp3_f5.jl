# Fase F5 del contratto S32-PP3: preregistrazione sigillata, autorizzazione della F6 in bozza, prova di rifiuto, ricevuta. Nessuna risoluzione.
using S32PP2
R = S32PP2.build_pp3_f5()
S32PP2.write_receipt_pp3_f5(R)
println("F5: ", count(c -> c[2] === true, R["checks"]), "/", length(R["checks"]), " controlli superati; preregistrazione ", R["preregistration_sha256"])
