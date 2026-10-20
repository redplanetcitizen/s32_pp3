# Motore della fase T2 del contratto S32-PP3-T: diagnosi della prova di scala di S32-PP2 e rimedi preregistrati.
# Applica solo config/t2_preregistrazione.toml (approvata, SHA-256 3deee42b...783c) e le condizioni registrate in
# config/t2_autorizzazione.toml. Nessuna ottimizzazione senza autorizzazione approvata che citi l'impronta della
# preregistrazione e quella di questo codice; il controllo d'identita (condizione a) precede la prima ottimizzazione.

const T2_PREREG_SHA256 = "3deee42bdcbcb7305eb1597ed7838465d0a56030020df1735478c6291bac783c"

t2_prereg(repo) = TOML.parsefile(joinpath(repo, "config", "t2_preregistrazione.toml"))

"""Authorization of the T2, or nothing. It must be approved, cite the preregistration and the code, and confirm condition a."""
function t2_authorization(repo)
    p = joinpath(repo, "config", "t2_autorizzazione.toml")
    isfile(p) || return nothing
    a = TOML.parsefile(p)
    get(a, "approvata", false) === true || return nothing
    sha256_file(joinpath(repo, "config", "t2_preregistrazione.toml")) == T2_PREREG_SHA256 == a["preregistration_sha256"] ||
        error("T2 authorization: preregistration differs")
    a["code_fingerprint"] == code_fingerprint_f5(repo) || error("T2 authorization: code differs from the fingerprinted code")
    get(get(a, "condizione_a", Dict()), "applicazione_confermata", false) === true || return nothing
    return a
end

# ------------------------------------------------------------------------------------------------------------
# Instances (preregistration, section instances): central configuration of PP2, opening capacity of the F6 chain.

"""Inputs of PP2 verified as in the F6 (manifest F5) and the F6 tables cited by the preregistration."""
function verify_t2_inputs(repo, p)
    verify_preregistered_inputs(repo)
    ins = p["instances"]
    for (f, h) in ((ins["pp2_config"], ins["pp2_config_sha256"]), (ins["pp2_inputs_manifest"], ins["pp2_inputs_manifest_sha256"]),
                   (ins["opening_capacity"]["source"], ins["opening_capacity"]["source_sha256"]),
                   (ins["pp2_lambda"]["source"], ins["pp2_lambda"]["source_sha256"]))
        sha256_file(joinpath(repo, f)) == h || error("T2 input differs from the preregistration: $f")
    end
    return true
end

"""Window instance and options of origin tau in the given units: C = C_next(central, tau-1, tau) x Fisher(tau), KA = C, KF = 0."""
function t2_instance(repo, p, tau, units)
    pr = TOML.parsefile(joinpath(repo, p["instances"]["pp2_config"])); conf = p["instances"]["configuration"]
    reader = PlanReader(repo); cls = load_classification(joinpath(repo, "config", "s32_classification.toml"))
    jstar = [g for g in cls.groups if cls.capacity_active[g]]
    pc = read_csv_dicts(joinpath(repo, p["instances"]["opening_capacity"]["source"]))
    Cn = Dict(r["s32"] => parse(Float64, r["C_next"]) for r in pc if r["configuration"] == conf && r["origin"] == string(tau - 1) &&
              r["year"] == string(tau))
    length(Cn) == length(jstar) || error("opening capacity of $tau: $(length(Cn)) sectors instead of $(length(jstar))")
    C = [Cn[j] for j in jstar] .* fisher_factors(reader, jstar, tau)
    inst, o0 = assemble_window(reader, cls, pr, conf, tau; C, KA = C, KF = zeros(length(C)))
    u = p["units"][units]
    if units == "miliardi"
        (o0.scale == u["money_divisor"] && o0.normalize_v9 == u["normalize_v9"] && !o0.presolve) || error("miliardi differs from the PP2 central")
        return inst, o0
    end
    o = WindowOptions(; mode = o0.mode, phi = o0.phi, rho = o0.rho, priority = o0.priority, scale = u["money_divisor"],
                      normalize_v9 = u["normalize_v9"], presolve = false, lex = o0.lex)      # as run_scale_f6! of the F6
    return inst, o
end

# ------------------------------------------------------------------------------------------------------------
# Rows, columns and transformations. A transformation is a pair of factor vectors aligned with model_rows and
# all_variables: row i multiplied by R_i, column x_j = C_j x~_j. For a bound row of variable j, R = 1 / C_j.

"""Rows of a model in a fixed order (affine rows and bound rows), with a unique key (name, set type)."""
model_rows(model) = [con for (F, S) in list_of_constraint_types(model) for con in all_constraints(model, F, S)]
row_key(names, con) = (names[con], string(typeof(constraint_object(con).set)))

"""Rows and columns of model `b` in the order of model `a` (two builds of the same window); error if they differ."""
function align(a, consa, b, consb)
    na = row_names(a, consa); nb = row_names(b, consb)
    kb = Dict(row_key(nb, c) => c for c in model_rows(b))
    ra = model_rows(a); length(ra) == length(kb) || error("rows differ")
    rb = [kb[row_key(na, c)] for c in ra]
    vb = Dict(JuMP.name(z) => z for z in all_variables(b)); va = all_variables(a)
    length(va) == length(vb) || error("columns differ")
    return ra, rb, va, [vb[JuMP.name(z)] for z in va]
end

"""Full row factors (bound rows 1 / C of their variable) from affine row factors `raff` (Dict) and column factors `cf` (Dict)."""
function full_row_factors(model, raff, cf)
    Dict(con => (constraint_object(con).func isa VariableRef ? 1.0 / cf[constraint_object(con).func] : raff[con]) for con in model_rows(model))
end

"""Apply in place: affine rows times R, columns x = C x~ (coefficients a C, objective coefficients C obj, bounds / C)."""
function scale_model!(model, raff::Dict, cf::Dict)
    for (F, S) in list_of_constraint_types(model)
        F == VariableRef && continue
        for con in all_constraints(model, F, S)
            o = constraint_object(con); r = raff[con]
            for (z, a) in o.func.terms; set_normalized_coefficient(con, z, r * a * cf[z]); end
            set_normalized_rhs(con, r * set_rhs(o.set))
        end
    end
    for z in all_variables(model)
        c = cf[z]
        has_lower_bound(z) && set_lower_bound(z, lower_bound(z) / c)
        has_upper_bound(z) && set_upper_bound(z, upper_bound(z) / c)
    end
    obj = objective_function(model)
    new = obj isa VariableRef ? AffExpr(0.0, obj => cf[obj]) : AffExpr(obj.constant, [z => a * cf[z] for (z, a) in obj.terms]...)
    set_objective_function(model, new)
    return model
end

"""
Remedy R1 (preregistration): geometric-mean equilibration of the affine rows, `passes` alternate passes (rows, then columns),
factors rounded to the nearest power of 2. The matrix is that of `model` pre-scaled by `r0`, `c0` (identity for a model in
money; the physical factors in the extreme-scale test).
"""
function geometric_factors(model; passes::Int, r0 = nothing, c0 = nothing, round_pow2::Bool = true)
    vars = all_variables(model); vix = Dict(z => k for (k, z) in enumerate(vars))
    rows = [con for (F, S) in list_of_constraint_types(model) if F != VariableRef for con in all_constraints(model, F, S)]
    ent = [Tuple{Int,Float64}[] for _ in rows]
    for (i, con) in enumerate(rows)
        ri = r0 === nothing ? 1.0 : r0[con]
        for (z, a) in constraint_object(con).func.terms
            a == 0 && continue
            push!(ent[i], (vix[z], abs(ri * a * (c0 === nothing ? 1.0 : c0[z]))))
        end
    end
    colent = [Tuple{Int,Float64}[] for _ in vars]
    for (i, E) in enumerate(ent), (j, a) in E; push!(colent[j], (i, a)); end
    r = ones(length(rows)); c = ones(length(vars))
    for _ in 1:passes
        for (i, E) in enumerate(ent)
            isempty(E) && continue
            vals = [r[i] * a * c[j] for (j, a) in E]; r[i] /= sqrt(maximum(vals) * minimum(vals))
        end
        for (j, E) in enumerate(colent)
            isempty(E) && continue
            vals = [r[i] * a * c[j] for (i, a) in E]; c[j] /= sqrt(maximum(vals) * minimum(vals))
        end
    end
    p2(f) = round_pow2 ? 2.0^round(log2(f)) : f
    return Dict(con => p2(r[i]) for (i, con) in enumerate(rows)), Dict(z => p2(c[k]) for (k, z) in enumerate(vars))
end

"""Group S32 of a row of the window (preregistration, extreme_scale): nothing for V7 and V8bal."""
function row_group(fam, lab)
    fam in ("V7", "V8bal") && return nothing
    fam == "V6" && return String(lab)
    fam in ("V1", "V2", "V3a", "V3b", "V3r_A", "V3r_D", "V3r_R", "V4", "V5", "V5F", "V5C", "V8cap", "V9lo", "V9hi") ||
        error("row family $fam not covered by the preregistration")
    parts = split(lab, '|'); length(parts) >= 2 || error("label $lab without period")
    return String(parts[2])
end

"""Physical-unit factors of the extreme-scale test: columns u_k, rows 1/u_k, u_k = 10^e_k (preregistration)."""
function physical_factors(model, cons, v, exps)
    inst = v[:inst]; u(g) = 10.0^exps[g]; W = length(v[:x]); P = length(inst.products); nJ = length(inst.jstar)
    cf = Dict(z => 1.0 for z in all_variables(model))
    for t in 1:W
        for i in 1:P
            cf[v[:x][t][i]] = u(inst.products[i]); cf[v[:q][t][i]] = u(inst.products[i])
            for k in axes(v[:c][t], 2); cf[v[:c][t][i, k]] = u(inst.products[i]); end
        end
        for (p, z) in v[:mi][t]; cf[z] = u(inst.products[p]); end
        for ((p, _), z) in v[:M][t]; cf[z] = u(inst.products[p]); end
        for key in (:A, :F, :J, :Cn, :Dm, :R, :KAn, :KFn)
            haskey(v, key) || continue
            for j in 1:nJ; cf[v[key][t][j]] = u(inst.jstar[j]); end
        end
    end
    raff = Dict{ConstraintRef,Float64}()
    for (fam, rows) in cons, (lab, ref) in rows
        g = row_group(fam, lab); raff[ref] = g === nothing ? 1.0 : 1.0 / u(g)
    end
    length(raff) == count(con -> !(constraint_object(con).func isa VariableRef), model_rows(model)) || error("rows without a family")
    return raff, cf
end

# ------------------------------------------------------------------------------------------------------------
# Identity check (condition a of the authorization), without solving.

"""
Condition a: instances 2017 and 2018 in billions. Right-hand sides of the rows V3a, V6, V8cap, V8bal, V9lo, V9hi against
data/plan/f6/reports.csv (central, L1), relative difference <= 1e-9 (|a - b| <= 1e-9 |b|). Coefficients: reports.csv has no
coefficients; the activity of the same rows at the certified L4 solution of PP2 (plan tables of the F6) is computed with the
coefficients of the rebuilt model and compared with the activity of reports.csv (central, L4), |a - b| <= 1e-9 sum_j |a_ij x_j|
(criterion corrected by the committente after the stop at commit 0f33b3b; it was 1e-9 max(1, |b|)).
"""
function identity_check_t2(repo, p)
    fams = ("V3a", "V6", "V8cap", "V8bal", "V9lo", "V9hi"); conf = p["instances"]["configuration"]
    rep = read_csv_dicts(joinpath(repo, "data", "plan", "f6", "reports.csv"))
    rd(f) = read_csv_dicts(joinpath(repo, "data", "plan", "f6", f))
    pcap = rd("plan_capacity.csv"); pcons = rd("plan_consumption.csv"); pimp = rd("plan_imports.csv"); pagg = rd("plan_aggregates.csv")
    out = Vector{Vector{Any}}(); num(x) = parse(Float64, x)
    for tau in p["instances"]["origins"]
        inst, o = t2_instance(repo, p, tau, "miliardi"); m, cons, v = build_window(inst, :L1, o); s = o.scale
        r1 = Dict((r["family"], r["label"]) => r for r in rep if r["configuration"] == conf && r["origin"] == string(tau) && r["level"] == "L1")
        r4 = Dict((r["family"], r["label"]) => r for r in rep if r["configuration"] == conf && r["origin"] == string(tau) && r["level"] == "L4")
        # PP2 L4 solution in model units (money / scale, lambda dimensionless)
        pt = Dict{VariableRef,Float64}()
        jx = Dict(j => k for (k, j) in enumerate(inst.jstar)); px = Dict(g => k for (k, g) in enumerate(inst.products))
        for r in pcap
            (r["configuration"] == conf && r["origin"] == string(tau)) || continue
            t = parse(Int, r["year"]) - tau; j = jx[r["s32"]]
            pt[v[:A][t][j]] = num(r["A"]) / s; pt[v[:F][t][j]] = num(r["F_or_S"]) / s; pt[v[:Cn][t][j]] = num(r["C_next"]) / s
        end
        for r in pcons
            (r["configuration"] == conf && r["origin"] == string(tau)) || continue
            t = parse(Int, r["year"]) - tau; g = px[r["s32"]]
            pt[v[:c][t][g, 1]] = num(r["c_households"]) / s; pt[v[:c][t][g, 2]] = num(r["c_government"]) / s
        end
        for r in pimp
            (r["configuration"] == conf && r["origin"] == string(tau)) || continue
            t = parse(Int, r["year"]) - tau; g = px[r["s32"]]
            pt[v[:q][t][g]] = num(r["commodity_output_q"]) / s
            haskey(v[:mi][t], g) && (pt[v[:mi][t][g]] = num(r["imports_m"]) / s)
        end
        lams = unique(num(r["lambda"]) for r in pagg if r["configuration"] == conf && r["origin"] == string(tau) && r["level"] == "L4")
        length(lams) == 1 || error("lambda of the L4 plan of $tau")
        pt[v[:lam]] = only(lams)
        for fam in fams, (lab, ref) in cons[fam]
            unit = startswith(fam, "V9") ? 1.0 : s
            ob = constraint_object(ref); b = set_rhs(ob.set) * unit
            haskey(r1, (fam, lab)) && haskey(r4, (fam, lab)) || error("row $fam $lab missing in reports.csv")
            b1 = num(r1[(fam, lab)]["rhs"]); ok_b = abs(b - b1) <= 1e-9 * abs(b1)
            a = value(z -> pt[z], ob.func) * unit; a4 = num(r4[(fam, lab)]["activity"])
            terms = sum((abs(c * pt[z]) for (z, c) in ob.func.terms); init = 0.0) * unit
            ok_a = abs(a - a4) <= 1e-9 * terms
            push!(out, Any[tau, fam, lab, b, b1, b - b1, ok_b, a, a4, a - a4, terms, terms > 0 ? abs(a - a4) / terms : missing, ok_a])
        end
        n1 = count(k -> k[1] in fams, keys(r1)); n1 == sum(length(cons[f]) for f in fams) || error("rows of reports.csv ($n1) differ from the model")
    end
    return out
end
const IDENTITY_HEADER = ["origin", "family", "label", "rhs_model", "rhs_reports_L1", "rhs_difference", "rhs_ok",
                         "activity_model_at_PP2_L4", "activity_reports_L4", "activity_difference", "row_terms_abs_sum", "relative_to_row_terms", "coefficients_ok"]

# ------------------------------------------------------------------------------------------------------------
# Guarded solve and persistent register.

function t2_register_append!(path, row)
    rows = isfile(path) ? [Any[r[k] for k in T2_REGISTER_HEADER] for r in read_csv_dicts(path)] : Vector{Any}[]
    push!(rows, row); write_csv(path, T2_REGISTER_HEADER, rows)
end
function t2_register_update!(path, run_id, term, seconds)
    rows = [Any[r[k] for k in T2_REGISTER_HEADER] for r in read_csv_dicts(path)]
    k = findfirst(r -> r[2] == run_id, rows); rows[k][4] = term; rows[k][5] = seconds
    write_csv(path, T2_REGISTER_HEADER, rows)
end
const T2_REGISTER_HEADER = ["n", "run_id", "utc", "termination", "seconds"]

"""One optimization of the T2: preregistered, first attempt, within the budget; registered before the solver starts."""
function t2_optimize!(model, run_id, ctx, options)
    ctx[:auth] === nothing && error("T2 solve refused: not authorized ($run_id)")
    run_id in ctx[:ids] || error("run $run_id is not preregistered")
    reg = ctx[:register]
    n = isfile(reg) ? length(read_csv_dicts(reg)) : 0
    any(r -> r["run_id"] == run_id, isfile(reg) ? read_csv_dicts(reg) : Dict{String,String}[]) && error("run $run_id: second attempt refused")
    n < ctx[:p]["budget"]["total"] || error("T2 budget exhausted ($run_id)")
    set_time_limit_sec(model, ctx[:p]["solver"]["time_limit_seconds"])
    for (k, val) in options; set_attribute(model, k, val); end
    t2_register_append!(reg, Any[n + 1, run_id, string(now(UTC)), "IN_CORSO", missing])
    sec = 0.0
    try
        sec = @elapsed optimize!(model)
    catch e
        t2_register_update!(reg, run_id, "ERRORE: " * sprint(showerror, e), missing); rethrow()
    end
    t2_register_update!(reg, run_id, string(termination_status(model)), sec)
    return sec
end

# ------------------------------------------------------------------------------------------------------------
# One run: build, transform, solve, certify on the model as written, record.

worst_ratio(c, tol) = maximum((ismissing(c[k]) ? Inf : c[k] / tol[k] for k in ("primal_residual_scaled", "dual_residual_scaled", "relative_gap",
                                                                                   "complementarity_scaled")))

function record_cert_t2!(path, run_id, cert, info)
    mkpath(dirname(path))
    rows = isfile(path) ? [Any[r[k] for k in T2_CERT_HEADER] for r in read_csv_dicts(path)] : Vector{Any}[]
    push!(rows, Any[length(rows) + 1, run_id, info["model"], string(now(UTC)), info["block"], info["origin"], info["units"], info["remedy"],
                    cert["status"], cert["primal_status"], cert["dual_status"], cert["ok"], cert["objective"], cert["dual_objective"],
                    cert["primal_residual_scaled"], cert["primal_residual_original"], cert["primal_row_max"], cert["dual_residual_scaled"],
                    cert["dual_residual_original"], cert["dual_column_max"], cert["dual_sign_row_max"], cert["relative_gap"],
                    cert["complementarity_scaled"], cert["complementarity_original"], cert["complementarity_row_max"], cert["rows"], cert["columns"],
                    info["money_divisor"], info["normalize_v9"], info["transformation"], info["certified_on"], info["solver_options"], info["thresholds"]])
    write_csv(path, T2_CERT_HEADER, rows)
end
const T2_CERT_HEADER = ["n", "run_id", "model", "utc", "block", "origin", "units", "remedy", "status", "primal_status", "dual_status", "certified",
    "objective", "dual_objective", "primal_residual_scaled", "primal_residual_original", "primal_row_max", "dual_residual_scaled",
    "dual_residual_original", "dual_column_max", "dual_sign_row_max", "relative_gap", "complementarity_scaled", "complementarity_original",
    "complementarity_row_max", "rows", "columns", "money_divisor", "normalize_v9", "transformation", "certified_on", "solver_options", "thresholds"]

"""
One preregistered run. The model as written is the window in money (units of the run) or, in the extreme-scale block, the
same window in physical units. The solved model is the model as written, transformed by R1 when the remedy is R1.
"""
function run_t2_one!(ctx, run)
    p = ctx[:p]; tol = p["tolerances"]; tau = run["origin"]; units = run["units"]; block = run["block"]
    rem = run["remedy"] == "rimedio_migliore" ? ctx[:best] : run["remedy"]
    inst, o = ctx[:inst][(tau, units)]
    remdef = rem == "nessuno" ? nothing : only(r for r in p["remedy"] if r["id"] == rem)
    opts = merge(Dict{String,Any}(p["solver"]["highs_options"]), remdef === nothing ? Dict{String,Any}() : Dict{String,Any}(remdef["highs_options"]))
    phys = block == "scala_estrema"
    mo, conso, vo = build_window(inst, :L1, o)                                   # model in money (never solved)
    ms, conss, vs = build_window(inst, :L1, o)                                   # model to solve
    ra, rs, va, vsl = align(mo, conso, ms, conss)
    # factors of the model as written (relative to money) and of the solved model (relative to money), on mo's refs
    cw = Dict(z => 1.0 for z in va); rwa = Dict(con => 1.0 for con in ra if !(constraint_object(con).func isa VariableRef))
    phys && ((rwa, cw) = physical_factors(mo, conso, vo, p["extreme_scale"]["exponents"]))
    rta = copy(rwa); ct = copy(cw)
    if rem == "R1"
        r1, c1 = geometric_factors(mo; passes = remdef["passes"], r0 = rwa, c0 = cw, round_pow2 = remdef["round_to_power_of_two"])
        rta = Dict(k => rwa[k] * r1[k] for k in keys(rwa)); ct = Dict(z => cw[z] * c1[z] for z in va)
    end
    transform = rem == "R1" ? (phys ? "unita_fisiche+R1" : "R1") : (phys ? "unita_fisiche" : "nessuna")
    smap = Dict(zip(ra, rs)); vmap = Dict(zip(va, vsl))
    if transform != "nessuna"
        scale_model!(ms, Dict(smap[k] => f for (k, f) in rta), Dict(vmap[z] => f for (z, f) in ct))
    end
    sec = t2_optimize!(ms, run["id"], ctx, opts)
    Rt = full_row_factors(mo, rta, ct); Rw = full_row_factors(mo, rwa, cw)
    hv = has_values(ms); hd = has_duals(ms)
    xm = hv ? Dict(z => ct[z] * value(vmap[z]) for z in va) : Dict{VariableRef,Float64}()      # point of the money model
    ym = hd ? Dict(con => Rt[con] * dual(smap[con]) for con in ra) : Dict{ConstraintRef,Float64}()
    names_o = row_names(mo, conso); rowf_m, colf_m = unit_factors(mo, conso, o.scale)
    optstr = join(["$(k)=$(v)" for (k, v) in sort(collect(merge(opts, Dict{String,Any}("time_limit_seconds" => p["solver"]["time_limit_seconds"]))); by = first)], ";")
    thr = join(["$(k)=$(tol[k])" for k in ("primal_residual_scaled", "dual_residual_scaled", "relative_gap", "complementarity_scaled")], ";")
    info = Dict{String,Any}("block" => block, "origin" => tau, "units" => units, "remedy" => rem, "money_divisor" => o.scale,
                            "normalize_v9" => o.normalize_v9, "transformation" => transform, "solver_options" => optstr, "thresholds" => thr)
    st = termination_status(ms); ps = primal_status(ms); ds = dual_status(ms); top = p["certification"]["top"]
    check = Dict{String,Any}("run_id" => run["id"])
    if rem != "R1"
        # the solved model is the model as written: certify_full, with the cross-check of certify_core
        if phys
            nm = row_names(ms, conss)
            rowf = Dict(smap[c] => rowf_m[c] / Rw[c] for c in ra); colf = Dict(vmap[z] => colf_m[z] * cw[z] for z in va)
        else
            nm = row_names(ms, conss); rowf, colf = unit_factors(ms, conss, o.scale)
        end
        cert = certify_full(ms, tol; names = nm, rowf, colf); rk = residual_ranking(ms; names = nm, rowf, colf, top)
        c2, rk2 = certify_core_solved(ms, tol; names = nm, rowf, colf, top)
        check["certify_core_equals_certify_full"] = isequal(cert, c2) && isequal(rk, rk2)
        check["dual_objective_formula_minus_HiGHS"] = hd && !ismissing(cert["dual_objective"]) ? point_dual_objective(ms, dual) - cert["dual_objective"] : missing
        check["certify_core_equals_certify_full"] || error("certify_core differs from certify_full on $(run["id"]): defect")
        info["certified_on"] = "modello_risolto"
    else
        # certification on the model as written with the back-transformed point
        mw = mo; consw = conso; wmap = Dict(c => c for c in ra); wv = Dict(z => z for z in va)
        if phys
            mw, consw, vw = build_window(inst, :L1, o); _, rwl, _, vwl = align(mo, conso, mw, consw)
            wmap = Dict(zip(ra, rwl)); wv = Dict(zip(va, vwl))
            scale_model!(mw, Dict(wmap[k] => f for (k, f) in rwa), Dict(wv[z] => f for (z, f) in cw))
        end
        xw = Dict(wv[z] => xm[z] / cw[z] for z in keys(xm)); yw = Dict(wmap[c] => ym[c] / Rw[c] for c in keys(ym))
        nm = row_names(mw, consw)
        rowf = Dict(wmap[c] => rowf_m[c] / Rw[c] for c in ra); colf = Dict(wv[z] => colf_m[z] * cw[z] for z in va)
        actf(con) = (f = constraint_object(con).func; f isa VariableRef ? xw[f] : value(z -> xw[z], f))
        objw = objective_function(mw); zp = hv ? (objw isa VariableRef ? xw[objw] : value(z -> xw[z], objw)) : missing
        zd = hd ? point_dual_objective(mw, c -> yw[c]) : missing
        cert, rk = certify_core(mw, tol; names = nm, rowf, colf, act = actf, dl = c -> yw[c], hv, hd, status = st, pstatus = ps, dstatus = ds, zp, zd, top)
        check["certify_core_equals_certify_full"] = missing; check["dual_objective_formula_minus_HiGHS"] = missing
        info["certified_on"] = "modello_come_scritto_punto_ritrasformato"
    end
    info["model"] = phys ? "unita_fisiche" : "denaro"
    record_cert_t2!(ctx[:cert_path], run["id"], cert, info)
    record_ranking!(ctx[:ranking_path], run["id"], rk)
    if phys
        # residuals carried back to the money model of the same units
        actm(con) = (f = constraint_object(con).func; f isa VariableRef ? xm[f] : value(z -> xm[z], f))
        zpm = hv ? xm[vo[:lam]] : missing; zdm = hd ? point_dual_objective(mo, c -> ym[c]) : missing
        cm, rkm = certify_core(mo, tol; names = names_o, rowf = rowf_m, colf = colf_m, act = actm, dl = c -> ym[c], hv, hd, status = st,
                               pstatus = ps, dstatus = ds, zp = zpm, zd = zdm, top)
        im = copy(info); im["model"] = "denaro"; im["certified_on"] = "modello_in_denaro_punto_ritrasformato"
        record_cert_t2!(ctx[:cert_path], run["id"] * "#denaro", cm, im)
        record_ranking!(ctx[:ranking_path], run["id"] * "#denaro", rkm)
    end
    # factors of transformed runs
    if transform != "nessuna"
        for con in ra
            constraint_object(con).func isa VariableRef && continue
            push!(ctx[:factors], Any[run["id"], "riga", names_o[con], rta[con]])
        end
        for z in va; push!(ctx[:factors], Any[run["id"], "colonna", JuMP.name(z), ct[z]]); end
    end
    lam = hv ? xm[vo[:lam]] : missing; lpp = p["instances"]["pp2_lambda"][string(tau)]
    passed = cert["ok"] && !ismissing(lam) && abs(lam - lpp) <= p["acceptance"]["lambda_relative"] * abs(lpp)
    plan = hv ? Dict("J" => [xm[vo[:J][1][j]] * o.scale for j in eachindex(inst.jstar)], "F" => [xm[vo[:F][1][j]] * o.scale for j in eachindex(inst.jstar)],
                     "m" => Dict(inst.products[g] => xm[z] * o.scale for (g, z) in vo[:mi][1])) : nothing
    res = Dict{String,Any}("run" => run, "remedy" => rem, "cert" => cert, "lambda" => lam, "lambda_pp2" => lpp, "passed" => passed, "seconds" => sec,
                           "worst_ratio" => worst_ratio(cert, tol), "plan" => plan, "jstar" => inst.jstar, "transformation" => transform, "check" => check,
                           "factor_range" => transform == "nessuna" ? (1.0, 1.0, 1.0, 1.0) :
                               (minimum(values(rta)), maximum(values(rta)), minimum(values(ct)), maximum(values(ct))))
    ctx[:results][run["id"]] = res
    return res
end

# ------------------------------------------------------------------------------------------------------------
# Best remedy, diagnosis reproduction, tables, the whole phase.

"""Best remedy by the preregistered criterion: accepted, more passed runs, smaller worst ratio, order R1, R2, R3."""
function best_remedy_t2(ctx)
    p = ctx[:p]; rows = Vector{Vector{Any}}()
    for (k, r) in enumerate(p["remedy"])
        R = [ctx[:results][x["id"]] for x in p["run"] if x["block"] == "rimedi" && x["remedy"] == r["id"]]
        npass = count(x -> x["passed"], R); acc = npass == length(R) == 4; wr = maximum(x -> x["worst_ratio"], R)
        push!(rows, Any[r["id"], acc, npass, wr, k])
    end
    sorted = sort(rows; by = r -> (!r[2], -r[3], r[4], r[5]))
    return sorted[1][1], [vcat(r, i) for (i, r) in enumerate(sorted)]
end
const BEST_HEADER = ["remedy", "accepted", "runs_passed", "worst_ratio", "preregistered_order", "rank"]

function diagnosis_reproduced(ctx)
    p = ctx[:p]; out = Vector{Vector{Any}}()
    for x in p["run"]
        x["block"] == "diagnosi" || continue
        r = ctx[:results][x["id"]]; c = r["cert"]
        ok = x["units"] == "miliardi" ? r["passed"] : (c["status"] == "OPTIMAL" && c["ok"] == false)
        push!(out, Any[x["id"], x["units"], c["status"], c["ok"], r["lambda"], r["lambda_pp2"],
                       x["units"] == "miliardi" ? "certificata_e_lambda_entro_tolleranza" : "OPTIMAL_e_non_certificata", ok])
    end
    return out
end
const REPRO_HEADER = ["run_id", "units", "status", "certified", "lambda", "lambda_pp2", "expected", "reproduced"]

function t2_tables(ctx)
    p = ctx[:p]; T = Dict{String,Vector{Vector{Any}}}()
    T["esecuzioni"] = [begin r = ctx[:results][x["id"]]; c = r["cert"]; fr = r["factor_range"]
        Any[x["id"], x["block"], x["origin"], x["units"], r["remedy"], r["transformation"], c["status"], c["ok"], r["lambda"], r["lambda_pp2"],
            ismissing(r["lambda"]) ? missing : (r["lambda"] - r["lambda_pp2"]) / abs(r["lambda_pp2"]), r["passed"], r["worst_ratio"], r["seconds"],
            fr[1], fr[2], fr[3], fr[4], r["check"]["certify_core_equals_certify_full"], r["check"]["dual_objective_formula_minus_HiGHS"]] end
        for x in p["run"] if haskey(ctx[:results], x["id"])]
    T["indeterminazione"] = Vector{Vector{Any}}()
    for x in p["run"]
        haskey(ctx[:results], x["id"]) || continue
        r = ctx[:results][x["id"]]; ref = get(ctx[:results], "T2.D.$(x["origin"]).miliardi.L1", nothing)
        (r["plan"] === nothing || ref === nothing || ref["plan"] === nothing) && continue
        for q in ("J", "F"), (k, j) in enumerate(r["jstar"])
            a = r["plan"][q][k]; b = ref["plan"][q][k]
            push!(T["indeterminazione"], Any[x["id"], x["origin"], x["units"], r["remedy"], r["cert"]["ok"], q, j, a, b, a - b, (a - b) / max(1.0, abs(b))])
        end
        for g in sort(collect(keys(ref["plan"]["m"])))
            a = r["plan"]["m"][g]; b = ref["plan"]["m"][g]
            push!(T["indeterminazione"], Any[x["id"], x["origin"], x["units"], r["remedy"], r["cert"]["ok"], "m", g, a, b, a - b, (a - b) / max(1.0, abs(b))])
        end
        push!(T["indeterminazione"], Any[x["id"], x["origin"], x["units"], r["remedy"], r["cert"]["ok"], "lambda", "", r["lambda"], ref["lambda"],
                                        r["lambda"] - ref["lambda"], (r["lambda"] - ref["lambda"]) / max(1.0, abs(ref["lambda"]))])
    end
    T["fattori"] = ctx[:factors]
    return T
end
const T2_HEADERS = Dict(
    "esecuzioni" => ["run_id", "block", "origin", "units", "remedy", "transformation", "status", "certified", "lambda", "lambda_pp2",
                     "lambda_relative_difference", "passed", "worst_ratio", "seconds", "row_factor_min", "row_factor_max", "column_factor_min",
                     "column_factor_max", "certify_core_equals_certify_full", "dual_objective_formula_minus_HiGHS"],
    "indeterminazione" => ["run_id", "origin", "units", "remedy", "certified", "quantity", "s32", "value_million", "reference_million",
                           "difference", "relative_difference"],
    "fattori" => ["run_id", "kind", "name", "factor"])

"""Context of the T2."""
function t2_context(repo)
    p = t2_prereg(repo)
    return Dict{Symbol,Any}(:repo => repo, :p => p, :auth => t2_authorization(repo), :ids => Set(r["id"] for r in p["run"]),
        :register => joinpath(repo, "receipts", "T2", "registro_esecuzioni_T2.csv"), :cert_path => joinpath(repo, p["certification"]["table"]),
        :ranking_path => joinpath(repo, p["certification"]["ranking"]), :results => Dict{String,Any}(), :factors => Vector{Vector{Any}}(),
        :inst => Dict{Tuple{Int,String},Any}(), :best => nothing)
end

"""Identity check only (condition a), without solving: writes data/plan/t2/controllo_identita.csv."""
function run_identity_check_t2(; repo::AbstractString = REPO_ROOT)
    p = t2_prereg(repo); verify_t2_inputs(repo, p)
    rows = identity_check_t2(repo, p)
    dir = joinpath(repo, "data", "plan", "t2"); mkpath(dir)
    write_csv(joinpath(dir, "controllo_identita.csv"), IDENTITY_HEADER, rows)
    return rows
end

"""The T2 in preregistered order. Stops before any solve if the identity check fails, and after the diagnosis if PP2 is not reproduced."""
function run_t2(; repo::AbstractString = REPO_ROOT)
    ctx = t2_context(repo); p = ctx[:p]
    ctx[:auth] === nothing && error("T2 not authorized: config/t2_autorizzazione.toml missing, not approved or condition a not confirmed")
    isfile(ctx[:register]) && error("T2 register already exists: a new run needs the approval of the committente")
    head, dirty = git_state(repo); isempty(dirty) || error("T2 refused: uncommitted code changes ($(join(dirty, ", ")))")
    dir = joinpath(repo, "data", "plan", "t2"); rm(dir; force = true, recursive = true); mkpath(dir); mkpath(dirname(ctx[:register]))
    write(joinpath(dir, "run_commit.txt"), head * "\n")
    out = Dict{String,Any}("commit" => head, "started_utc" => string(now(UTC)), "stopped" => "")
    verify_t2_inputs(repo, p)
    idr = identity_check_t2(repo, p); write_csv(joinpath(dir, "controllo_identita.csv"), IDENTITY_HEADER, idr)
    if !all(r -> r[7] && r[13], idr)
        out["stopped"] = "controllo_identita"; return finish_t2!(ctx, out, dir)
    end
    for tau in p["instances"]["origins"], u in keys(p["units"]); ctx[:inst][(tau, u)] = t2_instance(repo, p, tau, u); end
    for x in p["run"]
        if x["block"] == "scala_estrema" && ctx[:best] === nothing
            best, rows = best_remedy_t2(ctx); ctx[:best] = best
            write_csv(joinpath(dir, "rimedio_migliore.csv"), BEST_HEADER, rows)
            open(io -> TOML.print(io, Dict("rimedio_migliore" => best, "designato_utc" => string(now(UTC)), "criterio" => p["best_remedy"]["order"])),
                 joinpath(repo, "receipts", "T2", "rimedio_migliore.toml"), "w")
        end
        run_t2_one!(ctx, x)
        if x["id"] == last([r["id"] for r in p["run"] if r["block"] == "diagnosi"])
            rep = diagnosis_reproduced(ctx); write_csv(joinpath(dir, "riproduzione_diagnosi.csv"), REPRO_HEADER, rep)
            if !all(r -> r[end], rep)
                out["stopped"] = "diagnosi_non_riprodotta"; return finish_t2!(ctx, out, dir)
            end
        end
    end
    return finish_t2!(ctx, out, dir)
end

function finish_t2!(ctx, out, dir)
    for (k, rows) in t2_tables(ctx); write_csv(joinpath(dir, k * ".csv"), T2_HEADERS[k], rows); end
    out["finished_utc"] = string(now(UTC)); out["solves"] = isfile(ctx[:register]) ? length(read_csv_dicts(ctx[:register])) : 0
    open(io -> TOML.print(io, Dict(k => v for (k, v) in out)), joinpath(dir, "esecuzione.toml"), "w")
    return out
end
