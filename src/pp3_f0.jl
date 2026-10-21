# Phase F0 of contract S32-PP3 (par. 9): extended data package, moved from phase T3 of S32-PP3-T. No optimization; no parameter,
# forecasting rule or capacity is computed here (they belong to F1 and F2). Data published up to the last origin (2018), vintage as
# card L-02 of S32-PP2. A missing value never becomes zero: it is written as missing with a status and opens a card.
# Every archive file is checked against the MANIFEST_RELEASE.json of its release; the reused inputs of S32-PP2 are checked byte by
# byte against the closed repository and rebuilt from the archive with the approved functions of S32-PP2 where possible.

const PP3F0_SOURCES = Vector{Vector{Any}}()
const PP3F0_CARDS = Vector{Vector{Any}}()

"""Path of an archived file after checking its SHA-256 against the manifest of its release; recorded as a source."""
function pp3_archived(root, release, rel)
    m = JSON.parsefile(joinpath(root, release, "MANIFEST_RELEASE.json"))["file"]
    p = joinpath(root, release, rel); h = sha256_file(p)
    haskey(m, rel) && m[rel]["sha256"] == h || error("archive file $release/$rel differs from its manifest: F0 stopped")
    any(r -> r[1] == release && r[2] == rel, PP3F0_SOURCES) || push!(PP3F0_SOURCES, Any[release, rel, filesize(p), h, "verificato contro MANIFEST_RELEASE.json"])
    return p
end

card!(id, what, detail, rule) = push!(PP3F0_CARDS, Any[id, what, detail, rule])

# ------------------------------------------------------------------------------------------------------------
# Fixed Assets.

"""Values of a BEA Fixed Assets table for `years`: (line, year) => value, line descriptions, unit multiplier, non-numeric cells."""
function fa_table_years(path, years)
    data, _ = bea_api_rows(path)
    out = Dict{Tuple{Int,Int},Float64}(); desc = Dict{Int,String}(); mult = Set{String}(); bad = Vector{Tuple{Int,Int,String}}()
    for r in data
        y = parse(Int, string(r["TimePeriod"])); y in years || continue
        l = parse(Int, string(r["LineNumber"])); desc[l] = String(r["LineDescription"]); push!(mult, string(get(r, "UNIT_MULT", "")))
        v = parse_bea_number(r["DataValue"])
        v === nothing ? push!(bad, (l, y, string(r["DataValue"]))) : (out[(l, y)] = v)
    end
    return out, desc, mult, bad
end

"""
Chained Fisher quantity index of components (V current cost, Q quantity index), equal to 100 at `base`: links forward from the base
and backward before it, with the components that have a nonzero value in one of the two years (rule of the preliminary check).
A link that lacks a value leaves the index missing beyond it.
"""
function fisher_chain_base(comps, V, Q, years, base)
    function link(y)
        cs = [c for c in comps if get(V, (c, y - 1), 0.0) != 0 || get(V, (c, y), 0.0) != 0]
        isempty(cs) && return nothing
        all(c -> haskey(V, (c, y - 1)) && haskey(V, (c, y)) && haskey(Q, (c, y - 1)) && haskey(Q, (c, y)), cs) || return nothing
        p0(c) = V[(c, y - 1)] / Q[(c, y - 1)]; p1(c) = V[(c, y)] / Q[(c, y)]
        L = sum(p0(c) * Q[(c, y)] for c in cs) / sum(p0(c) * Q[(c, y - 1)] for c in cs)
        P = sum(p1(c) * Q[(c, y)] for c in cs) / sum(p1(c) * Q[(c, y - 1)] for c in cs)
        return sqrt(L * P)
    end
    idx = Dict{Int,Float64}(base => 100.0)
    for y in (base + 1):last(years)
        haskey(idx, y - 1) || break
        l = link(y); l === nothing && break
        idx[y] = idx[y - 1] * l
    end
    for y in base:-1:(first(years) + 1)
        haskey(idx, y) || break
        l = link(y); l === nothing && break
        idx[y - 1] = idx[y] / l
    end
    return idx
end

const FA_TYPES = Dict("E" => "E", "S" => "S", "N" => "I")         # BEA suffix of the industry tables (I = intellectual property)

"""Fixed Assets of the 32 groups, years of `cfg`: E, S, N separately and the aggregates E+S and E+S+N."""
function fixed_assets_s32(cfg, root, cls)
    fc = cfg["fixed_assets"]; years = cfg["years"]["first"]:cfg["years"]["last"]; base = cfg["years"]["fisher_base"]
    mp = TOML.parsefile(joinpath(REPO_ROOT, fc["mapping"]))
    T = Dict{String,Any}()
    tab(id) = get!(T, id) do
        t = fa_table_years(pp3_archived(root, fc["release"], "api/raw/FixedAssets/$(id).json"), years)
        for (l, y, raw) in t[4]
            card!("P2", "Fixed Assets $id riga $l anno $y", "cella non numerica ($raw): non convertita in zero", "scheda P2 di S32-PP2")
        end
        t
    end
    rows = Vector{Vector{Any}}(); lines = Vector{Vector{Any}}()
    # components: (type, tag, stock table, quantity table, depreciation table, investment table, line)
    for g in cls.groups
        comps = Tuple{String,String,String,String,String,String,Int}[]
        if g == "HSG"
            r = fc["residential"]; l = only(mp["residenziale"]["HSG"])
            push!(comps, ("ES", "R$l", r["stock"], r["quantity"], r["depreciation"], r["investment"], l))
            src = "residenziale (tavole 5.1, 5.2, 5.4, 5.7, riga $l)"
        elseif g == "GOV"
            r = fc["government"]
            for (ty, l) in sort(collect(fc["government_lines"]); by = first)
                push!(comps, (ty, "$(ty)$l", r["stock"], r["quantity"], r["depreciation"], r["investment"], l))
            end
            src = "pubblico (tavole 7.1, 7.2, 7.3, 7.5, righe E $(fc["government_lines"]["E"]), S $(fc["government_lines"]["S"]), N $(fc["government_lines"]["N"]))"
        else
            r = fc["industry"]; ls = mp["industria"][g]
            for ty in ("E", "S", "N"), l in ls
                sfx = FA_TYPES[ty]
                push!(comps, (ty, "$(ty)$l", r["stock"] * sfx, r["quantity"] * sfx, r["depreciation"] * sfx, r["investment"] * sfx, l))
            end
            src = "industria (tavole 3.1, 3.2, 3.4, 3.7, varianti E, S, I; righe $(join(ls, ",")))"
        end
        V = Dict{Tuple{String,Int},Float64}(); Q = Dict{Tuple{String,Int},Float64}()
        Dp = Dict{Tuple{String,Int},Float64}(); In = Dict{Tuple{String,Int},Float64}()
        for (ty, tag, ts, tq, td, ti, l) in comps
            for (D, t) in ((V, ts), (Q, tq), (Dp, td), (In, ti)), y in years
                v = get(tab(t)[1], (l, y), nothing); v === nothing || (D[(tag, y)] = v)
            end
            push!(lines, Any[g, ty, ts, l, tab(ts)[2][l]])
        end
        sets = g == "HSG" ? [("ES", ["ES"])] : [("E", ["E"]), ("S", ["S"]), ("N", ["N"]), ("ES", ["E", "S"]), ("ESN", ["E", "S", "N"])]
        for (name, tys) in sets
            tags = [c[2] for c in comps if c[1] in tys]
            idx = fisher_chain_base(tags, V, Q, years, base)
            for y in years
                tot(D) = all(t -> haskey(D, (t, y)), tags) ? sum(D[(t, y)] for t in tags) : missing
                st = all(t -> haskey(V, (t, y)) && haskey(Q, (t, y)) && haskey(Dp, (t, y)) && haskey(In, (t, y)), tags) && haskey(idx, y) ? "completa" : "valore_mancante"
                st == "valore_mancante" && card!("L-PP3-F0-FA", "Fixed Assets $g $name $y", "valore o indice mancante: lasciato vuoto", "da approvare")
                push!(rows, Any[g, name, y, tot(V), get(idx, y, missing), tot(In), tot(Dp), st, src])
            end
        end
        if g == "HSG"
            card!("L-PP3-F0-HSG", "Fixed Assets HSG", "le tavole 5.x danno il capitale residenziale senza separare E e S; N non pertinente: si registra solo E+S", "da approvare")
            for (name, why) in (("E", "non_separato_nella_fonte"), ("S", "non_separato_nella_fonte"), ("N", "non_pertinente"), ("ESN", "non_pertinente"))
                for y in years; push!(rows, Any[g, name, y, missing, missing, missing, missing, why, src]); end
            end
        end
    end
    return rows, lines
end
const FA_HEADER = ["s32", "asset_type", "year", "net_stock_current_cost_million", "quantity_index_$(2013)_100", "investment_million",
                   "depreciation_million", "status", "source"]

# ------------------------------------------------------------------------------------------------------------
# G.17, EIA, Detail 2017.

function g17_rows(cfg, root)
    gc = cfg["g17"]; years = cfg["years"]["first"]:cfg["years"]["last"]
    rel(p) = (parts = split(p, "/"); (join(parts[1:2], "/"), join(parts[3:end], "/")))
    cap = g17_monthly(pp3_archived(root, rel(gc["capacity"])...), years); util = g17_monthly(pp3_archived(root, rel(gc["utilization"])...), years)
    rows = Vector{Vector{Any}}(); ann = Vector{Vector{Any}}()
    for s in gc["series"], y in years
        (haskey(cap, s) && haskey(cap[s], y) && haskey(util, s) && haskey(util[s], y)) ||
            (card!("L-PP3-F0-G17", "G.17 $s $y", "serie mancante nel file d'archivio", "da approvare"); continue)
        for m in 1:12
            push!(rows, Any[s, y, m, cap[s][y][m], util[s][y][m], cap[s][y][m] * util[s][y][m] / 100])
        end
        push!(ann, Any[s, y, sum(cap[s][y]) / 12, sum(util[s][y]) / 12, sum(cap[s][y] .* util[s][y] ./ 100) / 12, cap[s][y][12]])
    end
    return rows, ann
end
const G17_HEADER = ["series", "year", "month", "capacity_index", "utilization_percent", "production_index_capacity_x_utilization"]
const G17_ANNUAL_HEADER = ["series", "year", "capacity_index_mean", "utilization_percent_mean", "production_index_mean", "capacity_index_december"]

function eia_rows(cfg, root)
    ec = cfg["eia"]; years = cfg["years"]["eia_first"]:cfg["years"]["last"]
    wb = XLSX.readxlsx(pp3_archived(root, ec["release"], ec["file"]))
    m = XLSX.getdata(wb[ec["sheet"]])
    sect = [strip(string(ismissing(x) ? "" : x)) for x in m[1, :]]; meas = [strip(string(ismissing(x) ? "" : x)) for x in m[2, :]]
    units = [strip(string(ismissing(x) ? "" : x)) for x in m[3, :]]
    # forward-fill the sector header (merged cells)
    cur = ""; for j in eachindex(sect); sect[j] == "" ? (sect[j] = cur) : (cur = sect[j]); end
    rows = Vector{Vector{Any}}(); seen = Set{Int}()
    for i in 4:size(m, 1)
        (ismissing(m[i, 1]) || ismissing(m[i, 2])) && continue
        y = Int(m[i, 1]); st = strip(string(m[i, 2]))
        (st == ec["state"] && y in years) || continue
        push!(seen, y)
        for s in ec["sectors"]
            js = Dict(meas[j] => j for j in eachindex(meas) if sect[j] == s)
            val(k) = (x = m[i, js[k]]; x isa Real ? Float64(x) : (card!("E1", "EIA $s $y $k", "valore non numerico", "scheda E1"); missing))
            push!(rows, Any[y, s, val("Revenues"), val("Sales"), val("Customers"), val("Price"), units[js["Revenues"]], units[js["Sales"]], units[js["Price"]]])
        end
    end
    for y in years; y in seen || card!("E1", "EIA $y", "anno mancante nel file", "scheda E1"); end
    return rows
end
const EIA_HEADER = ["year", "sector", "revenue", "sales", "customers", "price", "revenue_unit", "sales_unit", "price_unit"]

"""Cells of the Detail 2017 tables in the rows and columns of the UTL detail codes, with their source state (no conversion)."""
function detail_utl_rows(cfg, a::IOArchive)
    y = string(cfg["detail"]["year"]); codes = cfg["detail"]["codes"]; rows = Vector{Vector{Any}}()
    for t in ("use", "make", "import")
        s = io_sheet(a, IO_DETAIL[t], y; purpose = "pp3_f0_detail_utl")
        cols = [c for c in s.colcodes if !is_total(c)]
        lab(r) = s.rowlabels[findfirst(==(r), s.rowcodes)]
        for r in codes
            haskey(s.rowindex, r) || error("Detail $t $y: row $r missing")
            for c in cols
                k, v, raw = classify_cell(cell(s, r, c))
                push!(rows, Any[t, y, "riga", r, lab(r), c, string(k), v, raw])
            end
        end
        t == "import" && continue
        for c in codes
            haskey(s.colindex, c) || error("Detail $t $y: column $c missing")
            for r in s.rowcodes
                k, v, raw = classify_cell(cell(s, r, c))
                push!(rows, Any[t, y, "colonna", r, lab(r), c, string(k), v, raw])
            end
        end
    end
    nd = count(r -> r[7] == "dots", rows)
    nd > 0 && card!("P2", "Detail $y righe e colonne UTL", "$nd celle \"...\" lasciate come tali, non convertite in zero", "scheda P2 di S32-PP2")
    return rows
end
const DETAIL_HEADER = ["table", "year", "cut", "row_code", "row_label", "col_code", "cell_state", "value_million", "raw"]

# ------------------------------------------------------------------------------------------------------------
# Hours (rule L10-L11 of S32-PP1 as used by the F2 of S32-PP2, year by year).

function hours_rows(cfg, a::IOArchive, d2s, cls, f2cfg, hpath)
    years = cfg["years"]["first"]:cfg["years"]["last"]; bench_all = f2cfg["origins"]["benchmark"]
    cfgio = Dict("io" => Dict("use_detail" => IO_DETAIL["use"], "use_summary" => IO_SUMMARY["use"]))
    G = cls.groups; xdummy = Dict(g => 1.0 for g in G)     # x enters only l and the sensitivity, which F0 does not keep
    rows = Vector{Vector{Any}}()
    for y in years
        bs = [b for b in bench_all if b <= y]; bench = isempty(bs) ? nothing : maximum(bs)
        hc = deepcopy(f2cfg); hc["hours"]["year"] = y
        comp_re = summary_compensation(a, cfgio, y, ["HS", "ORE"])
        comp_bmr = bench === nothing ? Dict("BMR" => 1.0, "CONR" => 1.0) : detail_compensation(a, cls, cfgio, d2s, bench, "23")
        h, _, _ = hours_by_group(hpath, hc, comp_bmr, comp_re, xdummy, G)
        for g in G
            if g in ("BMR", "CONR") && bench === nothing
                push!(rows, Any[y, g, missing, "non_separabile_senza_benchmark_Detail", missing]); continue
            end
            push!(rows, Any[y, g, h[g], "regola_F2_PP2", bench === nothing ? missing : bench])
        end
        bench === nothing && push!(rows, Any[y, "SPLIT_23", h["BMR"] + h["CONR"], "totale_NAICS_23_non_separato", missing])
    end
    first_b = minimum(bench_all)
    first(years) < first_b && card!("L-PP3-F0-ORE", "ore di BMR e CONR $(first(years))-$(first_b - 1)",
        "la regola L11 richiede la Use Detail dell'ultimo benchmark <= anno; i benchmark 1997 e 2002 non sono nell'archivio: si registra il totale NAICS 23",
        "da approvare")
    return rows
end
const HOURS_HEADER = ["year", "s32", "hours_million", "rule", "detail_benchmark"]

function pilot_hours_rows(cfg, hpath)
    years = cfg["years"]["first"]:cfg["years"]["last"]; codes = cfg["hours"]["pilot_naics"]
    m = XLSX.getdata(XLSX.readxlsx(hpath)["MachineReadable"]); rows = Vector{Vector{Any}}(); found = Set{Tuple{String,Int}}()
    for i in 2:size(m, 1)
        (m[i, 5] == "All workers" && m[i, 6] == "Hours worked" && m[i, 7] == "Millions of hours") || continue
        c = string(m[i, 2]); y = Int(m[i, 8]); (c in codes && y in years) || continue
        push!(rows, Any[y, c, string(m[i, 3]), Float64(m[i, 9])]); push!(found, (c, y))
    end
    for c in codes, y in years; (c, y) in found || card!("L-PP3-F0-ORE", "ore NAICS $c $y", "valore mancante nel file BLS", "da approvare"); end
    return sort(rows; by = r -> (r[1], r[2]))
end

# ------------------------------------------------------------------------------------------------------------
# The phase.

"""S32 key of a register row compared with the F0 table: groups of a split family share the family key."""
function split_family(cls)
    fam = Dict{String,String}()
    for (p, d) in cls.split_detail
        for g in values(d); fam[g] = "SPLIT_" * p; end
        fam[cls.split_residual[p]] = "SPLIT_" * p
    end
    return fam
end

function build_pp3_f0(; repo::AbstractString = REPO_ROOT)
    empty!(PP3F0_SOURCES); empty!(PP3F0_CARDS); empty!(READ_LOG)
    started = now(UTC)
    cfg = TOML.parsefile(joinpath(repo, "config", "pp3", "f0.toml")); root = cfg["paths"]["archive_root"]
    sha256_file(joinpath(repo, cfg["meta"]["contract_file"])) == cfg["meta"]["contract_sha256"] || error("contract differs: F0 stopped")
    head, dirty = git_state(repo); isempty(dirty) || error("F0 refused: uncommitted code changes ($(join(dirty, ", ")))")
    out = joinpath(repo, cfg["paths"]["out"]); rm(out; force = true, recursive = true); mkpath(out)
    WO(f, h, r) = write_csv(joinpath(out, f), h, r)
    checks = Vector{Vector{Any}}(); chk!(name, ok, detail) = (push!(checks, Any[name, ok, detail]); ok)

    # Mapping of the preliminary check, unchanged.
    fc = cfg["fixed_assets"]
    sha256_file(joinpath(repo, fc["mapping"])) == fc["mapping_sha256"] == sha256_file(normpath(joinpath(repo, fc["mapping_origin"]))) ||
        error("Fixed Assets mapping differs from the preliminary check: F0 stopped")
    prel = normpath(joinpath(repo, "..", "s32_pp3_preliminari"))
    startswith(readchomp(`git -C $prel rev-parse HEAD`), fc["mapping_origin_commit"]) && isempty(readchomp(`git -C $prel status --porcelain`)) ||
        error("s32_pp3_preliminari is not at $(fc["mapping_origin_commit"]) or has changes: F0 stopped")

    # S32-PP2 inputs: same bytes as the closed repository.
    pc = cfg["pp2"]; pp2 = normpath(joinpath(repo, pc["repository"]))
    readchomp(`git -C $pp2 rev-parse HEAD`) == pc["commit"] && isempty(readchomp(`git -C $pp2 status --porcelain`)) ||
        error("s32_pp2 is not at the closing commit or has changes: F0 stopped")
    pp2rows = Vector{Vector{Any}}()
    for f in pc["files"]
        here = sha256_file(joinpath(repo, f)); there = bytes2hex(sha256(read(`git -C $pp2 show $(pc["commit"]):$f`)))
        push!(pp2rows, Any[f, here, there, here == there])
    end
    chk!("input di S32-PP2 uguali al repository chiuso", all(r -> r[4], pp2rows), "$(count(r -> r[4], pp2rows)) file su $(length(pp2rows))") ||
        error("S32-PP2 inputs differ: F0 stopped")
    cfg0 = TOML.parsefile(joinpath(repo, "config", "f0.toml")); f2cfg = TOML.parsefile(joinpath(repo, "config", "f2.toml"))
    srcs = verify_sources(cfg0, TOML.parsefile(joinpath(repo, "config", "sources.toml")))
    used_ids = ("BEA_IO_MUI_ZIP", "BLS_HOURS_DETAILED")
    for id in used_ids
        s = only(x for x in srcs if x["id"] == id)
        s["status"] == "verified" || error("source $id not verified: F0 stopped")
        push!(PP3F0_SOURCES, Any["sources.toml di S32-PP2", id * ": " * s["path"], filesize(s["path"]), s["sha256"], "verificato da verify_sources di S32-PP2"])
    end
    cls = load_classification(joinpath(repo, "config", "s32_classification.toml"))
    yrs = cfg["years"]["first"]:cfg["years"]["last"]

    # 1. Fixed Assets.
    fa, falines = fixed_assets_s32(cfg, root, cls)
    WO("fixed_assets_s32.csv", FA_HEADER, fa); WO("fixed_assets_righe_usate.csv", ["s32", "asset_type", "table", "line", "line_description"], falines)
    pr = read_csv_dicts(normpath(joinpath(repo, fc["preliminary_table"])))
    dmax = 0.0; ncmp = 0
    for r in pr
        y = parse(Int, r["year"]); g = r["s32"]
        es = only(x for x in fa if x[1] == g && x[2] == "ES" && x[3] == y)
        pairs = [(es[4], r["net_stock_ES_current_cost_million"]), (es[5], r["Kq_ES_2013_100"]), (es[6], r["investment_ES_million"]), (es[7], r["depreciation_ES_million"])]
        if g != "HSG"
            esn = only(x for x in fa if x[1] == g && x[2] == "ESN" && x[3] == y)
            append!(pairs, [(esn[4], r["net_stock_ESN_current_cost_million_diagnostic"]), (esn[5], r["Kq_ESN_2013_100_diagnostic"])])
        end
        for (a_, b_) in pairs
            b_ == "" && continue
            ncmp += 1; dmax = max(dmax, abs(a_ - parse(Float64, b_)) / max(1.0, abs(parse(Float64, b_))))
        end
    end
    chk!("Fixed Assets 2013-2018 uguali alla verifica preliminare", dmax <= 1e-12, "$ncmp confronti, scarto relativo massimo $(dmax)")
    fa_years = Set(r[3] for r in fa); chk!("Fixed Assets 1997-2018 per i 32 gruppi", fa_years == Set(yrs) && length(Set(r[1] for r in fa)) == 32, "")

    # 2. G.17.
    g17m, g17a = g17_rows(cfg, root)
    WO("g17_mensile.csv", G17_HEADER, g17m); WO("g17_annuale.csv", G17_ANNUAL_HEADER, g17a)
    pu = read_csv_dicts(joinpath(prel, "data", "passo1", "g17_UTL.csv")); pb = read_csv_dicts(joinpath(prel, "data", "passo1", "g17_utilizzo_industria_totale.csv"))
    d1 = maximum(abs(only(x[4] for x in g17a if x[1] == "G2211A2" && x[2] == parse(Int, r["origin"])) / 100 - parse(Float64, r["utilization_tau"])) for r in pu)
    d2 = maximum(abs(only(x[4] for x in g17a if x[1] == "B50001" && x[2] == parse(Int, r["year"])) - parse(Float64, r["utilization_B50001_annual_mean"])) for r in pb)
    chk!("G.17: utilizzo annuo uguale alla verifica preliminare", max(d1, d2) <= 1e-12, "G2211A2 $(d1), B50001 $(d2)")

    # 3. f^exo components by product and year (S32-PP2 F0 aggregation, value under card P2), with two controls.
    a = IOArchive("BEA_IO_MUI_ZIP", only(x for x in srcs if x["id"] == "BEA_IO_MUI_ZIP")["path"])
    use0 = read_csv_dicts(joinpath(repo, "data", "plan", "f0", "use_s32.csv"))
    imp0 = read_csv_dicts(joinpath(repo, "data", "plan", "f0", "import_s32.csv"))
    tot0 = read_csv_dicts(joinpath(repo, "data", "plan", "f0", "published_totals.csv"))
    rebuilt = Dict("use" => 0, "import" => 0, "totals" => 0); mism = String[]
    key(r) = (r["year"], r["row_s32"], r["column"])
    fmt(x) = ismissing(x) ? "" : x isa AbstractFloat && isinteger(x) && abs(x) < 1e15 ? string(Int(x)) : string(x)
    u0 = Dict(key(r) => r for r in use0); i0 = Dict(key(r) => r for r in imp0); t0 = Dict((r["year"], r["item"], r["s32"]) => r for r in tot0)
    for y in yrs
        sh = Dict(t => io_sheet(a, IO_SUMMARY[t], string(y); purpose = "pp3_f0_rebuild") for t in ("use", "make", "import"))
        for (t, ref) in (("use", u0), ("import", i0))
            _, holds = line_checks(sh[t], t, y)
            for r in aggregate_table(sh[t], t, y, cls, holds)
                k = (string(r[1]), r[2], r[3]); x = get(ref, k, nothing)
                ok = x !== nothing && all(i -> (v = r[i]; s = x[AGG_HEADER[i]]; ismissing(v) ? s == "" : (v isa Real ? (s != "" && parse(Float64, s) == v) : string(v) == s)), 4:11)
                ok ? (rebuilt[t] += 1) : push!(mism, "$t $k")
            end
        end
        for r in published_totals(sh["use"], sh["make"], sh["import"], y, cls)
            x = get(t0, (string(r[1]), r[2], r[3]), nothing)
            ok = x !== nothing && (ismissing(r[4]) ? x["value_million_usd"] == "" : parse(Float64, x["value_million_usd"]) == r[4])
            ok ? (rebuilt["totals"] += 1) : push!(mism, "totals $(r[1:3])")
        end
    end
    chk!("tavole S32 di PP2 (Use, Import, totali) ricostruite dall'archivio 1997-2018",
         isempty(mism) && rebuilt["use"] == length(use0) && rebuilt["import"] == length(imp0) && rebuilt["totals"] == length(tot0),
         "use $(rebuilt["use"]), import $(rebuilt["import"]), totali $(rebuilt["totals"]) righe uguali; diverse: $(length(mism))") ||
        error("PP2 tables not reproduced from the archive: $(join(first(mism, 5), "; ")): F0 stopped")
    comp(c) = c == "F030" ? "scorte" : c == "F040" ? "esportazioni" : c in ("F02R",) ? "abitativo" : c == "F02N" ? "IPP_privati" : "investimento_pubblico"
    fx = Vector{Vector{Any}}()
    for r in use0
        r["column"] in cfg["fexo"]["columns"] || continue
        v = r["value_under_P2_proposal"]
        v == "" && card!("P2", "f^exo $(r["year"]) $(r["row_s32"]) $(r["column"])", "puntini non verificati: valore lasciato vuoto", "scheda P2 di S32-PP2")
        push!(fx, Any[parse(Int, r["year"]), r["row_s32"], r["column"], comp(r["column"]), v == "" ? missing : parse(Float64, v), r["status"],
                      r["value_million_usd"] == "" ? missing : parse(Float64, r["value_million_usd"])])
    end
    WO("fexo_componenti_s32.csv", ["year", "s32_key", "column", "component", "value_million", "status", "value_published_million"], fx)
    reg = read_csv_dicts(joinpath(repo, cfg["fexo"]["register"])); fam = split_family(cls)
    A = Dict{Tuple{Int,String,String},Float64}(); B = Dict{Tuple{Int,String,String},Float64}()
    for r in reg
        r["column"] in cfg["fexo"]["columns"] || continue          # product rows: name = column; Used and Other: name Used_<column>
        k = (parse(Int, r["origin"]), r["column"], get(fam, r["s32"], r["s32"])); A[k] = get(A, k, 0.0) + parse(Float64, r["value"])
    end
    for r in fx
        r[1] in cfg["years"]["origins"] || continue
        k = (r[1], r[3], get(fam, r[2], r[2])); B[k] = get(B, k, 0.0) + (ismissing(r[5]) ? NaN : r[5])
    end
    ks = union(keys(A), keys(B)); dmax = 0.0; nbad = 0
    for k in ks
        av = get(A, k, 0.0); bv = get(B, k, 0.0); d = abs(av - bv) / max(1.0, abs(av))
        (isnan(d) || d > 1e-9) && (nbad += 1); isnan(d) || (dmax = max(dmax, d))
    end
    chk!("f^exo 2014-2018 uguale al registro della F2 di PP2 (gruppi; famiglie dei codici suddivisi)", nbad == 0,
         "$(length(ks)) confronti per origine, colonna e gruppo, scarto relativo massimo $(dmax)") || error("f^exo differs from the PP2 register: F0 stopped")

    # 4. Imports by product and import shares (rule of the F2 of PP2), total by year.
    hist = import_share_history(a, cls, yrs)
    WO("importazioni_s32.csv", ["year", "s32_key", "imports_million", "commodity_output_million", "import_share", "rows_zero_P2_b"], hist)
    WO("importazioni_totali.csv", ["year", "imports_million", "commodity_output_million"],
       [Any[y, sum(r[3] for r in hist if r[1] == y), sum(r[4] for r in hist if r[1] == y)] for y in yrs])
    h0 = read_csv_dicts(joinpath(repo, "data", "plan", "f2", "import_share_history.csv"))
    hk = Dict((r["year"], r["s32_key"]) => r for r in h0)
    okh = length(h0) == length(hist) && all(r -> (x = get(hk, (string(r[1]), r[2]), nothing); x !== nothing && parse(Float64, x["imports_m"]) == r[3] &&
                                                   parse(Float64, x["commodity_output_q"]) == r[4] && parse(Float64, x["share"]) == r[5]), hist)
    chk!("importazioni e quote uguali a import_share_history della F2 di PP2", okh, "$(length(hist)) righe")

    # 5. Hours by S32 group (rule of PP2), and NAICS 2211-2213 for the pilot.
    d2s, _ = detail_to_summary(a, IO_DETAIL["use"])
    hpath = only(x for x in srcs if x["id"] == "BLS_HOURS_DETAILED")["path"]
    hr = hours_rows(cfg, a, d2s, cls, f2cfg, hpath)
    WO("ore_s32.csv", HOURS_HEADER, hr)
    WO("ore_naics_utl_pilota.csv", ["year", "naics", "industry", "hours_million"], pilot_hours_rows(cfg, hpath))
    li = read_csv_dicts(joinpath(repo, "data", "plan", "f2", "labor_intensity_by_origin.csv"))
    dh = maximum(abs(only(x[3] for x in hr if x[1] == parse(Int, r["origin"]) && x[2] == r["s32"]) - parse(Float64, r["hours_million"]))
                 for r in li if r["kind"] == "centrale")
    chk!("ore 2014-2018 uguali alla F2 di PP2", dh == 0.0, "scarto massimo $(dh) milioni di ore")

    # 6. Detail 2017 for the split of UTL; 7. EIA.
    det = detail_utl_rows(cfg, a)
    WO("detail_2017_utl.csv", DETAIL_HEADER, det)
    chk!("Detail 2017: righe e colonne 221100, 221200, 221300 presenti in Make, Use e Import", true,
         "$(length(det)) celle, $(count(r -> r[7] == "numeric", det)) numeriche, $(count(r -> r[7] == "dots", det)) \"...\", $(count(r -> r[7] == "blank", det)) vuote")
    chk!("Detail 2017: concordanza Detail-Summary dei tre codici al codice 22", all(c -> get(d2s, c, "") == "22", cfg["detail"]["codes"]), "")
    eia = eia_rows(cfg, root)
    WO("eia_vendite_ricavi_usa.csv", EIA_HEADER, eia)
    dsum = 0.0; dpr = 0.0
    for y in unique(r[1] for r in eia)
        R = [r for r in eia if r[1] == y]; tot = only(r for r in R if r[2] == "TOTAL"); sec = [r for r in R if r[2] != "TOTAL"]
        dsum = max(dsum, abs(sum(r[3] for r in sec) - tot[3]) / tot[3], abs(sum(r[4] for r in sec) - tot[4]) / tot[4])
        for r in R; r[4] > 0 && (dpr = max(dpr, abs(100 * r[3] * 1000 / (r[4] * 1000) - r[6]))); end
    end
    chk!("EIA: somma dei quattro settori uguale al totale (ricavi e vendite)", dsum <= 1e-6, "scarto relativo massimo $(dsum)")
    chk!("EIA: prezzo = ricavi / vendite entro l'arrotondamento a 0,01 centesimi", dpr <= 0.005 + 1e-9, "scarto massimo $(dpr) centesimi per kWh")

    # 8. Documents (par. 13) and PP2 inputs.
    docs = [Any[f, sha256_file(normpath(joinpath(repo, cfg["documents"]["dir"], f)))] for f in cfg["documents"]["files"]]
    WO("documenti_progetto.csv", ["file", "sha256"], docs)
    WO("input_PP2.csv", ["path", "sha256_s32_pp3", "sha256_s32_pp2_9505ebf", "equal"], pp2rows)

    # Temporal wall: no year after the last origin in the package.
    for f in readdir(out)
        h, rr = read_csv(joinpath(out, f)); k = findfirst(==("year"), h); k === nothing && continue
        maximum(parse(Int, r[k]) for r in rr if r[k] != "") <= cfg["years"]["last"] || error("temporal wall: $f has a year after $(cfg["years"]["last"])")
    end
    chk!("nessun anno successivo al 2018 nel pacchetto", true, "")
    cards = unique(PP3F0_CARDS)
    WO("schede_aperte.csv", ["card", "object", "detail", "rule"], cards)
    WO("controlli.csv", ["check", "passed", "detail"], checks)
    WO("fonti_archivio.csv", ["release", "path", "bytes", "sha256", "check"], PP3F0_SOURCES)
    return Dict{String,Any}("started_utc" => string(started), "finished_utc" => string(now(UTC)), "commit" => head, "checks" => checks,
                            "cards" => cards, "out" => out)
end
