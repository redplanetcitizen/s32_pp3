# Condizione a dell'autorizzazione T2: controllo d'identita delle istanze 2017 e 2018 in miliardi, senza risolvere.
using S32PP2
rows = S32PP2.run_identity_check_t2()
println("controllo d'identita: ", count(r -> r[7], rows), "/", length(rows), " termini noti, ", count(r -> r[13], rows), "/", length(rows), " coefficienti")
