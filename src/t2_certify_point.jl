# Fase T2 del contratto S32-PP3-T: certificazione di un punto su un modello non risolto. Serve quando il modello risolto
# non e il modello "come scritto" (rimedio R1, prova a scala estrema): la preregistrazione chiede la certificazione sul
# modello come scritto con il punto primale e duale ritrasformato. Le formule sono quelle di certify_full (T1) e di
# residual_ranking (T2, punto 1), scritte con funzioni d'accesso al punto: con le funzioni d'accesso del modello risolto
# (value, dual) danno valori identici a certify_full e residual_ranking, e il motore lo controlla a ogni esecuzione.

"""
Certification and ranking of a point. `act(con)` is the row activity, `dl(con)` the row dual, `hv`/`hd` whether a primal or
dual point exists, `zp`/`zd` the primal and dual objective values (missing if not available). Same formulas, same keys and
same decision as certify_full; the ranking has the keys of residual_ranking.
"""
function certify_core(model, tol; names, rowf, colf, act, dl, hv::Bool, hd::Bool, status, pstatus, dstatus, zp, zd, top::Int = 10)
    out = Dict{String,Any}("status" => string(status), "primal_status" => string(pstatus), "dual_status" => string(dstatus),
                           "ok" => false, "objective" => missing, "dual_objective" => missing,
                           "primal_residual_scaled" => missing, "primal_residual_original" => missing, "primal_row_max" => "",
                           "dual_residual_scaled" => missing, "dual_residual_original" => missing, "dual_column_max" => "", "dual_sign_row_max" => "",
                           "relative_gap" => missing, "complementarity_scaled" => missing, "complementarity_original" => missing, "complementarity_row_max" => "",
                           "rows" => num_constraints(model; count_variable_in_set_constraints = true), "columns" => num_variables(model))
    rk = Dict{String,Any}(k => Tuple{String,String,Float64,Float64}[] for k in RANKING_KINDS)
    for k in RANKING_KINDS; rk["n_positive_" * k] = 0; end
    (hv || hd) || return out, rk
    s = objective_sense(model) == MAX_SENSE ? -1.0 : 1.0
    obj = objective_function(model)
    col = Dict(v => 0.0 for v in all_variables(model))
    pv = 0.0; pvo = 0.0; prow = ""; sign = 0.0; signo = 0.0; srow = ""; comp = 0.0; compo = 0.0; crow = ""; ymax = 0.0
    prim = Tuple{String,String,Float64,Float64}[]; sgn = Tuple{String,Float64,Float64}[]
    for (F, S) in list_of_constraint_types(model), con in all_constraints(model, F, S)
        o = constraint_object(con); b = set_rhs(o.set); sb = max(1.0, abs(b)); nm = names[con]
        if hv
            a = act(con)
            viol = o.set isa MOI.EqualTo ? abs(a - b) : o.set isa MOI.LessThan ? max(0.0, a - b) : max(0.0, b - a)
            viol / sb > pv && (pv = viol / sb; prow = nm)
            pvo = max(pvo, viol * rowf[con])
            viol > 0 && push!(prim, (nm, row_family(nm), viol / sb, viol * rowf[con]))
        end
        if hd
            y = dl(con); ymax = max(ymax, abs(y))
            sg = o.set isa MOI.LessThan ? max(0.0, y) : o.set isa MOI.GreaterThan ? max(0.0, -y) : 0.0
            sg > sign && (sign = sg; srow = nm); signo = max(signo, sg / rowf[con])
            sg > 0 && push!(sgn, (nm, sg, sg / rowf[con]))
            if hv
                cp = abs(y * (act(con) - b)); cp / sb > comp && (comp = cp / sb; crow = nm); compo = max(compo, cp)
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
        out["objective"] = zp
    end
    if hd && hv
        out["complementarity_scaled"] = comp; out["complementarity_original"] = compo; out["complementarity_row_max"] = crow
    end
    dcol = Tuple{String,String,Float64,Float64}[]; dsg = Tuple{String,String,Float64,Float64}[]
    if hd
        cmax = 0.0; stat = 0.0; stato = 0.0; ccol = ""; st = Tuple{String,Float64,Float64}[]
        for v in all_variables(model)
            c = obj isa VariableRef ? (v == obj ? 1.0 : 0.0) : coefficient(obj, v)
            r = abs(s * c - col[v]); cmax = max(cmax, abs(c))
            r > stat && (stat = r; ccol = JuMP.name(v)); stato = max(stato, r / colf[v])
            r > 0 && push!(st, (JuMP.name(v), r, r / colf[v]))
        end
        dres = max(stat / max(1.0, cmax, ymax), sign / max(1.0, ymax))
        out["dual_residual_scaled"] = dres; out["dual_residual_original"] = max(stato, signo)
        out["dual_column_max"] = stat / max(1.0, cmax, ymax) >= sign / max(1.0, ymax) ? ccol : ""
        out["dual_sign_row_max"] = srow
        out["dual_objective"] = zd
        if hv && !ismissing(zd)
            out["relative_gap"] = abs(out["objective"] - zd) / max(1.0, abs(out["objective"]))
        end
        dcol = [(n, column_family(n), r / max(1.0, cmax, ymax), ro) for (n, r, ro) in st]
        dsg = [(n, row_family(n), g / max(1.0, ymax), go) for (n, g, go) in sgn]
    end
    out["ok"] = status == OPTIMAL && hv && hd && out["primal_residual_scaled"] <= tol["primal_residual_scaled"] &&
                out["dual_residual_scaled"] <= tol["dual_residual_scaled"] && !ismissing(out["relative_gap"]) &&
                out["relative_gap"] <= tol["relative_gap"] && out["complementarity_scaled"] <= tol["complementarity_scaled"]
    for (k, L) in zip(RANKING_KINDS, (prim, dcol, dsg))
        sorted = sort(L; by = e -> e[3], rev = true)
        rk[k] = sorted[1:min(top, length(sorted))]; rk["n_positive_" * k] = length(L)
    end
    return out, rk
end

"""certify_core with the accessors of the solved model itself: must equal certify_full and residual_ranking."""
function certify_core_solved(model, tol; names, rowf, colf, top::Int = 10)
    hv = has_values(model); hd = has_duals(model)
    zd = hd ? (try dual_objective_value(model) catch; missing end) : missing
    return certify_core(model, tol; names, rowf, colf, act = value, dl = dual, hv, hd, status = termination_status(model),
                        pstatus = primal_status(model), dstatus = dual_status(model), zp = hv ? objective_value(model) : missing, zd, top)
end

"""Dual objective of a point with the duals of JuMP (sense of minimization for MIN, of -f for MAX): s sum_i y_i b_i + constant."""
function point_dual_objective(model, dl)
    s = objective_sense(model) == MAX_SENSE ? -1.0 : 1.0
    tot = 0.0
    for (F, S) in list_of_constraint_types(model), con in all_constraints(model, F, S)
        tot += dl(con) * set_rhs(constraint_object(con).set)
    end
    obj = objective_function(model)
    return s * tot + (obj isa VariableRef ? 0.0 : obj.constant)
end
