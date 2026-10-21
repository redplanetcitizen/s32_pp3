# Engine of S32-PP3 (par. 5, 8; interpretive note n. 1, par. 2 and 4): preventive check of the limits of HiGHS 1.15.1, guarded
# solve with solver R3, certification with the primal residual from a.x (certify_core of S32-PP3-T), persistent table with the
# first 10 rows and columns, archive by outcome, lexicographic driver L1, L2, L3 in rounds, L4. Real data are refused until the
# authorization of the F6; toy solves count in a persistent register.

"""
Inventory of a model against the limits (requirement 2): matrix entries with 0 < |a| <= small_matrix_value or >= large_matrix_value,
right-hand sides and bounds with |b| >= infinite_bound, objective coefficients with |c| >= infinite_cost. Returns (counts, offending entries).
"""
function limits_inventory(model, cons, lim)
    names = row_names(model, cons); bad = Vector{Vector{Any}}()
    nz = 0; amin = Inf; amax = 0.0
    for (F, S) in list_of_constraint_types(model), con in all_constraints(model, F, S)
        o = constraint_object(con)
        b = set_rhs(o.set); abs(b) >= lim["infinite_bound"] && push!(bad, Any["termine_noto", names[con], "", b])
        o.func isa VariableRef && continue
        for (z, a) in o.func.terms
            a == 0 && continue
            nz += 1; amin = min(amin, abs(a)); amax = max(amax, abs(a))
            abs(a) <= lim["small_matrix_value"] && push!(bad, Any["voce_piccola", names[con], JuMP.name(z), a])
            abs(a) >= lim["large_matrix_value"] && push!(bad, Any["voce_grande", names[con], JuMP.name(z), a])
        end
    end
    for z in all_variables(model)
        has_lower_bound(z) && abs(lower_bound(z)) >= lim["infinite_bound"] && push!(bad, Any["limite_variabile", JuMP.name(z), "", lower_bound(z)])
        has_upper_bound(z) && abs(upper_bound(z)) >= lim["infinite_bound"] && push!(bad, Any["limite_variabile", JuMP.name(z), "", upper_bound(z)])
    end
    obj = objective_function(model)
    if !(obj isa VariableRef)
        for (z, a) in obj.terms; abs(a) >= lim["infinite_cost"] && push!(bad, Any["costo", "obiettivo", JuMP.name(z), a]); end
    end
    counts = Dict("rows" => num_constraints(model; count_variable_in_set_constraints = false), "columns" => num_variables(model), "nonzeros" => nz,
                  "min_abs" => amin, "max_abs" => amax, "out_of_limits" => length(bad))
    return counts, bad
end
const LIMITS_HEADER = ["kind", "row", "column", "value"]

"""Guarded solve with solver R3: toy solves in the persistent register (at most max_solves), real data refused before the F6."""
function pp3_optimize!(model, run_id, cfg; kind::Symbol, register = nothing)
    if kind == :toy
        register === nothing && error("toy solve without register ($run_id)")
        rows = isfile(register) ? [Any[r["n"], r["run_id"], r["utc"], r["outcome"]] for r in read_csv_dicts(register)] : Vector{Any}[]
        length(rows) < cfg["toy_budget"]["max_solves"] || error("toy budget exhausted: approval required for $run_id")
        push!(rows, Any[length(rows) + 1, run_id, string(now(UTC)), "IN_CORSO"]); write_csv(register, ["n", "run_id", "utc", "outcome"], rows)
    elseif kind == :f6
        f6_begin_pp3!(register, run_id)          # F6 guard (src/pp3_f6.jl): authorization, planned id, one attempt, budget
    else
        cfg["real_data"]["solve_authorized"] === true || error("solve on real data refused: not authorized before the F6 ($run_id)")
    end
    set_time_limit_sec(model, cfg["solver"]["time_limit_seconds"])
    for (k, v) in cfg["solver"]["highs_options"]; set_attribute(model, k, v); end
    sec = try
        @elapsed optimize!(model)
    catch e
        kind == :f6 && f6_end_pp3!(register, run_id, "ERRORE: " * sprint(showerror, e), missing)
        rethrow()
    end
    kind == :f6 && f6_end_pp3!(register, run_id, string(termination_status(model)), sec)
    if kind == :toy
        rows = [Any[r["n"], r["run_id"], r["utc"], r["outcome"]] for r in read_csv_dicts(register)]
        rows[end][4] = string(termination_status(model)); write_csv(register, ["n", "run_id", "utc", "outcome"], rows)
    end
    return sec
end

"""Record of a refused model in the toy register (a refusal counts as a consumed run, par. 9)."""
function pp3_register_refusal!(register, run_id)
    rows = isfile(register) ? [Any[r["n"], r["run_id"], r["utc"], r["outcome"]] for r in read_csv_dicts(register)] : Vector{Any}[]
    push!(rows, Any[length(rows) + 1, run_id, string(now(UTC)), "RIFIUTATO_LIMITI"]); write_csv(register, ["n", "run_id", "utc", "outcome"], rows)
end

"""
Certification of a solved model (requirement 1): residuals with the row activities a.x from the column values, the formulas and
thresholds of PP2, and the largest difference between a.x and the activities returned by the solver.
"""
function certify_ax(model, cons, scale, tol; top = 10)
    names = row_names(model, cons); rowf, colf = unit_factors(model, cons, scale)
    hv = has_values(model); hd = has_duals(model)
    actx(con) = (f = constraint_object(con).func; f isa VariableRef ? value(f) : value(z -> value(z), f))
    dmax = 0.0
    if hv
        for (F, S) in list_of_constraint_types(model), con in all_constraints(model, F, S)
            dmax = max(dmax, abs(actx(con) - value(con)))
        end
    end
    zp = hv ? (o = objective_function(model); o isa VariableRef ? value(o) : value(z -> value(z), o)) : missing
    zd = hd ? point_dual_objective(model, dual) : missing
    cert, rk = certify_core(model, tol; names, rowf, colf, act = actx, dl = dual, hv, hd, status = termination_status(model),
                            pstatus = primal_status(model), dstatus = dual_status(model), zp, zd, top)
    cert["max_abs_ax_minus_solver_activity"] = hv ? dmax : missing
    return cert, rk
end

"""Archive of one run by outcome (note n. 1, par. 4); missing fields are marked."""
function pp3_archive(path, run_id, outcome; model = nothing, cons = nothing, inventory = nothing, reason = "", farkas = nothing)
    a = Dict{String,Any}("run_id" => run_id, "outcome" => outcome, "utc" => string(now(UTC)))
    if outcome == "rifiutato"
        a["inventory"] = inventory; a["reason"] = reason; a["primal"] = "mancante: non risolto"; a["dual"] = "mancante: non risolto"
    else
        a["status"] = string(termination_status(model))
        a["primal"] = has_values(model) ? Dict(JuMP.name(z) => value(z) for z in all_variables(model)) : "mancante: il risolutore non lo restituisce"
        names = row_names(model, cons)
        a["dual"] = has_duals(model) ? Dict(names[c] * "#" * string(i) => dual(c) for (i, c) in enumerate(model_rows(model))) : "mancante: il risolutore non lo restituisce"
        if outcome == "inammissibile"
            a["farkas"] = farkas === nothing ? "mancante: raggio di Farkas non restituito" : farkas
        end
    end
    mkpath(dirname(path)); open(io -> JSON.print(io, a), path, "w")
    return a
end

outcome_of(model) = termination_status(model) == OPTIMAL ? "ottimo" : termination_status(model) in (INFEASIBLE, INFEASIBLE_OR_UNBOUNDED) ? "inammissibile" : "altro"

"""
One level: inventory against the limits, refusal or guarded solve, certification from a.x, archive. Returns a Dict with the
outcome, the certification, the ranking, the model and its rows.
"""
function pp3_level!(inst, o::PP3Options, level, anchors, l3, cfg, run_id, ctx; transform = nothing)
    model, cons, v = build_pp3(inst, level, o; anchors, l3)
    transform === nothing || transform(model, cons, v)        # pilot cases (a) and (b) of the F6
    counts, bad = limits_inventory(model, cons, cfg["limits"])
    res = Dict{String,Any}("run_id" => run_id, "level" => level, "round" => l3.round, "counts" => counts)
    if !isempty(bad)
        ctx[:kind] == :toy && pp3_register_refusal!(ctx[:register], run_id)
        ctx[:kind] == :f6 && (f6_begin_pp3!(ctx, run_id); f6_end_pp3!(ctx, run_id, "RIFIUTATO_LIMITI", missing))
        pp3_archive(joinpath(ctx[:archive], run_id * ".json"), run_id, "rifiutato"; inventory = bad, reason = "valori fuori dai limiti di HiGHS 1.15.1")
        res["outcome"] = "rifiutato"; res["ok"] = false; res["bad"] = bad
        return res
    end
    res["seconds"] = pp3_optimize!(model, run_id, cfg; kind = ctx[:kind], register = ctx[:kind] == :f6 ? ctx : get(ctx, :register, nothing))
    cert, rk = certify_ax(model, cons, o.base.scale, cfg["tolerances"])
    out = outcome_of(model)
    fk = nothing
    if out == "inammissibile"
        if dual_status(model) == INFEASIBILITY_CERTIFICATE
            f = verify_farkas(model; tol = cfg["tolerances"]["farkas"]); fk = Dict("valid" => f["valid"], "returned" => true)
        else
            fk = nothing
        end
    end
    pp3_archive(joinpath(ctx[:archive], run_id * ".json"), run_id, out; model, cons, farkas = fk)
    res["outcome"] = out; res["cert"] = cert; res["ranking"] = rk; res["ok"] = cert["ok"]; res["farkas"] = fk
    res["model"] = model; res["cons"] = cons; res["v"] = v
    cert["ok"] && (res["z"] = objective_value(model))
    return res
end

"""
Lexicographic sequence of one instance: L1, L2, then L3 (mode :pp2 one solve; mode :lex up to max_rounds rounds with the rows fixed
by their duals), then L4 (in mode :lex only if free rows remain). A level runs only if the previous one ended certified.
"""
function pp3_lex!(inst, o::PP3Options, cfg, base_id, ctx; transform = nothing)
    out = Dict{String,Any}("levels" => Dict{String,Any}[], "l3_rounds" => Dict{String,Any}[], "complete" => false)
    anchors = Dict{Symbol,Float64}()
    for lv in (:L1, :L2)
        r = pp3_level!(inst, o, lv, anchors, L3State(), cfg, "$(base_id).$(lv)", ctx; transform); push!(out["levels"], r)
        r["ok"] || return out
        anchors[lv] = r["z"]
    end
    if o.l3 == :pp2
        r = pp3_level!(inst, o, :L3, anchors, L3State(), cfg, "$(base_id).L3", ctx; transform); push!(out["levels"], r)
        r["ok"] || return out
        anchors[:L3] = r["z"]
        r = pp3_level!(inst, o, :L4, anchors, L3State(), cfg, "$(base_id).L4", ctx; transform); push!(out["levels"], r)
        out["complete"] = r["ok"]; return out
    end
    fixed = Dict{Tuple{String,String},Float64}(); sK = NaN; stop = ""
    for k in 1:o.max_rounds
        st = L3State(; fixed = copy(fixed), round = k)
        r = pp3_level!(inst, o, :L3, anchors, st, cfg, "$(base_id).L3r$(k)", ctx; transform); push!(out["levels"], r)
        r["ok"] || return out
        sK = r["z"]
        y = Dict{Tuple{String,String},Float64}()
        for (fam, rows) in r["cons"]
            startswith(fam, "L3_") || continue
            for (lab, ref) in rows; y[(fam[4:end], lab)] = dual(ref); end
        end
        tofix, ymax = rows_to_fix(y, cfg["lex"]["dual_threshold"])
        info = Dict{String,Any}("round" => k, "s" => sK, "free_before" => length(y), "fixed_now" => length(tofix), "ymax" => ymax)
        k == 1 && (out["l3_informativeness"] = l3_informativeness_pp3(r["model"], r["cons"], sK, anchors, o))
        if ymax == 0
            info["stop"] = stop = "dual_identification_failed"; push!(out["l3_rounds"], info); break
        end
        for key in tofix; fixed[key] = sK; end
        free_left = length(y) - length(tofix); info["free_after"] = free_left
        push!(out["l3_rounds"], info)
        free_left == 0 && (stop = "nessuna_riga_libera"; break)
        k == o.max_rounds && (stop = "cinque_round")
    end
    out["l3_stop"] = stop; anchors[:L3] = sK
    st = L3State(; fixed = fixed, sK = sK, round = 0)
    nfree = length(free_rows(last(out["levels"])["v"][:margins], st))
    if nfree == 0
        out["L4"] = "non_eseguito_nessuna_riga_libera"; out["complete"] = true
    else
        r = pp3_level!(inst, o, :L4, anchors, st, cfg, "$(base_id).L4", ctx; transform); push!(out["levels"], r); out["complete"] = r["ok"]
    end
    out["fixed"] = fixed
    return out
end

const PP3_CERT_HEADER = ["run_id", "level", "round", "outcome", "status", "certified", "objective", "primal_residual_scaled", "dual_residual_scaled",
    "relative_gap", "complementarity_scaled", "primal_residual_original", "primal_row_max", "dual_column_max", "max_abs_ax_minus_solver_activity",
    "seconds", "rows", "columns", "nonzeros", "min_abs", "max_abs", "out_of_limits"]

"""Rows of the persistent certification table for the levels of a sequence."""
function pp3_cert_rows(levels)
    rows = Vector{Vector{Any}}()
    for r in levels
        c = get(r, "cert", nothing); cn = r["counts"]
        push!(rows, Any[r["run_id"], string(r["level"]), r["round"], r["outcome"], c === nothing ? missing : c["status"], r["ok"],
                        get(r, "z", missing), c === nothing ? missing : c["primal_residual_scaled"], c === nothing ? missing : c["dual_residual_scaled"],
                        c === nothing ? missing : c["relative_gap"], c === nothing ? missing : c["complementarity_scaled"],
                        c === nothing ? missing : c["primal_residual_original"], c === nothing ? "" : c["primal_row_max"], c === nothing ? "" : c["dual_column_max"],
                        c === nothing ? missing : c["max_abs_ax_minus_solver_activity"], get(r, "seconds", missing), cn["rows"], cn["columns"], cn["nonzeros"],
                        cn["min_abs"], cn["max_abs"], cn["out_of_limits"]])
    end
    return rows
end

"""
Rolling chain of one configuration (par. 6): each origin starts from the capacity left by the first year of the last level of the
previous origin, J* and J°, converted with the Fisher factors (F2 of PP2 for J*, F2 of PP3 for J°). An origin that does not end
complete makes the following ones not evaluable by dependency. The guard refuses real data before the F6.
"""
function run_chain_pp3(repo, reader, cls, pr2, cfg3, D, cid, ctx; units = "miliardi")
    O = cfg3["origins"]["years"]; out = Dict{Int,Any}(); Cstar = C0open = nothing
    jstar = [g for g in cls.groups if cls.capacity_active[g]]
    for (k, tau) in enumerate(O)
        inst, o = assemble_pp3(repo, reader, cls, pr2, cfg3, D, cid, tau; Cstar, C0open, units)
        r = pp3_lex!(inst, o, cfg3, "$(cid).$(tau)", ctx); out[tau] = r
        if !r["complete"]
            for t in O[k + 1:end]; out[t] = Dict{String,Any}("outcome" => "non_valutabile_per_dipendenza", "complete" => false); end
            break
        end
        if k < length(O)
            lastres = last(x for x in r["levels"] if get(x, "ok", false))
            plan = pp3_values(lastres["v"], o)
            Cstar, C0open = next_opening_pp3(plan, fisher_factors(reader, jstar, O[k + 1]), fisher_j0(D, inst.j0, O[k + 1]))
        end
    end
    return out
end
