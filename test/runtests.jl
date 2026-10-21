# Prove della fase F0 di S32-PP2: contratto, fonti, provenienza da S32-PP1, vincolo temporale, aree separate, nessun dato
# mancante convertito in zero, terminologia, impronte della ricevuta. Nessuna ottimizzazione.

using Test
using TOML
using S32PP2
using S32PP2: read_csv_dicts, read_csv, verify_sources, sha256_file, load_gaps, load_classification, REPO_ROOT

const ROOT = REPO_ROOT
const CFG = TOML.parsefile(joinpath(ROOT, "config", "f0.toml"))
const PLAN = joinpath(ROOT, CFG["areas"]["plan"])
const OBS = joinpath(ROOT, CFG["areas"]["observed"])

# Tutte le fasi dentro un solo testset esterno: un fallimento in una fase non impedisce le fasi successive; il riepilogo
# finale riporta i conteggi per fase (Pass, Fail, Error) e la suite fallisce se una qualsiasi prova fallisce.
@testset "S32-PP2" begin

@testset "S32-PP2 F0" begin

@testset "Contratto e fonti" begin
    @test sha256_file(joinpath(ROOT, "contract", "S32_PP2_Contratto.md")) == "d787435217c97d2e72047893f579a225796ff7b77186b178e14a43501ef00635"
    srcs = verify_sources(CFG, TOML.parsefile(joinpath(ROOT, "config", "sources.toml")))
    @test all(s -> s["status"] == "verified", srcs)
end

@testset "Codice riusato da S32-PP1" begin
    p = TOML.parsefile(joinpath(ROOT, "config", "provenienza_S32PP1.toml"))
    @test p["origine_commit"] == "b1260fbdc0e1e231bfa866f7d2ced28aab36a29a"
    for f in p["file"]
        f["modifica"] == "nessuna" && @test sha256_file(joinpath(ROOT, f["destinazione"])) == f["sha256_origine"]
    end
    @test all(f -> startswith(f["destinazione"], "src/pp1/") ? f["modifica"] == "nessuna" : true, p["file"])
    @test length(load_classification(joinpath(ROOT, "config", "s32_classification.toml")).groups) == 32
end

@testset "Vincolo temporale e aree separate" begin
    last = CFG["years"]["plan_last"]
    for f in readdir(PLAN)
        endswith(f, ".csv") || continue
        h, rows = read_csv(joinpath(PLAN, f))
        for col in ("year", "to_year")
            k = findfirst(==(col), h); k === nothing && continue
            @test maximum(parse(Int, r[k]) for r in rows) <= last
        end
    end
    @test all(r -> r["purpose"] in ("plan", "observed_only"), read_csv_dicts(joinpath(PLAN, "read_log.csv")))
    @test all(r -> r["purpose"] == "observed_only" || parse(Int, r["sheet"]) <= last,
              filter(r -> occursin(r"^\d{4}$", r["sheet"]), read_csv_dicts(joinpath(PLAN, "read_log.csv"))))
    for f in readdir(OBS)
        endswith(f, ".csv") || continue
        @test all(r -> parse(Int, r["year"]) in CFG["years"]["observed"], read_csv_dicts(joinpath(OBS, f)))
    end
    # Nessun modulo del piano legge l'area osservata: solo il costruttore della F0 la scrive.
    for f in readdir(joinpath(ROOT, "src"))
        endswith(f, ".jl") || continue
        txt = read(joinpath(ROOT, "src", f), String)
        f in ("f0_build.jl", "f0_receipt.jl") && continue
        @test !occursin("data/observed", txt) && !occursin("[\"observed\"]", txt)
    end
    by_origin = read_csv_dicts(joinpath(PLAN, "inputs_by_origin.csv"))
    for r in by_origin
        @test all(y -> parse(Int, y) <= parse(Int, r["origin"]), split(r["years"], "-"))
        @test !occursin("observed", r["file"])
    end
end

@testset "Nessun dato mancante diventa zero" begin
    for f in ("use_s32.csv", "make_s32.csv", "import_s32.csv")
        for r in read_csv_dicts(joinpath(PLAN, f))
            nd = parse(Int, r["n_dots"]); nv = parse(Int, r["n_dots_in_verified_lines"])
            @test (r["value_million_usd"] == "") == (nd > 0)
            @test (r["value_under_P2_proposal"] == "") == (nv < nd)
            @test r["status"] == (nd == 0 ? "completa" : nv == nd ? "puntini_P2_verificati" : "puntini_P2_non_verificati")
        end
    end
    for f in (joinpath(PLAN, "consumption_s32.csv"), joinpath(OBS, "observed_consumption_s32.csv"))
        @test all(r -> (r["value_million_usd"] == "") == (parse(Int, r["n_dots"]) > 0), read_csv_dicts(f))
    end
    lc = read_csv_dicts(joinpath(PLAN, "line_checks.csv"))
    @test all(r -> r["holds"] == "false" || abs(parse(Float64, r["difference"])) <= parse(Float64, r["tolerance"]), lc)
    @test all(r -> r["published_kind"] == "numeric" || r["holds"] == "false", lc)
end

@testset "Capacita, prezzi e H" begin
    cap = read_csv_dicts(joinpath(PLAN, "capacity_opening_december_2014.csv"))
    @test length(cap) == 11 && all(r -> r["year"] == "2014" && r["status"] == "calcolata", cap)
    for r in cap
        @test isapprox(parse(Float64, r["C_december_million"]),
                       parse(Float64, r["x_summary_million"]) / parse(Float64, r["g17_output_index_mean"]) * parse(Float64, r["g17_capacity_december"]); rtol = 1e-12)
    end
    tot = Dict((r["year"], r["item"], r["s32"]) => r for r in read_csv_dicts(joinpath(PLAN, "published_totals.csv")))
    @test all(r -> parse(Float64, r["x_summary_million"]) == parse(Float64, tot[("2014", "industry_output_x", r["s32"])]["value_million_usd"]), cap)
    f = read_csv_dicts(joinpath(PLAN, "capacity_price_factors_proposals.csv"))
    @test length(f) == 11 * 4 && all(r -> parse(Int, r["to_year"]) <= 2018, f)
    for r in f
        l, pa, fi = parse.(Float64, (r["laspeyres"], r["paasche"], r["fisher"]))
        @test isapprox(fi, sqrt(l * pa); rtol = 1e-12)
    end
    H = read_csv_dicts(joinpath(PLAN, "labor_supply_H.csv"))
    @test [r["year"] for r in H] == string.(2011:2018)
    @test isapprox(parse(Float64, H[end-1]["H_million_hours"]), 287934.92733795906; rtol = 1e-12)   # H 2017 di L12 in S32-PP1
    @test [r["year"] for r in read_csv_dicts(joinpath(OBS, "observed_labor_supply_H.csv"))] == string.(2015:2019)
end

@testset "Terminologia (par. 0)" begin
    word = "razion" * "ament"
    for d in ("src", "config", "receipts", "data"), (root, _, fs) in walkdir(joinpath(ROOT, d)), f in fs
        any(e -> endswith(f, e), (".jl", ".toml", ".md", ".csv")) || continue
        @test !occursin(word, lowercase(read(joinpath(root, f), String)))
    end
end

@testset "Ricevuta e schede" begin
    m = TOML.parsefile(joinpath(ROOT, "receipts", "F0", "manifest_F0.toml"))
    @test m["phase"] == "F0" && m["status"] == "delivered_pending_approval" && m["lp_solves"] == 0 && m["max_year_read_for_plan"] <= 2018
    for o in vcat(m["plan_outputs"], m["observed_outputs"])
        @test sha256_file(joinpath(ROOT, o["path"])) == o["sha256"]
    end
    @test Set(basename(o["path"]) for o in m["plan_outputs"]) == Set(readdir(PLAN))
    @test Set(basename(o["path"]) for o in m["observed_outputs"]) == Set(readdir(OBS))
    cards = load_gaps(joinpath(ROOT, "config", "schede"))
    @test Set(["L-01", "L-02", "L-03", "P2"]) ⊆ Set(c["id"] for c in cards)
    # Le approvazioni delle schede vengono solo dalle note del committente.
    noted = String[]
    for f in ("F0", "F1", "F2")
        n = joinpath(ROOT, "receipts", f, "approvazione_$(f).toml")
        isfile(n) && append!(noted, get(TOML.parsefile(n), "schede_approvate", String[]))
    end
    for c in cards
        ap = c["approvazione"]
        # Approvazione da una nota del committente, oppure registrata nella scheda su sua dettatura (campo committente).
        @test (ap["approvata"] === true) == (c["id"] in noted || get(ap, "committente", "") == "Francesco Murano")
        @test ap["approvata"] === true ? !isempty(ap["data"]) && !isempty(strip(ap["nota"])) : isempty(ap["data"])
    end
end

end
include("runtests_f1.jl")
include("runtests_f2.jl")
include("runtests_f3.jl")
include("runtests_f4.jl")
include("runtests_f5.jl")
include("runtests_t1.jl")
include("runtests_t2.jl")
include("runtests_t2_engine.jl")
include("runtests_pp3_f0.jl")
include("runtests_pp3_f1.jl")
include("runtests_pp3_f2.jl")
include("runtests_pp3_f3.jl")
include("runtests_pp3_f4.jl")
include("runtests_pp3_f5.jl")

end
