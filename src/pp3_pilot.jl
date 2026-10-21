# Pilot of S32-PP3 (par. 7): 33 groups with UTL split into ELE (221100) and UTR (221200 + 221300). Summary tables of the origin
# rebuilt with the split rule of the F2 of PP2 for the split codes and, for every cell that involves code 22, the Detail 2017 shares
# of decision 3 of the F2 (pilota_quote_utl.csv); aggregated components with the share of the Detail cells summed over their
# columns (decision 3 of the F3). Cases: (r) split reference in dollars; (a) electricity in TWh at the single price p_bar (a change
# of scale of the model); (b) prices by EIA sector (card E1), production, exports, inventories, imports and other columns at p_bar.

const PILOT_KIDS = ["ELE", "UTR"]

"""Classification with UTL replaced by ELE and UTR (both without capacity of J*); the Summary code 22 keeps its key UTL."""
function pilot_classification(cls)
    G = vcat([g == "UTL" ? PILOT_KIDS : [g] for g in cls.groups]...)
    cap = Dict(g => (g in PILOT_KIDS ? false : cls.capacity_active[g]) for g in G)
    return S32Classification(G, cls.name_it, cls.attribution, cap, cls.summary_group, cls.split_detail, cls.split_residual, cls.special_detail, cls.raw)
end

"""Shares of decision 3 (F2) as (table, cut, other code, child row, child column) => share."""
pilot_share_table(rows) = Dict((r["table"], r["cut"], r["summary_other_code"], r["child_row"], r["child_col"]) =>
                               (r["share"] == "" ? error("pilot share missing") : parse(Float64, r["share"])) for r in rows)

"""Weights of a Summary cell (r, c) that involves code 22 (decision 3), combined with the F2 split rule on the other side."""
function pilot_weights(cls, t, r, c, sh, blocks, bad, rowm, colm)
    splits = keys(cls.split_detail)
    if r == "22" && c == "22"
        return Dict((i, j) => sh[(t, "blocco_22x22", "22", i, j)] for i in PILOT_KIDS for j in PILOT_KIDS)
    elseif r == "22"
        if c in splits
            w, _ = split_weights(cls, r, c, t, blocks, bad, rowm, colm)
            return Dict((i, ck) => wt * sh[(t, "riga_22", c, i, c)] for ((_, ck), wt) in w for i in PILOT_KIDS)
        end
        ck = (t != "make" && is_final_use(c)) || c in SPECIAL_ACCOUNTS ? c : s32_of(cls, c)
        return Dict((i, ck) => sh[(t, "riga_22", c, i, c)] for i in PILOT_KIDS)
    else
        if r in splits
            w, _ = split_weights(cls, r, c, t, blocks, bad, rowm, colm)
            return Dict((rk, j) => wt * sh[(t, "colonna_22", r, r, j)] for ((rk, _), wt) in w for j in PILOT_KIDS)
        end
        rk = r in SPECIAL_ACCOUNTS ? r : s32_of(cls, r)
        return Dict((rk, j) => sh[(t, "colonna_22", r, r, j)] for j in PILOT_KIDS)
    end
end

"""S32Tables of `year` with 33 groups: the construction of summary_s32_tables of PP2, with code 22 divided by pilot_weights."""
function pilot_s32_tables(a::IOArchive, cls, cls33, d2s, year::Int, bench::Int, imp_rule_rows, sh)
    G = cls33.groups; n = length(G); idx = Dict(g => i for (i, g) in enumerate(G))
    shs = Dict(t => io_sheet(a, IO_SUMMARY[t], string(year); purpose = "pp3_pilot_tables") for t in ("use", "make", "import"))
    _, use_holds = line_checks(shs["use"], "use", year)
    U = zeros(n, n); Imp = zeros(n, n); Make = zeros(n, n)
    special_use = Dict(acc => zeros(n) for acc in SPECIAL_ACCOUNTS); special_make = Dict(acc => zeros(n) for acc in SPECIAL_ACCOUNTS)
    final = Dict{String,Vector{Float64}}(); final_imp = Dict{String,Vector{Float64}}(); final_special = Dict{Tuple{String,String},Float64}()
    splits = Set(keys(cls.split_detail)); childimp = Dict{Tuple{String,String},Float64}()
    for t in ("import", "use", "make")
        vals, _ = resolve_summary(shs[t], t, year, shs["use"], use_holds, imp_rule_rows)
        blocks, bad, rowm, colm = detail_blocks(a, cls, d2s, t, bench)
        order = sort(collect(vals); by = kv -> (kv[1][2] == "F050" && kv[1][1] in splits, kv[1]))
        for ((r, c), v) in order
            v == 0 && continue
            if r == "22" || c == "22"
                w = pilot_weights(cls, t, r, c, sh, blocks, bad, rowm, colm)
            elseif c == "F050" && r in splits && t != "make"
                tot = sum((x for ((p, _), x) in childimp if p == r); init = 0.0)
                w = Dict((g, c) => x / tot for ((p, g), x) in childimp if p == r && x != 0)
            else
                w, _ = split_weights(cls, r, c, t, blocks, bad, rowm, colm)
            end
            if t == "import" && r in splits && c != "F050"
                for ((rk, _), wt) in w; childimp[(r, rk)] = get(childimp, (r, rk), 0.0) + v * wt; end
            end
            for ((rk, ck), wt) in w
                x = v * wt
                if t == "make"
                    ck in SPECIAL_ACCOUNTS ? (special_make[ck][idx[rk]] += x) : (Make[idx[rk], idx[ck]] += x)
                elseif startswith(ck, "F") && !haskey(idx, ck)
                    if rk in SPECIAL_ACCOUNTS
                        t == "use" && (final_special[(rk, ck)] = get(final_special, (rk, ck), 0.0) + x)
                    else
                        get!(t == "use" ? final : final_imp, ck, zeros(n))[idx[rk]] += x
                    end
                else
                    rk in SPECIAL_ACCOUNTS ? (t == "use" && (special_use[rk][idx[ck]] += x)) : ((t == "use" ? U : Imp)[idx[rk], idx[ck]] += x)
                end
            end
        end
    end
    for c in final_use_columns(shs["use"]); haskey(final, c) || (final[c] = zeros(n)); end
    for c in [c for c in final_use_columns(shs["import"]) if !is_total(c)]; haskey(final_imp, c) || (final_imp[c] = zeros(n)); end
    return S32Tables(G, G, U, Imp, Make, special_use, special_make, final, final_imp, final_special, zeros(n), Dict{String,Vector{Float64}}())
end

"""Collapse ELE and UTR of a 33-group table back to UTL (identity test against the 32-group tables of PP2)."""
function collapse_pilot(M::Matrix{Float64}, G33, G32)
    i33 = Dict(g => i for (i, g) in enumerate(G33)); P = zeros(length(G32), length(G33))
    for (k, g) in enumerate(G32); for h in (g == "UTL" ? PILOT_KIDS : [g]); P[k, i33[h]] = 1.0; end; end
    return P * M * P'
end

"""Share of ELE and UTR of the Detail cells of row 22 summed over Summary columns `cols` of a Detail table (decision 3 of the F3)."""
function detail_row_share(X, cols, spar)
    kids = Dict("221100" => "ELE", "221200" => "UTR", "221300" => "UTR")
    v = Dict(ch => 0.0 for ch in PILOT_KIDS); tot = Dict(ch => 0.0 for ch in PILOT_KIDS)
    for ((r, c), x) in X
        haskey(kids, r) || continue
        haskey(kids, c) && continue
        tot[kids[r]] += x
        spar(c) in cols && (v[kids[r]] += x)
    end
    s = sum(values(v)); st = sum(values(tot))
    return s != 0 ? Dict(ch => v[ch] / s for ch in PILOT_KIDS) : Dict(ch => tot[ch] / st for ch in PILOT_KIDS), s != 0 ? "celle_detail" : "ripiego_totale_di_riga"
end

"""
Pilot instance, case (r), at origin tau from the C2 instance of the same origin (opening capacities from the C2 chain or the
substitute values of the inventory), the 33-group tables and the parameters of the F2 pilot.
"""
function pilot_instance(repo, a, cls, d2s, f2cfg, inst2::PP3Instance, tau, D, pilot)
    cls33 = pilot_classification(cls); G = cls.groups; G33 = cls33.groups; n = length(G33); i33 = Dict(g => i for (i, g) in enumerate(G33))
    b = inst2.base; W = b.W; num(x) = parse(Float64, x)
    sh = pilot_share_table(pilot["shares"])
    bench = maximum(x for x in f2cfg["origins"]["benchmark"] if x <= tau)
    imp_rule_rows = Set((r["year"], r["code"]) for r in f2cfg["p2c"]["rows"])
    T33 = pilot_s32_tables(a, cls, cls33, d2s, tau, bench, imp_rule_rows, sh)
    tech = technology(T33, cls33, f2cfg); L, _ = closure_matrix(tech)
    map32(v) = (w = zeros(n); for (k, g) in enumerate(G); g == "UTL" || (w[i33[g]] = v[k]); end; w)
    pp = Dict((r["origin"], r["s32"]) => r for r in pilot["params"])
    det = pilot["detail_use"]; spar = pilot["spar"]
    share(cols) = detail_row_share(det, cols, spar)[1]
    ell = map32(b.ell); for g in PILOT_KIDS; ell[i33[g]] = num(pp[(string(tau), g)]["l_hours_per_thousand_usd"]) / 1000; end
    sbar = map32(b.sbar); sup = map32(b.supply_ref)
    for g in PILOT_KIDS
        r = pp[(string(tau), g)]; sbar[i33[g]] = num(r["sbar_star"])
        sup[i33[g]] = num(r["sbar_star"]) * (num(r["q_million"]) + num(r["imports_million"]))
    end
    iU = findfirst(==("UTL"), G)
    shH = share(["F010"]); shG = share(["F06C", "F07C", "F10C"])
    chat = [begin M = zeros(n, 2); for k in 1:2; M[:, k] = map32(b.chat[t][:, k]); end
            for gch in PILOT_KIDS; M[i33[gch], 1] = b.chat[t][iU, 1] * shH[gch]; M[i33[gch], 2] = b.chat[t][iU, 2] * shG[gch]; end; M end for t in 1:W]
    # f^exo of C2 by component, UTL divided component by component (decision 3 of the F3)
    comp_cols = pilot["components"]
    prev(h, comp) = sum((num(r["forecast_million_origin_prices"]) for r in pilot["prev"] if r["origin"] == string(tau) && r["horizon"] == string(h) &&
                         r["component"] == comp && r["s32"] == "UTL"); init = 0.0)
    function fexo33(h)
        base_v = h <= W ? inst2.fexo_t[h] : error("horizon")
        v = map32(base_v); tot = 0.0
        for (comp, cols) in comp_cols
            x = prev(h, comp); tot += x; s = share(cols)
            for gch in PILOT_KIDS; v[i33[gch]] += x * s[gch]; end
        end
        abs(tot - base_v[iU]) <= 1e-9 * max(1.0, abs(base_v[iU])) || error("pilot: components of UTL do not add up to f^exo of C2 ($tau, $h)")
        return v
    end
    fexo_t = [fexo33(t) for t in 1:W]
    # J*: maintenance unchanged (UTL is not a maintenance group); pi recomputed on the 33 groups (method of the F2)
    jstar = b.jstar; nJ = length(jstar)
    m = zeros(n, nJ); for k in 1:nJ; m[:, k] = map32(b.m[:, k]); abs(b.m[iU, k]) == 0 || error("pilot: UTL is a maintenance group"); end
    fe = T33.final[f2cfg["investment"]["equipment_column"]]; fs = T33.final[f2cfg["investment"]["structures_column"]]; cE = fe ./ sum(fe); cS = fs ./ sum(fs)
    capcap = Dict(r["s32"] => r for r in pilot["capcap"] if r["origin"] == string(tau))
    pi_ = zeros(n, nJ); for (k, j) in enumerate(jstar); JE = num(capcap[j]["J_E"]); JS = num(capcap[j]["J_S"]); pi_[:, k] = (JE .* cE .+ JS .* cS) ./ (JE + JS); end
    # J°: UTL replaced by ELE and UTR with the parameters of UTL; capacity split with the output shares of the F2
    j0 = vcat([g == "UTL" ? PILOT_KIDS : [g] for g in inst2.j0]...); n0 = length(j0)
    src(g) = g in PILOT_KIDS ? "UTL" : g; k2(g) = findfirst(==(src(g)), inst2.j0)
    sh0 = Dict(g => num(pp[(string(tau), g)]["output_share_of_UTL"]) for g in PILOT_KIDS)
    piJ0 = Dict((r["s32_industry"]) => (num(r["share_E"]), num(r["share_S"])) for r in pilot["pi_J0"] if r["origin"] == string(tau))
    pi0 = zeros(n, n0)
    for (k, g) in enumerate(j0)
        inst2.endog0[k2(g)] || continue
        sE, sS = piJ0[src(g)]; pi0[:, k] = sE .* cE .+ sS .* cS
    end
    C0 = [inst2.C0[k2(g)] * (g in PILOT_KIDS ? sh0[g] : 1.0) for g in j0]
    ubar0 = [inst2.ubar0[k2(g)] for g in j0]; d0 = [inst2.d0[k2(g)] for g in j0]; kappa0 = [inst2.kappa0[k2(g)] for g in j0]
    endog0 = [inst2.endog0[k2(g)] for g in j0]; Iexo = [[inst2.Iexo[t][k2(g)] for g in j0] for t in 1:W]
    # Terminal with the closure of the 33 groups (formula of the F2 receipt, section 4), horizon W+1
    dom(v) = (1 .- tech.s_imp) .* v; cl(v) = L * tech.D * dom(v)
    hW = W + 1
    fterm = map32(pilot["fexo_term"]); tt = 0.0
    for (comp, cols) in comp_cols
        x = prev(hW, comp); tt += x; s = share(cols)
        for gch in PILOT_KIDS; fterm[i33[gch]] += x * s[gch]; end
    end
    abs(tt - pilot["fexo_term"][iU]) <= 1e-9 * max(1.0, abs(pilot["fexo_term"][iU])) || error("pilot: terminal components of UTL ($tau)")
    xexo = cl(fterm)
    chW = [sum((num(r["forecast_origin_prices"]) for r in pilot["chat_fc"] if r["origin"] == string(tau) && r["horizon"] == string(hW) && r["s32"] == g &&
               r["component"] == comp); init = 0.0) for g in G, comp in ("households", "government")]
    cterm = map32(chW[:, 1] .+ chW[:, 2]); for gch in PILOT_KIDS; cterm[i33[gch]] = chW[iU, 1] * shH[gch] + chW[iU, 2] * shG[gch]; end
    xcons_all = cl(cterm)
    Gk = Dict{String,Vector{Float64}}()
    for (k, j) in enumerate(jstar); Gk[j] = cl(m[:, k] .+ pi_[:, k] .* (b.d[k] * b.kappa[k])); end
    for (k, g) in enumerate(j0); Gk[g] = endog0[k] ? cl(pi0[:, k] .* (d0[k] * kappa0[k])) : zeros(n); end
    Cref = merge(Dict(j => b.C[k] for (k, j) in enumerate(jstar)), Dict(g => C0[k] for (k, g) in enumerate(j0)))
    xfix_all = xexo .+ sum(Gk[k] .* Cref[k] for k in keys(Gk))
    xfix = [xfix_all[i33[j]] for j in jstar]; xcons = [xcons_all[i33[j]] for j in jstar]
    xfix0 = [xfix_all[i33[g]] for g in j0]; xcons0 = [xcons_all[i33[g]] for g in j0]
    nb = WindowInstance(; kind = b.kind, label = "pilota_r_$(tau)", origin = tau, W, products = G33, jstar, components = b.components, B = tech.B, D = tech.D,
        fexo = fexo_t[1], ell, ubar = b.ubar, d = b.d, dF = b.dF, kappa = b.kappa, m, pi_, chat, H = b.H, sbar, Best = b.Best, supply_ref = sup, C = b.C,
        KA = b.KA, KF = b.KF, xfix, xcons, provenance = b.provenance)
    return PP3Instance(; base = nb, fexo_t, j0, ubar0, d0, kappa0, pi0, endog0, C0, Iexo, xfix0, xcons0), T33, tech, cls33
end

"""
Cases (a) and (b) as transformations of the built model of case (r). (a): every flow of electricity in TWh with p_bar (columns of the
quantities of ELE times p_bar, rows of ELE divided by p_bar): a change of scale. (b): after (a), in the balance of ELE the uses of each
industry at the price of its EIA sector, households at the residential price and public consumption at the commercial price (card E1).
Prices in billions of dollars per TWh, converted to the money unit of the model.
"""
function pilot_transform!(model, cons, v, case::Symbol, pbar, psec::Dict{String,Float64}, e1::Dict{String,String}, scale)
    inst = v[:inst]; W = length(v[:x]); G = inst.products; e = findfirst(==("ELE"), G)
    pb = pbar * 1000 / scale; ps(s) = psec[s] * 1000 / scale            # billions per TWh -> model money unit per TWh
    cf = Dict(z => 1.0 for z in all_variables(model)); ph = case == :b ? ps("RESIDENTIAL") : pb; pg = case == :b ? ps("COMMERCIAL") : pb
    for t in 1:W
        cf[v[:x][t][e]] = pb; cf[v[:q][t][e]] = pb
        haskey(v[:mi][t], e) && (cf[v[:mi][t][e]] = pb)
        cf[v[:c][t][e, 1]] = ph; cf[v[:c][t][e, 2]] = pg
        k0 = findfirst(==("ELE"), v[:pp3].j0); k0 === nothing || (cf[v[:Cn0][t][k0]] = pb)
    end
    raff = Dict{ConstraintRef,Float64}()
    for (fam, rows) in cons, (lab, ref) in rows
        isele = any(==("ELE"), split(lab, '|')) && !startswith(fam, "V9")
        raff[ref] = isele ? 1 / pb : 1.0
    end
    for con in model_rows(model); constraint_object(con).func isa VariableRef || haskey(raff, con) || (raff[con] = 1.0); end
    scale_model!(model, raff, cf)
    case == :a && return model
    # (b): uses in the balance of ELE at the price of the user's sector
    for t in 1:W
        ref = only(r for (lab, r) in cons["V1"] if lab == (W == 1 ? "ELE" : "$(t)|ELE"))
        for (i, g) in enumerate(G)
            z = v[:x][t][i]; a = normalized_coefficient(ref, z); a == 0 && continue
            p = g == "ELE" ? ps(e1["ELE"]) : ps(e1[g])
            set_normalized_coefficient(ref, z, a * pb / p)
        end
        for (k, pk) in ((1, ph), (2, pg))
            z = v[:c][t][e, k]; a = normalized_coefficient(ref, z); a == 0 || set_normalized_coefficient(ref, z, a * pb / pk)
        end
    end
    return model
end

"""Closing gap of the balance of electricity in TWh in the year of origin under the prices of case (b) (par. 7)."""
function pilot_closing_gap(T33, cls33, pbar, psec, e1)
    G = cls33.groups; e = findfirst(==("ELE"), G)
    b(x) = x / 1000                                                  # millions of dollars -> billions; prices in billions per TWh
    supply = b(sum(T33.Make[:, e]) + sum(T33.Imp[e, :]) + sum(v[e] for (c, v) in T33.final_imp if c != "F050")) / pbar
    uses = sum(b(T33.U[e, j]) / psec[e1[G[j]]] for j in eachindex(G))
    uses += b(T33.final["F010"][e]) / psec["RESIDENTIAL"] + b(sum(T33.final[c][e] for c in ("F06C", "F07C", "F10C") if haskey(T33.final, c))) / psec["COMMERCIAL"]
    uses += b(sum(v[e] for (c, v) in T33.final if !(c in ("F010", "F06C", "F07C", "F10C", "F050")))) / pbar
    supply_r = b(sum(T33.Make[:, e]) + sum(T33.Imp[e, :]) + sum(v[e] for (c, v) in T33.final_imp if c != "F050")) / pbar
    uses_r = (b(sum(T33.U[e, :])) + b(sum(v[e] for (c, v) in T33.final if c != "F050"))) / pbar
    return Dict("supply_TWh" => supply, "uses_TWh" => uses, "gap_TWh" => supply - uses, "gap_TWh_single_price" => supply_r - uses_r)
end
