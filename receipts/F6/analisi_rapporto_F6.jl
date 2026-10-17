# Tavole derivate per il rapporto F6 di S32-PP2: SOLO aritmetica sulle tavole esistenti (data/plan/f1, f2, f5, f6 e
# data/evaluation/f6), nessuna ottimizzazione, nessun parametro nuovo. Uscite in data/evaluation/f6_rapporto.
# julia --project=. receipts/F6/analisi_rapporto_F6.jl
using S32PP2, LinearAlgebra
const R0 = S32PP2.REPO_ROOT
const OUT = joinpath(R0, "data", "evaluation", "f6_rapporto"); rm(OUT; force = true, recursive = true); mkpath(OUT)
rd(rel) = S32PP2.read_csv_dicts(joinpath(R0, rel)); num(s) = s == "" ? missing : parse(Float64, s)
W(f, h, r) = S32PP2.write_csv(joinpath(OUT, f), h, r)
cls = S32PP2.load_classification(joinpath(R0, "config", "s32_classification.toml"))
G = cls.groups; n = length(G); idx = Dict(g => i for (i, g) in enumerate(G)); jstar = [g for g in G if cls.capacity_active[g]]
O = 2014:2018
lv = rd("data/plan/f6/levels.csv"); cap = rd("data/plan/f6/plan_capacity.csv"); agg = rd("data/plan/f6/plan_aggregates.csv")
rep = rd("data/plan/f6/reports.csv"); imp = rd("data/plan/f6/plan_imports.csv"); att = rd("data/plan/f6/attribution.csv")
z(cfg, o, l) = (x = [y for y in lv if y["configuration"] == cfg && y["origin"] == string(o) && y["level"] == l]; isempty(x) ? missing : num(x[1]["objective"]))
cfgs = ["logic_pp1", "w1", "central", "w3", "phi025", "dF_half", "reactivation", "priority"]

# 1. lambda and first-year aggregates by configuration and origin.
r1 = Vector{Vector{Any}}()
for c in cfgs, o in O
    y = string(o + 1); cc = [x for x in cap if x["configuration"] == c && x["origin"] == string(o) && x["year"] == y]
    a = [x for x in agg if x["configuration"] == c && x["origin"] == string(o) && x["year"] == y]
    open_ = [x for x in rep if x["configuration"] == c && x["origin"] == string(o) && x["level"] == (c == "priority" ? "L1a" : "L1") && x["family"] == "V3a" &&
             (x["label"] in jstar || startswith(x["label"], "1|"))]
    push!(r1, Any[c, o, c == "priority" ? z(c, o, "L1a") : z(c, o, "L1"), c == "priority" ? z(c, o, "L1b") : missing,
                  sum(num(x["rhs"]) for x in open_), sum(num(x["A"]) for x in cc), sum(num(x["F_or_S"]) for x in cc), sum(num(x["J"]) for x in cc),
                  sum(num(x["C_next"]) for x in cc), num(a[1]["hours_over_H"])])
end
W("lambda_e_capacita_primo_anno.csv", ["configuration", "origin", "lambda_L1_or_L1a", "lambda_L1b", "C_opening_Jstar", "A_Jstar", "F_or_S_Jstar",
                                        "J_Jstar", "C_next_Jstar", "hours_over_H"], r1)

# 2. OTR along the central chain: opening C, first-year A, F, J, C left, observed raccordo, V6 of OTR.
ubar = Dict(parse(Int, x["origin"]) => num(x["ubar"]) for x in rd("data/plan/f2/s32_vectors_by_origin.csv") if x["s32"] == "OTR")
tp = rd("data/plan/f2/terminal_parts_by_origin.csv"); obs = rd("data/evaluation/f6/applied_capacity.csv")
xc(o, w) = num(only(x["value"] for x in tp if x["origin"] == string(o) && x["part"] == "x_cons" && x["W"] == string(w) && x["s32"] == "OTR"))
r2 = Vector{Vector{Any}}()
for c in ("central", "w1", "logic_pp1"), o in O
    w = c == "central" ? 2 : 1
    op = num(only(x["rhs"] for x in rep if x["configuration"] == c && x["origin"] == string(o) && x["level"] == "L1" && x["family"] == "V3a" && x["label"] in ("OTR", "1|OTR")))
    f1 = only(x for x in cap if x["configuration"] == c && x["origin"] == string(o) && x["year"] == string(o + 1) && x["s32"] == "OTR")
    v6 = only(x for x in rep if x["configuration"] == c && x["origin"] == string(o) && x["level"] == (c == "logic_pp1" ? "L3" : "L4") && x["family"] == "V6" && x["label"] == "OTR")
    v6l1 = only(x for x in rep if x["configuration"] == c && x["origin"] == string(o) && x["level"] == "L1" && x["family"] == "V6" && x["label"] == "OTR")
    xo = num(only(x["industry_output_x"] for x in imp if x["configuration"] == c && x["origin"] == string(o) && x["year"] == string(o + 1) && x["s32"] == "OTR"))
    ob = [x for x in obs if x["configuration"] == c && x["origin"] == string(o) && x["s32"] == "OTR"]
    lam = z(c, o, "L1"); xfix = num(v6["rhs"])
    push!(r2, Any[c, o, op, num(f1["A"]), num(f1["F_or_S"]), num(f1["J"]), num(f1["C_next"]), xo, ubar[o] * num(f1["A"]), xo / (ubar[o] * num(f1["A"])),
                  isempty(ob) ? missing : num(ob[1]["C_observed_raccordo_december"]), xfix, xc(o, w), xfix + lam * xc(o, w), num(v6l1["slack"]), num(v6["slack"])])
end
W("OTR_catena.csv", ["configuration", "origin", "C_opening", "A_year1", "F_or_S_year1", "J_year1", "C_left_year1", "x_OTR_year1", "ubar_A_year1",
                     "x_over_ubar_A", "C_observed_raccordo_dec_year1", "xfix_terminal", "xcons_terminal", "terminal_requirement_xfix_plus_lambda_xcons",
                     "V6_slack_L1", "V6_slack_last_level"], r2)

# 3. Production of OTR required at lambda = 1 (closure of origin tau, F4 reading a): x = L D (1 - s)(c_hat(tau+h) + f_exo + sum_j (m_j + pi_j d_j kappa_j) C_j),
#    with C the opening capacity of the central chain at tau; by component; converted to 2017 prices with the OTR Fisher factors (declared approximation).
mats = rd("data/plan/f2/matrices_by_origin.csv"); vecs = rd("data/plan/f2/s32_vectors_by_origin.csv"); mm = rd("data/plan/f2/maintenance_m_by_origin.csv")
pii = rd("data/plan/f2/investment_pi_by_origin.csv"); kd = rd("data/plan/f2/kappa_d_pairs_by_origin.csv"); fc = rd("data/plan/f1/forecasts_R0.csv")
fis = Dict((parse(Int, x["origin"]), x["s32"]) => num(x["fisher"]) for x in rd("data/plan/f2/capacity_price_factors_by_origin.csv"))
to2017(o) = o == 2017 ? 1.0 : o < 2017 ? prod(fis[(t, "OTR")] for t in (o + 1):2017) : 1 / fis[(2018, "OTR")]
r3 = Vector{Vector{Any}}()
for o in 2015:2018
    M(name) = (A = zeros(n, n); for x in mats; (x["origin"] == string(o) && x["matrix"] == name) && (A[idx[x["row"]], idx[x["col"]]] = num(x["value"])); end; A)
    L = M("L"); D = M("D")
    vv = Dict(x["s32"] => x for x in vecs if x["origin"] == string(o)); s = [num(vv[g]["import_share_s"]) for g in G]; fexo = [num(vv[g]["f_exo"]) for g in G]
    Cop = Dict(j => num(only(x["rhs"] for x in rep if x["configuration"] == "central" && x["origin"] == string(o) && x["level"] == "L1" && x["family"] == "V3a" &&
                                 x["label"] == "1|" * j)) for j in jstar)
    kp = Dict(x["s32"] => x for x in kd if x["origin"] == string(o) && x["configuration"] == "central")
    mr = zeros(n)
    for x in mm; x["origin"] == string(o) && (mr[idx[x["maintenance_group"]]] += num(x["m"]) * Cop[x["s32_industry"]]); end
    for x in pii
        x["origin"] == string(o) || continue; j = x["s32_industry"]
        mr[idx[x["product"]]] += num(x["pi"]) * num(kp[j]["d"]) * num(kp[j]["kappa0"]) * Cop[j]
    end
    cl(v) = (L * D * ((1 .- s) .* v))[idx["OTR"]]
    for h in 1:2
        ch = zeros(n); for x in fc; (x["origin"] == string(o) && x["horizon"] == string(h)) && (ch[idx[x["s32"]]] += num(x["forecast_origin_prices"])); end
        a, b, c = cl(ch), cl(fexo), cl(mr); tot = a + b + c; k = to2017(o)
        push!(r3, Any[o, h, o + h, a, b, c, tot, ubar[o] * Cop["OTR"], tot / (ubar[o] * Cop["OTR"]), k, tot * k, Cop["OTR"] * k])
    end
end
W("OTR_produzione_richiesta.csv", ["origin", "horizon", "year", "from_consumption", "from_f_exo", "from_maintenance_replacement", "x_OTR_required_lambda1",
                                    "ubar_C_opening", "required_over_ubar_C_opening", "factor_to_2017_prices_OTR", "x_required_2017_prices", "C_opening_2017_prices"], r3)

# 4. Labour: hours / H in the first year and the year-1 binding capacity rows; share of investment demand on products with binding V3b.
r4 = Vector{Vector{Any}}()
for c in cfgs, o in O
    a = [x for x in agg if x["configuration"] == c && x["origin"] == string(o)]
    b1 = sort(unique([replace(x["label"], "1|" => "") for x in att if x["configuration"] == c && x["origin"] == string(o) && x["class"] == "limitante" &&
                      x["family"] == "V3b" && (startswith(x["label"], "1|") || !occursin("|", x["label"]))]))
    pv = [x for x in pii if x["origin"] == string(o)]
    tot = sum(num(x["pi"]) for x in pv); onb = sum((num(x["pi"]) for x in pv if x["product"] in b1); init = 0.0)
    push!(r4, Any[c, o, join([string(x["year"], ":", round(num(x["hours_over_H"]); digits = 4)) for x in a], ";"), join(b1, ";"), length(b1), onb / tot])
end
W("lavoro_e_vincoli_primo_anno.csv", ["configuration", "origin", "hours_over_H_by_year", "V3b_limiting_year1", "n_V3b_limiting_year1",
                                       "share_of_pi_on_products_with_limiting_V3b"], r4)

# 5. priority: lambda_P, lambda_R, common lambda and the arithmetic (lambda - qP)/(1 - qP) with qP = share of P in the forecast of year tau+1.
pw = rd("data/plan/f5/priority_weights.csv"); r5 = Vector{Vector{Any}}()
for o in O
    qP = num(only(x["share_of_forecast_consumption"] for x in pw if x["origin"] == string(o) && x["horizon"] == "1" && x["group"] == "P"))
    lam = z("central", o, "L1"); push!(r5, Any[o, qP, z("priority", o, "L1a"), z("priority", o, "L1b"), lam, (lam - qP) / (1 - qP)])
end
W("priority_aritmetica.csv", ["origin", "share_P_forecast_h1", "lambda_P", "lambda_R", "lambda_central", "lambda_R_if_P_full_arithmetic"], r5)

# 6. L3: families of the rows at the minimum.
r6 = Vector{Vector{Any}}()
for x in rd("data/plan/f6/l3.csv")
    fams = [split(r, ":")[1] for r in split(x["rows_at_minimum"], ";") if !isempty(r)]
    push!(r6, Any[x["configuration"], x["origin"], num(x["s_star"]), num(x["s0_without_epsilon"]), x["classification"], length(fams),
                  count(==("importazioni_totale"), fams), count(==("importazioni_prodotto"), fams), count(==("capacita_anno"), fams), count(==("capacita_lasciata"), fams)])
end
W("L3_righe_al_minimo.csv", ["configuration", "origin", "s_star", "s0", "class", "rows_at_minimum", "imports_total", "imports_product", "capacity_year", "capacity_left"], r6)
println("tavole derivate scritte in ", OUT)
