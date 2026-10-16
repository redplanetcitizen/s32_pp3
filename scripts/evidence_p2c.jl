# Evidenza per la scheda P2-c (contratto S32-PP2, F2): righe della matrice import in cui le celle "..." nascondono valori.
# Solo lettura delle tavole d'archivio fino al 2014; nessun parametro calcolato. julia --project=. scripts/evidence_p2c.jl
using S32PP2, TOML
using S32PP2: IOArchive, io_sheet, classify_cell, cell, is_total, verify_sources, srcpath, write_csv, read_csv_dicts, s32_of, load_classification

R = S32PP2.REPO_ROOT
cfg = TOML.parsefile(joinpath(R, "config", "f0.toml"))
srcs = verify_sources(cfg, TOML.parsefile(joinpath(R, "config", "sources.toml")))
all(s -> s["status"] == "verified", srcs) || error("sources not verified")
cls = load_classification(joinpath(R, "config", "s32_classification.toml"))
a = IOArchive("BEA_IO_MUI_ZIP", srcpath(srcs, "BEA_IO_MUI_ZIP"))
out = joinpath(R, "receipts", "F2"); mkpath(out)

# Righe che non verificano (F0, line_checks.csv) e anni d'origine interessati.
lc = [r for r in read_csv_dicts(joinpath(R, "data", "plan", "f0", "line_checks.csv")) if r["holds"] == "false" && r["published_kind"] == "numeric"]
write_csv(joinpath(out, "P2c_righe_con_valori_nascosti.csv"), ["year", "row", "n_dots", "numeric_sum", "minus_F050", "hidden", "origin_table"],
          [Any[r["year"], r["code"], r["n_dots"], r["numeric_sum"], r["published_total"], -parse(Float64, r["difference"]),
               parse(Int, r["year"]) in cfg["years"]["origins"]] for r in lc])

# Origine 2014, riga 211: ogni cella "..." con la cella Use corrispondente e la ripartizione nelle tre letture.
y = 2014; p = "211"
im = io_sheet(a, cfg["io"]["import_summary"], string(y)); us = io_sheet(a, cfg["io"]["use_summary"], string(y))
cols = [c for c in im.colcodes if c != "F050" && !is_total(c)]
tot = -classify_cell(cell(im, p, "F050"))[2]
num = sum(classify_cell(cell(im, p, c))[2] for c in cols if classify_cell(cell(im, p, c))[1] == :numeric)
hidden = tot - num
dots = [c for c in cols if classify_cell(cell(im, p, c))[1] == :dots]
uk = Dict(c => classify_cell(cell(us, p, c)) for c in dots)
pos = [c for c in dots if uk[c][1] == :numeric && uk[c][2] > 0]
upos = sum(uk[c][2] for c in pos)
rows = Vector{Vector{Any}}()
for c in dots
    k, v, _ = uk[c]
    a1 = c in pos ? hidden * v / upos : 0.0                       # lettura 1 (proposta)
    a2 = c == "GFGN" ? hidden : 0.0                               # lettura 2: tutto all'industria, niente alle riesportazioni
    push!(rows, Any[y, p, c, startswith(c, "F") ? c : s32_of(cls, c), string(k), ismissing(v) ? missing : v, a1, a2, 0.0])
end
write_csv(joinpath(out, "P2c_riga_211_2014.csv"), ["year", "row", "column", "s32_column", "use_cell_kind", "use_cell_value",
          "reading_1_proportional_to_use", "reading_2_all_to_industry", "reading_3_hidden_left_out"], rows)
println("2014 riga 211: -F050 = $tot, celle numeriche = $num, nascosto = $hidden; celle \"...\" $(length(dots)), con Use > 0: $(join(pos, ", "))")
