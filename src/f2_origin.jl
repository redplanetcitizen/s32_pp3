# Parameters of one origin tau (F2 of S32-PP2), only data up to tau: capacity block (u_bar, opening and in-service capacity,
# kappa_0 and the paired d, d^F), import shares and caps (B_est, s_bar, s_bar*), terminal parts by window, L3-L4 references.
# The approved functions of S32-PP1 (technology, maintenance, investment, exogenous demand, hours, closure) are called
# unchanged on the S32 tables of the origin year.

"""Capacity block of the 11 sectors at origin tau (raccordo L-03, u_bar and the kappa-d pair of S32-PP1 on year tau)."""
function capacity_origin(cls, f2cfg, g17cfg, cap, util, fa, xpub::Dict{String,Float64}, tau)
    kc = f2cfg["capital"]; rows = Vector{Vector{Any}}(); capb = Dict{String,Dict{String,Float64}}()
    stock = [fa[(id, tau)] for id in kc["stock_tables"]]
    dep = [fa[(id, tau)] for id in kc["depreciation_tables"]]
    inv = [fa[(id, tau)] for id in kc["investment_tables"]]
    for mt in g17cfg["match"]
        j = mt["s32"]; code = mt["g17"]
        ub = Dict(y => sum(util[code][y]) / 12 / 100 for y in f2cfg["capacity"]["first_year"]:tau)
        ubar = maximum(values(ub)); peak = minimum(y for (y, v) in ub if v == ubar)
        I = sum(cap[code][tau][m] * util[code][tau][m] / 100 for m in 1:12) / 12
        scale = xpub[j] / I
        Copen = scale * cap[code][tau][12]; Cserv = scale * cap[code][tau - 1][12]
        lines = kc["fa_lines"][j]; sv(t) = sum(t[l] for l in lines)
        K = sum(sv(t) for t in stock); J = sum(sv(t) for t in inv); Dp = sum(sv(t) for t in dep)
        JE = sv(inv[1]); JS = sv(inv[2])
        kap = K / Copen; d = 1 - (Copen - J / kap) / Cserv
        capb[j] = Dict("C2017" => Cserv, "C2018" => Copen, "J_E" => JE, "J_S" => JS, "J" => J, "kappa0" => kap, "d" => d,
                       "ubar" => ubar, "peak" => Float64(peak), "K" => K, "dep" => Dp, "scale" => scale)
        push!(rows, Any[tau, j, code, xpub[j], ubar, peak, Cserv, Copen, K, JE, JS, J, Dp, kap, d, 0 <= d < 1 ? "in_dominio" : "FUORI_DOMINIO",
                        d * f2cfg["capital"]["dF_central_factor"], d * f2cfg["capital"]["dF_variant_factor"], kap * d, Dp / Cserv])
    end
    return capb, rows
end
const CAPO_HEADER = ["origin", "s32", "g17_series", "x_use_summary", "ubar", "ubar_peak_year", "C_in_service_tau", "C_opening_tau_plus_1",
                     "K_ES_end_tau", "J_E", "J_S", "J_ES", "depreciation_ES", "kappa0", "d", "d_domain", "dF_central", "dF_variant_half",
                     "kappa_times_d", "accounting_depreciation_per_capacity"]

"""
Import totals and commodity output by S32 key, 1997-tau, from the published totals (P2 (c)); rows whose -F050 is "..."
count zero under P2 (b). s_bar_p(tau) = maximum of m/(q+m); split children take the parent's share.
"""
function import_share_history(a::IOArchive, cls, years)
    rows = Vector{Vector{Any}}()
    for y in years
        imp = io_sheet(a, IO_SUMMARY["import"], string(y); purpose = "plan_f2_import_shares")
        use = io_sheet(a, IO_SUMMARY["use"], string(y); purpose = "plan_f2_import_shares")
        mk = io_sheet(a, IO_SUMMARY["make"], string(y); purpose = "plan_f2_import_shares")
        _, uh = line_checks(use, "use", y)
        tc = label_row(mk, "Total Commodity Output")
        m = Dict{String,Float64}(); q = Dict{String,Float64}(); nb = Dict{String,Int}()
        for p in imp.rowcodes
            p in SPECIAL_ACCOUNTS && continue
            k = s32_of(cls, p); kk, v, _ = classify_cell(cell(imp, p, "F050"))
            if kk == :numeric
                m[k] = get(m, k, 0.0) - v
            elseif kk == :dots && classify_cell(cell(use, p, "F050"))[1] == :dots && get(uh, "F050", false)
                # P2 (b): the whole row is zero, so no numeric cell of the row may be nonzero.
                any(c -> (z = classify_cell(cell(imp, p, c)); z[1] == :numeric && z[2] != 0), cols_of(imp, "import")) &&
                    error("imports of $p in $y: -F050 \"...\" with nonzero numeric cells")
                m[k] = get(m, k, 0.0); nb[k] = get(nb, k, 0) + 1
            else
                error("imports of $p in $y: no approved rule")
            end
        end
        for c in cols_of(mk, "make")
            c in SPECIAL_ACCOUNTS && continue
            kk, v, _ = classify_cell(mk.m[tc, mk.colindex[c]])
            kk == :numeric || error("commodity output of $c in $y not numeric")
            q[s32_of(cls, c)] = get(q, s32_of(cls, c), 0.0) + v
        end
        for k in sort(collect(keys(m)))
            push!(rows, Any[y, k, m[k], q[k], m[k] + q[k] > 0 ? m[k] / (m[k] + q[k]) : 0.0, get(nb, k, 0)])
        end
    end
    return rows
end

"""s_bar(tau) by S32 group from the history rows (years <= tau); split children take their parent's key."""
function sbar_at(cls, hist, tau)
    key(g) = (ps = [p for p in keys(cls.split_detail) if g in split_groups(cls, p)]; isempty(ps) ? g : SPLIT_PREFIX * only(ps))
    out = Dict{String,Tuple{Float64,Int}}()
    for g in cls.groups
        rs = [r for r in hist if r[2] == key(g) && r[1] <= tau]
        isempty(rs) && error("no import history for $g")
        best = maximum(r[5] for r in rs)
        out[g] = (best, minimum(r[1] for r in rs if r[5] == best))
    end
    return out
end

"""Consumption forecast vector (households + government) by S32 product, origin tau, target tau + h (F1)."""
function forecast_vector(fc, G, tau, h)
    idx = Dict(g => i for (i, g) in enumerate(G)); v = zeros(length(G))
    for r in fc
        (r["origin"] == string(tau) && r["horizon"] == string(h)) || continue
        v[idx[r["s32"]]] += parse(Float64, r["forecast_origin_prices"])
    end
    return v
end

"""
Terminal parts (T1-T5 of S32-PP1) at origin tau: x_exo = L D dom(f_exo); per capacity sector k the coefficient vector
G_k = L D dom(m_k + pi_k d_k kappa_k), so that x_fix = x_exo + sum_k G_k C_ref_k; x_cons(W) = L D dom(c_hat(tau + W + 1)).
"""
function terminal_parts(tech, L, f_exo, m, pi_, capb, cls, G, fc, tau, windows)
    idx = Dict(g => i for (i, g) in enumerate(G)); jstar = [g for g in G if cls.capacity_active[g]]
    dom(v) = (1 .- tech.s_imp) .* v
    xexo = L * tech.D * dom(f_exo)
    Gk = Dict(k => L * tech.D * dom(m[k] .+ pi_[k] .* (capb[k]["d"] * capb[k]["kappa0"])) for k in jstar)
    xcons = Dict(W => L * tech.D * dom(forecast_vector(fc, G, tau, W + 1)) for W in windows)
    return xexo, Gk, xcons, jstar, idx
end
