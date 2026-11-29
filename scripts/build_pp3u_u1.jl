# Fase U1 della linea S32-PP3-U: tavole di J° per s, identita con la F2 di PP3 a s = 0 e s = 1, identita delle istanze, ricevuta.
# Nessuna ottimizzazione.
using S32PP2
R = S32PP2.build_pp3u_u1()
S32PP2.write_receipt_pp3u_u1(R)
println("U1: identita F2 ", count(r -> r[12] === true, R["identity_f2"]), "/", length(R["identity_f2"]),
        "; istanze ", count(r -> r[end] === true, R["identity_instances"]), "/", length(R["identity_instances"]), "; schede P3: ", length(R["cards"]))
