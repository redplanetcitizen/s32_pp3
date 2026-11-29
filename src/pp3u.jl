# Line S32-PP3-U (contract/S32_PP3_U_Contratto.md), phase U1: parameters of J° by s (par. 2, 3) without optimization, and the
# identity with the F2 of S32-PP3 at s = 0 (C2, variant prudente) and s = 1 (C3, variant ampia) (par. 4).
# Only the u-dependent tables are recomputed (capacity of the 20 groups, (kappa, d), terminal G_k of the private groups of J°),
# with the functions of the F2 of PP3 (u_share, j0_capacity, kappa_d_pair, gk_j0). Every u-independent input is read from the
# approved packages of S32-PP3 (F0, F2) and from the files of S32-PP2 copied in the repository, checked against their
# fingerprints: pi, Fisher factors, UTL, x_exo, x_cons and G_k of J* are not recomputed. No solve.

const PP3U_CAP_HEADER = ["origin", "variant", "s", "s32", "x_tau_million", "u_G17_tau", "u_tau", "Kq_ratio_end_tau_over_end_tau_minus_1",
                         "C_reference_tau_plus_1", "C_in_service_tau", "C_opening_end_2014", "rule"]
const PP3U_KD_HEADER = ["origin", "variant", "s", "s32", "K_ES_end_tau_million", "J_ES_tau_million", "C_reference_tau_plus_1", "C_in_service_tau",
                        "kappa", "d", "kappa_times_d", "domain", "capital_source"]
const PP3U_TERM_HEADER = ["origin", "fexo_set", "variant", "s", "W", "terminal_year", "part", "capacity_sector_k", "s32", "value", "source"]

"""Label of the variant of J° for share s: "s0.0" ... "s1.0"."""
pp3u_label(s) = "s" * string(round(Float64(s); digits = 2))
"""Configuration id of the line U for share s."""
pp3u_config_id(s) = "U_" * pp3u_label(s)

"""Relative difference used by the identity tests: 0 if equal (two NaN, fields left unset, are equal), else |a - b| / max(|a|, |b|)."""
reldiff(a::Real, b::Real) = isequal(a, b) || a == b ? 0.0 : (isnan(a) || isnan(b)) ? Inf : abs(a - b) / max(abs(a), abs(b))

"""Configurations of the line U (par. 3): everything as C2 and C3 except the variant of J°; returns a copy of cfg3 with them added."""
function pp3u_cfg3(cfg3, cu)
    c = deepcopy(cfg3); cc = cu["configuration"]
    for s in Float64.(cu["grid"]["s"])
        push!(c["configuration"], Dict{String,Any}("id" => pp3u_config_id(s), "W" => cc["W"], "fexo" => cc["fexo"], "j0" => pp3u_label(s),
                                                   "l3" => cc["l3"], "pairs" => cc["pairs"]))
    end
    return c
end

"""Inputs of the line U, checked: manifests of the F0 and F2 of PP3, fingerprints of the files of S32-PP2 copied in the repository."""
function pp3u_check_inputs(repo, cu)
    verify_outputs(repo, cu["paths"]["pp3_f0_manifest"], "outputs"); verify_outputs(repo, cu["paths"]["pp3_f2_manifest"], "outputs")
    inrows = read_csv_dicts(joinpath(repo, cu["paths"]["pp3_f2_inputs"]))
    rows = Vector{Vector{Any}}()
    for f in ("data/plan/f2/s32_vectors_by_origin.csv", "data/plan/f2/matrices_by_origin.csv", "config/s32_classification.toml")
        r = only(x for x in inrows if x["path"] == f); h = sha256_file(joinpath(repo, f))
        h == r["sha256_s32_pp3"] == r["sha256_s32_pp2_9505ebf"] || error("$f differs from the fingerprint of the F2 of PP3: U1 stopped")
        push!(rows, Any[f, h, "input_PP2.csv della F2 di PP3"])
    end
    for (m, key) in ((cu["paths"]["pp3_f0_manifest"], "outputs"), (cu["paths"]["pp3_f2_manifest"], "outputs"))
        for o in TOML.parsefile(joinpath(repo, m))[key]
            o["path"] in ("data/pp3/f0/fixed_assets_s32.csv", "data/pp3/f0/g17_annuale.csv", "data/pp3/f2/pi_J0.csv", "data/pp3/f2/capacita_J0.csv",
                          "data/pp3/f2/kappa_d_J0.csv", "data/pp3/f2/terminale_parti.csv") && push!(rows, Any[o["path"], o["sha256"], m])
        end
    end
    return rows
end

"""
Tables of J° for every s of the grid (par. 2, 3). Returns a Dict with the rows of capacita_J0, kappa_d_J0, terminale_parti, u_per_origine
and the P3 cards (domain of note n. 1, par. 3, as the F2 of PP3).
"""
function pp3u_tables(repo, cu)
    c2 = TOML.parsefile(joinpath(repo, "config", "pp3", "f2.toml"))
    cls = load_classification(joinpath(repo, "config", "s32_classification.toml"))
    G = cls.groups; n = length(G); idx = Dict(g => i for (i, g) in enumerate(G))
    jstar = [g for g in G if cls.capacity_active[g]]; j0 = [g for g in G if !cls.capacity_active[g]]
    utl = c2["groups"]["utl"]; exo = c2["groups"]["exogenous_investment"]; j20 = [g for g in j0 if g != utl]
    O = c2["years"]["origins"]; Ws = c2["years"]["windows"]; y0 = c2["years"]["opening_year"]
    grid = Float64.(cu["grid"]["s"]); labels = pp3u_label.(grid)
    (allunique(labels) && all(s -> 0 <= s <= 1, grid)) || error("grid of s: values in [0, 1], distinct labels required (par. 2)")
    rd(rel) = read_csv_dicts(joinpath(repo, rel))
    v2 = Dict((parse(Int, r["origin"]), r["s32"]) => r for r in rd("data/plan/f2/s32_vectors_by_origin.csv"))
    fa = Dict((r["s32"], r["asset_type"], parse(Int, r["year"])) => r for r in rd("data/pp3/f0/fixed_assets_s32.csv"))
    fav(g, ty, y, col) = (x = fa[(g, ty, y)][col]; x == "" ? error("FA $g $ty $y $col missing: U1 stopped") : parse(Float64, x))
    g17a = Dict((r["series"], parse(Int, r["year"])) => r for r in rd("data/pp3/f0/g17_annuale.csv"))
    uG(y) = parse(Float64, g17a[(c2["variants"]["utilization_series"], y)]["utilization_percent_mean"]) / 100
    xg(g, y) = parse(Float64, v2[(y, g)]["industry_output_x"])
    kqr(g, y) = fav(g, "ES", y, "quantity_index_2013_100") / fav(g, "ES", y - 1, "quantity_index_2013_100")
    num(x) = parse(Float64, x); numm(x) = x == "" ? missing : parse(Float64, x)
    cards = Vector{Vector{Any}}()

    # UTL: its own G.17 series, out of the line (par. 2): rows of the F2 of PP3, equal in the two variants (checked).
    cap3 = rd("data/pp3/f2/capacita_J0.csv")
    utl3 = Dict{Int,Dict{String,String}}()
    for tau in O
        rs = [r for r in cap3 if r["origin"] == string(tau) && r["s32"] == utl]
        length(unique([(r["x_tau_million"], r["C_reference_tau_plus_1"], r["C_in_service_tau"], r["C_opening_end_2014"]) for r in rs])) == 1 ||
            error("UTL differs between the variants of PP3 at $tau: U1 stopped")
        utl3[tau] = first(rs)
    end
    # 1-3. Capacities of the 20 groups by s (u_share, j0_capacity) and of UTL.
    caprows = Vector{Vector{Any}}(); urows = Vector{Vector{Any}}(); Cap = Dict{Tuple{Int,String,String},NamedTuple}()
    for tau in O
        for (s, v) in zip(grid, labels)
            u = u_share(s, uG(tau)); push!(urows, Any[tau, v, s, uG(tau), u])
            r = utl3[tau]
            Cap[(tau, v, utl)] = (Crif = num(r["C_reference_tau_plus_1"]), Cserv = num(r["C_in_service_tau"]))
            for g in j20
                x = xg(g, tau); k = kqr(g, tau); cc = j0_capacity(x, u, k); Cap[(tau, v, g)] = cc
                push!(caprows, Any[tau, v, s, g, x, uG(tau), u, k, cc.Crif, cc.Cserv, tau == y0 ? cc.Crif : missing, "x_tau_per_Kq_su_u"])
            end
            push!(caprows, Any[tau, v, s, utl, num(r["x_tau_million"]), missing, missing, missing, num(r["C_reference_tau_plus_1"]),
                               num(r["C_in_service_tau"]), numm(r["C_opening_end_2014"]), r["rule"]])
        end
    end
    for r in caprows
        (r[9] > 0 && r[10] > 0 && (ismissing(r[11]) || r[11] > 0)) || push!(cards, Any["P3", "capacita di $(r[4]), origine $(r[1]), variante $(r[2])", "capacita non positiva"])
    end
    # 4. (kappa, d) of the 21 groups by s (kappa_d_pair).
    kdrows = Vector{Vector{Any}}(); KD = Dict{Tuple{Int,String,String},Tuple{Float64,Float64}}()
    for tau in O, (s, v) in zip(grid, labels), g in j0
        K = fav(g, "ES", tau, "net_stock_current_cost_million"); J = fav(g, "ES", tau, "investment_million"); c = Cap[(tau, v, g)]
        kap, d = kappa_d_pair(K, J, c.Crif, c.Cserv); KD[(tau, v, g)] = (kap, d)
        dom_ok = isfinite(kap) && kap > 0 && 0 <= d < 1
        dom_ok || push!(cards, Any["P3", "(kappa, d) di $g, origine $tau, variante $v", "kappa = $(kap), d = $(d): fuori dominio (nota n. 1, par. 3)"])
        push!(kdrows, Any[tau, v, s, g, K, J, c.Crif, c.Cserv, kap, d, kap * d, dom_ok ? "in_dominio" : "FUORI_DOMINIO_scheda_P3",
                          g in exo ? "stock_" * (g == "GOV" ? "tavole_7.x" : "tavole_5.x") : g == utl ? "riferimento_G17" : "riferimento_x_su_u"])
    end
    # 7. Terminal of the set of C2 and C3: x_exo, x_cons, G_k of J* and of GOV, HSG from the F2 of PP3 (u-independent); G_k of the
    #    private groups of J° recomputed by s (gk_j0) with pi of the F2 of PP3 and L, D, s_import of PP2.
    M = Dict{Tuple{Int,String},Matrix{Float64}}()
    for r in rd("data/plan/f2/matrices_by_origin.csv")
        r["matrix"] in ("L", "D") || continue
        A = get!(M, (parse(Int, r["origin"]), r["matrix"]), zeros(n, n)); A[idx[r["row"]], idx[r["col"]]] = num(r["value"])
    end
    PI = Dict{Tuple{Int,String},Vector{Float64}}()
    for r in rd("data/pp3/f2/pi_J0.csv"); v = get!(PI, (parse(Int, r["origin"]), r["s32_industry"]), zeros(n)); v[idx[r["product"]]] = num(r["pi"]); end
    fset = cu["configuration"]["fexo"]
    tp3 = [r for r in rd("data/pp3/f2/terminale_parti.csv") if r["fexo_set"] == fset]
    trows = Vector{Vector{Any}}()
    for tau in O
        L = M[(tau, "L")]; D = M[(tau, "D")]; simp = [num(v2[(tau, g)]["import_share_s"]) for g in G]
        for W in Ws
            base = [r for r in tp3 if r["origin"] == string(tau) && r["W"] == string(W)]
            pick(p, g; k = "") = only(r for r in base if r["part"] == p && r["s32"] == g && r["capacity_sector_k"] == k)
            for (s, v) in zip(grid, labels)
                for g in G, p in ("x_exo", "x_cons")
                    r = pick(p, g); push!(trows, Any[tau, fset, v, s, W, num(r["terminal_year"]), p, "", g, num(r["value"]), "F2_PP3"])
                end
                for k in vcat(jstar, j0)
                    if k in jstar || k in exo
                        for g in G; r = pick("G_k", g; k); push!(trows, Any[tau, fset, v, s, W, num(r["terminal_year"]), "G_k", k, g, num(r["value"]), "F2_PP3"]); end
                    else
                        Gk = gk_j0(L, D, simp, PI[(tau, k)], KD[(tau, v, k)]...)
                        for g in G; push!(trows, Any[tau, fset, v, s, W, tau + W + 1, "G_k", k, g, Gk[idx[g]], "ricalcolato_per_s"]); end
                    end
                end
            end
        end
    end
    return Dict{String,Any}("cap" => caprows, "kd" => kdrows, "term" => trows, "u" => urows, "cards" => unique(cards), "labels" => labels, "grid" => grid)
end

"""
Identity of the F2 (par. 4): tables of the line U at s = 0 and s = 1 against the variants prudente (C2) and ampia (C3) of the F2 of
PP3, every numeric field within the relative tolerance, every text field equal. Returns check rows and the detail by table.
"""
function pp3u_f2_identity(repo, cu, T)
    tol = cu["identity"]["relative_tolerance_f2"]; rd(rel) = read_csv_dicts(joinpath(repo, rel))
    kstr(x) = x isa Real ? string(round(Int, x)) : x
    cap3 = rd("data/pp3/f2/capacita_J0.csv"); kd3 = rd("data/pp3/f2/kappa_d_J0.csv"); tp3 = rd("data/pp3/f2/terminale_parti.csv")
    asdict(h, r) = Dict(h[i] => (r[i] isa AbstractString ? r[i] : ismissing(r[i]) ? "" : r[i]) for i in eachindex(h))
    function cmp(urows, h, prows, key_u, key_p, fields)
        U = Dict(key_u(x) => x for x in (asdict(h, r) for r in urows)); P = Dict(key_p(x) => x for x in prows)
        keys(U) == keys(P) || return (false, Inf, 0, "chiavi diverse: $(length(setdiff(keys(U), keys(P)))) solo in U, $(length(setdiff(keys(P), keys(U)))) solo in PP3")
        worst = 0.0; nnum = 0; badtext = String[]
        for (k, x) in U, (fu, fp) in fields
            a = x[fu]; b = P[k][fp]
            if a isa Real
                bb = b == "" ? NaN : parse(Float64, b); nnum += 1
                worst = max(worst, isnan(bb) ? Inf : reldiff(a, bb))
            else
                string(a) == b || push!(badtext, "$k $fu")
            end
        end
        return (worst <= tol && isempty(badtext), worst, nnum, isempty(badtext) ? "" : "testi diversi: $(join(first(badtext, 3), "; "))")
    end
    capf = [("x_tau_million", "x_tau_million"), ("u_tau", "u_tau"), ("Kq_ratio_end_tau_over_end_tau_minus_1", "Kq_ratio_end_tau_over_end_tau_minus_1"),
            ("C_reference_tau_plus_1", "C_reference_tau_plus_1"), ("C_in_service_tau", "C_in_service_tau"), ("C_opening_end_2014", "C_opening_end_2014"), ("rule", "rule")]
    kdf = [(f, f) for f in ("K_ES_end_tau_million", "J_ES_tau_million", "C_reference_tau_plus_1", "C_in_service_tau", "kappa", "d", "kappa_times_d", "domain", "capital_source")]
    tf = [("value", "value"), ("terminal_year", "terminal_year")]
    rows = Vector{Vector{Any}}()
    for b in cu["identity"]["bridge"]
        lab = pp3u_label(b["s"]); var = b["variant"]; fs = b["fexo_set"]
        sel(rs, f, v) = [r for r in rs if r[f] == v]
        ucap = [r for r in T["cap"] if r[2] == lab]; ukd = [r for r in T["kd"] if r[2] == lab]; ut = [r for r in T["term"] if r[3] == lab]
        # empty text cells of PP3 (u and Kq of UTL) are missing in U: compare them as text ("" == "")
        for (name, ur, h, pr, ku, kp, f) in (
                ("capacita_J0", ucap, PP3U_CAP_HEADER, sel(cap3, "variant", var), x -> (kstr(x["origin"]), x["s32"]), x -> (x["origin"], x["s32"]), capf),
                ("kappa_d_J0", ukd, PP3U_KD_HEADER, sel(kd3, "variant", var), x -> (kstr(x["origin"]), x["s32"]), x -> (x["origin"], x["s32"]), kdf),
                ("terminale_parti", ut, PP3U_TERM_HEADER, sel(tp3, "fexo_set", fs),
                 x -> (kstr(x["origin"]), kstr(x["W"]), x["part"], x["capacity_sector_k"], x["s32"]), x -> (x["origin"], x["W"], x["part"], x["capacity_sector_k"], x["s32"]), tf))
            ok, worst, nnum, note = cmp(ur, h, pr, ku, kp, f)
            push!(rows, Any["identita_F2", name, b["s"], lab, var, fs, length(ur), length(pr), nnum, worst, tol, ok, note])
        end
    end
    return rows
end
const PP3U_IDENTITY_HEADER = ["test", "table", "s", "variant_U", "variant_PP3", "fexo_set_PP3", "rows_U", "rows_PP3", "numeric_fields", "max_relative_difference",
                              "tolerance", "passed", "note"]

"""Data of the assembly with the tables of the line U in place of capacita_J0, kappa_d_J0 and terminale_parti (variant column)."""
function pp3u_data(repo, cu; D3 = pp3_data(repo), verify = true)
    out = cu["paths"]["out"]
    verify && verify_outputs(repo, joinpath(cu["paths"]["receipt"], "manifest_U1.toml"), "outputs")
    D = copy(D3)
    D["cap"] = read_csv_dicts(joinpath(repo, out, "capacita_J0.csv")); D["kd"] = read_csv_dicts(joinpath(repo, out, "kappa_d_J0.csv"))
    D["term"] = read_csv_dicts(joinpath(repo, out, "terminale_parti.csv"))
    return D
end

"""Context of the line U without the BEA archive: classification, PP2 plan reader and preregistration, data of PP3 and of U."""
function pp3u_context(repo, cu; D3 = pp3_data(repo), verify = true)
    cfg3 = TOML.parsefile(joinpath(repo, "config", "pp3", "f3.toml"))
    return Dict{Symbol,Any}(:cfg3 => cfg3, :cfgU => pp3u_cfg3(cfg3, cu), :cls => load_classification(joinpath(repo, "config", "s32_classification.toml")),
                            :pr2 => load_prereg(repo), :reader => PlanReader(repo), :D3 => D3, :DU => pp3u_data(repo, cu; D3, verify))
end

"""Largest relative difference between two values of an instance (numbers, arrays, strings, nested structs); Inf if shapes or texts differ."""
function inst_diff(a, b)
    a isa Real && b isa Real && return reldiff(a, b)
    (a isa AbstractString || a isa Symbol || a isa Bool) && return a == b ? 0.0 : Inf
    if a isa AbstractArray && b isa AbstractArray
        size(a) == size(b) || return Inf
        return isempty(a) ? 0.0 : maximum(inst_diff(x, y) for (x, y) in zip(a, b))
    end
    if a isa AbstractDict && b isa AbstractDict
        keys(a) == keys(b) || return Inf
        return isempty(a) ? 0.0 : maximum(inst_diff(a[k], b[k]) for k in keys(a))
    end
    (a === nothing && b === nothing) && return 0.0
    typeof(a) == typeof(b) && isstructtype(typeof(a)) && return maximum((inst_diff(getfield(a, f), getfield(b, f)) for f in fieldnames(typeof(a))); init = 0.0)
    return a == b ? 0.0 : Inf
end

"""
Identity of the assembled instances, no solve (par. 4, prepared for the bridge test): at every origin, U at s = 0 against C2 and U at
s = 1 against C3, with the substitute openings of the inventory (central chain of PP2 for J*, F2 reference capacity of the variant
for J°) and the 2014 openings at the first origin. Every field of PP3Instance and of the options.
"""
function pp3u_instance_identity(repo, cu, X)
    tol = cu["identity"]["relative_tolerance_f2"]; rows = Vector{Vector{Any}}()
    for b in cu["identity"]["bridge"], tau in X[:cfg3]["origins"]["years"]
        cid = b["configuration"]; uid = pp3u_config_id(b["s"])
        Cs3, C03 = inventory_openings(repo, X[:reader], X[:cls], X[:cfg3], X[:D3], cid, tau)
        CsU, C0U = inventory_openings(repo, X[:reader], X[:cls], X[:cfgU], X[:DU], uid, tau)
        i3, o3 = assemble_pp3(repo, X[:reader], X[:cls], X[:pr2], X[:cfg3], X[:D3], cid, tau; Cstar = Cs3, C0open = C03)
        iU, oU = assemble_pp3(repo, X[:reader], X[:cls], X[:pr2], X[:cfgU], X[:DU], uid, tau; Cstar = CsU, C0open = C0U)
        for f in fieldnames(PP3Instance)
            f == :base && continue
            dd = inst_diff(getfield(iU, f), getfield(i3, f)); push!(rows, Any["identita_istanza", tau, b["s"], cid, uid, string(f), dd, tol, dd <= tol])
        end
        for f in fieldnames(WindowInstance)
            f in (:label, :provenance) && continue
            dd = inst_diff(getfield(iU.base, f), getfield(i3.base, f)); push!(rows, Any["identita_istanza", tau, b["s"], cid, uid, "base." * string(f), dd, tol, dd <= tol])
        end
        dd = inst_diff(oU, o3); push!(rows, Any["identita_opzioni", tau, b["s"], cid, uid, "PP3Options", dd, tol, dd <= tol])
    end
    return rows
end
const PP3U_INSTANCE_HEADER = ["test", "origin", "s", "configuration_PP3", "configuration_U", "field", "max_relative_difference", "tolerance", "passed"]

"""Phase U1 (par. 6): tables of J° by s, identity of the F2 at s = 0 and s = 1, manifest; then the identity of the assembled instances."""
function build_pp3u_u1(; repo::AbstractString = REPO_ROOT)
    started = now(UTC)
    cu = TOML.parsefile(joinpath(repo, "config", "pp3u", "u.toml"))
    head, dirty = git_state(repo); isempty(dirty) || error("U1 refused: uncommitted code changes ($(join(dirty, ", ")))")
    inputs = pp3u_check_inputs(repo, cu)
    T = pp3u_tables(repo, cu)
    out = joinpath(repo, cu["paths"]["out"]); rm(out; force = true, recursive = true); mkpath(out)
    WO(f, h, r) = write_csv(joinpath(out, f), h, r)
    WO("capacita_J0.csv", PP3U_CAP_HEADER, T["cap"]); WO("kappa_d_J0.csv", PP3U_KD_HEADER, T["kd"]); WO("terminale_parti.csv", PP3U_TERM_HEADER, T["term"])
    WO("u_per_origine.csv", ["origin", "variant", "s", "u_G17_tau", "u_tau"], T["u"])
    WO("schede_aperte.csv", ["card", "object", "detail"], T["cards"])
    WO("input_verificati.csv", ["path", "sha256", "checked_against"], inputs)
    # identity on the tables as written and read back (the assembly reads the CSV)
    Tr = Dict{String,Any}("cap" => [Any[x...] for x in eachrow_csv(joinpath(out, "capacita_J0.csv"))],
                          "kd" => [Any[x...] for x in eachrow_csv(joinpath(out, "kappa_d_J0.csv"))],
                          "term" => [Any[x...] for x in eachrow_csv(joinpath(out, "terminale_parti.csv"))])
    idrows = pp3u_f2_identity(repo, cu, T)
    idrows_csv = pp3u_f2_identity(repo, cu, Tr)
    for r in idrows_csv; r[1] = "identita_F2_dopo_scrittura"; end
    WO("identita_F2.csv", PP3U_IDENTITY_HEADER, vcat(idrows, idrows_csv))
    rdir = joinpath(repo, cu["paths"]["receipt"]); mkpath(rdir)
    outs = [Dict("path" => "$(cu["paths"]["out"])/$f", "sha256" => sha256_file(joinpath(out, f))) for f in sort(readdir(out))]
    m = Dict{String,Any}("contract" => "S32-PP3-U", "phase" => "U1", "status" => "delivered_pending_approval", "git_head_at_build" => head,
                         "optimizations" => 0, "outputs" => outs, "started_utc" => string(started), "finished_utc" => string(now(UTC)))
    open(io -> TOML.print(io, m; sorted = true), joinpath(rdir, "manifest_U1.toml"), "w")
    # identity of the assembled instances (reads the manifest just written)
    X = pp3u_context(repo, cu)
    irows = pp3u_instance_identity(repo, cu, X)
    write_csv(joinpath(rdir, "identita_istanze.csv"), PP3U_INSTANCE_HEADER, irows)
    return Dict{String,Any}("commit" => head, "identity_f2" => vcat(idrows, idrows_csv), "identity_instances" => irows, "cards" => T["cards"],
                            "grid" => T["grid"], "labels" => T["labels"], "started_utc" => string(started), "finished_utc" => string(now(UTC)))
end

"""Rows of a CSV written by write_csv, with numeric fields parsed (Float64) and empty fields as missing; text fields kept."""
function eachrow_csv(path)
    h, rows = read_csv(path)
    # numeric literals only (a group code such as INF must stay text)
    conv(x) = x == "" ? missing : occursin(r"^[-+]?[0-9]", x) ? parse(Float64, x) : x
    return [map(conv, r) for r in rows]
end

const PP3U_U1_CODE = ["src/pp3u.jl", "src/pp3_f2.jl", "src/pp3_assemble.jl", "src/f1_build.jl", "src/S32PP2.jl", "config/pp3u/u.toml", "config/pp3/f2.toml",
                      "scripts/build_pp3u_u1.jl", "scripts/verifica_nessuna_solve_u1.jl", "test/runtests_pp3u_u1.jl", "contract/S32_PP3_U_Contratto.md", "receipts/PP3U/U1/inventario_varianti.md"]

"""Receipt of the phase U1 (Italian): identity of the F2 and of the instances, u by origin, domain, fingerprints. Pending approval."""
function write_receipt_pp3u_u1(R; repo::AbstractString = REPO_ROOT)
    cu = TOML.parsefile(joinpath(repo, "config", "pp3u", "u.toml")); rdir = joinpath(repo, cu["paths"]["receipt"]); out = joinpath(repo, cu["paths"]["out"])
    m = TOML.parsefile(joinpath(rdir, "manifest_U1.toml"))
    write_csv(joinpath(rdir, "impronte_U1.csv"), ["kind", "path", "sha256"],
              vcat([Any["output", o["path"], o["sha256"]] for o in m["outputs"]], [Any["code", f, sha256_file(joinpath(repo, f))] for f in PP3U_U1_CODE]))
    rd(f) = read_csv_dicts(joinpath(out, f)); g(x; d = 4) = x == "" ? "—" : string(round(parse(Float64, x); sigdigits = d))
    idf = rd("identita_F2.csv"); idi = read_csv_dicts(joinpath(rdir, "identita_istanze.csv")); ur = rd("u_per_origine.csv"); cap = rd("capacita_J0.csv")
    O = sort(unique(r["origin"] for r in ur)); labs = R["labels"]
    io = IOBuffer(); w(x...) = println(io, x...)
    w("# Ricevuta della fase U1 — codice e prove senza solve (linea S32-PP3-U)")
    w()
    w("**Stato: consegnata, in attesa di approvazione; nessun tag.** Nessuna ottimizzazione. Costruita dal commit `$(R["commit"][1:12])` sul ramo `s32-pp3-u`, ",
      "a partire da `s32-pp3-F6` (`ef89bf8`). Contratto `contract/S32_PP3_U_Contratto.md` (SHA-256 `$(first(sha256_file(joinpath(repo, "contract", "S32_PP3_U_Contratto.md")), 8))`), ",
      "approvato come U0 il 29/11/2026 (`receipts/PP3U/U0/approvazione_U0.toml`). U2 e U3 richiedono ciascuna un'approvazione scritta (par. 6).")
    w()
    w("## 1. Cosa contiene la U1")
    w()
    inv = read(joinpath(rdir, "inventario_varianti.md"), String)
    nrow = length(collect(eachmatch(r"(?m)^\| \d+ \|", inv)))
    ncl(c) = length(collect(eachmatch(Regex("(?m)^\\| \\d+ \\|.*\\| \\*\\*$(c)\\*\\*"), inv)))
    w("- **Inventario** dei punti di accesso a \"prudente\"/\"ampia\", compilato prima di modificare e integrato prima dell'approvazione: ",
      "`receipts/PP3U/U1/inventario_varianti.md` ($(nrow) punti: $(ncl("M")) modificati, $(ncl("G")) generici, $(ncl("P")) solo PP3, gli altri senza accesso).")
    w("- **Codice** (par. 3): in `src/pp3_f2.jl` u_τ(s) = 1 − s(1 − u^G17_τ) (`u_share`) al posto di `u_of` (riga 123); variante del terminale dalla configurazione ",
      "al posto della riga 297; capacità, (κ, d) e G_k di J° passano da funzioni comuni (`j0_capacity`, `kappa_d_pair`, `gk_j0`). In `src/pp3_assemble.jl` il terminale ",
      "si filtra anche per variante quando la tavola ha la colonna `variant`. Modulo `src/pp3u.jl`: tavole di J° per ogni s della griglia, prove d'identità, contesto ",
      "dell'assemblaggio senza archivio BEA.")
    w("- **Tavole di J° per s** (`data/pp3u/f2/`), griglia s ∈ {", join(R["grid"], ", "), "}: capacità e (κ, d) dei 21 gruppi, terminale dell'insieme f^exo C2/C3 ",
      "con un blocco per variante, u per origine. Si ricalcola solo ciò che dipende da u; π, fattori di Fisher, UTL, x_exo, x_cons e G_k di J\\* si leggono dalla F2 ",
      "approvata di PP3 (manifest verificato), L, D e quote d'importazione dai file di S32-PP2 nel repository (impronte di `input_PP2.csv` verificate).")
    w()
    w("## 2. Identità delle tavole F2 (par. 4, tolleranza 10⁻¹² relativa)")
    w()
    w("Ogni campo numerico della tavola U alla variante indicata contro la stessa riga di PP3; ogni campo di testo uguale. Prova ripetuta sulle tavole come scritte e rilette.")
    w()
    w("| Prova | Tavola | s | Variante PP3 | Righe U / PP3 | Campi numerici | Scarto relativo massimo | Esito |")
    w("|---|---|---|---|---|---|---|---|")
    for r in idf
        w("| $(r["test"] == "identita_F2" ? "in memoria" : "rilette") | `$(r["table"])` | $(r["s"]) | $(r["variant_PP3"]) ($(r["fexo_set_PP3"])) | $(r["rows_U"]) / $(r["rows_PP3"]) | $(r["numeric_fields"]) | ",
          "$(g(r["max_relative_difference"]; d = 3)) | $(r["passed"] == "true" ? "superata" : "**NON SUPERATA**") |")
    end
    w()
    np = count(r -> r["passed"] == "true", idi)
    w("## 3. Identità delle istanze assemblate (nessuna solve)")
    w()
    w("A ogni origine 2014–2018, istanza U a s = 0 contro C2 e a s = 1 contro C3, con le aperture sostitutive dell'inventario della F6 di PP3 ",
      "(catena centrale di PP2 per J\\*, capacità di riferimento F2 della variante per J°; aperture 2014 alla prima origine): tutti i campi di `PP3Instance`, ",
      "della `WindowInstance` di base (tranne etichetta e provenienza) e delle opzioni. **$(np) confronti su $(length(idi)) superati**, scarto relativo massimo ",
      "$(g(string(maximum(parse(Float64, r["max_relative_difference"]) for r in idi)); d = 3)). Dettaglio in `identita_istanze.csv`. ",
      "Con istanze identiche e la stessa capacità trasferita, la catena a s = 0 e s = 1 è quella di C2 e C3: la prova ponte della U3 (λ e L2 entro 10⁻⁶ contro le tavole F6) ",
      "verificherà il risolutore e la catena, non i dati.")
    w()
    w("**Nessuna risoluzione sui dati reali.** Il codice della U1 non chiama il risolutore (`optimize!`, `pp3_level!`, `pp3_lex!`); l'assemblaggio costruisce ",
      "le istanze, non i modelli. Verifica d'esecuzione: `scripts/verifica_nessuna_solve_u1.jl` ripete l'intero percorso di calcolo (ingressi, tavole, identità ",
      "F2, identità delle istanze) con `JuMP.optimize!` e `HiGHS.Highs_run` sostituiti da un errore, dopo aver provato che il blocco intercetta una solve; ",
      "esito: zero chiamate. Nessun registro d'esecuzione né archivio di modelli è stato scritto.")
    w()
    w("## 4. u per origine e capacità")
    w()
    w("| Origine | u^G17 (B50001) | ", join(["u a s = $(s)" for s in R["grid"][[1, 3, 6, 9, 11]]], " | "), " |")
    w("|---|---|", repeat("---|", 5))
    for o in O
        uu = Dict(r["variant"] => r["u_tau"] for r in ur if r["origin"] == o); ug = first(r["u_G17_tau"] for r in ur if r["origin"] == o)
        w("| $o | $(g(ug; d = 5)) | ", join([g(uu[labs[k]]; d = 5) for k in (1, 3, 6, 9, 11)], " | "), " |")
    end
    w()
    tot(o, l) = sum(parse(Float64, r["C_reference_tau_plus_1"]) for r in cap if r["origin"] == o && r["variant"] == l && r["s32"] != "UTL")
    w("Somma della capacità di riferimento dei 20 gruppi (milioni), per meccanica crescente in s (x/u): ",
      join(["$o: $(g(string(tot(o, labs[1])); d = 6)) a s = 0, $(g(string(tot(o, labs[end])); d = 6)) a s = 1" for o in O], "; "), ".")
    w()
    w("**Dominio** (nota n. 1 di PP3, par. 3): $(isempty(R["cards"]) ? "κ > 0 e 0 ≤ d < 1 per tutti i gruppi, origini e valori di s; capacità positive; nessuna scheda P3." : "$(length(R["cards"])) schede P3 aperte, in `schede_aperte.csv`.")")
    w()
    w("## 5. Scostamenti dichiarati")
    w()
    w("1. **Repository.** Il contratto propone `motore_piano\\s32_pp3_u`. Il committente ha pubblicato il repository come `redplanetcitizen/s32_pp3`; la linea U lavora sul ramo ",
      "`s32-pp3-u`, con `main` e i tag di PP3 invariati.")
    w("2. **F2 di PP3 non rieseguita.** `scripts/build_pp3_f2.jl` richiede `../s32_pp2`, `../s32_pp3_preliminari` e l'archivio BEA, assenti qui; le sue righe 123 e 297 ",
      "sono modificate come prescritto ma non eseguite. L'identità è verificata sulle parti che dipendono da u, con le stesse funzioni.")
    w("3. **Portabilità.** `verify_outputs` (`src/f1_build.jl`) normalizza `\\` in `/` nei percorsi dei manifest di PP2 scritti su Windows; nessun valore cambia.")
    w("4. **Ambiente.** Julia 1.12.7 e i pacchetti di `Manifest.toml` (invariato), su Linux.")
    w()
    w("## 6. Per la U2 (non eseguito)")
    w()
    w("Il driver delle catene U (prova ponte contro le tavole F6, 11 catene di al più 40 risoluzioni, tavole d'uscita del par. 5) è il prossimo lavoro di codice; ",
      "la preregistrazione U2 ne fisserà le impronte insieme alle configurazioni `U_s0.0` … `U_s1.0` scritte per esteso.")
    w()
    w("## 7. Riproduzione")
    w()
    w("`julia --project=. scripts/build_pp3u_u1.jl` (richiede albero pulito), poi `julia --project=. test/runtests_pp3u_u1.jl`. Impronte in `impronte_U1.csv`.")
    write(joinpath(rdir, "ricevuta_U1.md"), String(take!(io)))
end
