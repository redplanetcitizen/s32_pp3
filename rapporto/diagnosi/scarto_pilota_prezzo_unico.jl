# Diagnosi dello scarto di chiusura a prezzo unico del pilota (2017, 2018): bilancio di ELE e UTR nelle tavole a 33 gruppi. Solo aritmetica.
# julia --project=. rapporto/diagnosi/scarto_pilota_prezzo_unico.jl
using S32PP2; const S = S32PP2
X = S.pp3_f3_context(S.REPO_ROOT); repo = S.REPO_ROOT; cls = X[:cls]; D = X[:D]; cfg3 = X[:cfg3]
for tau in (2017, 2018)
    Cs, C0o = S.inventory_openings(repo, X[:reader], cls, cfg3, D, "C2", tau)
    inst2, o = S.assemble_pp3(repo, X[:reader], cls, X[:pr2], cfg3, D, "C2", tau; Cstar = Cs, C0open = C0o)
    pin, T, _, c33 = S.pilot_instance(repo, X[:a], cls, X[:d2s], X[:f2cfg], inst2, tau, D, S.pilot_inputs(repo, X, inst2, tau))
    G = c33.groups; e = findfirst(==("ELE"), G); u = findfirst(==("UTR"), G); pb = S.eia_prices(repo, tau)["TOTAL"]
    bal(k) = (make = sum(T.Make[:, k]), imp = sum(T.Imp[k, :]), fimp = sum(v[k] for (c, v) in T.final_imp if c != "F050"), U = sum(T.U[k, :]), fin = sum(v[k] for (c, v) in T.final if c != "F050"))
    for (nm, k) in (("ELE", e), ("UTR", u))
        b = bal(k); sup = b.make + b.imp + b.fimp; use = b.U + b.fin
        println(tau, " ", nm, ": offerta ", round(sup; digits = 1), " usi ", round(use; digits = 1), " scarto ", round(sup - use; digits = 1), " milioni = ", round((sup - use) / 1000 / pb; digits = 3), " TWh")
    end
    bE = bal(e); bU = bal(u); println(tau, " UTL (ELE+UTR): scarto ", round(bE.make + bE.imp + bE.fimp + bU.make + bU.imp + bU.fimp - bE.U - bE.fin - bU.U - bU.fin; digits = 1), " milioni")
    println(tau, " quota ELE: nell'offerta ", round((bE.make + bE.imp + bE.fimp) / (bE.make + bE.imp + bE.fimp + bU.make + bU.imp + bU.fimp); digits = 5), " negli usi ", round((bE.U + bE.fin) / (bE.U + bE.fin + bU.U + bU.fin); digits = 5), "; p_bar ", pb)
end
