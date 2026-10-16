# F1 inputs: nominal consumption by forecast unit (from the approved F0 package), PCE bridge
# weights by NIPA category, and price indexes. No year after `last_read` is loaded.

"""Bridge column carrying the margin that belongs to each margin unit (transport, wholesale, retail)."""
const MARGIN_COLUMNS = Dict("TRN" => 6, "WHL" => 7, "RET" => 8)

struct Unit
    id::String
    component::String          # "households" or "government"
    codes::Vector{String}      # summary commodity codes
    groups::Vector{String}     # S32 groups fed by the unit
end

struct F1Data
    years::UnitRange{Int}
    units::Vector{Unit}
    nominal::Dict{Tuple{String,Int},Float64}                 # (unit, year) -> million current USD
    weights::Dict{Tuple{String,Int},Dict{Int,Float64}}       # (unit, year) -> NIPA line -> producers' value
    price::Dict{Tuple{Int,Int},Float64}                      # (NIPA line, year) -> T20404 index
    gov_price::Dict{Int,Float64}                             # year -> T30904 consumption index
    sens_price::Dict{Tuple{String,Int},Float64}              # (industry, year) -> gross output price index
    code_nominal::Dict{Tuple{String,Int},Float64}            # (summary code, year) -> F010 value
end

"""Forecast units: whole groups, the split parents (L04-L06), the whole part of PBSR, and GOV (L03)."""
function forecast_units(cls::S32Classification, f1cfg)
    affected = split_affected_groups(cls)
    whole(g) = sort([s for (s, x) in cls.summary_group if x == g])
    units = Unit[]
    for g in cls.groups
        g in affected && continue
        push!(units, Unit(g, "households", whole(g), [g]))
    end
    for p in sort(collect(keys(cls.split_detail)))
        push!(units, Unit("P" * p, "households", [p], split_groups(cls, p)))
    end
    push!(units, Unit(f1cfg["series"]["pbsr_whole_unit"], "households", whole("PBSR"), ["PBSR"]))
    gg = f1cfg["series"]["government_group"]
    push!(units, Unit(gg * "_PUB", "government", whole(gg), [gg]))
    return units
end

unit_columns(u::Unit, f1cfg) = u.component == "households" ? [f1cfg["series"]["households_column"]] :
                                                             f1cfg["series"]["government_columns"]

"""
Nominal series by unit from the F0 cells. A "..." cell counts as zero only where the F0 build
recorded `counted_as_zero` (L02 approved, conditions verified); any other missing cell stops F1.
"""
function load_nominal(f0dir, units, f1cfg)
    last = f1cfg["years"]["last_read"]; years = f1cfg["years"]["first"]:last
    zero_ok = Set((parse(Int, r["year"]), r["bea_code"], r["column"])
                  for r in read_csv_dicts(joinpath(f0dir, "l02_dots_conditions.csv")) if r["counted_as_zero"] == "true")
    cell = Dict{Tuple{String,Int,String},Union{Missing,Float64}}()
    for r in read_csv_dicts(joinpath(f0dir, "consumption_cells_summary.csv"))
        y = parse(Int, r["year"]); y <= last || continue
        k = r["cell_kind"]
        cell[(r["bea_code"], y, r["column"])] =
            k == "numeric" ? parse(Float64, r["value_million_usd"]) : k == "blank" ? 0.0 :
            (k == "dots" && (y, r["bea_code"], r["column"]) in zero_ok) ? 0.0 : missing
    end
    nominal = Dict{Tuple{String,Int},Float64}()
    for u in units, y in years
        vs = [cell[(c, y, col)] for c in u.codes for col in unit_columns(u, f1cfg)]
        any(ismissing, vs) && error("missing nominal cell for unit $(u.id) in $y: no approved rule fills it")
        nominal[(u.id, y)] = sum(vs)
    end
    hc = f1cfg["series"]["households_column"]
    code_nominal = Dict((c, y) => v for ((c, y, col), v) in cell if col == hc && !ismissing(v))
    return nominal, code_nominal
end

numcell(x) = x isa Real ? Float64(x) : 0.0

"""PCE bridge weights by unit and category, and purchasers' values by category (for L09)."""
function load_bridge(path, units, years)
    wb = XLSX.readxlsx(path)
    code_unit = Dict(c => u.id for u in units if u.component == "households" for c in u.codes)
    for k in keys(MARGIN_COLUMNS)
        any(u -> u.id == k, units) || error("margin unit $k missing")
    end
    weights = Dict{Tuple{String,Int},Dict{Int,Float64}}()
    purchasers = Dict{Tuple{Int,Int},Float64}()
    categories = Dict{Int,String}()
    for y in years
        log_read!("BEA_PCE_BRIDGE_SUMMARY", basename(path), y; purpose = "f1_deflator_weights")
        m = XLSX.getdata(wb[string(y)])
        for u in units
            u.component == "households" && (weights[(u.id, y)] = Dict{Int,Float64}())
        end
        for i in 1:size(m, 1)
            (m[i, 1] isa Real && m[i, 5] isa Real) || continue
            Int(m[i, 10]) == y || error("bridge sheet $y holds a row of year $(m[i, 10])")
            line = Int(m[i, 1]); code = codestr(m[i, 3])
            categories[line] = strip(string(m[i, 2]))
            purchasers[(line, y)] = get(purchasers, (line, y), 0.0) + numcell(m[i, 9])
            if haskey(code_unit, code)
                d = weights[(code_unit[code], y)]; d[line] = get(d, line, 0.0) + Float64(m[i, 5])
            elseif !(code in SPECIAL_ACCOUNTS)
                error("bridge commodity $code ($y, line $line) belongs to no forecast unit")
            end
            for (uid, col) in MARGIN_COLUMNS
                v = numcell(m[i, col]); v == 0 && continue
                d = weights[(uid, y)]; d[line] = get(d, line, 0.0) + v
            end
        end
    end
    return weights, purchasers, categories
end

"""Annual values of a BEA API table as (line, year) -> value, without unit scaling (index tables)."""
function nipa_index(path, years)
    data, notes = bea_api_rows(path)
    vals = Dict{Tuple{Int,Int},Float64}(); desc = Dict{Int,String}()
    for r in data
        annual(r["TimePeriod"]) || continue
        y = parse(Int, string(r["TimePeriod"])); y in years || continue
        ln = parse(Int, string(r["LineNumber"]))
        desc[ln] = String(r["LineDescription"])
        v = parse_bea_number(r["DataValue"]); v === nothing || (vals[(ln, y)] = v)
    end
    return vals, desc, notes
end

function gdpbi_index(path, years)
    data, _ = bea_api_rows(path)
    out = Dict{Tuple{String,Int},Float64}()
    for r in data
        get(r, "Frequency", "A") == "A" || continue
        y = parse(Int, string(r["Year"])); y in years || continue
        v = parse_bea_number(r["DataValue"]); v === nothing && continue
        out[(String(r["Industry"]), y)] = v
    end
    return out
end

normdesc(s) = lowercase(strip(replace(replace(replace(string(s), r"\s*\([^)]*\)\s*$" => ""), r"['’]" => ""), r"\s+" => " ")))

"""Load every F1 input and the diagnostic tables of the deflator inputs."""
function load_f1_data(cls, f1cfg, f0dir, srcs, outdir)
    ycfg = f1cfg["years"]; years = ycfg["first"]:ycfg["last_read"]
    units = forecast_units(cls, f1cfg)
    nominal, code_nominal = load_nominal(f0dir, units, f1cfg)
    weights, purchasers, categories = load_bridge(srcpath(srcs, "BEA_PCE_BRIDGE_SUMMARY"), units, years)
    price, tdesc, _ = nipa_index(srcpath(srcs, f1cfg["deflators"]["households_price_table"]), years)
    gp, gdesc, _ = nipa_index(srcpath(srcs, f1cfg["deflators"]["government_price_table"]), years)
    gline = minimum(l for (l, d) in gdesc if d == f1cfg["deflators"]["government_price_line_description"])
    gov_price = Dict(y => gp[(gline, y)] for y in years)
    sens = gdpbi_index(srcpath(srcs, f1cfg["deflators"]["sensitivity_price_table"]), years)

    # Category -> price line mapping (by the bridge's own NIPA line number).
    map_rows = Vector{Vector{Any}}()
    used_lines = Set(l for w in values(weights) for (l, v) in w if v != 0)
    for l in sort(collect(keys(categories)))
        have = all(y -> haskey(price, (l, y)), years)
        push!(map_rows, Any[l, categories[l], get(tdesc, l, ""), normdesc(categories[l]) == normdesc(get(tdesc, l, "")),
                            l in used_lines, have])
        l in used_lines && !have && error("price index missing for NIPA line $l ($(categories[l])) with nonzero weight")
    end
    write_csv(joinpath(outdir, "deflator_price_lines.csv"),
              ["nipa_line", "bridge_category", "t20404_description", "description_match_normalized",
               "used_in_weights", "index_all_years"], map_rows)

    # Consistency of the bridge weights with the Use F010 series (same release).
    chk = Vector{Vector{Any}}()
    for u in units, y in years
        u.component == "households" || continue
        bw = sum(values(weights[(u.id, y)]); init = 0.0); n = nominal[(u.id, y)]
        push!(chk, Any[u.id, y, n, bw, bw - n, n == 0 ? missing : 100 * (bw - n) / n])
    end
    write_csv(joinpath(outdir, "deflator_weights_vs_use.csv"),
              ["unit", "year", "use_f010_million_usd", "bridge_producers_value_million_usd", "difference", "difference_pct"], chk)
    write_csv(joinpath(outdir, "forecast_units.csv"), ["unit", "component", "summary_codes", "s32_groups"],
              [Any[u.id, u.component, join(u.codes, ";"), join(u.groups, ";")] for u in units])

    d = F1Data(years, units, nominal, weights, price, gov_price, sens, code_nominal)
    return d, purchasers, categories, gline
end

"""L09: nominal PCE by category in U20405 and T20405 against the purchasers' values of the bridge."""
function l09_comparison(f1cfg, srcs, purchasers, categories, outdir)
    years = f1cfg["years"]["first"]:f1cfg["years"]["last_read"]
    tl, _ = nipa_lines(srcpath(srcs, "NIPA_T20405"))
    ul, _ = nipa_lines(srcpath(srcs, "NIUD_U20405"))
    udesc = Dict{String,Vector{Int}}()
    for (l, e) in ul; push!(get!(udesc, normdesc(e["desc"]), Int[]), l); end
    rows = Vector{Vector{Any}}()
    for l in sort(collect(keys(categories))), y in years
        # "Less:" lines are negative in the bridge and positive in NIPA: compare with the NIPA sign.
        sgn = startswith(categories[l], "Less:") ? -1.0 : 1.0
        b0 = get(purchasers, (l, y), missing)
        b = ismissing(b0) ? missing : sgn * b0
        t = haskey(tl, l) ? get(tl[l]["values"], y, missing) : missing
        cand = get(udesc, normdesc(categories[l]), Int[])
        ulin = length(cand) == 1 ? cand[1] : missing
        u = ismissing(ulin) ? missing : get(ul[ulin]["values"], y, missing)
        dt = ismissing(b) || ismissing(t) ? missing : b - t
        du = ismissing(b) || ismissing(u) ? missing : b - u
        push!(rows, Any[y, l, categories[l], b0, sgn == -1 ? "less_line_sign_reversed" : "same_sign", t, dt, ulin, u, du,
                        ismissing(ulin) ? (isempty(cand) ? "no_U_description_match" : "U_description_ambiguous") : "U_matched"])
    end
    write_csv(joinpath(outdir, "l09_bridge_vs_nipa_nominal.csv"),
              ["year", "nipa_line", "bridge_category", "bridge_purchasers_value", "sign_convention", "t20405_value",
               "bridge_minus_t20405", "u20405_line", "u20405_value", "bridge_minus_u20405", "u20405_match"], rows)
    return rows
end
