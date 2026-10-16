# F2 parameters on S32: technology B, B^d and D, maintenance m, investment composition pi and
# B^K = pi * kappa, labor intensity l, exogenous demand f_exo with its named register, and the
# checks of the terminal closure (T1-T5). No LP.

using LinearAlgebra

struct Technology
    B::Matrix{Float64}        # total input coefficients, maintenance rows removed in J* columns
    Bd::Matrix{Float64}       # domestic input coefficients, same convention
    B_obs::Matrix{Float64}    # observed total coefficients (no removal), for audit
    D::Matrix{Float64}        # industries x products market shares
    x::Vector{Float64}        # industry output in S32 products
    q::Vector{Float64}        # commodity output by domestic industries
    imports::Vector{Float64}  # total imports by product
    s_imp::Vector{Float64}    # benchmark import share of supply
end

function technology(T::S32Tables, cls, f2cfg)
    G = T.products; n = length(G); idx = Dict(g => i for (i, g) in enumerate(G))
    x = vec(sum(T.Make; dims = 2)); q = vec(sum(T.Make; dims = 1))
    any(<=(0), x) && error("industry with nonpositive output: $(G[findall(<=(0), x)])")
    # The import matrix carries F050 = -imports: total imports are intermediate plus the other final uses.
    imports = vec(sum(T.Imp; dims = 2)) .+ sum(v for (c, v) in T.final_imp if c != "F050")
    # Rounded cells: the residual against the published F050 column is reported in the balance check;
    # a gap above 1% of a product's imports means a reading error and stops the build.
    all(abs.(imports .+ T.final_imp["F050"]) .<= max.(0.01 .* abs.(imports), 50.0)) ||
        error("imports differ from the F050 column of the import matrix")
    s_imp = imports ./ (q .+ imports)
    B_obs = T.U ./ x'
    Bd_obs = (T.U .- T.Imp) ./ x'
    B = copy(B_obs); Bd = copy(Bd_obs)
    jstar = [idx[g] for g in G if cls.capacity_active[g]]
    for g in f2cfg["maintenance"]["groups"], j in jstar
        B[idx[g], j] = 0.0; Bd[idx[g], j] = 0.0
    end
    D = T.Make ./ q'
    return Technology(B, Bd, B_obs, D, x, q, imports, s_imp)
end

"""Hours by S32 industry (millions, 2017) from the BLS workbook, with the L10/L11 proposals."""
function hours_by_group(path, f2cfg, comp_bmr::Dict{String,Float64}, comp_re::Dict{String,Float64}, x, G)
    hcfg = f2cfg["hours"]; yr = hcfg["year"]
    wb = XLSX.readxlsx(path)
    log_read!("BLS_HOURS_DETAILED", basename(path), "MachineReadable"; purpose = "f2_hours_$yr")
    m = XLSX.getdata(wb["MachineReadable"])
    h = Dict{String,Float64}()
    for i in 2:size(m, 1)
        (m[i, 5] == "All workers" && m[i, 6] == "Hours worked" && m[i, 7] == "Millions of hours" && m[i, 8] == yr) || continue
        h[string(m[i, 2])] = Float64(m[i, 9])
    end
    rows = Vector{Vector{Any}}(); out = Dict{String,Float64}(); missing_codes = String[]
    get_h(c) = haskey(h, c) ? h[c] : (push!(missing_codes, c); NaN)
    for g in G
        haskey(hcfg["map"], g) || continue
        out[g] = sum(get_h(c) for c in hcfg["map"][g])
    end
    con = sum(get_h(c) for c in hcfg["construction_naics"])
    share = comp_bmr["BMR"] / (comp_bmr["BMR"] + comp_bmr["CONR"])
    out["BMR"] = share * con
    out["CONR"] = con - out["BMR"]
    bmr_sens = con * x["BMR"] / (x["BMR"] + x["CONR"])
    re = get_h(hcfg["real_estate_naics"])
    shs = comp_re["HS"] / (comp_re["HS"] + comp_re["ORE"])
    out["HSG"] = shs * re
    out["FIRR"] += (1 - shs) * re
    for g in G
        haskey(out, g) || error("no hours mapping for $g")
        note = g == "BMR" ? "L11 centrale: quota dei redditi da lavoro dipendente 230301 nella Use Detail 2017 ($(round(share; digits = 4)))" :
               g == "CONR" ? "236+237+238 meno BMR" :
               g == "HSG" ? "quota V001 di HS su 531 ($(round(shs; digits = 4)))" :
               g == "FIRR" ? join(hcfg["map"][g], "+") * " + quota V001 di ORE su 531" : join(hcfg["map"][g], "+")
        push!(rows, Any[g, out[g], x[g], 1000 * out[g] / x[g], note])
    end
    isempty(missing_codes) || error("BLS hours missing for NAICS $(join(unique(missing_codes), ", "))")
    sens = Any["BMR", bmr_sens, x["BMR"], 1000 * bmr_sens / x["BMR"], "L11 sensibilita: intensita media dell'intero 23"]
    return out, rows, sens
end

function maintenance_and_investment(T::S32Tables, tech::Technology, cls, f2cfg, capb)
    G = T.products; idx = Dict(g => i for (i, g) in enumerate(G)); n = length(G)
    jstar = [g for g in G if cls.capacity_active[g]]
    mrows = Vector{Vector{Any}}(); m = Dict{String,Vector{Float64}}()
    base = f2cfg["maintenance"]["capacity_base"] == "opening_2017" ? "C2017" : "C2018"
    for j in jstar
        v = zeros(n)
        for g in f2cfg["maintenance"]["groups"]
            v[idx[g]] = T.U[idx[g], idx[j]] / capb[j][base]
            push!(mrows, Any[j, g, T.U[idx[g], idx[j]], capb[j][base], v[idx[g]]])
        end
        m[j] = v
    end
    icfg = f2cfg["investment"]
    fe = T.final[icfg["equipment_column"]]; fs = T.final[icfg["structures_column"]]
    cE = fe ./ sum(fe); cS = fs ./ sum(fs)
    pi_ = Dict{String,Vector{Float64}}(); prow = Vector{Vector{Any}}()
    for j in jstar
        JE = capb[j]["J_E"]; JS = capb[j]["J_S"]
        v = (JE .* cE .+ JS .* cS) ./ (JE + JS)
        pi_[j] = v
        for (i, g) in enumerate(G)
            v[i] == 0 && continue
            push!(prow, Any[j, g, v[i], JE / (JE + JS), JS / (JE + JS), JE * cE[i] / (JE + JS), JS * cS[i] / (JE + JS),
                            g in ("WHL", "RET", "TRN") ? "margine_separato" : "prodotto"])
        end
    end
    return m, mrows, pi_, prow, cE, cS
end

"""f_exo (2017 levels) with the named register of components and signed accounting adjustments."""
function exogenous_demand(T::S32Tables, tech::Technology, cls, f2cfg, capb)
    G = T.products; n = length(G)
    jstar = [g for g in G if cls.capacity_active[g]]
    icfg = f2cfg["investment"]
    fe = T.final[icfg["equipment_column"]]; fs = T.final[icfg["structures_column"]]
    sE = sum(capb[j]["J_E"] for j in jstar) / sum(fe)
    sS = sum(capb[j]["J_S"] for j in jstar) / sum(fs)
    f = zeros(n); reg = Vector{Vector{Any}}()
    function add!(name, col, kind, v, vimp)
        for i in 1:n
            v[i] == 0 && continue
            push!(reg, Any[name, col, G[i], kind, v[i], vimp[i], v[i] - vimp[i], v[i] < 0 ? "negativo" : "non_negativo"])
        end
    end
    for col in f2cfg["exogenous"]["columns"]
        v = T.final[col]; f .+= v
        add!("$(col)", col, "componente_esogena_2017", v, T.final_imp[col])
    end
    uE = (1 - sE) .* fe; uS = (1 - sS) .* fs
    f .+= uE .+ uS
    add!("J_scoperti_E", icfg["equipment_column"], "investimento_E_settori_scoperti_2017", uE, (1 - sE) .* T.final_imp[icfg["equipment_column"]])
    add!("J_scoperti_S", icfg["structures_column"], "investimento_S_settori_scoperti_2017", uS, (1 - sS) .* T.final_imp[icfg["structures_column"]])
    # Signed accounting adjustments (L07): Used and Other in every final-use column, frozen at 2017.
    for ((acc, col), v) in sort(collect(T.final_special); by = first)
        v == 0 && continue
        push!(reg, Any["$(acc)_$(col)", col, acc, "aggiustamento_contabile_con_segno", v, missing, missing, v < 0 ? "negativo" : "non_negativo"])
    end
    return f, reg, sE, sS
end

"""T1: L = (I - D B^d)^(-1), with the diagnostics required in F2."""
function closure_matrix(tech::Technology)
    n = size(tech.D, 1)
    M = Matrix{Float64}(I, n, n) .- tech.D * tech.Bd
    L = inv(M)
    res = maximum(abs.(M * L .- Matrix{Float64}(I, n, n)))
    rho = maximum(abs.(eigvals(tech.D * tech.Bd)))
    return L, Dict("cond_2" => cond(M, 2), "cond_1" => cond(M, 1), "norm_1_M" => opnorm(M, 1),
                   "norm_1_L" => opnorm(L, 1), "residual_max_abs" => res, "min_L" => minimum(L),
                   "spectral_radius_DBd" => rho, "min_DBd" => minimum(tech.D * tech.Bd))
end

"""T2-T5 at the 2018 plan: x_fix(2019) for each kappa pair, x_cons for 2019 and 2020 (F1 forecasts)."""
function terminal_checks(tech, L, f_exo, m, pi_, capb, pairs, cls, G, cons_vectors)
    idx = Dict(g => i for (i, g) in enumerate(G)); jstar = [g for g in G if cls.capacity_active[g]]
    dom(v) = (1 .- tech.s_imp) .* v
    rows = Vector{Vector{Any}}()
    for f in unique(p[2] for p in pairs)
        ff = copy(f_exo)
        for j in jstar
            pr = only(p for p in pairs if p[1] == j && p[2] == f)
            kap, d = pr[3], pr[4]
            ff .+= (m[j] .+ pi_[j] .* (d * kap)) .* capb[j]["C2018"]
        end
        xfix = L * tech.D * dom(ff)
        xexo = L * tech.D * dom(f_exo)
        for j in jstar
            push!(rows, Any["x_fix_2019", f, j, xfix[idx[j]], xexo[idx[j]], xfix[idx[j]] >= 0 ? "non_negativo" : "NEGATIVO"])
        end
    end
    for (label, c) in cons_vectors
        xc = L * tech.D * dom(c)
        for j in jstar
            push!(rows, Any[label, missing, j, xc[idx[j]], missing, xc[idx[j]] >= 0 ? "non_negativo" : "NEGATIVO"])
        end
    end
    return rows
end
