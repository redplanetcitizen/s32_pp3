# F3 of S32-PP2 on real data, without any solve (par. 9): structural bridge test against build_plan of S32-PP1 on its
# approved inputs, build of every configuration x origin x level, temporal wall, identities at the origin year, units
# and scales, refusal of any solve on real data. Writes data/plan/f3.

"""Coefficient and right-hand-side ranges of a model (affine rows)."""
function model_ranges(model)
    co = Float64[]; rhs = Float64[]
    for (F, S) in list_of_constraint_types(model)
        F <: AffExpr || continue
        for con in all_constraints(model, F, S)
            o = constraint_object(con)
            for (_, a) in o.func.terms; a != 0 && push!(co, abs(a)); end
            b = set_rhs(o.set); b != 0 && push!(rhs, abs(b))
        end
    end
    return minimum(co), maximum(co), isempty(rhs) ? 0.0 : minimum(rhs), isempty(rhs) ? 0.0 : maximum(rhs)
end

"""
Units and scale: the same instance built at scale 1 and at scale s, row by row and variable by variable (names). Money
variables in the scaled model are the original ones divided by s; lambda and s are dimensionless. Money rows (balances,
capacity, terminal, hours, imports, L3 margins): money coefficients equal, coefficients of lambda and s divided by s,
right-hand side divided by s. Dimensionless rows (V9 normalized, anchors): money coefficients multiplied by s, the rest
equal. Returns the largest relative deviations of coefficients and right-hand sides.
"""
function scale_identity(inst, o::WindowOptions, level, anchors)
    o1 = WindowOptions(; mode = o.mode, phi = o.phi, rho = o.rho, priority = o.priority, scale = 1.0, normalize_v9 = o.normalize_v9, lex = o.lex)
    m1, c1, _ = build_window(inst, level, o1; anchors); ms, cs, _ = build_window(inst, level, o; anchors)
    dimless = Set(["lam", "lamP", "lamR", "smin"]); sc = o.scale
    worst_coef = 0.0; worst_rhs = 0.0; n = 0
    for name in keys(c1), ((lab1, r1), (lab2, r2)) in zip(c1[name], cs[name])
        lab1 == lab2 || error("row order differs in $name")
        f1 = constraint_object(r1); f2 = constraint_object(r2)
        t1 = Dict(JuMP.name(v) => a for (v, a) in f1.func.terms if a != 0); t2 = Dict(JuMP.name(v) => a for (v, a) in f2.func.terms if a != 0)
        keys(t1) == keys(t2) || error("variables differ in $name $lab1")
        money_row = !(startswith(name, "V9") || startswith(name, "keep_"))
        for (k, a) in t1
            expect = money_row ? (k in dimless ? a / sc : a) : (k in dimless ? a : a * sc)
            worst_coef = max(worst_coef, abs(t2[k] - expect) / abs(expect))
        end
        b1 = set_rhs(f1.set) - f1.func.constant; b2 = set_rhs(f2.set) - f2.func.constant
        expect = money_row ? b1 / sc : b1
        worst_rhs = max(worst_rhs, abs(b2 - expect) / max(1.0, abs(expect))); n += 1
    end
    return worst_coef, worst_rhs, n
end

function build_f3(; repo::AbstractString = REPO_ROOT)
    started = now(UTC)
    f3cfg = TOML.parsefile(joinpath(repo, "config", "f3.toml"))
    cls = load_classification(joinpath(repo, "config", "s32_classification.toml"))
    prov, _ = check_provenance(repo)
    outdir = joinpath(repo, "data", "plan", "f3"); rm(outdir; force = true, recursive = true); mkpath(outdir)
    W(f, h, r) = write_csv(joinpath(outdir, f), h, r)
    O = f3cfg["origins"]["years"]
    lex = Dict{String,Any}("epsilon_absolute" => f3cfg["tolerances"]["epsilon_absolute"], "epsilon_relative" => f3cfg["tolerances"]["epsilon_relative"])

    # 1. Bridge (par. 7): approved inputs of S32-PP1 with their fingerprints; new code in mode pp1 = build_plan of S32-PP1.
    bc = f3cfg["bridge"]; pp1repo = normpath(joinpath(repo, bc["pp1_repository"]))
    inp, bprov = pp1_bridge_inputs(pp1repo, bc["pp1_commit"])
    W("bridge_inputs.csv", ["file", "sha256_equal_to_F5_manifest_of_S32PP1"], [Any[p["file"], p["sha256"]] for p in bprov])
    s = f3cfg["scale"]["money_divisor"]
    obr = WindowOptions(; mode = :pp1, scale = s, normalize_v9 = f3cfg["scale"]["normalize_v9"], lex)
    pi18 = pp1_bridge_instance(inp, bprov, cls, 2018)
    brows = Vector{Vector{Any}}()
    for (year, pinst) in ((2018, pi18), (2019, pp1_bridge_instance(inp, bprov, cls, 2019; C = pi18.C)))
        anch = Dict(1 => Dict{Symbol,Float64}(), 2 => Dict(:z1 => 1.0), 3 => Dict(:z1 => 1.0, :z2 => 28.0))
        for (l, L) in ((1, :L1), (2, :L2), (3, :L3))
            m1, _, v1 = build_plan(scaled_instance(pinst, s), l, lex; anchors = anch[l], normalize_v9 = f3cfg["scale"]["normalize_v9"], presolve = false)
            m2, _, v2 = build_window(window_from_pp1(pinst), L, obr; anchors = Dict{Symbol,Float64}(Symbol("L$k") => anch[l][Symbol("z$k")] for k in 1:l - 1))
            k1 = pp1_keys(v1); k2 = window_pp1_keys(v2)
            r1 = canonical_rows(m1, z -> k1[z]); r2 = canonical_rows(m2, z -> k2[z])
            push!(brows, Any[year, string(L), num_variables(m1), num_variables(m2), length(r1), length(r2), r1 == r2,
                             canonical_bounds(m1, z -> k1[z]) == canonical_bounds(m2, z -> k2[z]),
                             canonical_objective(m1, z -> k1[z]) == canonical_objective(m2, z -> k2[z]),
                             year == 2019 ? "C 2019 = C 2018 solo per la struttura; in F6 viene dal piano 2018" : ""])
        end
    end
    W("bridge_structure.csv", ["year", "level", "variables_pp1", "variables_new", "rows_pp1", "rows_new", "rows_identical",
                               "bounds_identical", "objective_identical", "note"], brows)

    # 2. Real instances: every configuration x origin x level, without solve. Opening capacity after 2014: structural
    #    placeholder (December 2014 x Fisher factors), never an input of a plan.
    reader = PlanReader(repo)
    jstar = [g for g in cls.groups if cls.capacity_active[g]]
    C14 = nothing; placeholder = Dict{Int,Vector{Float64}}()
    arows = Vector{Vector{Any}}(); wrows = Vector{Vector{Any}}(); srows = Vector{Vector{Any}}(); prow = Vector{Vector{Any}}()
    for cfg in f3cfg["configuration"]
        id = cfg["id"]
        for tau in O
            if cfg["priority"]
                push!(arows, Any[id, tau, "", missing, missing, missing, missing, missing, missing, missing, "non_valutabile_scheda_P1"]); continue
            end
            if tau == first(O)
                inst, o = assemble_window(reader, cls, f3cfg, id, tau)
                C14 === nothing && (C14 = copy(inst.C); placeholder[tau] = C14)
            else
                haskey(placeholder, tau) || (placeholder[tau] = placeholder[tau - 1] .* fisher_factors(reader, jstar, tau))
                inst, o = assemble_window(reader, cls, f3cfg, id, tau; C = placeholder[tau])
            end
            # Temporal wall of the instance: rows of origin tau only; forecasts and H for tau+1 ... tau+W.
            push!(wrows, Any[id, tau, inst.W, join(sort(unique(p["file"] for p in inst.provenance)), ";"),
                             all(p -> p["origin"] == tau, inst.provenance), tau + 1, tau + inst.W, tau + inst.W + 1, length(inst.H)])
            for level in levels_of(o)
                anchors = Dict{Symbol,Float64}(:L1 => 0.9, :L2 => 50.0, :L3 => 0.01)
                model, cons, _ = build_window(inst, level, o; anchors)
                cmin, cmax, rmin, rmax = model_ranges(model)
                push!(arows, Any[id, tau, string(level), num_variables(model),
                                 sum(num_constraints(model, F, S) for (F, S) in list_of_constraint_types(model)),
                                 join(sort(collect(keys(cons))), ";"), cmin, cmax, log10(cmax / cmin), rmax, tau == first(O) ? "capacita_raccordo_2014" : "segnaposto_strutturale"])
                if id == "central" && level in (:L1, :L4)
                    wc, wr, n = scale_identity(inst, o, level, anchors)
                    push!(srows, Any[id, tau, string(level), n, wc, wr, s])
                end
            end
        end
    end
    W("instance_audit.csv", ["configuration", "origin", "level", "variables", "constraints", "families", "min_abs_coefficient",
                             "max_abs_coefficient", "coefficient_range_orders", "max_abs_rhs_scaled", "opening_capacity"], arows)
    W("temporal_wall.csv", ["configuration", "origin", "W", "files", "only_rows_of_origin", "first_plan_year", "last_plan_year",
                            "terminal_year", "years_of_H"], wrows)
    W("scale_identity.csv", ["configuration", "origin", "level", "rows_compared", "max_relative_coefficient_difference",
                             "max_relative_rhs_difference_after_division", "money_divisor"], srows)
    W("structural_placeholder_capacity.csv", ["origin", "s32", "C_placeholder"], [Any[t, j, placeholder[t][k]] for t in O for (k, j) in enumerate(jstar)])

    # 3. Identities at the origin year (F2 tables, no solve): market shares, V2, V4 and V5 at the observed point, x_fix 2014.
    irows = Vector{Vector{Any}}()
    rd(rel) = read_csv_dicts(joinpath(repo, rel)); num(x) = parse(Float64, x)
    mats = rd("data/plan/f2/matrices_by_origin.csv"); vecs = rd("data/plan/f2/s32_vectors_by_origin.csv")
    capr = rd("data/plan/f2/capacity_and_capital_by_origin.csv"); mrows = rd("data/plan/f2/maintenance_m_by_origin.csv")
    G = cls.groups; idx = Dict(g => i for (i, g) in enumerate(G)); n = length(G)
    for tau in O
        D = zeros(n, n)
        for r in mats; (r["origin"] == string(tau) && r["matrix"] == "D") && (D[idx[r["row"]], idx[r["col"]]] = num(r["value"])); end
        x = zeros(n); q = zeros(n)
        for r in vecs; r["origin"] == string(tau) || continue; x[idx[r["s32"]]] = num(r["industry_output_x"]); q[idx[r["s32"]]] = num(r["commodity_output_q"]); end
        push!(irows, Any[tau, "quote_di_mercato_D_colonne_somma_1", maximum(abs.(vec(sum(D; dims = 1)) .- 1)), 1e-12])
        push!(irows, Any[tau, "V2_x_uguale_D_q_relativo", maximum(abs.(x .- D * q) ./ x), 1e-12])
        cap = Dict(r["s32"] => r for r in capr if r["origin"] == string(tau))
        v5 = maximum(abs(num(c["C_opening_tau_plus_1"]) - ((1 - num(c["d"])) * num(c["C_in_service_tau"]) + num(c["J_ES"]) / num(c["kappa0"]))) /
                     num(c["C_opening_tau_plus_1"]) for c in values(cap))
        push!(irows, Any[tau, "V5_C_apertura_da_A_uguale_C_in_servizio_F0_J", v5, 1e-12])
        v4 = maximum(abs(num(r["m"]) * num(r["capacity_in_service"]) - num(r["purchases"])) / max(1.0, num(r["purchases"]))
                     for r in mrows if r["origin"] == string(tau))
        push!(irows, Any[tau, "V4_M_uguale_m_C_in_servizio_acquisti", v4, 1e-12])
        util = maximum(num(vecs_r["industry_output_x"]) / num(cap[vecs_r["s32"]]["C_in_service_tau"]) / num(vecs_r["ubar"])
                       for vecs_r in vecs if vecs_r["origin"] == string(tau) && haskey(cap, vecs_r["s32"]))
        push!(irows, Any[tau, "diagnostica_x_su_u_bar_C_in_servizio_massimo", util, missing])
    end
    tp = rd("data/plan/f2/terminal_parts_by_origin.csv")
    inst14, _ = assemble_window(reader, cls, f3cfg, "central", first(O))
    xf_f2 = [num(only(r["value"] for r in tp if r["origin"] == string(first(O)) && startswith(r["part"], "x_fix") && r["s32"] == j)) for j in jstar]
    push!(irows, Any[first(O), "x_fix_2014_istanza_uguale_F2", maximum(abs.(inst14.xfix .- xf_f2) ./ xf_f2), 1e-12])
    W("identities.csv", ["origin", "identity", "max_relative_residual", "tolerance"], irows)

    # 4. No solve on real data: the guard refuses real and bridge instances.
    refusals = Vector{Vector{Any}}()
    for (kind, label) in ((:real, "central_2014_L1"), (:bridge, "bridge_2018_L1"))
        model, _, _ = build_window(kind == :real ? inst14 : window_from_pp1(pi18; kind = :bridge), :L1,
                                   kind == :real ? window_config(f3cfg, "central")[2] : obr)
        r = try
            window_optimize!(model, kind, label, f3cfg); "NON_RIFIUTATA"
        catch e
            occursin("refused", sprint(showerror, e)) ? "rifiutata" : rethrow()
        end
        push!(refusals, Any[string(kind), label, r, termination_status(model) == OPTIMIZE_NOT_CALLED ? "risolutore_non_chiamato" : "CHIAMATO"])
    end
    W("solve_refusal.csv", ["kind", "label", "guard", "optimizer"], refusals)
    R = Dict{String,Any}("started_utc" => string(started), "finished_utc" => string(now(UTC)), "prov" => prov, "brows" => brows,
                         "arows" => arows, "wrows" => wrows, "srows" => srows, "irows" => irows, "refusals" => refusals, "bprov" => bprov)
    tc = joinpath(repo, "data", "toy", "f3", "toy_run_commit.txt")
    isfile(tc) || error("toy results missing: run scripts/run_toy_f3.jl first (once)")
    R["toy_commit"] = strip(read(tc, String))
    write_receipt_f3(repo, f3cfg, R)
    return R
end
