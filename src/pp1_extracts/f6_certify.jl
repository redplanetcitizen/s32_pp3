# Estratto testuale da S32-PP1, commit b1260fb: src/f6_engine.jl righe 210-249 (set_rhs, certify), invariato.
# Provenienza e impronta del testo estratto: config/provenienza_S32PP1.toml.

set_rhs(set) = set isa MOI.EqualTo ? set.value : set isa MOI.LessThan ? set.upper :
               set isa MOI.GreaterThan ? set.lower : error("unexpected set $(typeof(set))")

"""
Scaled residuals of a solved LP: primal violation, dual residual (stationarity s*c = sum_i a_i y_i with s = 1 for
min and -1 for max under JuMP's sign convention, plus the sign of each dual), relative gap and complementarity.
"""
function certify(model, tol)
    st = termination_status(model)
    st == OPTIMAL || return Dict{String,Any}("ok" => false, "status" => string(st))
    s = objective_sense(model) == MAX_SENSE ? -1.0 : 1.0
    obj = objective_function(model)
    col = Dict(v => 0.0 for v in all_variables(model))
    pv = 0.0; sign = 0.0; comp = 0.0; ymax = 0.0
    for (F, S) in list_of_constraint_types(model), con in all_constraints(model, F, S)
        o = constraint_object(con); y = dual(con); b = set_rhs(o.set); act = value(con)
        sb = max(1.0, abs(b)); ymax = max(ymax, abs(y))
        viol = o.set isa MOI.EqualTo ? abs(act - b) : o.set isa MOI.LessThan ? max(0.0, act - b) : max(0.0, b - act)
        pv = max(pv, viol / sb)
        sign = max(sign, o.set isa MOI.LessThan ? max(0.0, y) : o.set isa MOI.GreaterThan ? max(0.0, -y) : 0.0)
        comp = max(comp, abs(y * (act - b)) / sb)
        if o.func isa VariableRef
            col[o.func] += y
        else
            for (v, a) in o.func.terms; col[v] += y * a; end
        end
    end
    cmax = 0.0; stat = 0.0
    for v in all_variables(model)
        c = obj isa VariableRef ? (v == obj ? 1.0 : 0.0) : coefficient(obj, v)
        cmax = max(cmax, abs(c)); stat = max(stat, abs(s * c - col[v]))
    end
    dres = max(stat / max(1.0, cmax, ymax), sign / max(1.0, ymax))
    z = objective_value(model); dz = dual_objective_value(model)
    gap = abs(z - dz) / max(1.0, abs(z))
    ok = pv <= tol["primal_residual_scaled"] && dres <= tol["dual_residual_scaled"] && gap <= tol["relative_gap"] &&
         comp <= tol["complementarity_scaled"]
    return Dict{String,Any}("ok" => ok, "status" => string(st), "primal_residual_scaled" => pv, "dual_residual_scaled" => dres,
                            "relative_gap" => gap, "complementarity_scaled" => comp, "objective" => z, "dual_objective" => dz)
end
