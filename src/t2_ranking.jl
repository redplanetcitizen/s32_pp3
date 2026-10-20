# Fase T2 del contratto S32-PP3-T, punto 1 della richiesta del committente: per le esecuzioni di T2 la certificazione
# lascia anche le prime 10 righe per residuo primale e le prime 10 colonne per residuo duale (nome, famiglia, valore
# scalato e nelle unita originali), piu le prime 10 righe per violazione di segno del duale, che e l'altra parte del
# residuo duale. Stesse formule di certify_full (src/t1_certification.jl, approvata con la T1), che resta invariata:
# il primo elemento di ogni elenco coincide con il massimo e con il nome di certify_full (prova in test/runtests_t2.jl).
# Si elencano solo residui positivi: un elenco vuoto vuol dire residuo massimo esattamente zero.

"""Family of a row name ("V1|1|MIN" -> "V1", "limite:x1[3]" -> "limite") or of a column name ("x1[3]" -> "x", "M1_2_5" -> "M")."""
row_family(name::AbstractString) = startswith(name, "limite:") ? "limite" : String(first(split(name, '|')))
column_family(name::AbstractString) = (m = match(r"^[A-Za-z]+", name); m === nothing ? name : String(m.match))

const RANKING_KINDS = ("riga_primale", "colonna_duale", "riga_segno_duale")

"""
Residuals of every row and column of a solved model, ranked: the first `top` positive entries of each kind, in decreasing
order of the scaled value (stable sort: ties keep the order of the model, as the strict maximum of certify_full).
Each entry is (name, family, scaled, original). Also the number of positive entries of each kind.
"""
function residual_ranking(model; names, rowf, colf, top::Int = 10)
    out = Dict{String,Any}(k => Tuple{String,String,Float64,Float64}[] for k in RANKING_KINDS)
    for k in RANKING_KINDS; out["n_positive_" * k] = 0; end
    hv = has_values(model); hd = has_duals(model)
    (hv || hd) || return out
    s = objective_sense(model) == MAX_SENSE ? -1.0 : 1.0
    obj = objective_function(model)
    col = Dict(v => 0.0 for v in all_variables(model))
    prim = Tuple{String,String,Float64,Float64}[]; sgn = Tuple{String,Float64,Float64}[]; ymax = 0.0
    for (F, S) in list_of_constraint_types(model), con in all_constraints(model, F, S)
        o = constraint_object(con); b = set_rhs(o.set); sb = max(1.0, abs(b)); nm = names[con]
        if hv
            act = value(con)
            viol = o.set isa MOI.EqualTo ? abs(act - b) : o.set isa MOI.LessThan ? max(0.0, act - b) : max(0.0, b - act)
            viol > 0 && push!(prim, (nm, row_family(nm), viol / sb, viol * rowf[con]))
        end
        if hd
            y = dual(con); ymax = max(ymax, abs(y))
            sg = o.set isa MOI.LessThan ? max(0.0, y) : o.set isa MOI.GreaterThan ? max(0.0, -y) : 0.0
            sg > 0 && push!(sgn, (nm, sg, sg / rowf[con]))
            if o.func isa VariableRef
                col[o.func] += y
            else
                for (v, a) in o.func.terms; col[v] += y * a; end
            end
        end
    end
    dcol = Tuple{String,String,Float64,Float64}[]; dsg = Tuple{String,String,Float64,Float64}[]
    if hd
        cmax = 0.0; stat = Tuple{String,Float64,Float64}[]
        for v in all_variables(model)
            c = obj isa VariableRef ? (v == obj ? 1.0 : 0.0) : coefficient(obj, v)
            r = abs(s * c - col[v]); cmax = max(cmax, abs(c))
            r > 0 && push!(stat, (JuMP.name(v), r, r / colf[v]))
        end
        dcol = [(n, column_family(n), r / max(1.0, cmax, ymax), ro) for (n, r, ro) in stat]
        dsg = [(n, row_family(n), g / max(1.0, ymax), go) for (n, g, go) in sgn]
    end
    for (k, L) in zip(RANKING_KINDS, (prim, dcol, dsg))
        sorted = sort(L; by = e -> e[3], rev = true)                 # Julia's default sort is stable
        out[k] = sorted[1:min(top, length(sorted))]; out["n_positive_" * k] = length(L)
    end
    return out
end

const RANKING_HEADER = ["run_id", "kind", "rank", "name", "family", "value_scaled", "value_original", "positive_count"]

"""Append the ranking of one run to the persistent table at `path` (header on first write); a kind with no positive entry leaves no row."""
function record_ranking!(path, run_id, rk)
    mkpath(dirname(path))
    rows = isfile(path) ? [Any[r[k] for k in RANKING_HEADER] for r in read_csv_dicts(path)] : Vector{Any}[]
    for k in RANKING_KINDS, (i, (n, f, vs, vo)) in enumerate(rk[k])
        push!(rows, Any[run_id, k, i, n, f, vs, vo, rk["n_positive_" * k]])
    end
    write_csv(path, RANKING_HEADER, rows)
    return rows
end

"""
One level solved and certified as in solve_level_certified! (T1), plus the ranking of residuals written to `ranking_path`
before the result is returned, whatever the outcome; an error in the ranking is written as a row of kind "errore".
"""
function solve_level_ranked!(inst, o::WindowOptions, level, anchors, cfg, run_id; register_path, cert_path, ranking_path,
                             options_override = Dict{String,Any}(), top::Int = 10)
    model, cons, v, cert = solve_level_certified!(inst, o, level, anchors, cfg, run_id; register_path, cert_path, options_override)
    rk = try
        names = row_names(model, cons); rowf, colf = unit_factors(model, cons, o.scale)
        residual_ranking(model; names, rowf, colf, top)
    catch e
        mkpath(dirname(ranking_path))
        rows = isfile(ranking_path) ? [Any[r[k] for k in RANKING_HEADER] for r in read_csv_dicts(ranking_path)] : Vector{Any}[]
        push!(rows, Any[run_id, "errore", 0, sprint(showerror, e), "", missing, missing, missing])
        write_csv(ranking_path, RANKING_HEADER, rows)
        return model, cons, v, cert, nothing
    end
    record_ranking!(ranking_path, run_id, rk)
    return model, cons, v, cert, rk
end
