# Fase F3 del contratto S32-PP3: codice e prove, ricevuta. Nessuna risoluzione sui dati reali; il giocattolo usa il proprio registro.
using S32PP2
R = S32PP2.build_pp3_f3()
S32PP2.write_receipt_pp3_f3(R)
println("F3: ", count(c -> c[2] === true, R["checks"]), "/", length(R["checks"]), " controlli superati; risoluzioni del giocattolo: ", R["toy_solves"],
        "; schede: ", length(R["cards"]))
