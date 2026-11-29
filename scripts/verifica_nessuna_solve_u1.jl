# Verifica della U1 (S32-PP3-U): l'intero percorso di calcolo della build U1 con il risolutore bloccato. Prima prova che il blocco
# intercetta una solve vera (modello giocattolo di una variabile), poi ripete ingressi, tavole di J° per s, identita F2 e identita
# delle istanze. Esito atteso: zero chiamate al risolutore. Non scrive file.
using S32PP2, TOML, JuMP, HiGHS
const S = S32PP2
const CALLS = Ref(0)
JuMP.optimize!(m::JuMP.GenericModel; kw...) = (CALLS[] += 1; error("solve tentata"))
HiGHS.Highs_run(p) = (CALLS[] += 1; error("Highs_run tentata"))
m = Model(HiGHS.Optimizer); @variable(m, x >= 1); @objective(m, Min, x)
blocked = try optimize!(m); false catch; true end
(blocked && CALLS[] == 1) || error("il blocco del risolutore non funziona: verifica non valida")
CALLS[] = 0
repo = S.REPO_ROOT; cu = TOML.parsefile(joinpath(repo, "config", "pp3u", "u.toml"))
S.pp3u_check_inputs(repo, cu); T = S.pp3u_tables(repo, cu)
idf = S.pp3u_f2_identity(repo, cu, T)
idi = S.pp3u_instance_identity(repo, cu, S.pp3u_context(repo, cu))
println("blocco provato; identita F2 ", count(r -> r[12], idf), "/", length(idf), "; istanze ", count(r -> r[end], idi), "/", length(idi),
        "; chiamate al risolutore: ", CALLS[])
CALLS[] == 0 || error("chiamate al risolutore: $(CALLS[])")
