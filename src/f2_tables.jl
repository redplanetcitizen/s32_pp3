# S32 tables of an origin year from the BEA Summary tables, with card P2 as approved (a, b, c for product totals, P2-c
# reading 1) and the split of the codes 23, 5412OP, 81 with the blocks of the last benchmark Detail table <= origin
# (P2 (d), method fixed in config/f2.toml). Output: the S32Tables structure of S32-PP1 (src/pp1/f2_io.jl), so that the
# approved parameter functions of S32-PP1 apply unchanged.

const IO_DETAIL = Dict("use" => "IOUse_Before_Redefinitions_PRO_Detail.xlsx", "make" => "IOMake_Before_Redefinitions_PRO_Detail.xlsx",
                       "import" => "ImportMatrices_Before_Redefinitions_Detail.xlsx")
const IO_SUMMARY = Dict("use" => "IOUse_Before_Redefinitions_PRO_Summary.xlsx", "make" => "IOMake_Before_Redefinitions_PRO_Summary.xlsx",
                        "import" => "ImportMatrices_Before_Redefinitions_Summary.xlsx")

cols_of(s::IOSheet, table) = table == "make" ? [c for c in s.colcodes if !is_total(c)] : [c for c in vcat(body_columns(s), final_use_columns(s)) if !is_total(c)]

"""
Cell values of one Summary table after card P2. Returns (Dict (row, col) => value, log rows). Stops on any cell that no
approved rule resolves.
"""
function resolve_summary(s::IOSheet, table::String, year::Int, use::IOSheet, use_holds, imp_rule_rows)
    _, holds = line_checks(s, table, year)
    vals = Dict{Tuple{String,String},Float64}(); log = Vector{Vector{Any}}()
    usecell(r, c) = begin
        haskey(use.colindex, c) || return 0.0
        k, v, _ = classify_cell(cell(use, r, c))
        k == :numeric ? v : k == :blank ? 0.0 : (k == :dots && get(use_holds, c, false)) ? 0.0 : error("Use $year $r $c not resolved")
    end
    for r in s.rowcodes
        cols = cols_of(s, table)
        ks = Dict(c => classify_cell(cell(s, r, c)) for c in cols)
        hidden_row = false; resid = 0.0
        if table == "import"
            fk, fv, _ = classify_cell(cell(s, r, "F050"))
            if fk == :dots
                # P2 (b): -F050 itself "...": zero only if the Use row has "..." in F050 and that Use column verifies.
                (classify_cell(cell(use, r, "F050"))[1] == :dots && get(use_holds, "F050", false)) ||
                    error("import $year row $r: -F050 \"...\" without condition (b)")
                any(c -> ks[c][1] == :numeric && ks[c][2] != 0, cols) && error("import $year row $r: numeric cells with -F050 \"...\"")
                for c in cols; vals[(r, c)] = 0.0; end
                push!(log, Any[year, table, r, "P2_b", count(c -> ks[c][1] == :dots, cols), 0.0]); continue
            end
            if !get(holds, r, false)
                # P2-c reading 1: only for the rows approved with the card.
                (year, r) in imp_rule_rows || error("import $year row $r: hidden values without an approved rule")
                hidden_row = true
                resid = -fv - sum((ks[c][2] for c in cols if c != "F050" && ks[c][1] == :numeric); init = 0.0)
            end
        end
        dotsc = [c for c in cols if ks[c][1] == :dots && c != "F050"]
        for c in cols
            k, v, raw = ks[c]
            k == :other && error("unexpected token in $table $year $r $c")
            vals[(r, c)] = k == :numeric ? v : 0.0
        end
        isempty(dotsc) && continue
        if hidden_row
            w = Dict(c => usecell(r, c) for c in dotsc)
            pos = [c for c in dotsc if w[c] > 0]
            isempty(pos) && error("import $year row $r: hidden residual with no positive Use cell")
            tot = sum(w[c] for c in pos)
            for c in pos; vals[(r, c)] = resid * w[c] / tot; end
            push!(log, Any[year, table, r, "P2_c_lettura_1", length(dotsc), resid])
            for c in pos; push!(log, Any[year, table, "$r|$c", "P2_c_quota", w[c], resid * w[c] / tot]); end
        else
            line_ok = table == "import" ? get(holds, r, false) : all(c -> get(holds, c, false), dotsc)
            line_ok || error("$table $year row $r: \"...\" in a line that does not verify")
            push!(log, Any[year, table, r, "P2_a", length(dotsc), 0.0])
        end
    end
    return vals, log
end

"""Detail benchmark blocks for split parents: (row parent, column key) => Dict((row group, column group) => value), with flags."""
function detail_blocks(a::IOArchive, cls, d2s, table::String, bench::Int)
    s = io_sheet(a, IO_DETAIL[table], string(bench); purpose = "plan_f2_split_benchmark")
    splits = Set(keys(cls.split_detail))
    par(code) = haskey(cls.special_detail, code) ? cls.special_detail[code] : get(d2s, code, nothing)
    grp(code, p) = detail_attribution(cls, code, p)
    blocks = Dict{Tuple{String,String},Dict{Tuple{String,String},Float64}}(); bad = Set{Tuple{String,String}}()
    rowmarg = Dict(p => Dict{String,Float64}() for p in splits); colmarg = Dict(p => Dict{String,Float64}() for p in splits)
    cols = table == "make" ? [c for c in s.colcodes if !is_total(c)] : [c for c in vcat(body_columns(s), final_use_columns(s)) if !is_total(c)]
    for r in s.rowcodes
        rp = par(r); rp === nothing && error("unattributed detail row $r ($table $bench)")
        rg = grp(r, rp)
        for c in cols
            fu = table != "make" && is_final_use(c)
            cp = fu ? summary_final_use(c) : par(c)
            cp === nothing && error("unattributed detail column $c ($table $bench)")
            cg = fu ? cp : grp(c, cp)
            (rp in splits || cp in splits) || continue
            k, v, _ = classify_cell(cell(s, r, c))
            key = (rp, cp)
            if k == :dots || k == :other
                push!(bad, key); continue
            end
            x = k == :numeric ? v : 0.0
            b = get!(blocks, key, Dict{Tuple{String,String},Float64}())
            b[(rg, cg)] = get(b, (rg, cg), 0.0) + x
            rp in splits && (rowmarg[rp][rg] = get(rowmarg[rp], rg, 0.0) + abs(x))
            cp in splits && (colmarg[cp][cg] = get(colmarg[cp], cg, 0.0) + abs(x))
        end
    end
    return blocks, bad, rowmarg, colmarg
end

"""Split weights of a Summary cell (r, c): Dict((row key, column key) => weight) and the method used."""
function split_weights(cls, r, c, table, blocks, bad, rowmarg, colmarg)
    splits = keys(cls.split_detail)
    fu = table != "make" && is_final_use(c)
    rk = r in SPECIAL_ACCOUNTS ? r : (r in splits ? nothing : s32_of(cls, r))
    ck = fu ? c : (c in SPECIAL_ACCOUNTS ? c : (c in splits ? nothing : s32_of(cls, c)))
    (rk !== nothing && ck !== nothing) && return Dict((rk, ck) => 1.0), "intero"
    b = get(blocks, (r, c), nothing)
    if b !== nothing && !((r, c) in bad)
        nz = [v for v in values(b) if v != 0]
        tot = sum(nz; init = 0.0)
        if !isempty(nz) && (all(>(0), nz) || all(<(0), nz)) && tot != 0
            return Dict(k => v / tot for (k, v) in b if v != 0), "blocco_benchmark"
        end
    end
    marg(m) = (t = sum(values(m); init = 0.0); t > 0 ? Dict(k => v / t for (k, v) in m if v != 0) : error("split $r $c: zero marginal"))
    wr = rk === nothing ? marg(rowmarg[r]) : Dict(rk => 1.0)
    wc = ck === nothing ? marg(colmarg[c]) : Dict(ck => 1.0)
    return Dict((i, j) => a * b2 for (i, a) in wr for (j, b2) in wc), "marginale_benchmark"
end

"""S32Tables (S32-PP1 structure) of the Summary tables of `year`, with P2 and the split of the benchmark `bench`."""
function summary_s32_tables(a::IOArchive, cls, d2s, year::Int, bench::Int, imp_rule_rows)
    G = cls.groups; n = length(G); idx = Dict(g => i for (i, g) in enumerate(G))
    sh = Dict(t => io_sheet(a, IO_SUMMARY[t], string(year); purpose = "plan_f2_origin_tables") for t in ("use", "make", "import"))
    _, use_holds = line_checks(sh["use"], "use", year)
    U = zeros(n, n); Imp = zeros(n, n); Make = zeros(n, n)
    special_use = Dict(acc => zeros(n) for acc in SPECIAL_ACCOUNTS); special_make = Dict(acc => zeros(n) for acc in SPECIAL_ACCOUNTS)
    final = Dict{String,Vector{Float64}}(); final_imp = Dict{String,Vector{Float64}}(); final_special = Dict{Tuple{String,String},Float64}()
    log = Vector{Vector{Any}}(); slog = Vector{Vector{Any}}()
    splits = Set(keys(cls.split_detail))
    childimp = Dict{Tuple{String,String},Float64}()      # (split parent, child group) -> imports of the row's cells
    for t in ("import", "use", "make")
        vals, lg = resolve_summary(sh[t], t, year, sh["use"], use_holds, imp_rule_rows); append!(log, lg)
        blocks, bad, rowm, colm = detail_blocks(a, cls, d2s, t, bench)
        # F050 of a split row last: it is minus the row total, so its split follows the split of the row's own cells.
        order = sort(collect(vals); by = kv -> (kv[1][2] == "F050" && kv[1][1] in splits, kv[1]))
        for ((r, c), v) in order
            v == 0 && continue
            if c == "F050" && r in splits && t != "make"
                tot = sum((x for ((p, _), x) in childimp if p == r); init = 0.0)
                tot != 0 || error("F050 of split row $r in $year: no imported cells to follow")
                w = Dict((g, c) => x / tot for ((p, g), x) in childimp if p == r && x != 0); how = "F050_coerente_con_le_celle"
            else
                w, how = split_weights(cls, r, c, t, blocks, bad, rowm, colm)
            end
            if t == "import" && r in splits && c != "F050"
                for ((rk, _), wt) in w; childimp[(r, rk)] = get(childimp, (r, rk), 0.0) + v * wt; end
            end
            how == "intero" || push!(slog, Any[year, bench, t, r, c, v, how, length(w)])
            for ((rk, ck), wt) in w
                x = v * wt
                if t == "make"
                    rk in SPECIAL_ACCOUNTS && error("special row in Make")
                    ck in SPECIAL_ACCOUNTS ? (special_make[ck][idx[rk]] += x) : (Make[idx[rk], idx[ck]] += x)
                elseif startswith(ck, "F") && !haskey(idx, ck)
                    if rk in SPECIAL_ACCOUNTS
                        t == "use" && (final_special[(rk, ck)] = get(final_special, (rk, ck), 0.0) + x)
                    else
                        store = t == "use" ? final : final_imp
                        get!(store, ck, zeros(n))[idx[rk]] += x
                    end
                else
                    if rk in SPECIAL_ACCOUNTS
                        t == "use" && (special_use[rk][idx[ck]] += x)
                    else
                        (t == "use" ? U : Imp)[idx[rk], idx[ck]] += x
                    end
                end
            end
        end
    end
    for c in final_use_columns(sh["use"]); haskey(final, c) || (final[c] = zeros(n)); end
    for c in [c for c in final_use_columns(sh["import"]) if !is_total(c)]; haskey(final_imp, c) || (final_imp[c] = zeros(n)); end
    T = S32Tables(G, G, U, Imp, Make, special_use, special_make, final, final_imp, final_special, zeros(n), Dict{String,Vector{Float64}}())
    return T, log, slog, sh
end
