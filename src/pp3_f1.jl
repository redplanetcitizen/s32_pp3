# Phase F1 of contract S32-PP3 (par. 3 and 9; interpretive note n. 1): forecasts. No optimization, no parameter, no capacity.
# c_hat: the R0 forecasts of the F1 of S32-PP2, reused unchanged after checking their fingerprints.
# f^exo by origin 2014-2018, S32 group and horizon 1-3, from the F0 package: inventories as the mean of tau-2..tau at prices of
# tau; the other components by R0 of S32-PP2 (same fallback). Split codes are divided among groups with the rule of the F2 of
# S32-PP2 (Detail block of the last benchmark <= tau, split_weights), deflators as card L-PP3-F1-DEFL. Three sets: C0 (the
# register of PP2), C1 (rule), C2/C3 (rule without the E+S investment of the private groups of J°).

const PP3F1_CARDS = Vector{Vector{Any}}()

"""Deflator of an f^exo key: (:chat, unit id) for the c_hat index (L08 of PP2 F1) or (:go, codes) for the gross-output index."""
function fexo_deflator_spec(cls, f1cfg, gokeys)
    spec = Dict{String,Tuple{Symbol,Any}}()
    affected = split_affected_groups(cls)
    for g in cls.groups
        g in affected && continue
        spec[g] = haskey(gokeys, g) ? (:go, gokeys[g]) : (:chat, g)
    end
    spec["PBSR"] = (:chat, f1cfg["series"]["pbsr_whole_unit"])
    for p in keys(cls.split_detail)
        k = SPLIT_PREFIX * p
        spec[k] = haskey(gokeys, k) ? (:go, gokeys[k]) : (:chat, "P" * p)
    end
    return spec
end

"""Bilateral Fisher price ratio P_r / P_s over Summary codes with gross-output weights (method of the price factors of PP2)."""
function go_fisher_ratio(P, GO, codes, s, r)
    s == r && return 1.0
    all(c -> haskey(P, (c, s)) && haskey(P, (c, r)) && haskey(GO, (c, s)) && haskey(GO, (c, r)), codes) || return missing
    las = sum(GO[(c, s)] * P[(c, r)] / P[(c, s)] for c in codes) / sum(GO[(c, s)] for c in codes)
    paa = sum(GO[(c, r)] for c in codes) / sum(GO[(c, r)] * P[(c, s)] / P[(c, r)] for c in codes)
    return sqrt(las * paa)
end

function build_pp3_f1(; repo::AbstractString = REPO_ROOT)
    empty!(PP3F1_CARDS); empty!(READ_LOG)
    started = now(UTC)
    cfg = TOML.parsefile(joinpath(repo, "config", "pp3", "f1.toml"))
    sha256_file(joinpath(repo, "contract", "S32_PP3_Contratto.md")) == cfg["meta"]["contract_sha256"] || error("contract differs: F1 stopped")
    sha256_file(joinpath(repo, cfg["meta"]["note_file"])) == cfg["meta"]["note_sha256"] || error("interpretive note differs: F1 stopped")
    head, dirty = git_state(repo); isempty(dirty) || error("F1 refused: uncommitted code changes ($(join(dirty, ", ")))")
    verify_outputs(repo, cfg["paths"]["f0_manifest"], "outputs")
    card = TOML.parsefile(joinpath(repo, "config", "pp3", "schede", "L-PP3-F1-DEFL.toml"))
    card["approvazione"]["approvata"] === true || error("card L-PP3-F1-DEFL not approved: F1 stopped")
    out = joinpath(repo, cfg["paths"]["out"]); rm(out; force = true, recursive = true); mkpath(out)
    WO(f, h, r) = write_csv(joinpath(out, f), h, r)
    checks = Vector{Vector{Any}}(); chk!(name, ok, detail) = (push!(checks, Any[name, ok, detail]); ok)

    # Inputs of S32-PP2: same bytes as the closed repository; sources of the archive verified.
    pc = cfg["pp2"]; pp2 = normpath(joinpath(repo, pc["repository"]))
    readchomp(`git -C $pp2 rev-parse HEAD`) == pc["commit"] && isempty(readchomp(`git -C $pp2 status --porcelain`)) ||
        error("s32_pp2 is not at the closing commit or has changes: F1 stopped")
    pp2rows = [begin h1 = sha256_file(joinpath(repo, f)); h2 = bytes2hex(sha256(read(`git -C $pp2 show $(pc["commit"]):$f`))); Any[f, h1, h2, h1 == h2] end for f in pc["files"]]
    chk!("input di S32-PP2 uguali al repository chiuso", all(r -> r[4], pp2rows), "$(count(r -> r[4], pp2rows)) file su $(length(pp2rows))") ||
        error("S32-PP2 inputs differ: F1 stopped")
    cfg0 = TOML.parsefile(joinpath(repo, "config", "f0.toml")); f1cfg = TOML.parsefile(joinpath(repo, "config", "f1.toml"))
    srcs = verify_sources(cfg0, TOML.parsefile(joinpath(repo, "config", "sources.toml")))
    for id in ("BEA_IO_MUI_ZIP", "BEA_PCE_BRIDGE_SUMMARY", f1cfg["deflators"]["households_price_table"])
        only(x for x in srcs if x["id"] == id)["status"] == "verified" || error("source $id not verified: F1 stopped")
    end
    cls = load_classification(joinpath(repo, "config", "s32_classification.toml"))
    G = cls.groups; jstar = [g for g in G if cls.capacity_active[g]]
    yrs = cfg["years"]["first"]:cfg["years"]["last"]; origins = cfg["years"]["origins"]; H = cfg["years"]["horizons"]
    rcfg = f1cfg["rules"]

    # 1. c_hat: reused, fingerprint against the F1 manifest of PP2.
    m1 = TOML.parsefile(joinpath(repo, cfg["chat"]["manifest"]))
    chat = Vector{Vector{Any}}()
    for f in (cfg["chat"]["file"], cfg["chat"]["units_file"])
        e = only(o for o in m1["plan_outputs"] if replace(o["path"], "\\" => "/") == f)          # the F1 manifest of PP2 writes Windows separators
        push!(chat, Any[f, sha256_file(joinpath(repo, f)), e["sha256"], sha256_file(joinpath(repo, f)) == e["sha256"]])
    end
    chk!("c-cappello: previsioni R0 della F1 di PP2 con l'impronta del manifest F1", all(r -> r[4], chat), "") || error("c_hat differs: F1 stopped")
    WO("chat_riuso.csv", ["path", "sha256", "sha256_manifest_F1_PP2", "equal"], chat)

    # 2. Deflators (L08 of PP2 F1; card L-PP3-F1-DEFL).
    units = forecast_units(cls, f1cfg); umap = Dict(u.id => u for u in units)
    weights, _, _ = load_bridge(srcpath(srcs, "BEA_PCE_BRIDGE_SUMMARY"), units, yrs)
    price, _, _ = nipa_index(srcpath(srcs, f1cfg["deflators"]["households_price_table"]), yrs)
    d = F1Data(yrs, units, Dict{Tuple{String,Int},Float64}(), weights, price, Dict{Int,Float64}(), Dict{Tuple{String,Int},Float64}(), Dict{Tuple{String,Int},Float64}())
    gor = read_csv_dicts(joinpath(repo, cfg["deflators"]["go_index_file"]))
    P = Dict((r["summary_code"], parse(Int, r["year"])) => parse(Float64, r["price_index_2017_100"]) for r in gor if r["price_index_2017_100"] != "")
    GOv = Dict((r["summary_code"], parse(Int, r["year"])) => parse(Float64, r["gross_output_million"]) for r in gor if r["gross_output_million"] != "")
    spec = fexo_deflator_spec(cls, f1cfg, cfg["deflators"]["go_keys"])
    ratio(k, s, r) = (sp = spec[k]; sp[1] == :go ? go_fisher_ratio(P, GOv, sp[2], s, r) : price_ratio(d, umap[sp[2]], s, r, "central"))

    # 3. Nominal history by column and key (F0 package of PP3 for f^exo; F02E and F02S from the F0 of PP2, verified input).
    fx = read_csv_dicts(joinpath(repo, "data", "pp3", "f0", "fexo_componenti_s32.csv"))
    use0 = read_csv_dicts(joinpath(repo, "data", "plan", "f0", "use_s32.csv"))
    nom = Dict{Tuple{String,String,Int},Float64}()
    for r in fx
        r["s32_key"] in SPECIAL_ACCOUNTS && continue
        r["value_million"] == "" && error("f^exo $(r["year"]) $(r["s32_key"]) $(r["column"]) missing: F1 stopped (card P2)")
        nom[(r["column"], r["s32_key"], parse(Int, r["year"]))] = parse(Float64, r["value_million"])
    end
    for r in use0
        (r["column"] in ("F02E", "F02S") && !(r["row_s32"] in SPECIAL_ACCOUNTS)) || continue
        y = parse(Int, r["year"]); y in yrs || continue
        r["value_under_P2_proposal"] == "" && error("F02E/F02S $y $(r["row_s32"]) missing: F1 stopped (card P2)")
        nom[(r["column"], r["row_s32"], y)] = parse(Float64, r["value_under_P2_proposal"])
    end
    keys_ = sort(unique(k[2] for k in keys(nom)))
    all(k -> haskey(spec, k), keys_) || error("keys without deflator: $(join(setdiff(keys_, keys(spec)), ", "))")
    # E+S investment of the groups outside J* (register of the F2 of PP2): (1 - s_E(y)) F02E(y), s_E = sum J*_E / sum F02E.
    fa = read_csv_dicts(joinpath(repo, "data", "pp3", "f0", "fixed_assets_s32.csv"))
    inv = Dict((r["s32"], r["asset_type"], parse(Int, r["year"])) => (r["investment_million"] == "" ? missing : parse(Float64, r["investment_million"])) for r in fa)
    srows = Vector{Vector{Any}}()
    for y in yrs, (col, ty, name) in (("F02E", "E", "J_scoperti_E"), ("F02S", "S", "J_scoperti_S"))
        tot = sum(get(nom, (col, k, y), 0.0) for k in keys_)
        js = [inv[(j, ty, y)] for j in jstar]; any(ismissing, js) && error("FA investment of J* missing in $y: F1 stopped")
        s = sum(js) / tot
        push!(srows, Any[y, col, sum(js), tot, s])
        for k in keys_; haskey(nom, (col, k, y)) && (nom[(name, k, y)] = (1 - s) * nom[(col, k, y)]); end
    end
    WO("quota_J_star_investimento.csv", ["year", "column", "J_star_investment_million", "column_total_million", "share_J_star"], srows)
    cd_ = read_csv_dicts(joinpath(repo, "data", "plan", "f2", "closure_diagnostics_by_origin.csv"))
    dsh = maximum(abs(only(r[5] for r in srows if r[1] == parse(Int, x["origin"]) && r[2] == (x["item"] == "share_J_star_of_F02E" ? "F02E" : "F02S")) - parse(Float64, x["value"]))
                  for x in cd_ if startswith(x["item"], "share_J_star"))
    chk!("quote di J* in F02E e F02S 2014-2018 uguali alla F2 di PP2", dsh <= 1e-12, "scarto massimo $(dsh)")

    # 4. Split of the split codes with the rule of the F2 of PP2 (last benchmark <= tau), applied to every year of the history.
    a = IOArchive("BEA_IO_MUI_ZIP", srcpath(srcs, "BEA_IO_MUI_ZIP")); d2s, _ = detail_to_summary(a, IO_DETAIL["use"])
    bench_all = f1cfg["years"]["benchmark"]
    comps = [(c, cfg["components"][c]) for c in ("scorte", "esportazioni", "investimento_pubblico", "abitativo", "IPP_privati", "investimento_ES_J0_privati")]
    srccol(c) = c == "J_scoperti_E" ? "F02E" : c == "J_scoperti_S" ? "F02S" : c       # Summary column of a register name
    contrib = Dict{Tuple{Int,String,String},Vector{Tuple{String,Float64}}}()    # (tau, column, group) => [(key, weight)]
    wrows = Vector{Vector{Any}}()
    for tau in origins
        bench = maximum(b for b in bench_all if b <= tau)
        blocks, bad, rowm, colm = detail_blocks(a, cls, d2s, "use", bench)
        for (_, cols) in comps, c in cols, k in keys_
            if startswith(k, SPLIT_PREFIX)
                p = k[length(SPLIT_PREFIX) + 1:end]
                w, how = split_weights(cls, p, srccol(c), "use", blocks, bad, rowm, colm)
                for ((rk, _), wt) in w
                    push!(get!(contrib, (tau, c, rk), Tuple{String,Float64}[]), (k, wt)); push!(wrows, Any[tau, bench, c, k, rk, wt, how])
                end
            else
                push!(get!(contrib, (tau, c, k), Tuple{String,Float64}[]), (k, 1.0))
            end
        end
    end
    WO("pesi_suddivisione.csv", ["origin", "benchmark", "column", "split_key", "s32", "weight", "method"], wrows)
    # value of (column, group) in year y at prices of tau (deflated key by key), or nominal when deflate = false
    function value(tau, c, g, y; deflate = true)
        v = 0.0
        for (k, wt) in get(contrib, (tau, c, g), Tuple{String,Float64}[])
            n = get(nom, (c, k, y), 0.0); n == 0 && continue
            q = deflate ? ratio(k, y, tau) : 1.0
            ismissing(q) && error("price index missing for $k ($(spec[k])) in $y at prices of $tau: F1 stopped (card L-PP3-F1-DEFL)")
            v += wt * n * q
        end
        return v
    end
    # Control: nominal values of tau after the split = register of the F2 of PP2, group by group.
    reg = read_csv_dicts(joinpath(repo, "data", "plan", "f2", "f_exo_register_by_origin.csv"))
    dreg = 0.0; nreg = 0
    for x in reg
        x["s32"] in SPECIAL_ACCOUNTS && continue
        nm = x["name"]; any(cols -> nm in cols, last.(comps)) || continue
        tau = parse(Int, x["origin"]); v = value(tau, nm, x["s32"], tau; deflate = false); r = parse(Float64, x["value"])
        nreg += 1; dreg = max(dreg, abs(v - r) / max(1.0, abs(r)))
    end
    # and the other way round: every nonzero value of the rule is in the register
    regk = Set((parse(Int, x["origin"]), x["name"], x["s32"]) for x in reg)
    extra = [(tau, c, g) for tau in origins for (_, cols) in comps for c in cols for g in G if value(tau, c, g, tau; deflate = false) != 0 && !((tau, c, g) in regk)]
    chk!("f^exo nominale di tau dopo la suddivisione uguale al registro della F2 di PP2, gruppo per gruppo", dreg <= 1e-9 && isempty(extra),
         "$(nreg) voci, scarto relativo massimo $(dreg); voci non nel registro: $(length(extra))") || error("split differs from the F2 register: F1 stopped")

    # 5. Deflator table (only years and keys with a nonzero value).
    drows = Vector{Vector{Any}}()
    for tau in origins, k in keys_, y in first(yrs):tau
        any(c -> get(nom, (c, k, y), 0.0) != 0, unique(srccol.(vcat(last.(comps)...)))) || continue
        q = ratio(k, y, tau); ismissing(q) && error("price index missing for $k in $y: F1 stopped (card L-PP3-F1-DEFL)")
        push!(drows, Any[tau, k, y, spec[k][1] == :go ? "produzione_lorda_" * join(spec[k][2], "+") : "c_cappello_" * spec[k][2], q])
    end
    WO("deflatori.csv", ["origin", "s32_key", "year", "index", "price_ratio_origin_over_year"], drows)

    # 6. History at prices of tau and forecasts by component and group.
    hist = Vector{Vector{Any}}(); frows = Vector{Vector{Any}}(); F = Dict{Tuple{Int,Int,String,String},Float64}()
    for tau in origins, (cname, cols) in comps, g in G
        vals = [sum(value(tau, c, g, y) for c in cols) for y in first(yrs):tau]
        for (i, y) in enumerate(first(yrs):tau); push!(hist, Any[tau, cname, g, y, vals[i]]); end
        for h in H
            if cname in cfg["components"]["average_components"]
                f = sum(vals[end-2:end]) / 3; push!(frows, Any[tau, h, tau + h, cname, g, f, f, "media_tau-2_tau"])
            else
                x = rule_R0(vals, h, rcfg); f = x.forecast
                push!(frows, Any[tau, h, tau + h, cname, g, f, x.raw, x.fallback == "" ? "mediana_g3_g5_g10" : x.fallback])
            end
            F[(tau, h, cname, g)] = f
        end
    end
    WO("serie_prezzi_origine.csv", ["origin", "component", "s32", "year", "value_million_origin_prices"], hist)
    WO("previsioni_componenti.csv", ["origin", "horizon", "target", "component", "s32", "forecast_million_origin_prices", "raw", "branch"], frows)

    # 7. The three f^exo sets.
    v2 = read_csv_dicts(joinpath(repo, "data", "plan", "f2", "s32_vectors_by_origin.csv"))
    c0 = Vector{Vector{Any}}(); dc0 = 0.0
    for tau in origins, g in G
        f = sum((parse(Float64, x["value"]) for x in reg if parse(Int, x["origin"]) == tau && x["s32"] == g); init = 0.0)
        ref = parse(Float64, only(x["f_exo"] for x in v2 if parse(Int, x["origin"]) == tau && x["s32"] == g)); dc0 = max(dc0, abs(f - ref) / max(1.0, abs(ref)))
        for h in H; push!(c0, Any[tau, h, tau + h, g, f, "registro_PP2_costante_nella_finestra"]); end
    end
    chk!("C0: somma del registro uguale al vettore f_exo della F2 di PP2", dc0 <= 1e-9, "scarto relativo massimo $(dc0)")
    J0 = cfg["components"]["J0_component"]; others = [c for (c, _) in comps if c != J0]
    c1 = [Any[tau, h, tau + h, g, sum(F[(tau, h, c, g)] for c in vcat(others, [J0])), F[(tau, h, J0, g)]] for tau in origins for h in H for g in G]
    c2 = [Any[tau, h, tau + h, g, sum(F[(tau, h, c, g)] for c in others)] for tau in origins for h in H for g in G]
    WO("fexo_C0.csv", ["origin", "horizon", "target", "s32", "f_exo_million", "rule"], c0)
    WO("fexo_C1.csv", ["origin", "horizon", "target", "s32", "f_exo_million_origin_prices", "of_which_investment_ES_J0_private"], c1)
    WO("fexo_C2_C3.csv", ["origin", "horizon", "target", "s32", "f_exo_million_origin_prices"], c2)
    dd = maximum(abs((x[5] - y[5]) - F[(x[1], x[2], J0, x[4])]) / max(1.0, abs(F[(x[1], x[2], J0, x[4])])) for (x, y) in zip(c1, c2))
    chk!("C1 - C2 uguale all'investimento E+S previsto dei gruppi privati di J°, per origine, orizzonte e gruppo", dd <= 1e-12, "scarto relativo massimo $(dd)")

    # 8. Ex post evaluation, descriptive only: targets in the F0 package, observed values on the same base (prices of tau, split of tau).
    ev = Vector{Vector{Any}}()
    for tau in origins, h in H
        t = tau + h; t <= cfg["evaluation"]["last_target"] || continue
        for (cname, cols) in comps, g in G
            o = sum(value(tau, c, g, t) for c in cols); f = F[(tau, h, cname, g)]
            push!(ev, Any[tau, h, t, cname, g, f, o, f - o, abs(f - o)])
        end
    end
    WO("valutazione_a_posteriori.csv", ["origin", "horizon", "target", "component", "s32", "forecast", "observed_same_base", "error", "abs_error"], ev)
    wape = Vector{Vector{Any}}()
    for (cname, _) in comps, h in H
        sel = [r for r in ev if r[4] == cname && r[2] == h]; isempty(sel) && continue
        num = sum(r[9] for r in sel); den = sum(abs(r[7]) for r in sel)
        push!(wape, Any[cname, h, length(unique(r[1] for r in sel)), num, den, den > 0 ? num / den : missing])
    end
    WO("valutazione_wape.csv", ["component", "horizon", "n_origins", "sum_abs_error", "sum_abs_observed", "wape"], wape)

    WO("input_PP2.csv", ["path", "sha256_s32_pp3", "sha256_s32_pp2_9505ebf", "equal"], pp2rows)
    # Temporal wall of the forecasts: every history read stops at the origin (value() is called with y <= tau above, and with t > tau only in 8).
    chk!("previsioni: storia letta solo fino all'anno d'origine", all(r -> r[4] <= r[1], hist), "")
    WO("schede_aperte.csv", ["card", "object", "detail", "rule"], vcat([Any["L-PP3-F1-DEFL", "indice di prezzo di SPLIT_23 e ITS", card["limite_dichiarato"], "approvata"]], unique(PP3F1_CARDS)))
    WO("controlli.csv", ["check", "passed", "detail"], checks)
    return Dict{String,Any}("started_utc" => string(started), "finished_utc" => string(now(UTC)), "commit" => head, "checks" => checks, "wape" => wape)
end
