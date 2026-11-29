# Fase U1b della linea S32-PP3-U: manifest, impronte dei file da fissare in U2 e ricevuta. Nessuna risoluzione.
using S32PP2
R = S32PP2.write_receipt_pp3u_u1b()
println("U1b: commit ", R["commit"][1:12], "; prova dal commit ", R["proof_commit"][1:12], "; risoluzioni del giocattolo ", R["toy_solves"],
        "; controlli ", R["checks"][1], "/", R["checks"][2], "; file nelle impronte ", R["files"])
