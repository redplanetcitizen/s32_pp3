# Phase F2 of contract S32-PP3 (par. 3, 4.1, 6, 7, 9; interpretive note n. 1, par. 3): parameters by origin. No optimization.
# J° (the 21 groups without capacity in PP2): opening capacity 2014, reference capacity, (kappa, d) by variant, pi, Fisher
# factors; terminal parts T1-T5 extended to J° and to the f^exo sets of the F1; the pilot (split of UTL, s_bar, l, EIA prices,
# proposal of card E1); domain checks (note n. 1, par. 3). J* keeps the parameters of the F2 of S32-PP2, reused and verified.
# Readings decided by the committente (21/10/2026): (1) Fisher of child groups with the parent's index, weight = output
# assigned to the child by the split rule of the F2 of PP2; (2) f^exo at horizon W+1 in the terminal, C0 constant; (3) split of
# UTL cell by cell with the Detail 2017 shares, fallback to the code's row or column total when the Detail cells are empty.

const PP3F2_CARDS = Vector{Vector{Any}}()

num0(s) = s == "" ? missing : parse(Float64, s)

# u-dependent parameters of the 20 groups of J° (UTL excluded), shared by the F2 of S32-PP3 and by the line S32-PP3-U (par. 2, 3).
"""u of the 20 groups of J° for the share s of the capacity margin of the total industry: u = 1 - s (1 - u_G17). s = 0: u = 1 (C2)."""
u_share(s::Real, uG17::Real) = 1 - s * (1 - uG17)
"""Reference capacity C^rif_{tau+1} = (x/u) Kq(end tau)/Kq(end tau-1) and capacity in service x/u (F2 of PP3, step 1-3)."""
j0_capacity(x, u, kq) = (Crif = (x / u) * kq, Cserv = x / u)
"""(kappa, d) of the pairs of the F2 of PP2: kappa = K_ES(end tau) / C^rif; d = 1 - (C^rif - J/kappa) / C_serv."""
kappa_d_pair(K, J, Crif, Cserv) = (kap = K / Crif; (kap, 1 - (Crif - J / kap) / Cserv))
"""Terminal part G_k of a private group k of J°: L D (1 - s) pi_k d_k kappa_k (m_k = 0, maintenance in B; F2 of PP3, step 7)."""
gk_j0(L, D, s, pik, kap, d) = L * D * ((1 .- s) .* (pik .* (d * kap)))

"""Fisher price factor t -> t+1 over components (index P, weight w) with Laspeyres and Paasche, as capacity_price_factors of PP2."""
function fisher_components(comps, t)
    any(c -> any(ismissing, (c.P[t], c.P[t + 1], c.w[t], c.w[t + 1])), comps) && return (missing, missing, missing)
    las = sum(c.w[t] * c.P[t + 1] / c.P[t] for c in comps) / sum(c.w[t] for c in comps)
    paa = sum(c.w[t + 1] for c in comps) / sum(c.w[t + 1] * c.P[t] / c.P[t + 1] for c in comps)
    return (las, paa, sqrt(las * paa))
end

"""Output of the industry row of a split parent assigned to each child by the split rule of the F2 of PP2 (Make, year y)."""
function assigned_output(a, cls, d2s, y, bench, imp_rule_rows, p)
    sh = Dict(t => io_sheet(a, IO_SUMMARY[t], string(y); purpose = "pp3_f2_fisher_weights") for t in ("use", "make"))
    _, uh = line_checks(sh["use"], "use", y)
    vals, _ = resolve_summary(sh["make"], "make", y, sh["use"], uh, imp_rule_rows)
    blocks, bad, rowm, colm = detail_blocks(a, cls, d2s, "make", bench)
    out = Dict(g => 0.0 for g in split_groups(cls, p))
    for ((r, c), v) in vals
        (r == p && v != 0) || continue
        w, _ = split_weights(cls, p, c, "make", blocks, bad, rowm, colm)
        for ((rk, _), wt) in w; out[rk] += v * wt; end
    end
    return out
end

"""
Shares of the split of UTL (Summary code 22) into ELE and UTR, cell by cell (decision 3 of the committente): product rows with
the share of the children in the Detail column(s) of the user, industry columns with the share of the children in the Detail
row(s) of the input, the 22 x 22 cell with the 2 x 2 Detail block; fallback to the share of the code's row or column total when
the corresponding Detail cells are empty (zero).
"""
function pilot_split_shares(X, kids, spar)
    # X: Dict((row, col) => value) of a Detail table restricted to the rows and columns of the children; kids: Dict(code => child)
    rows = Set(r for (r, _) in keys(X)); cols = Set(c for (_, c) in keys(X))
    kcodes = collect(keys(kids)); children = sort(unique(values(kids)))
    xv(r, c) = get(X, (r, c), 0.0)
    out = Vector{Vector{Any}}()
    # totals of the code, for the fallback
    rowtot = Dict(ch => sum(xv(r, c) for r in kcodes if kids[r] == ch for c in cols if !(c in kcodes)) for ch in children)
    coltot = Dict(ch => sum(xv(r, c) for c in kcodes if kids[c] == ch for r in rows if !(r in kcodes)) for ch in children)
    share(d, ch) = (t = sum(values(d)); t == 0 ? missing : d[ch] / t)
    # product rows of 22, by Summary column of the user (not 22)
    for C in sort(unique(spar(c) for c in cols if !(c in kcodes)))
        dets = [c for c in cols if !(c in kcodes) && spar(c) == C]
        v = Dict(ch => sum(xv(r, c) for r in kcodes if kids[r] == ch for c in dets) for ch in children)
        if sum(values(v)) == 0
            for ch in children; push!(out, Any["riga_22", C, ch, C, share(rowtot, ch), "ripiego_totale_di_riga_del_codice", length(dets)]); end
        else
            for ch in children; push!(out, Any["riga_22", C, ch, C, share(v, ch), "celle_detail", length(dets)]); end
        end
    end
    # industry columns of 22, by Summary row of the input (not 22)
    for R in sort(unique(spar(r) for r in rows if !(r in kcodes)))
        dets = [r for r in rows if !(r in kcodes) && spar(r) == R]
        v = Dict(ch => sum(xv(r, c) for c in kcodes if kids[c] == ch for r in dets) for ch in children)
        if sum(values(v)) == 0
            for ch in children; push!(out, Any["colonna_22", R, R, ch, share(coltot, ch), "ripiego_totale_di_colonna_del_codice", length(dets)]); end
        else
            for ch in children; push!(out, Any["colonna_22", R, R, ch, share(v, ch), "celle_detail", length(dets)]); end
        end
    end
    # the 22 x 22 cell
    if any(c -> c in cols, kcodes)
        b = Dict((i, j) => sum(xv(r, c) for r in kcodes if kids[r] == i for c in kcodes if kids[c] == j) for i in children for j in children)
        tot = sum(values(b))
        if tot == 0
            for i in children, j in children
                push!(out, Any["blocco_22x22", "22", i, j, share(rowtot, i) * share(coltot, j), "ripiego_totali_di_riga_e_colonna", 1])
            end
        else
            for i in children, j in children; push!(out, Any["blocco_22x22", "22", i, j, b[(i, j)] / tot, "celle_detail", length(kcodes)^2]); end
        end
    end
    return out
end
const PILOT_SHARE_HEADER = ["table", "cut", "summary_other_code", "child_row", "child_col", "share", "method", "n_detail_codes"]

function build_pp3_f2(; repo::AbstractString = REPO_ROOT)
    empty!(PP3F2_CARDS); empty!(READ_LOG)
    started = now(UTC)
    cfg = TOML.parsefile(joinpath(repo, "config", "pp3", "f2.toml"))
    sha256_file(joinpath(repo, "contract", "S32_PP3_Contratto.md")) == cfg["meta"]["contract_sha256"] || error("contract differs: F2 stopped")
    sha256_file(joinpath(repo, "contract", "S32_PP3_nota_interpretativa_01.md")) == cfg["meta"]["note_sha256"] || error("note differs: F2 stopped")
    head, dirty = git_state(repo); isempty(dirty) || error("F2 refused: uncommitted code changes ($(join(dirty, ", ")))")
    verify_outputs(repo, cfg["paths"]["f0_manifest"], "outputs"); verify_outputs(repo, cfg["paths"]["f1_manifest"], "outputs")
    out = joinpath(repo, cfg["paths"]["out"]); rm(out; force = true, recursive = true); mkpath(out)
    WO(f, h, r) = write_csv(joinpath(out, f), h, r)
    checks = Vector{Vector{Any}}(); chk!(name, ok, detail) = (push!(checks, Any[name, ok, detail]); ok)
    card!(id, what, detail) = push!(PP3F2_CARDS, Any[id, what, detail])

    pc = cfg["pp2"]; pp2 = normpath(joinpath(repo, pc["repository"]))
    readchomp(`git -C $pp2 rev-parse HEAD`) == pc["commit"] && isempty(readchomp(`git -C $pp2 status --porcelain`)) ||
        error("s32_pp2 is not at the closing commit or has changes: F2 stopped")
    pp2rows = [begin h1 = sha256_file(joinpath(repo, f)); h2 = bytes2hex(sha256(read(`git -C $pp2 show $(pc["commit"]):$f`))); Any[f, h1, h2, h1 == h2] end for f in pc["files"]]
    chk!("input di S32-PP2 uguali al repository chiuso", all(r -> r[4], pp2rows), "$(count(r -> r[4], pp2rows)) file su $(length(pp2rows))") ||
        error("S32-PP2 inputs differ: F2 stopped")
    cfg0 = TOML.parsefile(joinpath(repo, "config", "f0.toml")); f2cfg = TOML.parsefile(joinpath(repo, "config", "f2.toml"))
    srcs = verify_sources(cfg0, TOML.parsefile(joinpath(repo, "config", "sources.toml")))
    only(x for x in srcs if x["id"] == "BEA_IO_MUI_ZIP")["status"] == "verified" || error("BEA_IO_MUI_ZIP not verified: F2 stopped")
    cls = load_classification(joinpath(repo, "config", "s32_classification.toml"))
    G = cls.groups; n = length(G); idx = Dict(g => i for (i, g) in enumerate(G))
    jstar = [g for g in G if cls.capacity_active[g]]; j0 = [g for g in G if !cls.capacity_active[g]]
    utl = cfg["groups"]["utl"]; exo = cfg["groups"]["exogenous_investment"]; j20 = [g for g in j0 if g != utl]; jpriv = [g for g in j0 if !(g in exo)]
    origins = cfg["years"]["origins"]; V = cfg["variants"]["names"]; Ws = cfg["years"]["windows"]
    rd(rel) = read_csv_dicts(joinpath(repo, rel))
    v2 = Dict((parse(Int, r["origin"]), r["s32"]) => r for r in rd("data/plan/f2/s32_vectors_by_origin.csv"))
    pub = Dict((parse(Int, r["year"]), r["item"], r["s32"]) => r for r in rd("data/plan/f0/published_totals.csv"))
    fa = Dict((r["s32"], r["asset_type"], parse(Int, r["year"])) => r for r in rd("data/pp3/f0/fixed_assets_s32.csv"))
    fav(g, ty, y, col) = (x = fa[(g, ty, y)][col]; x == "" ? error("FA $g $ty $y $col missing: F2 stopped") : parse(Float64, x))
    g17a = Dict((r["series"], parse(Int, r["year"])) => r for r in rd("data/pp3/f0/g17_annuale.csv"))
    g17m = Dict((r["series"], parse(Int, r["year"]), parse(Int, r["month"])) => r for r in rd("data/pp3/f0/g17_mensile.csv"))
    useries = cfg["variants"]["utilization_series"]; userie = cfg["variants"]["utl_series"]
    svar = Dict(zip(V, Float64.(cfg["variants"]["s"]))); length(svar) == length(V) || error("variants: one s per name required")
    u_of(v, y) = u_share(svar[v], parse(Float64, g17a[(useries, y)]["utilization_percent_mean"]) / 100)
    xg(g, y) = parse(Float64, v2[(y, g)]["industry_output_x"])
    kqr(g, y) = fav(g, "ES", y, "quantity_index_2013_100") / fav(g, "ES", y - 1, "quantity_index_2013_100")

    # 1-3. Capacities of J°: opening 2014 (C = x x Kq ratio / u), reference C^rif_{tau+1} and in-service x/u; UTL with G.17.
    caprows = Vector{Vector{Any}}(); utlrows = Vector{Vector{Any}}(); Cap = Dict{Tuple{Int,String,String},NamedTuple}()
    for tau in origins
        # UTL: rule of the F2 of PP2 on G2211A2 (capacity_origin): scale = x / mean(cap x util / 100); C(tau+1) = scale x cap Dec tau.
        cap(y, m) = parse(Float64, g17m[(userie, y, m)]["capacity_index"]); ut(y, m) = parse(Float64, g17m[(userie, y, m)]["utilization_percent"])
        ub = Dict(y => sum(ut(y, m) for m in 1:12) / 12 / 100 for y in cfg["years"]["g17_first"]:tau)
        ubar = maximum(values(ub)); peak = minimum(y for (y, x) in ub if x == ubar)
        I = sum(cap(tau, m) * ut(tau, m) / 100 for m in 1:12) / 12
        xu = parse(Float64, pub[(tau, "industry_output_x", utl)]["value_million_usd"]); sc = xu / I
        Co = sc * cap(tau, 12); Cs = sc * cap(tau - 1, 12)
        push!(utlrows, Any[tau, xu, I, sc, cap(tau, 12), cap(tau - 1, 12), Co, Cs, ubar, peak])
        for v in V
            Cap[(tau, v, utl)] = (Crif = Co, Cserv = Cs, u = missing, kq = missing, x = xu)
            for g in j20
                u = u_of(v, tau); x = xg(g, tau); k = kqr(g, tau); cc = j0_capacity(x, u, k)
                Cap[(tau, v, g)] = (Crif = cc.Crif, Cserv = cc.Cserv, u = u, kq = k, x = x)
            end
            for g in vcat(j20, [utl])
                c = Cap[(tau, v, g)]
                push!(caprows, Any[tau, v, g, c.x, c.u, c.kq, c.Crif, c.Cserv, tau == cfg["years"]["opening_year"] ? c.Crif : missing,
                                   g == utl ? "regola_F2_PP2_G2211A2" : "x_tau_per_Kq_su_u"])
            end
        end
    end
    WO("capacita_J0.csv", ["origin", "variant", "s32", "x_tau_million", "u_tau", "Kq_ratio_end_tau_over_end_tau_minus_1", "C_reference_tau_plus_1",
                           "C_in_service_tau", "C_opening_end_2014", "rule"], caprows)
    WO("utl_g17.csv", ["origin", "x_UTL_million", "output_index_mean", "scale", "capacity_index_december_tau", "capacity_index_december_tau_minus_1",
                       "C_opening_tau_plus_1", "C_in_service_tau", "ubar", "ubar_peak_year"], utlrows)
    # Controls against the preliminary check (same rule, data of S32-PP2 and of the F0).
    prel = normpath(joinpath(repo, "..", "s32_pp3_preliminari"))
    pu = read_csv_dicts(joinpath(prel, "data", "passo1", "g17_UTL.csv"))
    du = maximum(max(abs(only(r[7] for r in utlrows if r[1] == parse(Int, x["origin"])) - parse(Float64, x["C_opening_tau_plus_1"])) / parse(Float64, x["C_opening_tau_plus_1"]),
                     abs(only(r[9] for r in utlrows if r[1] == parse(Int, x["origin"])) - parse(Float64, x["ubar"]))) for x in pu)
    chk!("UTL: capacita d'apertura e u_bar uguali alla verifica preliminare", du <= 1e-12, "scarto relativo massimo $(du)")
    pcap = read_csv_dicts(joinpath(prel, "data", "passo2_3", "capacita_e_lambda_max.csv"))
    dp = 0.0; npc = 0
    for x in pcap
        g = x["s32"]; g in j20 || continue
        tau = parse(Int, x["origin"]); haskey(Cap, (tau, "prudente", g)) || continue
        for (v, col) in (("prudente", "C_prudente"), ("ampia", "C_ampia"))
            x[col] == "" && continue
            npc += 1; dp = max(dp, abs(Cap[(tau, v, g)].Crif - parse(Float64, x[col])) / parse(Float64, x[col]))
        end
    end
    chk!("20 gruppi: capacita di riferimento uguali alla verifica preliminare (prudente e ampia)", npc > 0 && dp <= 1e-9, "$(npc) confronti, scarto relativo massimo $(dp)")

    # 4. (kappa, d) by origin and variant: pairs of the F2 of PP2 (kappa = K_ES(end tau) / C(tau+1); d = 1 - (C(tau+1) - J/kappa) / C_serv).
    kdrows = Vector{Vector{Any}}(); KD = Dict{Tuple{Int,String,String},Tuple{Float64,Float64}}()
    for tau in origins, v in V, g in j0
        K = fav(g, "ES", tau, "net_stock_current_cost_million"); J = fav(g, "ES", tau, "investment_million"); c = Cap[(tau, v, g)]
        kap, d = kappa_d_pair(K, J, c.Crif, c.Cserv)
        KD[(tau, v, g)] = (kap, d)
        dom_ok = isfinite(kap) && kap > 0 && 0 <= d < 1
        dom_ok || card!("P3", "(kappa, d) di $g, origine $tau, variante $v", "kappa = $(kap), d = $(d): fuori dominio (nota n. 1, par. 3)")
        push!(kdrows, Any[tau, v, g, K, J, c.Crif, c.Cserv, kap, d, kap * d, dom_ok ? "in_dominio" : "FUORI_DOMINIO_scheda_P3",
                          g in exo ? "stock_" * (g == "GOV" ? "tavole_7.x" : "tavole_5.x") : g == utl ? "riferimento_G17" : "riferimento_x_su_u"])
    end
    WO("kappa_d_J0.csv", ["origin", "variant", "s32", "K_ES_end_tau_million", "J_ES_tau_million", "C_reference_tau_plus_1", "C_in_service_tau",
                          "kappa", "d", "kappa_times_d", "domain", "capital_source"], kdrows)

    # 5. pi of the private groups of J°: composition of F02E and F02S (Summary tables of tau with P2 and the split, as PP2) with the
    #    E and S shares of the industry's investment (Fixed Assets of the F0).
    a = IOArchive("BEA_IO_MUI_ZIP", srcpath(srcs, "BEA_IO_MUI_ZIP")); d2s, _ = detail_to_summary(a, IO_DETAIL["use"])
    imp_rule_rows = Set((r["year"], r["code"]) for r in f2cfg["p2c"]["rows"]); bench_all = f2cfg["origins"]["benchmark"]
    benchof(y) = maximum(b for b in bench_all if b <= y)
    pirows = Vector{Vector{Any}}(); PI = Dict{Tuple{Int,String},Vector{Float64}}(); dpi_pp2 = 0.0
    pp2pi = Dict((parse(Int, r["origin"]), r["s32_industry"], r["product"]) => parse(Float64, r["pi"]) for r in rd("data/plan/f2/investment_pi_by_origin.csv"))
    capcap = Dict((parse(Int, r["origin"]), r["s32"]) => r for r in rd("data/plan/f2/capacity_and_capital_by_origin.csv"))
    for tau in origins
        T, _, _, _ = summary_s32_tables(a, cls, d2s, tau, benchof(tau), imp_rule_rows)
        fe = T.final[f2cfg["investment"]["equipment_column"]]; fs = T.final[f2cfg["investment"]["structures_column"]]
        cE = fe ./ sum(fe); cS = fs ./ sum(fs)
        piv(JE, JS) = (JE .* cE .+ JS .* cS) ./ (JE + JS)
        for j in jstar      # control: the method reproduces the pi of PP2 for J* with its J_E and J_S
            p = piv(parse(Float64, capcap[(tau, j)]["J_E"]), parse(Float64, capcap[(tau, j)]["J_S"]))
            for (i, g) in enumerate(G); p[i] == 0 && continue; dpi_pp2 = max(dpi_pp2, abs(p[i] - pp2pi[(tau, j, g)])); end
        end
        for j in jpriv
            JE = fav(j, "E", tau, "investment_million"); JS = fav(j, "S", tau, "investment_million")
            p = piv(JE, JS); PI[(tau, j)] = p
            ok = all(>=(0), p) && abs(sum(p) - 1) <= cfg["domain"]["pi_sum_tolerance"]
            ok || card!("P3", "pi di $j, origine $tau", "componenti negative o somma $(sum(p)) diversa da 1 oltre 1e-9")
            for (i, g) in enumerate(G)
                p[i] == 0 && continue
                push!(pirows, Any[tau, j, g, p[i], JE / (JE + JS), JS / (JE + JS), JE * cE[i] / (JE + JS), JS * cS[i] / (JE + JS),
                                  g in ("WHL", "RET", "TRN") ? "margine_separato" : "prodotto"])
            end
        end
    end
    WO("pi_J0.csv", ["origin", "s32_industry", "product", "pi", "share_E", "share_S", "pi_from_E", "pi_from_S", "kind"], pirows)
    chk!("pi: il metodo riproduce il pi della F2 di PP2 per J*", dpi_pp2 <= 1e-12, "scarto massimo $(dpi_pp2)")

    # 6. Fisher price factors of J° (tau-1 -> tau): GO price index of the Summary codes with GO weights (PP2); a child of a split code
    #    uses the parent's index with the output assigned to it by the split rule of the F2 of PP2 (decision 1).
    gor = rd("data/plan/f0/go_price_index_summary.csv")
    Pq = Dict((r["summary_code"], parse(Int, r["year"])) => num0(r["price_index_2017_100"]) for r in gor)
    GOq = Dict((r["summary_code"], parse(Int, r["year"])) => num0(r["gross_output_million"]) for r in gor)
    fyears = (minimum(origins)):(maximum(origins))
    assigned = Dict{Tuple{String,Int},Dict{String,Float64}}()
    for p in keys(cls.split_detail), y in fyears; assigned[(p, y)] = assigned_output(a, cls, d2s, y, benchof(y), imp_rule_rows, p); end
    function comps_of(g)
        cs = NamedTuple[]
        for c in sort([s for (s, x) in cls.summary_group if x == g])
            push!(cs, (code = c, P = Dict(y => get(Pq, (c, y), missing) for y in fyears), w = Dict(y => get(GOq, (c, y), missing) for y in fyears), how = "codice_intero"))
        end
        for p in sort([p for p in keys(cls.split_detail) if g in split_groups(cls, p)])
            push!(cs, (code = p, P = Dict(y => get(Pq, (p, y), missing) for y in fyears), w = Dict(y => assigned[(p, y)][g] for y in fyears), how = "padre_con_produzione_assegnata"))
        end
        return cs
    end
    fisrows = Vector{Vector{Any}}(); dfis = 0.0
    pp2fis = Dict((parse(Int, r["origin"]), r["s32"]) => parse(Float64, r["fisher"]) for r in rd("data/plan/f2/capacity_price_factors_by_origin.csv"))
    for tau in origins[2:end]
        t = tau - 1
        for j in jstar; dfis = max(dfis, abs(fisher_components(comps_of(j), t)[3] - pp2fis[(tau, j)])); end
        for g in j0
            cs = comps_of(g); l, pa, f = fisher_components(cs, t)
            ok = !ismissing(f) && f > 0
            ok || card!("P3", "fattore di Fisher di $g, $t-$tau", "indice o peso mancante, o fattore non positivo")
            push!(fisrows, Any[tau, g, t, tau, join(["$(c.code)($(c.how))" for c in cs], ";"), l, pa, f, ok ? "in_dominio" : "FUORI_DOMINIO_scheda_P3"])
        end
    end
    WO("fisher_J0.csv", ["origin", "s32", "from_year", "to_year", "components", "laspeyres", "paasche", "fisher", "domain"], fisrows)
    WO("produzione_assegnata_figli.csv", ["parent", "year", "s32", "assigned_output_million"],
       [Any[p, y, g, v] for ((p, y), d) in sort(collect(assigned); by = first) for (g, v) in sort(collect(d); by = first)])
    chk!("Fisher: il metodo riproduce i fattori della F2 di PP2 per J*", dfis <= 1e-12, "scarto massimo $(dfis)")

    # Domain of the capacities and of u_bar (note n. 1, par. 3).
    for r in caprows
        (r[7] > 0 && r[8] > 0 && (ismissing(r[9]) || r[9] > 0)) || card!("P3", "capacita di $(r[3]), origine $(r[1]), variante $(r[2])", "capacita non positiva")
    end
    for r in utlrows; 0 < r[9] <= 1 || card!("P3", "u_bar di UTL, origine $(r[1])", "u_bar = $(r[9]) fuori da (0, 1]"); end

    # 7. Terminal parts T1-T5 extended (formula in the receipt): x_exo(set, W) = L D (1 - s) f^exo(set, tau, W + 1); G_k = L D (1 - s)
    #    (m_k + pi_k d_k kappa_k), m_k = 0 for J° (maintenance in B), G_k = 0 for GOV and HSG; x_cons(W) = L D (1 - s) c_hat(tau + W + 1).
    M = Dict{Tuple{Int,String},Matrix{Float64}}()
    for r in rd("data/plan/f2/matrices_by_origin.csv")
        r["matrix"] in ("L", "D") || continue
        A = get!(M, (parse(Int, r["origin"]), r["matrix"]), zeros(n, n)); A[idx[r["row"]], idx[r["col"]]] = parse(Float64, r["value"])
    end
    fc = rd("data/plan/f1/forecasts_R0.csv")
    fx = Dict(s => rd("data/pp3/f1/fexo_$(f).csv") for (s, f) in (("C0", "C0"), ("C1", "C1"), ("C2", "C2_C3"), ("C3", "C2_C3")))
    fxcol = Dict("C0" => "f_exo_million", "C1" => "f_exo_million_origin_prices", "C2" => "f_exo_million_origin_prices", "C3" => "f_exo_million_origin_prices")
    fexo_vec(s, tau, h) = (v = zeros(n); for r in fx[s]; (r["origin"] == string(tau) && r["horizon"] == string(h)) && (v[idx[r["s32"]]] += parse(Float64, r[fxcol[s]])); end; v)
    mm = Dict{Tuple{Int,String},Vector{Float64}}()
    for r in rd("data/plan/f2/maintenance_m_by_origin.csv")
        v = get!(mm, (parse(Int, r["origin"]), r["s32_industry"]), zeros(n)); v[idx[r["maintenance_group"]]] += parse(Float64, r["m"])
    end
    kdp = Dict((parse(Int, r["origin"]), r["s32"]) => r for r in rd("data/plan/f2/kappa_d_pairs_by_origin.csv") if r["configuration"] == "central")
    pistar = Dict{Tuple{Int,String},Vector{Float64}}()
    for ((tau, j, g), p) in pp2pi; v = get!(pistar, (tau, j), zeros(n)); v[idx[g]] = p; end
    tp2 = rd("data/plan/f2/terminal_parts_by_origin.csv")
    tpv(tau, part, k, W, g) = parse(Float64, only(r["value"] for r in tp2 if r["origin"] == string(tau) && r["part"] == part && r["capacity_sector_k"] == k && r["W"] == W && r["s32"] == g))
    trows = Vector{Vector{Any}}(); dterm = 0.0
    for tau in origins
        L = M[(tau, "L")]; D = M[(tau, "D")]; s = [parse(Float64, v2[(tau, g)]["import_share_s"]) for g in G]
        dom(v) = (1 .- s) .* v; cl(v) = L * D * dom(v)
        Gstar = Dict(k => cl(mm[(tau, k)] .+ pistar[(tau, k)] .* (parse(Float64, kdp[(tau, k)]["d"]) * parse(Float64, kdp[(tau, k)]["kappa0"]))) for k in jstar)
        for k in jstar, g in G; dterm = max(dterm, abs(Gstar[k][idx[g]] - tpv(tau, "G_k", k, "", g)) / max(1.0, abs(tpv(tau, "G_k", k, "", g)))); end
        for W in Ws
            xc = cl([sum((parse(Float64, r["forecast_origin_prices"]) for r in fc if r["origin"] == string(tau) && r["horizon"] == string(W + 1) && r["s32"] == g); init = 0.0) for g in G])
            for g in G; dterm = max(dterm, abs(xc[idx[g]] - tpv(tau, "x_cons", "", string(W), g)) / max(1.0, abs(tpv(tau, "x_cons", "", string(W), g)))); end
            for setname in ("C0", "C1", "C2", "C3")
                xe = cl(fexo_vec(setname, tau, W + 1))
                setname == "C0" && for g in G; dterm = max(dterm, abs(xe[idx[g]] - tpv(tau, "x_exo", "", "", g)) / max(1.0, abs(tpv(tau, "x_exo", "", "", g)))); end
                for g in G
                    push!(trows, Any[tau, setname, W, tau + W + 1, "x_exo", "", g, xe[idx[g]]])
                    push!(trows, Any[tau, setname, W, tau + W + 1, "x_cons", "", g, xc[idx[g]]])
                end
                ks = setname in ("C0", "C1") ? jstar : vcat(jstar, j0)
                v = setname in ("C0", "C1") ? nothing : cfg["variants"]["terminal"][setname]   # variant of the configuration
                for k in ks
                    Gk = k in jstar ? Gstar[k] : k in exo ? zeros(n) : gk_j0(L, D, s, PI[(tau, k)], KD[(tau, v, k)]...)
                    for g in G; push!(trows, Any[tau, setname, W, tau + W + 1, "G_k", k, g, Gk[idx[g]]]); end
                end
            end
        end
    end
    WO("terminale_parti.csv", ["origin", "fexo_set", "W", "terminal_year", "part", "capacity_sector_k", "s32", "value"], trows)
    chk!("terminale: G_k di J*, x_cons e x_exo di C0 ricalcolati uguali alla F2 di PP2", dterm <= 1e-9, "scarto relativo massimo $(dterm)")

    # 8. Pilot (origins 2017 and 2018): split of UTL with the Detail 2017 (decision 3), s_bar, l, EIA prices, proposal of card E1.
    pl = cfg["pilot"]; kids = Dict(vcat([c => "ELE" for c in pl["ele_codes"]], [c => "UTR" for c in pl["utr_codes"]]))
    spar(code) = haskey(cls.special_detail, code) ? cls.special_detail[code] : is_final_use(code) ? summary_final_use(code) : get(d2s, code, code)
    det = rd("data/pp3/f0/detail_2017_utl.csv")
    tabs = Dict(t => Dict{Tuple{String,String},Float64}() for t in ("use", "make", "import"))
    for r in det
        X = tabs[r["table"]]; X[(r["row_code"], r["col_code"])] = r["cell_state"] == "numeric" ? parse(Float64, r["value_million"]) : 0.0   # blank: BEA zero not shown
    end
    # columns of the industries 2211xx in the Detail import matrix: same archived table (not in the F0 cut, read here)
    si = io_sheet(a, IO_DETAIL["import"], string(pl["detail_year"]); purpose = "pp3_f2_pilot_import_columns")
    nimpcol = 0
    for c in keys(kids)
        haskey(si.colindex, c) || error("Detail import $(pl["detail_year"]): column $c missing: F2 stopped")
        for r in si.rowcodes
            k, v, _ = classify_cell(cell(si, r, c)); k in (:dots, :other) && error("Detail import $r $c: cell $k: F2 stopped")
            tabs["import"][(r, c)] = k == :numeric ? v : 0.0; nimpcol += 1
        end
    end
    shares = Vector{Vector{Any}}()
    for t in ("use", "make", "import"), r in pilot_split_shares(tabs[t], kids, spar); push!(shares, vcat(Any[t], r)); end
    WO("pilota_quote_utl.csv", PILOT_SHARE_HEADER, shares)
    # cells (not shares) with the fallback, and those whose Summary value of a pilot origin is nonzero (where the fallback has weight)
    fcells = unique([(r[1], r[2], r[3]) for r in shares if startswith(r[7], "ripiego")]); allcells = unique([(r[1], r[2], r[3]) for r in shares])
    nfall = length(fcells); nzfall = Dict{Int,Int}(); nzrows = Vector{Vector{Any}}()
    for tau in cfg["years"]["pilot_origins"]
        nzfall[tau] = 0
        for (t, cut, other) in fcells
            s = io_sheet(a, IO_SUMMARY[t], string(tau); purpose = "pp3_f2_pilot_fallback_count")
            rr, cc = cut == "riga_22" ? (pl["summary_code"], other) : cut == "colonna_22" ? (other, pl["summary_code"]) : (pl["summary_code"], pl["summary_code"])
            (haskey(s.rowindex, rr) && haskey(s.colindex, cc)) || continue
            k, v, _ = classify_cell(cell(s, rr, cc))
            (k == :numeric && v != 0) && (nzfall[tau] += 1; push!(nzrows, Any[tau, t, cut, rr, cc, v, only(unique(r[7] for r in shares if (r[1], r[2], r[3]) == (t, cut, other)))]))
        end
    end
    WO("pilota_ripieghi_con_peso.csv", ["origin", "table", "cut", "summary_row", "summary_col", "summary_value_million", "method"], nzrows)
    # output, commodity output and imports of the children
    U = tabs["use"]; Mk = tabs["make"]; Im = tabs["import"]
    kc = collect(keys(kids)); sh_(d) = Dict(ch => d[ch] / sum(values(d)) for ch in keys(d))
    xout = sh_(Dict(ch => sum(v for ((r, c), v) in Mk if get(kids, r, "") == ch) for ch in ("ELE", "UTR")))
    qout = sh_(Dict(ch => sum(v for ((r, c), v) in Mk if get(kids, c, "") == ch && !(r in kc)) + sum(v for ((r, c), v) in Mk if get(kids, c, "") == ch && r in kc) for ch in ("ELE", "UTR")))
    mimp = Dict(ch => sum(Im[(r, "F05000")] for r in kc if kids[r] == ch) for ch in ("ELE", "UTR"))
    msh = sum(values(mimp)) == 0 ? Dict(ch => missing for ch in keys(mimp)) : sh_(mimp)
    icap = Dict((parse(Int, r["origin"]), r["s32"]) => r for r in rd("data/plan/f2/import_caps_by_origin.csv"))
    hrs = rd("data/pp3/f0/ore_naics_utl_pilota.csv"); hof(y, codes) = sum(parse(Float64, r["hours_million"]) for r in hrs if parse(Int, r["year"]) == y && r["naics"] in codes)
    li = Dict((parse(Int, r["origin"]), r["s32"]) => r for r in rd("data/plan/f2/labor_intensity_by_origin.csv") if r["kind"] == "centrale")
    prow = Vector{Vector{Any}}(); dh = 0.0
    for tau in cfg["years"]["pilot_origins"]
        xu = xg(utl, tau); q = parse(Float64, icap[(tau, utl)]["commodity_output_q"]); m = parse(Float64, icap[(tau, utl)]["imports_m"])
        sbar = parse(Float64, icap[(tau, utl)]["sbar"])
        dh = max(dh, abs(hof(tau, vcat(pl["ele_naics"], pl["utr_naics"])) - parse(Float64, li[(tau, utl)]["hours_million"])))
        for (ch, codes) in (("ELE", pl["ele_naics"]), ("UTR", pl["utr_naics"]))
            x = xu * xout[ch]; qq = q * qout[ch]; mi = ismissing(msh[ch]) ? missing : m * msh[ch]
            s_tau = ismissing(mi) ? missing : (qq + mi > 0 ? mi / (qq + mi) : 0.0)
            hh = hof(tau, codes)
            push!(prow, Any[tau, ch, x, xout[ch], qq, mi, s_tau, sbar, ismissing(s_tau) ? missing : max(sbar, s_tau), hh, 1000 * hh / x])
        end
    end
    WO("pilota_parametri.csv", ["origin", "s32", "x_million", "output_share_of_UTL", "q_million", "imports_million", "import_share_tau",
                                "sbar_parent_UTL", "sbar_star", "hours_million", "l_hours_per_thousand_usd"], prow)
    chk!("pilota: ore NAICS 2211 + 2212 + 2213 uguali alle ore di UTL della F2 di PP2", dh <= 1e-6, "scarto massimo $(dh) milioni di ore")
    eia = rd("data/pp3/f0/eia_vendite_ricavi_usa.csv")
    erows = [Any[parse(Int, r["year"]), r["sector"], parse(Float64, r["revenue"]) / parse(Float64, r["sales"]), r["sector"] == "TOTAL" ? "p_bar" : "prezzo_di_settore"]
             for r in eia if parse(Int, r["year"]) in cfg["years"]["pilot_origins"]]
    WO("pilota_prezzi_eia.csv", ["year", "sector", "price_billion_usd_per_TWh", "role"], erows)
    # proposal of card E1 (par. 7), group by group, for approval
    ind = vcat(["AGR", "MIN", "BMR", "CONR"], ["MET", "FAB", "MAC", "ELC", "ELT", "MOT", "OTR", "NMM", "CHE", "PLR", "MANR"], ["ELE", "UTR"])
    e1 = Vector{Vector{Any}}()
    for g in vcat([x for x in G if x != utl], ["ELE", "UTR"])
        sec = g in ind ? "INDUSTRIAL" : g == "TRN" ? "TRANSPORTATION" : "COMMERCIAL"
        push!(e1, Any["gruppo_utilizzatore", g, sec, g in ind ? "industriale (par. 7)" : g == "TRN" ? "trasporti (par. 7)" : g == "GOV" ? "commerciale, GOV (par. 7)" : "commerciale, gruppo dei servizi (par. 7)"])
    end
    push!(e1, Any["domanda_finale", "F010 (consumo delle famiglie, c-cappello)", "RESIDENTIAL", "residenziale (par. 7)"])
    for c in ("F06C", "F07C", "F10C"); push!(e1, Any["domanda_finale", "$c (consumo pubblico)", "COMMERCIAL", "proposta: come GOV, gruppo commerciale"]); end
    for c in ("F030", "F040", "F050"); push!(e1, Any["domanda_finale", c, "TOTAL (p_bar)", "par. 7: scorte, esportazioni e importazioni con p_bar"]); end
    push!(e1, Any["domanda_finale", "altre colonne di investimento (F02E, F02S, F02R, F02N, F06-F10 S, E, N)", "TOTAL (p_bar)", "proposta: come la produzione, con p_bar"])
    push!(e1, Any["produzione", "produzione di ELE", "TOTAL (p_bar)", "par. 7"])
    WO("concordanza_E1_proposta.csv", ["kind", "item", "eia_sector", "basis"], e1)

    # Provenance, cards, checks.
    WO("input_PP2.csv", ["path", "sha256_s32_pp3", "sha256_s32_pp2_9505ebf", "equal"], pp2rows)
    WO("schede_aperte.csv", ["card", "object", "detail"], vcat(unique(PP3F2_CARDS), [Any["E1", "concordanza EIA-S32", "proposta in concordanza_E1_proposta.csv, da approvare"]]))
    nP3 = count(r -> r[1] == "P3", PP3F2_CARDS)
    chk!("controlli di dominio eseguiti (nota n. 1, par. 3)", true, "$(nP3) parametri fuori dominio, schede P3 aperte")
    chk!("pilota: celle della Detail 2017 lette", true, "$(length(det)) celle dal pacchetto F0, $(nimpcol) celle delle colonne 2211xx della matrice import; celle con ripiego: $(nfall) su $(length(allcells)); con valore Summary non nullo: $(join(["$(t) $(nzfall[t])" for t in sort(collect(keys(nzfall)))], ", "))")
    WO("controlli.csv", ["check", "passed", "detail"], checks)
    return Dict{String,Any}("started_utc" => string(started), "finished_utc" => string(now(UTC)), "commit" => head, "checks" => checks,
                            "cards" => unique(PP3F2_CARDS), "nfall" => nfall, "ncells" => length(allcells), "nzfall" => nzfall)
end
