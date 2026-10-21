# The F3 of contract S32-PP3: inventory, identity tests, evaluator on the tables of PP2, guard, toy. No solve on real data.

function build_pp3_f3(; repo::AbstractString = REPO_ROOT)
    started = now(UTC); empty!(READ_LOG)
    cfg3 = TOML.parsefile(joinpath(repo, "config", "pp3", "f3.toml"))
    sha256_file(joinpath(repo, "contract", "S32_PP3_Contratto.md")) == cfg3["meta"]["contract_sha256"] || error("contract differs: F3 stopped")
    sha256_file(joinpath(repo, "contract", "S32_PP3_nota_interpretativa_01.md")) == cfg3["meta"]["note_sha256"] || error("note differs: F3 stopped")
    head, dirty = git_state(repo); isempty(dirty) || error("F3 refused: uncommitted code changes ($(join(dirty, ", ")))")
    cfg3["real_data"]["solve_authorized"] === false || error("F3: real data must stay refused")
    out = joinpath(repo, cfg3["paths"]["out"]); rm(out; force = true, recursive = true); mkpath(out)
    WO(f, h, r) = write_csv(joinpath(out, f), h, r)
    checks = Vector{Vector{Any}}(); cards = Vector{Vector{Any}}(); chk!(name, ok, detail) = (push!(checks, Any[name, ok, detail]); ok)
    X = pp3_f3_context(repo); cls = X[:cls]; D = X[:D]; num(x) = parse(Float64, x)
    rd(rel) = read_csv_dicts(joinpath(repo, rel))
    imp_rule_rows = Set((r["year"], r["code"]) for r in X[:f2cfg]["p2c"]["rows"])

    # 1. Inventory of the F6 models (decision 4), without solve.
    inv, bad, pilots = f3_inventory(repo, X)
    WO("inventario_modelli_F6.csv", INVENTORY_HEADER, inv); WO("voci_fuori_limite.csv", vcat(["model_id"], LIMITS_HEADER), bad)
    chk!("inventario: modelli della F6 costruiti senza risoluzione", true,
         "$(length(inv)) modelli; con valori fuori limite: $(count(r -> r[13] > 0, inv)) modelli, $(length(bad)) voci")

    # 2. Identity tests.
    idc = f3_identity_c0(repo, X)
    WO("identita_C0_PP2.csv", ["origin", "level", "rows_PP3", "rows_PP2", "same_structure", "max_relative_difference", "bounds_equal", "objective_equal"], idc)
    chk!("C0 uguale al modello di PP2 (righe, termini noti, limiti, obiettivo), ogni origine e livello", all(r -> r[5] && r[6] <= 1e-12 && r[7] && r[8], idc),
         "$(length(idc)) modelli, scarto relativo massimo $(maximum(r[6] for r in idc))")
    idt = f3_identity_terminal(repo, X)
    WO("identita_terminale.csv", TERM_HEADER, idt)
    chk!("terminale: (I - D B^d) x_hat = D (1 - s)(f + sostituzione + c), G = 0 per GOV e HSG, righe dell'istanza", all(r -> r[6] <= 1e-9 && r[7] && r[8], idt),
         "$(length(idt)) casi, residuo relativo massimo $(maximum(r[6] for r in idt))")
    prow = Vector{Vector{Any}}(); gaps = Vector{Vector{Any}}(); e1 = e1_map(repo)
    for (tau, p) in sort(collect(pilots); by = first)
        T32, _, _, _ = summary_s32_tables(X[:a], cls, X[:d2s], tau, maximum(b for b in X[:f2cfg]["origins"]["benchmark"] if b <= tau), imp_rule_rows)
        for (nm, A33, A32) in (("U", p.T33.U, T32.U), ("Imp", p.T33.Imp, T32.Imp), ("Make", p.T33.Make, T32.Make))
            push!(prow, Any[tau, nm, maximum(abs.(collapse_pilot(A33, p.cls33.groups, cls.groups) .- A32))])
        end
        kids = [findfirst(==(g), p.cls33.groups) for g in PILOT_KIDS]; iu = findfirst(==("UTL"), cls.groups)
        push!(prow, Any[tau, "domanda_finale", maximum(abs(sum(p.T33.final[c][kids]) - T32.final[c][iu]) for c in keys(T32.final))])
        pr = eia_prices(repo, tau); g = pilot_closing_gap(p.T33, p.cls33, pr["TOTAL"], pr, e1)
        push!(gaps, Any[tau, g["supply_TWh"], g["uses_TWh"], g["gap_TWh"], g["gap_TWh_single_price"], pr["TOTAL"]])
    end
    WO("pilota_identita_tavole.csv", ["origin", "table", "max_abs_difference_after_collapse"], prow)
    WO("pilota_scarto_di_chiusura.csv", ["origin", "supply_TWh_p_bar", "uses_TWh_prices_by_sector", "gap_TWh", "gap_TWh_single_price", "p_bar_billion_per_TWh"], gaps)
    chk!("pilota: tavole a 33 gruppi riaggregate uguali a quelle di PP2", all(r -> r[3] <= 1e-6, prow), "scarto massimo $(maximum(r[3] for r in prow)) milioni")

    # 3. I^exo of GOV and HSG (decision 1), configuration C2.
    irow = Vector{Vector{Any}}()
    for tau in cfg3["origins"]["years"]
        Cs, C0o = inventory_openings(repo, X[:reader], cls, cfg3, D, "C2", tau)
        inst, _ = assemble_pp3(repo, X[:reader], cls, X[:pr2], cfg3, D, "C2", tau; Cstar = Cs, C0open = C0o)
        es = es_share_public(D, cfg3, tau)
        for t in 1:inst.base.W, (k, g) in enumerate(inst.j0)
            g in keys(cfg3["iexo"]) && push!(irow, Any[tau, t, g, inst.Iexo[t][k], g == "GOV" ? es : missing])
        end
    end
    WO("iexo_GOV_HSG.csv", ["origin", "year_of_window", "s32", "I_exo_million_origin_prices", "ES_share_public_investment_tau"], irow)

    # 4. Evaluator on the tables of the central chain of PP2 (descriptive test of the code: no plan of PP3 exists before the F6).
    years = 2014:2019
    gor = rd("data/plan/f0/go_price_index_summary.csv")
    Pq = Dict{Tuple{String,Int},Any}((r["summary_code"], parse(Int, r["year"])) => num0(r["price_index_2017_100"]) for r in gor)
    GOq = Dict{Tuple{String,Int},Any}((r["summary_code"], parse(Int, r["year"])) => num0(r["gross_output_million"]) for r in gor)
    for (k, v) in gdpbi_series(srcpath(X[:srcs], "GDPBI_T18_GO_PRICE"), 2019:2019); Pq[k] = v; end
    for (k, v) in gdpbi_series(srcpath(X[:srcs], "GDPBI_T15_GO"), 2019:2019; to_millions = true); GOq[k] = v; end
    assigned = Dict{Tuple{String,Int},Dict{String,Float64}}()
    for r in rd("data/pp3/f2/produzione_assegnata_figli.csv")
        get!(assigned, (r["parent"], parse(Int, r["year"])), Dict{String,Float64}())[r["s32"]] = parse(Float64, r["assigned_output_million"])
    end
    xobs = Dict{Tuple{Int,String},Float64}(); dx = 0.0
    v2 = Dict((parse(Int, r["origin"]), r["s32"]) => num(r["industry_output_x"]) for r in rd("data/plan/f2/s32_vectors_by_origin.csv"))
    benchof(y) = maximum(b for b in X[:f2cfg]["origins"]["benchmark"] if b <= y)
    for p in keys(cls.split_detail); assigned[(p, 2019)] = assigned_output(X[:a], cls, X[:d2s], 2019, benchof(2019), imp_rule_rows, p); end
    for y in 2015:2019
        xo = observed_output(X[:a], cls, X[:d2s], y, benchof(y), imp_rule_rows)
        for (g, v) in xo; xobs[(y, g)] = v; haskey(v2, (y, g)) && (dx = max(dx, abs(v - v2[(y, g)]) / v2[(y, g)])); end
    end
    chk!("valutatore: produzione osservata dalle righe Make con la regola della F2, uguale a x della F2 di PP2 nel 2015-2018", dx <= 1e-12,
         "scarto relativo massimo $(dx); il 2019 dalla stessa regola (la tavola import 2019 non serve)")
    Pgo = go_price_levels(cls, Pq, GOq, assigned, years)
    pim = rd("data/plan/f6/plan_imports.csv"); pcap = rd("data/plan/f6/plan_capacity.csv")
    first_year(r) = r["configuration"] == "central" && parse(Int, r["year"]) == parse(Int, r["origin"]) + 1
    plans_x = Dict(("centrale_PP2", parse(Int, r["origin"]), r["s32"]) => num(r["industry_output_x"]) for r in pim if first_year(r))
    evp = eval_production(plans_x, xobs, Pgo)
    WO("valutatore_prova_produzione.csv", EVAL_PROD_HEADER, evp)
    mp = TOML.parsefile(joinpath(repo, "config", "pp3", "mappatura_fa.toml"))
    root = TOML.parsefile(joinpath(repo, "config", "pp3", "f0.toml"))["paths"]["archive_root"]
    Pinv, nominv = fa_investment_price(root, "bea/2026-09-23", mp, cls, years)
    capcap = Dict((parse(Int, r["origin"]), r["s32"]) => r for r in rd("data/plan/f2/capacity_and_capital_by_origin.csv"))
    plans_J = Dict(("centrale_PP2", parse(Int, r["origin"]), r["s32"]) => num(r["J"]) for r in pcap if first_year(r))
    shs = Dict((t, g) => (num(capcap[(t, g)]["J_E"]) / num(capcap[(t, g)]["J_ES"]), num(capcap[(t, g)]["J_S"]) / num(capcap[(t, g)]["J_ES"])) for (_, t, g) in keys(plans_J))
    evi = eval_investment(plans_J, shs, Pinv, nominv)
    WO("valutatore_prova_investimento.csv", EVAL_PROD_HEADER, evi)
    Cref = Dict((parse(Int, r["origin"]), r["variant"], r["s32"]) => num(r["C_reference_tau_plus_1"]) for r in D["cap"])
    evc = eval_capacity_j0(Dict(("prova_identita", v, t - 1, g) => c for ((t, v, g), c) in Cref if t >= 2015), Cref)
    WO("valutatore_prova_capacita_J0.csv", EVAL_CAP_HEADER, evc)
    e0 = eval_c0_vs_pp2([r for r in pcap if r["configuration"] == "central"], [r for r in pim if r["configuration"] == "central"], pcap, pim)
    WO("valutatore_prova_C0_contro_PP2.csv", EVAL_C0_HEADER, e0)
    chk!("valutatore: confronti con se stessi (catena centrale di PP2, capacita di riferimento) a differenza zero", all(r -> r[7] == 0, e0) && all(r -> r[8] == 1, evc),
         "$(length(e0)) voci della catena, $(length(evc)) capacita")
    chk!("valutatore: produzione dei 32 gruppi e investimento ai prezzi 2017 per le cinque origini", length(evp) == 5 * length(cls.groups) && length(evi) == 5 * 11,
         "produzione $(length(evp)) righe (osservato mancante: $(count(r -> ismissing(r[6]), evp))), investimento $(length(evi)) righe")
    WO("prezzi_produzione_2017.csv", ["s32", "year", "go_price_level_2017_eq_1"], [Any[g, y, v] for ((g, y), v) in sort(collect(Pgo); by = first)])
    WO("prezzi_investimento_2017.csv", ["s32", "type", "year", "implicit_price_2017_eq_1"], [Any[g, ty, y, v] for ((g, ty, y), v) in sort(collect(Pinv); by = first)])

    # 5. Guard: a real chain is refused before any solve.
    refused = try
        run_chain_pp3(repo, X[:reader], cls, X[:pr2], cfg3, D, "C2", Dict{Symbol,Any}(:kind => :real, :archive => joinpath(tempdir(), "pp3_guard"))); false
    catch e
        occursin("refused", sprint(showerror, e))
    end
    chk!("guardiano: una catena sui dati reali e rifiutata prima di risolvere", refused, "")

    # 6. Toy.
    tres, nsolves = f3_toy(repo, X, out)
    chk!("giocattolo: risultati contro le soluzioni a mano e verifiche", all(r -> r[5] === true, tres),
         "$(count(r -> r[5] === true, tres)) su $(length(tres)); esecuzioni del giocattolo: $(nsolves) su $(cfg3["toy_budget"]["max_solves"])")
    WO("schede_aperte.csv", ["card", "object", "detail"], cards)
    WO("controlli.csv", ["check", "passed", "detail"], checks)
    return Dict{String,Any}("started_utc" => string(started), "finished_utc" => string(now(UTC)), "commit" => head, "checks" => checks,
                            "toy_solves" => nsolves, "cards" => cards)
end
