# The F4 of contract S32-PP3 (par. 9): preliminary check without optimizations, arithmetic only and descriptive (it stops only on a
# calculation error and changes no parameter). Step 0 runs the code of the preliminary verification (s32_pp3_preliminari, 71d43f6)
# on its own inputs in a temporary copy of the commit and compares its lambda_max table; step 1 recomputes the closure x_req with the
# inputs of S32-PP3 (f^exo of the set C1, capacity of J° and UTL from the F2); step 2 writes the tables and the comparison by input.

const F4_PP2_TABLES = ["data/plan/f2/matrices_by_origin.csv", "data/plan/f2/s32_vectors_by_origin.csv", "data/plan/f2/maintenance_m_by_origin.csv",
                       "data/plan/f2/investment_pi_by_origin.csv", "data/plan/f2/kappa_d_pairs_by_origin.csv", "data/plan/f1/forecasts_R0.csv",
                       "data/plan/f6/reports.csv", "data/plan/f2/labor_intensity_by_origin.csv", "data/plan/f2/import_caps_by_origin.csv",
                       "data/plan/f2/capacity_and_capital_by_origin.csv"]
const F4_PP3_TABLES = ["data/pp3/f1/fexo_C1.csv", "data/pp3/f2/capacita_J0.csv", "data/pp3/f2/utl_g17.csv"]

"""Copy of the commit of the preliminary verification into `work`, next to a junction to s32_pp2 (its scripts read ../s32_pp2)."""
function f4_export_preliminari(prelim, commit, pp2, work)
    readchomp(`git -C $prelim rev-parse HEAD`) == commit || error("s32_pp3_preliminari is not at $commit: F4 stopped")
    isempty(readchomp(`git -C $prelim status --porcelain`)) || error("s32_pp3_preliminari has local changes: F4 stopped")
    dst = joinpath(work, "s32_pp3_preliminari")
    for p in split(readchomp(`git -C $prelim ls-tree -r --name-only $commit`), '\n')
        f = joinpath(dst, p); mkpath(dirname(f)); write(f, read(`git -C $prelim show $commit:$p`))
    end
    symlink(pp2, joinpath(work, "s32_pp2"); dir_target = true)
    return dst
end

"""
Step 0: the script of steps 2-3 of the preliminary verification, run with its own code and the environment of s32_pp2 in the
temporary copy; its lambda_max table (variant (i), prudente and ampia) against the committed one and the control values.
"""
function f4_reproduction(repo, cfg4, work)
    P = cfg4["paths"]; prelim = normpath(joinpath(repo, P["preliminari"])); pp2 = normpath(joinpath(repo, P["pp2"]))
    readchomp(`git -C $pp2 rev-parse HEAD`) == cfg4["meta"]["pp2_commit"] || error("s32_pp2 is not at the closing commit: F4 stopped")
    dst = f4_export_preliminari(prelim, cfg4["meta"]["preliminari_commit"], pp2, work)
    for f in (P["preliminari_table"], P["preliminari_minima"], "data/impronte_input_PP2.csv"); rm(joinpath(dst, f)); end   # rebuilt by the script
    lo = joinpath(work, "passo2_3_stdout.txt"); le = joinpath(work, "passo2_3_stderr.txt")
    sec = @elapsed run(pipeline(`$(Base.julia_cmd()) --project=$pp2 $(joinpath(dst, P["preliminari_script"]))`; stdout = lo, stderr = le))
    tol = cfg4["reproduction"]["tolerance"]; num(x) = parse(Float64, x)
    new = read_csv_dicts(joinpath(dst, P["preliminari_table"])); old = read_csv_dicts(joinpath(prelim, P["preliminari_table"]))
    nm = read_csv_dicts(joinpath(dst, P["preliminari_minima"])); om = read_csv_dicts(joinpath(prelim, P["preliminari_minima"]))
    checks = Vector{Vector{Any}}()
    key(r) = (r["origin"], r["s32"]); ok_ = Dict(key(r) => r for r in old)
    length(new) == length(old) && all(r -> haskey(ok_, key(r)), new) || error("step 0: the reproduced table has other rows")
    for c in ("lambda_max_i_prudente", "lambda_max_i_ampia")
        d = maximum(abs(num(r[c]) - num(ok_[key(r)][c])) for r in new)
        push!(checks, Any["tabella_per_gruppo", c, "", length(new), d, tol, d <= tol])
    end
    mk(r) = (r["year"], r["combination"]); omd = Dict(mk(r) => r for r in om)
    for r in nm
        r["combination"] in cfg4["reproduction"]["combinations"] || continue
        o = omd[mk(r)]
        for (v, g) in (("min_all_groups", "sector_all"), ("min_non_importable", "sector_non_importable"))
            d = abs(num(r[v]) - num(o[v]))
            push!(checks, Any["minimo_$(v == "min_all_groups" ? "tutti" : "non_importabili")", "$(r["combination"]) $(r["year"])", "$(r[g]) / $(o[g])",
                              num(r[v]), d, tol, d <= tol && r[g] == o[g]])
        end
    end
    for c in cfg4["reproduction"]["control"]
        r = only(x for x in nm if x["year"] == string(c["year"]) && x["combination"] == c["combination"]); d = abs(num(r["min_all_groups"]) - c["value"])
        push!(checks, Any["valore_di_controllo", "$(c["combination"]) $(c["year"])", "$(r["sector_all"]) / $(c["group"])", num(r["min_all_groups"]), d, tol,
                          d <= tol && r["sector_all"] == c["group"]])
    end
    same_inputs = read(joinpath(dst, "data", "impronte_input_PP2.csv")) == read(joinpath(prelim, "data", "impronte_input_PP2.csv"))
    push!(checks, Any["impronte_input_PP2", "registro delle letture di S32-PP2", "", missing, missing, missing, same_inputs])
    return checks, new, dst, sec
end
const F4_REPRO_HEADER = ["check", "item", "group_reproduced_vs_reference", "value", "abs_difference", "tolerance", "reproduced"]

"""
Closure of origin tau for year tau+1 with the construction of the preliminary verification (scripts/comune.jl, closure_parts):
x_req = L D (1 - s)(c_hat + f_exo + mr), mr = maintenance m C_op + replacement pi d kappa0 C_op of J*, C_op from the V3a rows of L1 of
the central configuration of PP2. `fexo` is the vector of the 32 groups; returns the consumption part a and the fixed part b.
"""
function f4_closure(T, cls, tau, fexo)
    G = cls.groups; NG = length(G); IDX = Dict(g => i for (i, g) in enumerate(G)); JSTAR = [g for g in G if cls.capacity_active[g]]
    num(s) = s == "" ? error("F4: missing value at $tau") : parse(Float64, s); o = string(tau)
    M(name) = (A = zeros(NG, NG); for x in T["matrices"]; (x["origin"] == o && x["matrix"] == name) && (A[IDX[x["row"]], IDX[x["col"]]] = num(x["value"])); end; A)
    L = M("L"); D = M("D")
    vv = Dict(x["s32"] => x for x in T["vectors"] if x["origin"] == o)
    s = [num(vv[g]["import_share_s"]) for g in G]
    Cop = Dict(j => num(only(x["rhs"] for x in T["reports"] if x["configuration"] == "central" && x["origin"] == o && x["level"] == "L1" &&
                             x["family"] == "V3a" && x["label"] == "1|" * j)) for j in JSTAR)
    kp = Dict(x["s32"] => x for x in T["kappa_d"] if x["origin"] == o && x["configuration"] == "central")
    mr = zeros(NG)
    for x in T["maintenance"]; x["origin"] == o && (mr[IDX[x["maintenance_group"]]] += num(x["m"]) * Cop[x["s32_industry"]]); end
    for x in T["pi"]
        x["origin"] == o || continue; j = x["s32_industry"]
        mr[IDX[x["product"]]] += num(x["pi"]) * num(kp[j]["d"]) * num(kp[j]["kappa0"]) * Cop[j]
    end
    ch = zeros(NG); for x in T["forecasts"]; (x["origin"] == o && x["horizon"] == "1") && (ch[IDX[x["s32"]]] += num(x["forecast_origin_prices"])); end
    cl(v) = L * D * ((1 .- s) .* v)
    return (a = cl(ch), b = cl(fexo) .+ cl(mr), Cop = Cop, ch = ch)
end

"""f^exo of the 32 groups at origin tau: PP2 (s32_vectors_by_origin) or the set C1 of the F1 of PP3, horizon 1."""
function f4_fexo(T, D3, cls, tau, which, horizon)
    IDX = Dict(g => i for (i, g) in enumerate(cls.groups)); v = zeros(length(cls.groups)); o = string(tau)
    if which == :pp2
        for x in T["vectors"]; x["origin"] == o && (v[IDX[x["s32"]]] = parse(Float64, x["f_exo"])); end
    else
        for x in D3["fexo_C1"]; (x["origin"] == o && x["horizon"] == string(horizon)) && (v[IDX[x["s32"]]] += parse(Float64, x["f_exo_million_origin_prices"])); end
    end
    return v
end

"""
Capacity of group g in year tau+1 for the recalculation (u_bar, C, source): J* u_bar of PP2 times the raccordo of the F2 of PP2 or
the opening capacity of the central chain of PP2; UTL u_bar and capacity of the F2 of PP3; the other groups of J° u_bar = 1 and the
capacity of the F2 of the variant (opening 2014 at the first origin, then the reference capacity of the origin, declared substitute).
"""
function f4_capacity(T, D3, cls, cfg4, tau, g, variant, jcap, Cop)
    o = string(tau); num(x) = x == "" ? error("F4: missing capacity $g $tau") : parse(Float64, x)
    if cls.capacity_active[g]
        ub = num(only(x["ubar"] for x in T["vectors"] if x["origin"] == o && x["s32"] == g))
        jcap == "raccordo" && return ub, num(only(x["C_opening_tau_plus_1"] for x in T["capcap"] if x["origin"] == o && x["s32"] == g)), "u_bar PP2 x raccordo F2 PP2"
        return ub, Cop[g], "u_bar PP2 x catena centrale PP2 (V3a, L1)"
    end
    r = only(x for x in D3["cap"] if x["origin"] == o && x["variant"] == variant && x["s32"] == g)
    first_ = tau == cfg4["origins"]["first"]; C = num(r[first_ ? "C_opening_end_2014" : "C_reference_tau_plus_1"])
    src = first_ ? "capacita d'apertura 2014 F2" : "capacita di riferimento F2 (sostituto della catena)"
    g == "UTL" && return num(only(x["ubar"] for x in D3["utl"] if x["origin"] == o)), C, "u_bar G.17 F2 x " * src
    return 1.0, C, src
end

lambda_f4(ub, C, b, a) = (ub * C - b) / a

"""Minimum of lambda_max over the groups of `rows` (all, then the non-importable ones): (min, group, n)."""
function f4_min(rows, lam)
    m1 = argmin(lam, rows); ni = [r for r in rows if !r[:importable]]; m2 = argmin(lam, ni)
    return (lam(m1), m1[:s32], lam(m2), m2[:s32], length(ni))
end

"""Steps 1 and 2: recalculation with the inputs of S32-PP3, tables, minima and comparison with the reproduced preliminary table."""
function f4_recalculation(repo, cfg4, prelim_rows, prelim_copy)
    cls = load_classification(joinpath(repo, "config", "s32_classification.toml")); G = cls.groups
    rd(rel) = read_csv_dicts(joinpath(repo, rel))
    T = Dict("matrices" => rd(F4_PP2_TABLES[1]), "vectors" => rd(F4_PP2_TABLES[2]), "maintenance" => rd(F4_PP2_TABLES[3]), "pi" => rd(F4_PP2_TABLES[4]),
             "kappa_d" => rd(F4_PP2_TABLES[5]), "forecasts" => rd(F4_PP2_TABLES[6]), "reports" => rd(F4_PP2_TABLES[7]), "labor" => rd(F4_PP2_TABLES[8]),
             "caps" => rd(F4_PP2_TABLES[9]), "capcap" => rd(F4_PP2_TABLES[10]))
    D3 = Dict("fexo_C1" => rd(F4_PP3_TABLES[1]), "cap" => rd(F4_PP3_TABLES[2]), "utl" => rd(F4_PP3_TABLES[3]))
    utlp = read_csv_dicts(joinpath(prelim_copy, "data", "passo1", "g17_UTL.csv"))
    num(x) = parse(Float64, x); tolp = cfg4["recalculation"]["port_tolerance"]; z = cfg4["comparison"]["zero"]
    P = Dict((parse(Int, r["origin"]), r["s32"]) => r for r in prelim_rows)
    checks = Vector{Vector{Any}}(); rows = Vector{Vector{Any}}(); recs = Dict{Tuple{Int,String,String},Vector{Dict{Symbol,Any}}}()
    dinp = Vector{Vector{Any}}(); dbase = 0.0
    for tau in cfg4["origins"]["years"]
        c3 = f4_closure(T, cls, tau, f4_fexo(T, D3, cls, tau, :c1, cfg4["recalculation"]["horizon"]))
        c2 = f4_closure(T, cls, tau, f4_fexo(T, D3, cls, tau, :pp2, 1))
        # the port with the inputs of PP2 must give a and b of the preliminary verification (a calculation error stops the phase)
        da = maximum(abs(c2.a[i] - num(P[(tau, g)]["a_consumption"])) / abs(num(P[(tau, g)]["a_consumption"])) for (i, g) in enumerate(G))
        db = maximum(abs(c2.b[i] - num(P[(tau, g)]["b_fixed"])) / max(1.0, abs(num(P[(tau, g)]["b_fixed"]))) for (i, g) in enumerate(G))
        push!(checks, Any["calcolo portato con gli input di PP2 uguale alla verifica preliminare (a, b), origine $tau", max(da, db) <= tolp, "a $(da), b $(db)"])
        max(da, db) <= tolp || error("F4: the port of the closure does not reproduce the preliminary verification at $tau")
        dc = maximum(abs.(c3.a .- c2.a) ./ abs.(c2.a))
        push!(checks, Any["parte dal consumo a uguale con gli input di PP3 (stesso c_hat), origine $tau", dc <= tolp, "scarto relativo $(dc)"])
        dc <= tolp || error("F4: the consumption part differs at $tau")
        xt = Dict(x["s32"] => num(x["industry_output_x"]) for x in T["labor"] if x["kind"] == "centrale" && x["origin"] == string(tau))
        cp = Dict(x["s32"] => x for x in T["caps"] if x["origin"] == string(tau))
        f3 = f4_fexo(T, D3, cls, tau, :c1, cfg4["recalculation"]["horizon"]); f2 = f4_fexo(T, D3, cls, tau, :pp2, 1)
        for v in cfg4["recalculation"]["variants"], jc in cfg4["recalculation"]["jstar_capacities"]
            lst = get!(recs, (tau, v, jc), Dict{Symbol,Any}[])
            for (i, g) in enumerate(G)
                ub, C, src = f4_capacity(T, D3, cls, cfg4, tau, g, v, jc, c3.Cop)
                s = num(cp[g]["share_tau"]); sb = num(cp[g]["sbar_star"]); imp = s > 0 && sb > s
                a = c3.a[i]; b = c3.b[i]; xr = a + b; lam = lambda_f4(ub, C, b, a)
                cl_ = cls.capacity_active[g] ? "J*" : g == "UTL" ? "UTL" : "J°"
                # inputs of the preliminary verification for the same group, year, variant and J* capacity
                pr = P[(tau, g)]
                ubp = cls.capacity_active[g] ? ub : g == "UTL" ? num(only(x["ubar"] for x in utlp if x["origin"] == string(tau))) : 1.0
                ubCp = cls.capacity_active[g] && jc == "catena" ? num(pr["C_Jstar_chain_diagnostic"]) : num(pr[v == "prudente" ? "C_prudente" : "C_ampia"])
                Cp = ubCp / ubp; ap = num(pr["a_consumption"]); bp = num(pr["b_fixed"])
                rec = Dict{Symbol,Any}(:s32 => g, :importable => imp, :lam => lam, :base => lambda_f4(ubp, Cp, bp, ap),
                    :capacita => lambda_f4(ubp, C, bp, ap), :u_bar => lambda_f4(ub, Cp, bp, ap), :f_exo => lambda_f4(ubp, Cp, b, ap))
                push!(lst, rec)
                pl = cls.capacity_active[g] && jc == "catena" ? num(pr["lambda_max_i_chain_diagnostic"]) : num(pr["lambda_max_i_" * v])
                dbase = max(dbase, abs(rec[:base] - pl))
                push!(rows, Any[tau, tau + 1, g, cl_, v, jc, src, xt[g], ub, C, ub * C, a, b, xr, xr / (ub * C), lam, s, sb, imp])
                (jc == first(cfg4["recalculation"]["jstar_capacities"])) &&
                    push!(dinp, Any[tau, tau + 1, g, cl_, v, f3[i], f2[i], f3[i] - f2[i], b, bp, b - bp, ub, ubp, C, Cp, C - Cp, rec[:lam], rec[:base], rec[:lam] - rec[:base],
                                    rec[:capacita] - rec[:base], rec[:u_bar] - rec[:base], rec[:f_exo] - rec[:base]])
            end
        end
        # x_tau of the 20 groups of J° as in the F2 of PP3 (UTL: the F2 takes the output of the Use Summary, rule of the F2 of PP2)
        dx = maximum(abs(num(r["x_tau_million"]) - xt[r["s32"]]) for r in D3["cap"] if r["origin"] == string(tau) && r["s32"] != "UTL")
        du = only(unique(num(r["x_tau_million"]) - xt["UTL"] for r in D3["cap"] if r["origin"] == string(tau) && r["s32"] == "UTL"))
        push!(checks, Any["x_tau dei 20 gruppi di J° uguale a quello della F2 di PP3, origine $tau", dx <= 1e-6,
                          "scarto massimo $(dx); UTL (Use Summary nella F2) meno x di PP2: $(du) milioni"])
    end
    push!(checks, Any["lambda_max della verifica preliminare ricalcolato dai suoi input (base del confronto)", dbase <= tolp, "scarto massimo $(dbase)"])
    dbase <= tolp || error("F4: the base of the comparison does not reproduce the preliminary lambda_max")
    mins = Vector{Vector{Any}}(); comp = Vector{Vector{Any}}()
    for ((tau, v, jc), lst) in sort(collect(recs); by = first)
        m3 = f4_min(lst, r -> r[:lam]); push!(mins, Any[tau, tau + 1, v, jc, m3...])
        mb = f4_min(lst, r -> r[:base]); eff = Dict(k => f4_min(lst, r -> r[Symbol(k)]) for k in cfg4["comparison"]["inputs"])
        for (sc, ix, gx) in (("tutti", 1, 2), ("non_importabili", 3, 4))
            dtot = m3[ix] - mb[ix]; e = Dict(k => eff[k][ix] - mb[ix] for k in keys(eff))
            ks = cfg4["comparison"]["inputs"]; main = abs(dtot) <= z ? "nessuna_differenza" : ks[argmax([abs(e[k]) for k in ks])]
            push!(comp, Any[tau + 1, v, jc, sc, mb[ix], mb[gx], m3[ix], m3[gx], dtot, [e[k] for k in ks]..., dtot - sum(e[k] for k in ks), main])
        end
    end
    return (checks = checks, rows = rows, mins = mins, comp = comp, dinp = dinp)
end
const F4_ROWS_HEADER = ["origin", "year", "s32", "class", "variant", "jstar_capacity", "capacity_source", "x_tau", "u_bar", "C", "u_bar_C", "a_consumption",
                        "b_fixed", "x_req", "x_req_over_u_bar_C", "lambda_max_i", "import_share_s", "sbar_star", "importable"]
const F4_MIN_HEADER = ["origin", "year", "variant", "jstar_capacity", "min_all_groups", "group_all", "min_non_importable", "group_non_importable", "n_non_importable"]
const F4_COMP_HEADER = ["year", "variant", "jstar_capacity", "scope", "min_preliminary", "group_preliminary", "min_PP3", "group_PP3", "difference",
                        "effect_capacita", "effect_u_bar", "effect_f_exo", "interaction", "main_input"]
const F4_DINP_HEADER = ["origin", "year", "s32", "class", "variant", "f_exo_C1", "f_exo_PP2", "delta_f_exo", "b_PP3", "b_preliminary", "delta_b", "u_bar_PP3",
                        "u_bar_preliminary", "C_PP3", "C_preliminary", "delta_C", "lambda_PP3", "lambda_preliminary", "delta_lambda", "delta_lambda_capacita_alone",
                        "delta_lambda_u_bar_alone", "delta_lambda_f_exo_alone"]

function build_pp3_f4(; repo::AbstractString = REPO_ROOT)
    started = now(UTC)
    cfg4 = TOML.parsefile(joinpath(repo, "config", "pp3", "f4.toml"))
    sha256_file(joinpath(repo, "contract", "S32_PP3_Contratto.md")) == cfg4["meta"]["contract_sha256"] || error("contract differs: F4 stopped")
    sha256_file(joinpath(repo, "contract", "S32_PP3_nota_interpretativa_01.md")) == cfg4["meta"]["note_sha256"] || error("note differs: F4 stopped")
    head, dirty = git_state(repo); isempty(dirty) || error("F4 refused: uncommitted code changes ($(join(dirty, ", ")))")
    verify_outputs(repo, "receipts/PP3/F1/manifest_F1.toml", "outputs"); verify_outputs(repo, "receipts/PP3/F2/manifest_F2.toml", "outputs")
    pp2 = normpath(joinpath(repo, cfg4["paths"]["pp2"]))
    same = [Any[f, sha256_file(joinpath(repo, f)), sha256_file(joinpath(pp2, f))] for f in F4_PP2_TABLES]
    all(r -> r[2] == r[3], same) || error("F4: the PP2 tables of this repository differ from s32_pp2")
    out = joinpath(repo, cfg4["paths"]["out"]); rm(out; force = true, recursive = true); mkpath(out)
    WO(f, h, r) = write_csv(joinpath(out, f), h, r)
    WO("input_PP2.csv", ["path", "sha256", "sha256_s32_pp2"], same)
    work = mktempdir()
    rchk, prelim_rows, copy_, sec = f4_reproduction(repo, cfg4, work)
    WO("passo0_riproduzione.csv", F4_REPRO_HEADER, rchk)
    cp(joinpath(work, "passo2_3_stdout.txt"), joinpath(out, "passo0_stdout_script_preliminare.txt"))
    all(r -> r[7] === true, rchk) || error("F4 step 0: the lambda_max table of the preliminary verification is not reproduced; stopped")
    R = f4_recalculation(repo, cfg4, prelim_rows, copy_)
    WO("lambda_per_gruppo.csv", F4_ROWS_HEADER, R.rows); WO("minimi_lambda.csv", F4_MIN_HEADER, R.mins)
    WO("confronto_preliminare.csv", F4_COMP_HEADER, R.comp); WO("differenze_input_per_gruppo.csv", F4_DINP_HEADER, R.dinp)
    checks = vcat([Any["passo 0: riproduzione ($(r[1]) $(r[2]))", r[7], "scarto $(r[5])"] for r in rchk], R.checks)
    WO("controlli.csv", ["check", "passed", "detail"], checks)
    return Dict{String,Any}("started_utc" => string(started), "finished_utc" => string(now(UTC)), "commit" => head, "checks" => checks,
                            "reproduction_seconds" => sec)
end
