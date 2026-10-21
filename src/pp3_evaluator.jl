# Extended evaluator of S32-PP3 (par. 8; interpretive note n. 1, par. 6), separate from the plan and descriptive only. It reads
# the observed area (years up to 2019) and the tables of the plan; it never feeds the plan. Prices (decision 2 of the F3):
# production with the gross-output price index of the Summary codes aggregated with Fisher and the weights of decision 1 of the
# F2; investment with the implicit price of the Fixed Assets by group and type (current value / quantity index).

"""Chained Fisher index of the gross-output prices of each group, 2017 = 1, over `years` (components and weights as the F2)."""
function go_price_levels(cls, Pq, GOq, assigned, years; base = 2017)
    lev = Dict{Tuple{String,Int},Float64}()
    for g in cls.groups
        comps = NamedTuple[]
        for c in sort([s for (s, x) in cls.summary_group if x == g])
            push!(comps, (P = Dict(y => get(Pq, (c, y), missing) for y in years), w = Dict(y => get(GOq, (c, y), missing) for y in years)))
        end
        for p in sort([p for p in keys(cls.split_detail) if g in split_groups(cls, p)])
            push!(comps, (P = Dict(y => get(Pq, (p, y), missing) for y in years), w = Dict(y => get(get(assigned, (p, y), Dict{String,Float64}()), g, missing) for y in years)))
        end
        idx = Dict(base => 1.0)
        for y in (base + 1):last(years); f = fisher_components(comps, y - 1)[3]; ismissing(f) && break; idx[y] = idx[y - 1] * f; end
        for y in (base - 1):-1:first(years); f = fisher_components(comps, y)[3]; ismissing(f) && break; idx[y] = idx[y + 1] / f; end
        for (y, v) in idx; lev[(g, y)] = v; end
    end
    return lev
end

"""
Implicit price of the Fixed Assets investment by group and type (E, S; HSG only E+S), 2017 = 1: nominal / real, real = nominal(2017)
x chained Fisher quantity index (tables 3.7 and 3.8, 5.7 and 5.8, 7.5 and 7.6), lines of the mapping of the F0.
"""
function fa_investment_price(root, release, mapping, cls, years; base = 2017)
    tab(t) = fa_table_years(pp3_archived(root, release, "api/raw/FixedAssets/$(t).json"), years)[1]
    out = Dict{Tuple{String,String,Int},Float64}(); nomi = Dict{Tuple{String,String,Int},Float64}()
    for g in cls.groups
        specs = g == "HSG" ? [("ES", "FAAt507", "FAAt508", [only(mapping["residenziale"]["HSG"])])] :
                g == "GOV" ? [("E", "FAAt705", "FAAt706", [2]), ("S", "FAAt705", "FAAt706", [3])] :
                [(ty, "FAAt307" * ty, "FAAt308" * ty, mapping["industria"][g]) for ty in ("E", "S")]
        for (ty, tv, tq, lines) in specs
            V = Dict{Tuple{String,Int},Float64}(); Q = Dict{Tuple{String,Int},Float64}(); TV = tab(tv); TQ = tab(tq)
            for l in lines, y in years
                haskey(TV, (l, y)) && (V[("L$l", y)] = TV[(l, y)]); haskey(TQ, (l, y)) && (Q[("L$l", y)] = TQ[(l, y)])
            end
            qi = fisher_chain_base(["L$l" for l in lines], V, Q, years, base)
            for y in years
                nom = sum(get(V, ("L$l", y), 0.0) for l in lines); nomi[(g, ty, y)] = nom
                (haskey(qi, y) && nom != 0) || continue
                real = sum(get(V, ("L$l", base), 0.0) for l in lines) * qi[y] / 100
                out[(g, ty, y)] = nom / real
            end
        end
    end
    return out, nomi
end

"""Production planned in the first applied year against observed, 2017 prices (ratio and difference), all 32 groups."""
function eval_production(plans, xobs, Pgo)
    rows = Vector{Vector{Any}}()
    for ((cid, tau, g), x) in sort(collect(plans); by = first)
        t = tau + 1; o = get(xobs, (t, g), missing)
        p = x / Pgo[(g, tau)]; ob = ismissing(o) ? missing : o / Pgo[(g, t)]
        push!(rows, Any[cid, tau, t, g, p, ob, ismissing(ob) || ob == 0 ? missing : p / ob, ismissing(ob) ? missing : p - ob])
    end
    return rows
end
const EVAL_PROD_HEADER = ["configuration", "origin", "year", "s32", "planned_2017_prices", "observed_2017_prices", "ratio", "difference"]

"""Capacity of J° passed to the next origin (prices of tau+1) against the F2 reference capacity of the same year and variant."""
function eval_capacity_j0(nexts, Cref)
    rows = Vector{Vector{Any}}()
    for ((cid, variant, tau, g), c) in sort(collect(nexts); by = first)
        r = get(Cref, (tau + 1, variant, g), missing)
        push!(rows, Any[cid, variant, tau, tau + 1, g, c, r, ismissing(r) ? missing : c / r, ismissing(r) ? missing : c - r])
    end
    return rows
end
const EVAL_CAP_HEADER = ["configuration", "variant", "origin", "year_end", "s32", "C_plan_prices_tau_plus_1", "C_reference_F2", "ratio", "difference"]

"""Investment planned (first applied year, split into E and S with the shares of the F2) against observed, 2017 prices, by group."""
function eval_investment(plans, shares, Pinv, nominv)
    rows = Vector{Vector{Any}}()
    for ((cid, tau, g), J) in sort(collect(plans); by = first)
        t = tau + 1
        if g == "HSG"
            p = J / Pinv[(g, "ES", tau)]; o = get(nominv, (g, "ES", t), missing); ob = ismissing(o) || !haskey(Pinv, (g, "ES", t)) ? missing : o / Pinv[(g, "ES", t)]
        else
            sE, sS = shares[(tau, g)]
            p = J * sE / Pinv[(g, "E", tau)] + J * sS / Pinv[(g, "S", tau)]
            ob = all(ty -> haskey(nominv, (g, ty, t)) && haskey(Pinv, (g, ty, t)), ("E", "S")) ?
                 nominv[(g, "E", t)] / Pinv[(g, "E", t)] + nominv[(g, "S", t)] / Pinv[(g, "S", t)] : missing
        end
        push!(rows, Any[cid, tau, t, g, p, ob, ismissing(ob) || ob == 0 ? missing : p / ob, ismissing(ob) ? missing : p - ob])
    end
    return rows
end

"""C0 chain against the central chain of PP2, by sector and origin, from the tables (no solve): capacity passed, investment, imports."""
function eval_c0_vs_pp2(c0cap, c0imp, pp2cap, pp2imp)
    rows = Vector{Vector{Any}}()
    key(r) = (r["origin"], r["year"], r["s32"])
    p2c = Dict(key(r) => r for r in pp2cap if r["configuration"] == "central"); p2i = Dict(key(r) => r for r in pp2imp if r["configuration"] == "central")
    for r in c0cap
        x = get(p2c, key(r), nothing); x === nothing && continue
        for col in ("C_next", "J")
            a = parse(Float64, r[col]); b = parse(Float64, x[col])
            push!(rows, Any[r["origin"], r["year"], r["s32"], col, a, b, a - b])
        end
    end
    for r in c0imp
        x = get(p2i, key(r), nothing); x === nothing && continue
        a = parse(Float64, r["imports_m"]); b = parse(Float64, x["imports_m"]); push!(rows, Any[r["origin"], r["year"], r["s32"], "imports_m", a, b, a - b])
    end
    return rows
end
const EVAL_C0_HEADER = ["origin", "year", "s32", "quantity", "C0_PP3", "central_PP2", "difference"]

"""
Observed industry output of the 32 groups in year y for the evaluator: rows of the Summary Make table of y with card P2, whole codes to
their group and split parents with the split rule of the F2 of PP2 (the construction of tech.x, without the import table).
"""
function observed_output(a, cls, d2s, y, bench, imp_rule_rows)
    sh = Dict(t => io_sheet(a, IO_SUMMARY[t], string(y); purpose = "pp3_evaluator_observed") for t in ("use", "make"))
    _, uh = line_checks(sh["use"], "use", y)
    vals, _ = resolve_summary(sh["make"], "make", y, sh["use"], uh, imp_rule_rows)
    blocks, bad, rowm, colm = detail_blocks(a, cls, d2s, "make", bench)
    x = Dict(g => 0.0 for g in cls.groups)
    for ((r, c), v) in vals
        (v == 0 || r in SPECIAL_ACCOUNTS) && continue
        w, _ = split_weights(cls, r, c, "make", blocks, bad, rowm, colm)
        for ((rk, ck), wt) in w
            ck in SPECIAL_ACCOUNTS && continue           # Used and Other produced by industries stay outside x, as special_make in PP2
            x[rk] += v * wt
        end
    end
    return x
end
