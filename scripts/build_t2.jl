# Ricevuta della fase T2 dalle tavole dell'esecuzione; nessuna ottimizzazione.
using S32PP2
m = S32PP2.write_receipt_t2()
println("ricevuta T2: ", m["solves"], " ottimizzazioni su ", m["budget"])
