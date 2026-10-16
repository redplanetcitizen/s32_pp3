# F2 of S32-PP2 (par. 3 and 9): parameters by origin 2014-2018 with provenance. For each origin tau only data up to tau:
# S32 tables of tau (f2_tables.jl), technology, (kappa_0, d) with d^F, m, pi, l, u_bar, f_exo, closure L, B_est, s_bar*,
# Fisher capacity factors (L-01), terminal parts by window W = 1, 2, 3 and the fixed references of L3 and L4 (par. 5).
# No optimization.

const PROV_HEADER = ["origin", "parameter", "rule", "sources", "years_read", "unit", "card_or_rule"]

"""Sources of a parameter with their archived fingerprints (id:sha256 prefix)."""
src_tag(srcs, ids) = join(["$(id):$(first(only(s for s in srcs if s["id"] == id)["sha256"], 12))" for id in ids], "; ")

function build_f2(; repo::AbstractString = REPO_ROOT)
    empty!(READ_LOG)
    started = now(UTC)
    cfg0 = TOML.parsefile(joinpath(repo, "config", "f0.toml"))
    f2cfg = TOML.parsefile(joinpath(repo, "config", "f2.toml"))
    g17cfg = TOML.parsefile(joinpath(repo, "config", "g17_capacity.toml"))
    srcs = verify_sources(cfg0, TOML.parsefile(joinpath(repo, "config", "sources.toml")))
    bad = [s["id"] for s in srcs if !(s["status"] in ("verified", "recorded_no_archive_manifest"))]
    isempty(bad) || error("sources not verified, F2 stopped: $(join(bad, ", "))")
    prov, _ = check_provenance(repo)
    m0 = verify_outputs(repo, "receipts/F0/manifest_F0.toml", "plan_outputs")
    m1 = verify_outputs(repo, "receipts/F1/manifest_F1.toml", "plan_outputs")
    cards = Dict(c["id"] => c for c in load_gaps(joinpath(repo, "config", "schede")))
    for id in ("P2", "P2-c", "L-01", "L-02", "L-03")
        cards[id]["approvazione"]["approvata"] === true || error("card $id not approved: F2 stopped")
    end
    cls = load_classification(joinpath(repo, "config", "s32_classification.toml"))
    G = cls.groups; n = length(G); jstar = [g for g in G if cls.capacity_active[g]]
    oc = f2cfg["origins"]; origins = oc["years"]; windows = oc["windows"]; last_o = maximum(origins)
    first_y = f2cfg["capacity"]["first_year"]
    outdir = joinpath(repo, "data", "plan", "f2"); rm(outdir; force = true, recursive = true); mkpath(outdir)
    W(f, h, r) = write_csv(joinpath(outdir, f), h, r)
    f0plan = joinpath(repo, cfg0["areas"]["plan"]); f1plan = joinpath(repo, "data", "plan", "f1")

    # Inputs read once; each origin uses only its years <= tau.
    a = IOArchive("BEA_IO_MUI_ZIP", srcpath(srcs, "BEA_IO_MUI_ZIP"))
    d2s, _ = detail_to_summary(a, IO_DETAIL["use"])
    imp_rule_rows = Set((r["year"], r["code"]) for r in f2cfg["p2c"]["rows"])
    pub = Dict((parse(Int, r["year"]), r["item"], r["s32"]) => r for r in read_csv_dicts(joinpath(f0plan, "published_totals.csv")))
    fc = read_csv_dicts(joinpath(f1plan, "forecasts_R0.csv"))
    fis = read_csv_dicts(joinpath(f0plan, "capacity_price_factors_proposals.csv"))
    cap = g17_monthly(srcpath(srcs, "G17_CAPACITY"), first_y:last_o)
    util = g17_monthly(srcpath(srcs, "G17_UTILIZATION"), first_y:last_o)
    for y in first_y:last_o
        log_read!("G17_CAPACITY", basename(srcpath(srcs, "G17_CAPACITY")), y; purpose = "plan_f2_capacity")
        log_read!("G17_UTILIZATION", basename(srcpath(srcs, "G17_UTILIZATION")), y; purpose = "plan_f2_capacity")
    end
    kc = f2cfg["capital"]; fa_ids = vcat(kc["stock_tables"], kc["depreciation_tables"], kc["investment_tables"])
    fa = Dict{Tuple{String,Int},Dict{Int,Float64}}()
    for id in fa_ids, y in origins
        fa[(id, y)] = fa_lines(srcpath(srcs, id), y)[1]
        log_read!(id, basename(srcpath(srcs, id)), y; purpose = "plan_f2_capital")
    end
    hist = import_share_history(a, cls, first_y:last_o)
    hpath = srcpath(srcs, f2cfg["hours"]["source"])
    f1cfg = TOML.parsefile(joinpath(repo, "config", "f1.toml"))
    lsc = f2cfg["labor_supply"]
    Hrows = labor_supply_by_origin(read_csv_dicts(joinpath(f0plan, "labor_supply_H.csv")), origins, lsc["horizons"], lsc["first_year"], f1cfg["rules"])
    l04 = cards[f2cfg["l04_diagnostic"]["card"]]
    l04["approvazione"]["approvata"] === true || error("card L-04 not approved: F2 stopped")
    l04cells = Dict{Int,Vector{Tuple{String,String}}}()
    for c in l04["celle"]; push!(get!(l04cells, c["origine"], Tuple{String,String}[]), (c["riga"], c["colonna"])); end
    l04rows = Vector{Vector{Any}}()
    cfgio = Dict("io" => Dict("use_detail" => IO_DETAIL["use"], "use_summary" => IO_SUMMARY["use"]))

    vrows = Vector{Vector{Any}}(); mxrows = Vector{Vector{Any}}(); p2rows = Vector{Vector{Any}}(); sprows = Vector{Vector{Any}}()
    caprows = Vector{Vector{Any}}(); pairrows = Vector{Vector{Any}}(); mrows_all = Vector{Vector{Any}}(); pirows = Vector{Vector{Any}}()
    hrows_all = Vector{Vector{Any}}(); regrows = Vector{Vector{Any}}(); diagrows = Vector{Vector{Any}}(); improws = Vector{Vector{Any}}()
    brows = Vector{Vector{Any}}(); trows = Vector{Vector{Any}}(); refrows = Vector{Vector{Any}}(); fisrows = Vector{Vector{Any}}()
    provrows = Vector{Vector{Any}}(); balrows = Vector{Vector{Any}}(); summ = Dict{Int,Dict{String,Any}}()
    for tau in origins
        bench = maximum(b for b in oc["benchmark"] if b <= tau)
        T, plog, slog, _ = summary_s32_tables(a, cls, d2s, tau, bench, imp_rule_rows)
        append!(p2rows, plog); append!(sprows, slog)
        tech = technology(T, cls, f2cfg)
        idx = Dict(g => i for (i, g) in enumerate(G))

        # Capacity, kappa_0 and the paired d (L-03 raccordo on the Use Summary output of tau).
        xpub = Dict(j => parse(Float64, pub[(tau, "industry_output_x", j)]["value_million_usd"]) for j in jstar)
        capb, crows = capacity_origin(cls, f2cfg, g17cfg, cap, util, fa, xpub, tau)
        append!(caprows, crows)
        for j in jstar
            b = capb[j]
            dc = b["d"] * kc["dF_central_factor"]
            for (variant, dF, phi, rho) in (("central", dc, kc["phi_central"], 0.0),
                                            ("dF_half", b["d"] * kc["dF_variant_factor"], kc["phi_central"], 0.0),
                                            ("phi025", dc, kc["phi_variant"], 0.0),
                                            ("reactivation", dc, kc["phi_central"], kc["reactivation_rho_years"]))
                push!(pairrows, Any[tau, j, variant, b["kappa0"], b["d"], dF, phi, rho,
                                    0 <= b["d"] < 1 && 0 <= dF < 1 ? "in_dominio" : "FUORI_DOMINIO"])
            end
        end
        outd = [j for j in jstar if !(0 <= capb[j]["d"] < 1)]
        isempty(outd) || error("origin $tau: d out of domain for $(join(outd, ", ")) - card P3 required, F2 stopped")

        m, mrows, pi_, prow, cE, cS = maintenance_and_investment(T, tech, cls, f2cfg, capb)
        for r in mrows; push!(mrows_all, vcat(Any[tau], r)); end
        for r in prow; push!(pirows, vcat(Any[tau], r)); end
        f_exo, reg, sE, sS = exogenous_demand(T, tech, cls, f2cfg, capb)
        for r in reg; push!(regrows, vcat(Any[tau], Any[r[1], r[2], r[3], replace(r[4], "_2017" => "_$(tau)")], r[5:end])); end
        L, diag = closure_matrix(tech)
        for k in sort(collect(keys(diag))); push!(diagrows, Any[tau, k, diag[k]]); end
        push!(diagrows, Any[tau, "share_J_star_of_F02E", sE]); push!(diagrows, Any[tau, "share_J_star_of_F02S", sS])

        # Labor intensity (L10-L11 of S32-PP1 with the year of the origin).
        hc = deepcopy(f2cfg); hc["hours"]["year"] = tau
        comp_bmr = detail_compensation(a, cls, cfgio, d2s, bench, "23")
        comp_re = summary_compensation(a, cfgio, tau, ["HS", "ORE"])
        hours, hrows, hsens = hours_by_group(hpath, hc, comp_bmr, comp_re, Dict(g => tech.x[idx[g]] for g in G), G)
        for r in hrows
            note = r[1] == "BMR" ? "L11 centrale: quota dei redditi da lavoro dipendente 230301 nella Use Detail $(bench) ($(round(comp_bmr["BMR"] / (comp_bmr["BMR"] + comp_bmr["CONR"]); digits = 4)))" : r[5]
            push!(hrows_all, Any[tau, r[1], r[2], r[3], r[4], "centrale", note])
        end
        push!(hrows_all, Any[tau, hsens[1], hsens[2], hsens[3], hsens[4], "sensibilita_L11", hsens[5]])
        ell = Dict(r[1] => r[4] for r in hrows)

        # Imports: B_est (L13 on the LP basis) and s_bar* (max 1997-tau and share of tau).
        Best = sum(tech.imports)
        sb = sbar_at(cls, hist, tau)
        sstar = Dict(g => max(sb[g][1], tech.s_imp[idx[g]]) for g in G)
        for g in G
            i = idx[g]; sup = tech.q[i] + tech.imports[i]
            push!(improws, Any[tau, g, tech.imports[i], tech.q[i], tech.s_imp[i], sb[g][1], sb[g][2], sstar[g],
                               sstar[g] == tech.s_imp[i] && tech.s_imp[i] > sb[g][1] ? "quota_di_tau" : "massimo_storico", sup, sstar[g] * sup])
        end
        exp_s32 = sum(T.final["F040"])
        push!(brows, Any[tau, "B_est_sum_m_p", Best]); push!(brows, Any[tau, "exports_S32_F040", exp_s32])
        push!(brows, Any[tau, "deficit_on_LP_basis", Best - exp_s32]); push!(brows, Any[tau, "imports_minus_F050_import_matrix", -sum(T.final_imp["F050"])])
        push!(brows, Any[tau, "check_sum_m_minus_minus_F050", Best + sum(T.final_imp["F050"])])

        # Fisher conversion factors (L-01): C at prices of tau = C at prices of tau-1 x factor (tau-1 -> tau).
        if tau > first(origins)
            for r in fis
                parse(Int, r["to_year"]) == tau || continue
                push!(fisrows, Any[tau, r["s32"], r["from_year"], r["to_year"], r["summary_codes"], r["fisher"], r["laspeyres"], r["paasche"], "L-01_approvata"])
            end
        end

        # Terminal parts (T1-T5) by window and the fixed references of L3 and L4.
        xexo, Gk, xcons, _, _ = terminal_parts(tech, L, f_exo, m, pi_, capb, cls, G, fc, tau, windows)
        haskey(l04cells, tau) && append!(l04rows, l04_diagnostic(tech, f_exo, m, pi_, capb, cls, G, fc, tau, windows, l04cells[tau]))
        for g in G
            i = idx[g]
            push!(trows, Any[tau, "x_exo", "", "", "", g, xexo[i], xexo[i] >= 0 ? "non_negativo" : "NEGATIVO"])
            for k in jstar; push!(trows, Any[tau, "G_k", k, "", "", g, Gk[k][i], Gk[k][i] >= 0 ? "non_negativo" : "NEGATIVO"]); end
            for w in windows
                push!(trows, Any[tau, "x_cons", "", w, tau + w + 1, g, xcons[w][i], xcons[w][i] >= 0 ? "non_negativo" : "NEGATIVO"])
            end
            if tau == first(origins)
                xf = xexo[i] + sum(Gk[k][i] * capb[k]["C2018"] for k in jstar)
                push!(trows, Any[tau, "x_fix_C_dicembre_$(tau)", "", "", "", g, xf, xf >= 0 ? "non_negativo" : "NEGATIVO"])
            end
        end
        push!(refrows, Any[tau, "importazioni_totale", "totale", Best, "B_est", "fisso"])
        for g in G
            r = sstar[g] * (tech.q[idx[g]] + tech.imports[idx[g]])
            push!(refrows, Any[tau, "importazioni_prodotto", g, r, "s_bar*_p x (q_p + m_p) dell'anno $(tau)", r > 0 ? "fisso" : "riferimento_nullo_fuori_da_L3_L4"])
        end
        for j in jstar
            ub = capb[j]["ubar"]
            if tau == first(origins)
                push!(refrows, Any[tau, "capacita_anno", j, ub * capb[j]["C2018"], "u_bar_j x C_j di dicembre $(tau) (raccordo L-03)", "fisso"])
            else
                push!(refrows, Any[tau, "capacita_anno", j, missing, "u_bar_j ($(ub)) x C_j lasciata dal piano dell'origine $(tau - 1), convertita con Fisher", "in_esecuzione_catena"])
            end
            push!(refrows, Any[tau, "capacita_lasciata", j, missing, "x_fix_j(T+1) + lambda* x_cons_j(T+1) (parti T1-T5 in terminal_parts_by_origin.csv)", "in_esecuzione_dopo_L1"])
        end

        # Vectors and matrices of the origin.
        for g in G
            i = idx[g]; act = cls.capacity_active[g]
            push!(vrows, Any[tau, g, tech.x[i], tech.q[i], tech.imports[i], tech.s_imp[i], f_exo[i], ell[g], act ? capb[g]["ubar"] : missing,
                             sstar[g], act])
        end
        for (name, M) in (("B", tech.B), ("Bd", tech.Bd), ("B_obs", tech.B_obs), ("D", tech.D), ("L", L)), r in 1:n, c in 1:n
            push!(mxrows, Any[tau, name, G[r], G[c], M[r, c]])
        end

        # Provenance of each parameter at this origin.
        io = src_tag(srcs, ["BEA_IO_MUI_ZIP"])
        push!(provrows, Any[tau, "B, B^d, D, quote d'importazione s", "tavole Summary $(tau) con P2 (a, b), P2-c lettura 1; suddivisioni con la Detail $(bench)", io, "$(tau); $(bench)", "milioni di dollari correnti $(tau); coefficienti", "P2, P2-c"])
        push!(provrows, Any[tau, "u_bar", "massimo delle medie annuali G.17 $(first_y)-$(tau)", src_tag(srcs, ["G17_UTILIZATION"]), "$(first_y)-$(tau)", "quota", "F2 S32-PP1"])
        push!(provrows, Any[tau, "C in servizio, C d'apertura", "raccordo L-03: produzione Use Summary $(tau) / media capacita x utilizzo $(tau); dicembre $(tau - 1) e $(tau)", src_tag(srcs, ["G17_CAPACITY", "G17_UTILIZATION", "BEA_IO_MUI_ZIP"]), "$(tau - 1)-$(tau)", "milioni di dollari $(tau)", "L-03"])
        push!(provrows, Any[tau, "kappa0, d, d^F", "kappa0 = K E+S fine $(tau) / C d'apertura; d appaiato sulla transizione di $(tau); d^F = d (centrale), d/2 (variante)", src_tag(srcs, fa_ids), "$(tau)", "dollari di capitale per dollaro di capacita; quota annua", "F2 S32-PP1; L-02"])
        push!(provrows, Any[tau, "m", "manutenzione acquistata $(tau) (BMR, AVM, EPM, IMM) / C in servizio $(tau)", io, "$(tau)", "per dollaro di capacita", "F2 S32-PP1"])
        push!(provrows, Any[tau, "pi", "composizione F02E/F02S Summary $(tau) pesata con J_E, J_S Fixed Assets $(tau)", src_tag(srcs, ["BEA_IO_MUI_ZIP", "FA_T307E", "FA_T307S"]), "$(tau)", "quota", "F2 S32-PP1"])
        push!(provrows, Any[tau, "l", "ore BLS $(tau) per gruppo; BMR con la quota V00100 della Use Detail $(bench); HSG/ORE con V001 Summary $(tau)", src_tag(srcs, ["BLS_HOURS_DETAILED", "BEA_IO_MUI_ZIP"]), "$(tau); $(bench)", "ore per migliaio di dollari $(tau)", "L10-L11 S32-PP1"])
        push!(provrows, Any[tau, "f^exo", "colonne esogene Summary $(tau), investimento dei settori scoperti, Used e Other con segno", io, "$(tau)", "milioni di dollari $(tau)", "par. 6.2 S32-PP1"])
        push!(provrows, Any[tau, "B_est", "somma delle importazioni dei 32 prodotti nell'anno $(tau) sulla base del LP", io, "$(tau)", "milioni di dollari $(tau)", "L13"])
        push!(provrows, Any[tau, "s_bar*", "max(massimo $(first_y)-$(tau) di m/(q+m) sui totali pubblicati, quota di $(tau))", io, "$(first_y)-$(tau)", "quota", "L13 ricalcolata; P2 (b), (c)"])
        push!(provrows, Any[tau, "x_hat terminale", "chiusura T1-T5: L D (1-s) per f^exo, per m_k + pi_k d_k kappa_k (G_k) e per c_hat(tau+W+1) di R0", "F1: forecasts_R0.csv; F0", "$(tau)", "milioni di dollari $(tau)", "T1-T5 S32-PP1"])
        push!(provrows, Any[tau, "H", "serie L12 $(lsc["first_year"])-$(tau), regola R0 di F1 con i ripieghi (par. 3)", "F0 labor_supply_H.csv; " * src_tag(srcs, ["BLS_CPS_L12"]), "$(lsc["first_year"])-$(tau)", "milioni di ore", "par. 3; L12"])
        tau > first(origins) && push!(provrows, Any[tau, "fattori Fisher della capacita", "da $(tau - 1) a $(tau), indici di prezzo della produzione lorda", src_tag(srcs, ["GDPBI_T18_GO_PRICE", "GDPBI_T15_GO"]), "$(tau - 1)-$(tau)", "rapporto", "L-01"])

        summ[tau] = Dict{String,Any}("bench" => bench, "x" => sum(tech.x), "imports" => Best, "diag" => diag,
                                     "p2" => Dict(k => count(r -> r[4] == k, plog) for k in unique(r[4] for r in plog)),
                                     "splits" => Dict(k => count(r -> r[7] == k, slog) for k in unique(r[7] for r in slog)),
                                     "neg_terminal" => count(r -> r[1] == tau && r[end] == "NEGATIVO", trows), "exp" => exp_s32)
    end

    W("s32_vectors_by_origin.csv", ["origin", "s32", "industry_output_x", "commodity_output_q", "imports_m", "import_share_s", "f_exo",
                                    "labor_intensity_l", "ubar", "sbar_star", "capacity_active"], vrows)
    W("matrices_by_origin.csv", ["origin", "matrix", "row", "col", "value"], mxrows)
    W("p2_log.csv", ["year", "table", "row_or_cell", "rule", "n_cells_or_use_weight", "value"], p2rows)
    W("split_log.csv", ["year", "benchmark", "table", "row", "col", "summary_value", "method", "n_targets"], sprows)
    W("capacity_and_capital_by_origin.csv", CAPO_HEADER, caprows)
    W("kappa_d_pairs_by_origin.csv", ["origin", "s32", "configuration", "kappa0", "d", "dF", "phi", "reactivation_rho_years", "domain"], pairrows)
    W("maintenance_m_by_origin.csv", ["origin", "s32_industry", "maintenance_group", "purchases", "capacity_in_service", "m"], mrows_all)
    W("investment_pi_by_origin.csv", ["origin", "s32_industry", "product", "pi", "share_E", "share_S", "pi_from_E", "pi_from_S", "kind"], pirows)
    W("labor_intensity_by_origin.csv", ["origin", "s32", "hours_million", "industry_output_x", "l_hours_per_thousand_usd", "kind", "note"], hrows_all)
    W("f_exo_register_by_origin.csv", ["origin", "name", "column", "s32", "kind", "value", "imported", "domestic", "sign"], regrows)
    W("closure_diagnostics_by_origin.csv", ["origin", "item", "value"], diagrows)
    W("import_share_history.csv", ["year", "s32_key", "imports_m", "commodity_output_q", "share", "n_rows_zero_P2_b"], hist)
    W("import_caps_by_origin.csv", ["origin", "s32", "imports_m", "commodity_output_q", "share_tau", "sbar", "year_of_sbar", "sbar_star",
                                    "sbar_star_from", "supply_tau", "L3_L4_reference"], improws)
    W("import_budget_B_est_by_origin.csv", ["origin", "item", "million_usd"], brows)
    W("capacity_price_factors_by_origin.csv", ["origin", "s32", "from_year", "to_year", "summary_codes", "fisher", "laspeyres", "paasche", "status"], fisrows)
    W("terminal_parts_by_origin.csv", ["origin", "part", "capacity_sector_k", "W", "terminal_year", "s32", "value", "sign"], trows)
    W("L3_L4_references_by_origin.csv", ["origin", "family", "row", "reference", "formula", "status"], refrows)
    W("provenance_by_origin.csv", PROV_HEADER, provrows)
    W("labor_supply_H_by_origin.csv", H_HEADER, Hrows)
    W("L04_diagnostic_xhat.csv", L04_HEADER, l04rows)

    # Negative domestic coefficients (card L-04): reported, not changed.
    negbd = [r for r in mxrows if r[2] == "Bd" && r[5] < 0]

    # Check only (not an input): origin 2017 against the approved F2 of S32-PP1 (Detail 2017), read from its immutable repository.
    chk, pp1files = pp1_check_2017(normpath(joinpath(repo, "..", "s32_pp1")), caprows, hrows_all, mrows_all)
    W("check_origin_2017_vs_S32PP1.csv", ["parameter", "key", "pp2_origin_2017", "pp1_f2", "relative_difference"], chk)

    # Temporal wall: no sheet after the last origin; each origin reads only its years (checked in the tests on provenance).
    rl = [parse(Int, l["sheet"]) for l in READ_LOG if occursin(r"^\d{4}$", l["sheet"])]
    maximum(rl) <= last_o || error("temporal wall: sheet $(maximum(rl)) read in F2")
    W("read_log.csv", ["source", "entry", "sheet", "purpose"], [Any[l["source"], l["entry"], l["sheet"], l["purpose"]] for l in READ_LOG])
    R = Dict{String,Any}("started_utc" => string(started), "finished_utc" => string(now(UTC)), "sources" => srcs, "prov" => prov,
                         "max_read" => maximum(rl), "summ" => summ, "caprows" => caprows, "improws" => improws, "brows" => brows,
                         "fisrows" => fisrows, "trows" => trows, "hrows" => hrows_all, "diagrows" => diagrows, "p2rows" => p2rows,
                         "sprows" => sprows, "refrows" => refrows, "f0_manifest" => m0, "f1_manifest" => m1,
                         "chk" => chk, "pp1files" => pp1files, "negbd" => negbd, "Hrows" => Hrows, "l04rows" => l04rows, "l04" => l04, "regrows" => regrows, "vrows" => vrows, "pairrows" => pairrows)
    write_receipt_f2(repo, f2cfg, R)
    return R
end

"""
Origin 2017 against the approved F2 of S32-PP1 (files at commit b1260fb, read with git show): u_bar, kappa0, d, opening
capacity, l (central rows) and m.
"""
function pp1_check_2017(pp1repo, caprows, hrows, mrows)
    files = ["capacity_and_capital.csv", "kappa_d_pairs.csv", "labor_intensity.csv", "maintenance_m.csv"]
    shas = Tuple{String,String}[]
    function rd(f)
        txt = read(`git -C $pp1repo show b1260fb:data/derived/f2/$f`, String)
        push!(shas, ("s32_pp1@b1260fb:data/derived/f2/$f", bytes2hex(sha256(txt))))
        tmp = tempname() * ".csv"; write(tmp, txt); rows = read_csv_dicts(tmp); rm(tmp); return rows
    end
    cap = Dict(r["s32"] => r for r in rd(files[1]))
    kd = Dict(r["s32"] => r for r in rd(files[2]) if parse(Float64, r["kappa_factor"]) == 1.0)
    li = Dict{String,Dict{String,String}}(); for r in rd(files[3]); haskey(li, r["s32"]) || (li[r["s32"]] = r); end
    mm = Dict((r["s32_industry"], r["maintenance_group"]) => r for r in rd(files[4]))
    num(x) = parse(Float64, x); rel(a, b) = b == 0 ? (a == 0 ? 0.0 : Inf) : a / b - 1
    out = Vector{Vector{Any}}()
    for r in caprows
        r[1] == 2017 || continue
        j = r[2]
        for (name, v, ref) in (("ubar", r[5], num(cap[j]["ubar"])), ("C_opening", r[8], num(cap[j]["C_opening_2018"])),
                               ("kappa0", r[14], num(kd[j]["kappa"])), ("d", r[15], num(kd[j]["d"])))
            push!(out, Any[name, j, v, ref, rel(v, ref)])
        end
    end
    for r in hrows
        (r[1] == 2017 && r[6] == "centrale") || continue
        push!(out, Any["hours", r[2], r[3], num(li[r[2]]["hours_million_2017"]), rel(r[3], num(li[r[2]]["hours_million_2017"]))])
        push!(out, Any["l", r[2], r[5], num(li[r[2]]["l_thousand_hours_per_million_usd"]), rel(r[5], num(li[r[2]]["l_thousand_hours_per_million_usd"]))])
    end
    for r in mrows
        r[1] == 2017 || continue
        ref = num(mm[(r[2], r[3])]["m"]); push!(out, Any["m", "$(r[2])|$(r[3])", r[6], ref, rel(r[6], ref)])
    end
    return out, shas
end
