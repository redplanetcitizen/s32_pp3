# Availability of the price bridges required by par. 6.6 (2017 and 2018), and comparison of the
# consumption column totals with independently published NIPA totals. Nothing here builds a
# deflator: F0 shows which inputs exist; the deflator itself is a proxy to approve (card L08).

function bea_api_rows(path::AbstractString)
    res = JSON.parsefile(path)["BEAAPI"]["Results"]
    results = res isa AbstractVector ? res : [res]
    data = Any[]; notes = String[]
    for r in results
        append!(data, get(r, "Data", Any[]))
        for n in get(r, "Notes", Any[])
            push!(notes, String(get(n, "NoteText", "")))
        end
    end
    return data, notes
end

function parse_bea_number(s)
    t = replace(strip(string(s)), "," => "")
    v = tryparse(Float64, t)
    return v
end

annual(p) = occursin(r"^\d{4}$", string(p))
srcpath(srcs, id) = only(s["path"] for s in srcs if s["id"] == id)

"""Annual NIPA line values in millions of dollars (UNIT_MULT gives the power of ten)."""
function nipa_lines(path)
    data, notes = bea_api_rows(path)
    lines = Dict{Int,Dict{String,Any}}()
    for r in data
        annual(r["TimePeriod"]) || continue
        ln = parse(Int, string(r["LineNumber"]))
        e = get!(lines, ln) do
            Dict{String,Any}("desc" => String(r["LineDescription"]), "series" => String(r["SeriesCode"]), "values" => Dict{Int,Float64}())
        end
        v = parse_bea_number(r["DataValue"])
        v === nothing && continue
        mult = parse(Int, string(get(r, "UNIT_MULT", "6")))
        e["values"][parse(Int, string(r["TimePeriod"]))] = v * 10.0^(mult - 6)
    end
    return lines, notes
end

"""Line number of `child` that follows the line described as `parent` (NIPA tables are ordered)."""
function line_after(lines, parent::AbstractString, child::AbstractString)
    order = sort(collect(keys(lines)))
    i = findfirst(l -> lines[l]["desc"] == parent, order)
    i === nothing && error("NIPA line '$parent' not found")
    j = findfirst(l -> lines[l]["desc"] == child, order[i+1:end])
    j === nothing && error("NIPA line '$child' after '$parent' not found")
    return order[i+j]
end

function independent_totals(f0cfg, srcs, column_totals, outdir)
    pce, pce_notes = nipa_lines(srcpath(srcs, "NIPA_T20405"))
    gov, gov_notes = nipa_lines(srcpath(srcs, "NIPA_T30905"))
    targets = [
        ("F010", "NIPA_T20405", pce, 1),
        ("F06C", "NIPA_T30905", gov, line_after(gov, "National defense", "Consumption expenditures")),
        ("F07C", "NIPA_T30905", gov, line_after(gov, "Nondefense", "Consumption expenditures")),
        ("F10C", "NIPA_T30905", gov, line_after(gov, "State and local", "Consumption expenditures")),
    ]
    io_total = Dict((r[1], r[2]) => r[8] for r in column_totals)
    rows = Vector{Vector{Any}}()
    for y in f0cfg["years"]["first"]:f0cfg["years"]["last"], (col, sid, lines, ln) in targets
        nv = get(lines[ln]["values"], y, missing)
        iv = get(io_total, (y, col), missing)
        d = ismissing(nv) || ismissing(iv) ? missing : iv - nv
        pct = ismissing(d) ? missing : 100 * d / nv
        push!(rows, Any[y, col, iv, sid, ln, lines[ln]["desc"], lines[ln]["series"], nv, d, pct,
                        "informativo: release diverse (I-O settembre 2025, NIPA agosto 2026); nessun aggiustamento"])
    end
    write_csv(joinpath(outdir, "check_independent_totals.csv"),
              ["year", "column", "io_column_total", "nipa_source", "nipa_line", "nipa_description", "nipa_series",
               "nipa_value_million_usd", "io_minus_nipa", "io_minus_nipa_pct", "reading"], rows)
    return rows, vcat(pce_notes, gov_notes)
end

function price_bridge_availability(a::IOArchive, f0cfg, srcs, outdir, summary_industries)
    years = f0cfg["years"]["price_bridge_years"]
    rows = Vector{Vector{Any}}()
    # `nexp` missing: a count of available rows, with no fixed expected number.
    push_row!(src, item, y, n, nexp, note; avail = ismissing(nexp) ? n > 0 : (n >= nexp && nexp > 0)) =
        push!(rows, Any[src, item, y, avail, n, nexp, note])

    # PCE category price indexes (underlying detail) and their nominal counterpart.
    for (sid, item) in (("NIUD_U20404", "PCE price index by category (2017=100)"), ("NIUD_U20405", "PCE by category, millions of current dollars"))
        lines, notes = nipa_lines(srcpath(srcs, sid))
        for y in years
            without = sort([ln for (ln, l) in lines if !haskey(l["values"], y)])
            desc = join(["$ln $(lines[ln]["desc"])" for ln in without], "; ")
            push_row!(sid, item, y, length(lines) - length(without), length(lines),
                      "linee senza valore annuale: " * (isempty(desc) ? "nessuna" : desc); avail = length(without) < length(lines))
        end
    end
    # Government consumption price indexes, the three components of par. 2.
    gp, gnotes = nipa_lines(srcpath(srcs, "NIPA_T30904"))
    for (lab, parent) in (("F06C", "National defense"), ("F07C", "Nondefense"), ("F10C", "State and local"))
        ln = line_after(gp, parent, "Consumption expenditures")
        for y in years
            push_row!("NIPA_T30904", "Government consumption price index $lab (line $ln)", y,
                      haskey(gp[ln]["values"], y) ? 1 : 0, 1, "indice diretto della componente, non per prodotto")
        end
    end
    # Industry gross output price indexes (summary) and the five split activities (detail).
    for (sid, item, codes) in (("GDPBI_T18_GO_PRICE", "Gross output price index, 71 summary industries", summary_industries),
                               ("UGDPBI_T240_PRICE_DETAIL", "Gross output price index, split activities", ["230301", "541300", "811100", "811200", "811300"]))
        data, notes = bea_api_rows(srcpath(srcs, sid))
        for y in years
            have = Set{String}()
            for r in data
                string(get(r, "Year", "")) == string(y) && get(r, "Frequency", "A") == "A" || continue
                parse_bea_number(get(r, "DataValue", "")) === nothing && continue
                push!(have, String(r["Industry"]))
            end
            n = count(c -> c in have, codes)
            absent = [c for c in codes if !(c in have)]
            push_row!(sid, item, y, n, length(codes),
                      "prezzi dell'output delle industrie: candidati, non deflatori per prodotto" *
                      (isempty(absent) ? "" : "; assenti: " * join(absent, " ")))
        end
    end
    # PCE bridge (category -> I-O commodity, producer and purchaser values) and the Use table itself.
    pce_entry = srcpath(srcs, "BEA_PCE_BRIDGE_SUMMARY")
    wb = XLSX.readxlsx(pce_entry)
    for y in years
        ok = string(y) in XLSX.sheetnames(wb)
        n = 0
        if ok
            log_read!("BEA_PCE_BRIDGE_SUMMARY", basename(pce_entry), y; purpose = "price_bridge_availability")
            m = XLSX.getdata(wb[string(y)])
            n = count(i -> m[i, 5] isa Real, 1:size(m, 1))
        end
        push_row!("BEA_PCE_BRIDGE_SUMMARY", "PCE bridge sheet $y (rows with producers' value)", y, n, missing,
                  "categoria PCE -> 73 prodotti, valori ai produttori, trasporto e margini")
    end
    for y in years
        s = io_sheet(a, f0cfg["io"]["use_summary"], string(y); purpose = "price_bridge_availability")
        push_row!("BEA_IO_MUI_ZIP", "Use Summary sheet $y (product rows)", y, length(s.rowcodes), 73, "struttura nominale dell'anno")
    end
    write_csv(joinpath(outdir, "price_bridge_availability.csv"),
              ["source", "item", "year", "available", "n_found", "n_expected", "note"], rows)
    return rows
end
