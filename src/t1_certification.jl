# Fase T1 del contratto S32-PP3-T: certificazione completa. Ogni ottimizzazione lascia in una tavola persistente stato del
# risolutore, obiettivo, residuo primale e duale (scalati e nelle unita originali), gap relativo, complementarita, i nomi della
# riga e della colonna con il residuo massimo, le scale di riga e di colonna e le opzioni del risolutore, anche quando la
# certificazione fallisce (difetto di S32-PP2: la prova di scala non aveva lasciato i residui).
# Le formule scalate e la decisione "certificata" sono quelle di `certify` di S32-PP1 (src/pp1_extracts/f6_certify.jl),
# invariate: certify_full riproduce gli stessi valori e la stessa decisione (prova in test/runtests_t1.jl).

"""Names of the rows of a window model: "family|label" for the rows in `cons`; a bound row is named after its variable."""
function row_names(model, cons)
    names = Dict{ConstraintRef,String}()
    for (fam, rows) in cons, (lab, ref) in rows; names[ref] = "$(fam)|$(lab)"; end
    for (F, S) in list_of_constraint_types(model), con in all_constraints(model, F, S)
        haskey(names, con) && continue
        o = constraint_object(con)
        names[con] = o.func isa VariableRef ? "limite:$(JuMP.name(o.func))" : "riga_senza_nome"
    end
    return names
end

const DIMENSIONLESS_VARIABLES = Set(["lam", "lamP", "lamR", "smin"])

"""
Factors to original units. Columns: money variables x_orig = scale x (factor = scale), lambda and s factor 1. Rows: a money row
(balances, capacity, terminal, hours, imports, L3 margins) in original units is the scaled row times the scale; V9 rows and the
anchor rows are dimensionless (factor 1). A bound row takes the factor of its variable. Same rule as scale_identity of the F3.
"""
function unit_factors(model, cons, scale)
    colf = Dict(z => (JuMP.name(z) in DIMENSIONLESS_VARIABLES ? 1.0 : scale) for z in all_variables(model))
    rowf = Dict{ConstraintRef,Float64}()
    for (fam, rows) in cons, (_, ref) in rows
        rowf[ref] = (startswith(fam, "V9") || startswith(fam, "keep_")) ? 1.0 : scale
    end
    for (F, S) in list_of_constraint_types(model), con in all_constraints(model, F, S)
        haskey(rowf, con) && continue
        o = constraint_object(con); rowf[con] = o.func isa VariableRef ? colf[o.func] : scale
    end
    return rowf, colf
end

"""
Full certification. Same scaled residuals and decision as `certify`, plus: residuals in original units (primal: violation x
row factor; dual: stationarity / column factor; complementarity is invariant), the row and the column of each maximum, the
primal and dual statuses. When the run did not end OPTIMAL, the residuals that the available primal or dual point allows are
still computed and the decision is "not certified".
"""
function certify_full(model, tol; names, rowf, colf)
    st = termination_status(model); hv = has_values(model); hd = has_duals(model)
    out = Dict{String,Any}("status" => string(st), "primal_status" => string(primal_status(model)), "dual_status" => string(dual_status(model)),
                           "ok" => false, "objective" => missing, "dual_objective" => missing,
                           "primal_residual_scaled" => missing, "primal_residual_original" => missing, "primal_row_max" => "",
                           "dual_residual_scaled" => missing, "dual_residual_original" => missing, "dual_column_max" => "", "dual_sign_row_max" => "",
                           "relative_gap" => missing, "complementarity_scaled" => missing, "complementarity_original" => missing, "complementarity_row_max" => "",
                           "rows" => num_constraints(model; count_variable_in_set_constraints = true), "columns" => num_variables(model))
    (hv || hd) || return out
    s = objective_sense(model) == MAX_SENSE ? -1.0 : 1.0
    obj = objective_function(model)
    col = Dict(v => 0.0 for v in all_variables(model))
    pv = 0.0; pvo = 0.0; prow = ""; sign = 0.0; signo = 0.0; srow = ""; comp = 0.0; compo = 0.0; crow = ""; ymax = 0.0
    for (F, S) in list_of_constraint_types(model), con in all_constraints(model, F, S)
        o = constraint_object(con); b = set_rhs(o.set); sb = max(1.0, abs(b))
        if hv
            act = value(con)
            viol = o.set isa MOI.EqualTo ? abs(act - b) : o.set isa MOI.LessThan ? max(0.0, act - b) : max(0.0, b - act)
            viol / sb > pv && (pv = viol / sb; prow = names[con])
            pvo = max(pvo, viol * rowf[con])
        end
        if hd
            y = dual(con); ymax = max(ymax, abs(y))
            sg = o.set isa MOI.LessThan ? max(0.0, y) : o.set isa MOI.GreaterThan ? max(0.0, -y) : 0.0
            sg > sign && (sign = sg; srow = names[con]); signo = max(signo, sg / rowf[con])
            if hv
                cp = abs(y * (value(con) - b)); cp / sb > comp && (comp = cp / sb; crow = names[con]); compo = max(compo, cp)
            end
            if o.func isa VariableRef
                col[o.func] += y
            else
                for (v, a) in o.func.terms; col[v] += y * a; end
            end
        end
    end
    if hv
        out["primal_residual_scaled"] = pv; out["primal_residual_original"] = pvo; out["primal_row_max"] = prow
        out["objective"] = objective_value(model)
    end
    if hd && hv
        out["complementarity_scaled"] = comp; out["complementarity_original"] = compo; out["complementarity_row_max"] = crow
    end
    if hd
        cmax = 0.0; stat = 0.0; stato = 0.0; ccol = ""
        for v in all_variables(model)
            c = obj isa VariableRef ? (v == obj ? 1.0 : 0.0) : coefficient(obj, v)
            r = abs(s * c - col[v]); cmax = max(cmax, abs(c))
            r > stat && (stat = r; ccol = JuMP.name(v)); stato = max(stato, r / colf[v])
        end
        dres = max(stat / max(1.0, cmax, ymax), sign / max(1.0, ymax))
        out["dual_residual_scaled"] = dres; out["dual_residual_original"] = max(stato, signo)
        out["dual_column_max"] = stat / max(1.0, cmax, ymax) >= sign / max(1.0, ymax) ? ccol : ""
        out["dual_sign_row_max"] = srow
        out["dual_objective"] = try dual_objective_value(model) catch; missing end
        if hv && !ismissing(out["dual_objective"])
            out["relative_gap"] = abs(out["objective"] - out["dual_objective"]) / max(1.0, abs(out["objective"]))
        end
    end
    out["ok"] = st == OPTIMAL && hv && hd && out["primal_residual_scaled"] <= tol["primal_residual_scaled"] &&
                out["dual_residual_scaled"] <= tol["dual_residual_scaled"] && out["relative_gap"] <= tol["relative_gap"] &&
                out["complementarity_scaled"] <= tol["complementarity_scaled"]
    return out
end

const CERT_HEADER = ["n", "run_id", "utc", "kind", "status", "primal_status", "dual_status", "certified", "objective", "dual_objective",
    "primal_residual_scaled", "primal_residual_original", "primal_row_max", "dual_residual_scaled", "dual_residual_original",
    "dual_column_max", "dual_sign_row_max", "relative_gap", "complementarity_scaled", "complementarity_original", "complementarity_row_max",
    "rows", "columns", "money_divisor", "normalize_v9", "row_scale_rule", "column_scale_rule", "solver_options", "thresholds"]

"""Append one certification to the persistent table at `path` (header on first write). Returns the row."""
function record_certification!(path, run_id, kind, cert, o::WindowOptions, solver_options::Dict, tol)
    mkpath(dirname(path))
    rows = isfile(path) ? [Any[r[k] for k in CERT_HEADER] for r in read_csv_dicts(path)] : Vector{Any}[]
    opts = join(["$(k)=$(v)" for (k, v) in sort(collect(solver_options); by = first)], ";")
    thr = join(["$(k)=$(tol[k])" for k in ("primal_residual_scaled", "dual_residual_scaled", "relative_gap", "complementarity_scaled")], ";")
    row = Any[length(rows) + 1, run_id, string(now(UTC)), kind, cert["status"], cert["primal_status"], cert["dual_status"], cert["ok"],
              cert["objective"], cert["dual_objective"], cert["primal_residual_scaled"], cert["primal_residual_original"], cert["primal_row_max"],
              cert["dual_residual_scaled"], cert["dual_residual_original"], cert["dual_column_max"], cert["dual_sign_row_max"], cert["relative_gap"],
              cert["complementarity_scaled"], cert["complementarity_original"], cert["complementarity_row_max"], cert["rows"], cert["columns"],
              o.scale, o.normalize_v9, "righe monetarie x $(o.scale); V9 e ancoraggi x 1" * (o.normalize_v9 ? "; V9 divise per c_hat" : ""),
              "variabili monetarie x $(o.scale); lambda e s x 1", opts, thr]
    push!(rows, row)
    write_csv(path, CERT_HEADER, rows)
    return row
end

"""
One level of a window model, solved under the guard of the F3 (toy register or refusal on real data) and certified in full;
the certification is recorded before the result is returned, whatever the outcome. `options_override` adds solver options for
a declared test of the writer (e.g. an iteration limit).
"""
function solve_level_certified!(inst, o::WindowOptions, level, anchors, cfg, run_id; register_path, cert_path, options_override = Dict{String,Any}())
    model, cons, v = build_window(inst, level, o; anchors)
    local_cfg = deepcopy(cfg); merge!(local_cfg["solver"]["highs_options"], options_override)
    opts = merge(Dict{String,Any}(local_cfg["solver"]["highs_options"]), Dict{String,Any}("time_limit_seconds" => cfg["solver"]["time_limit_seconds"]))
    window_optimize!(model, inst.kind, run_id, local_cfg; register_path)       # sets the solver options, then solves
    cert = Dict{String,Any}()
    try
        names = row_names(model, cons); rowf, colf = unit_factors(model, cons, o.scale)
        cert = certify_full(model, cfg["tolerances"]; names, rowf, colf)
    catch e
        cert = Dict{String,Any}("status" => string(termination_status(model)), "primal_status" => string(primal_status(model)),
            "dual_status" => string(dual_status(model)), "ok" => false, "objective" => missing, "dual_objective" => missing,
            "primal_residual_scaled" => missing, "primal_residual_original" => missing, "primal_row_max" => "errore: " * sprint(showerror, e),
            "dual_residual_scaled" => missing, "dual_residual_original" => missing, "dual_column_max" => "", "dual_sign_row_max" => "",
            "relative_gap" => missing, "complementarity_scaled" => missing, "complementarity_original" => missing, "complementarity_row_max" => "",
            "rows" => missing, "columns" => missing)
    end
    record_certification!(cert_path, run_id, string(inst.kind), cert, o, opts, cfg["tolerances"])
    return model, cons, v, cert
end
