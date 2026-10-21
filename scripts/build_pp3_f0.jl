# Fase F0 del contratto S32-PP3: pacchetto dati esteso e ricevuta. Nessuna ottimizzazione.
using S32PP2
R = S32PP2.build_pp3_f0()
S32PP2.write_receipt_pp3_f0(R)
println("F0: ", count(c -> c[2] === true, R["checks"]), "/", length(R["checks"]), " controlli superati; ", length(R["cards"]), " schede aperte")
