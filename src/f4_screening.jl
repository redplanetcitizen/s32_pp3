# F4 of S32-PP2 (par. 9): screening of 2015 at origin 2014, diagnostic only. The two readings of the F4 of S32-PP1
# (src/f4_screening.jl at b1260fb, rewritten here on the instance of origin 2014 of S32-PP2): production required by the
# full forecast (lambda = 1) against u_bar x C of December 2014; hours against H(2015); imports against B_est and s_bar*.
# No optimization; no parameter, limit or card changes; no outcome is classified (only the LP classifies, par. 8).

function build_f4(; repo::AbstractString = REPO_ROOT)
    started = now(UTC)
    n0 = (length(WINDOW_REGISTER), length(SOLVE_REGISTER))
    f3cfg = TOML.parsefile(joinpath(repo, "config", "f3.toml")); f4cfg = TOML.parsefile(joinpath(repo, "config", "f4.toml"))
    m3 = TOML.parsefile(joinpath(repo, "receipts", "F3", "manifest_F3.toml"))
    bad = [o["path"] for o in vcat(m3["plan_outputs"], m3["toy_outputs"]) if sha256_file(joinpath(repo, o["path"])) != o["sha256"]]
    isempty(bad) || error("F3 package differs from its manifest: $(join(bad, ", "))")
    cls = load_classification(joinpath(repo, "config", "s32_classification.toml"))
    reader = PlanReader(repo)
    tau = f4cfg["origin"]; year = f4cfg["year"]; year == tau + 1 || error("F4: year must follow the origin")
    inst, _ = assemble_window(reader, cls, f3cfg, f4cfg["configuration"], tau)
    G = inst.products; n = length(G); idx = Dict(g => i for (i, g) in enumerate(G)); prov = inst.provenance
    Bd = zeros(n, n)
    for r in plan_rows(reader, "data/plan/f2/matrices_by_origin.csv", prov)
        (r["origin"] == string(tau) && r["matrix"] == "Bd") && (Bd[idx[r["row"]], idx[r["col"]]] = parse(Float64, r["value"]))
    end
    vec_ = Dict(r["s32"] => r for r in plan_rows(reader, "data/plan/f2/s32_vectors_by_origin.csv", prov) if r["origin"] == string(tau))
    s_imp = [parse(Float64, vec_[g]["import_share_s"]) for g in G]; xtau = [parse(Float64, vec_[g]["industry_output_x"]) for g in G]
    chat = vec(sum(inst.chat[1]; dims = 2))                     # households + government, 2015, origin 2014, prices 2014
    f = chat .+ inst.fexo
    for j in eachindex(inst.jstar); f .+= (inst.m[:, j] .+ inst.pi_[:, j] .* (inst.d[j] * inst.kappa[j])) .* inst.C[j]; end
    Id = Matrix{Float64}(I, n, n)
    Ma = Id .- inst.D * Bd; xa = Ma \ (inst.D * ((1 .- s_imp) .* f)); ra = maximum(abs.(Ma * xa .- inst.D * ((1 .- s_imp) .* f)))
    ma = (inst.B .- Bd) * xa .+ s_imp .* f                       # imports implied by reading a
    den = inst.B * xa .+ f; sha = [den[i] > 0 ? ma[i] / den[i] : 0.0 for i in 1:n]
    sstar = inst.sbar
    Mb = Id .- inst.D * Diagonal(1 .- sstar) * inst.B; xb = Mb \ (inst.D * ((1 .- sstar) .* f))
    rb = maximum(abs.(Mb * xb .- inst.D * ((1 .- sstar) .* f))); mb = sstar .* (inst.B * xb .+ f)
    rows = Vector{Vector{Any}}()
    for (k, j) in enumerate(inst.jstar)
        i = idx[j]; cap = inst.ubar[k] * inst.C[k]; flag(x) = x > cap ? "superamento" : "entro"
        push!(rows, Any[k, j, xtau[i], inst.ubar[k], inst.C[k], cap, xtau[i] / cap, xa[i], xa[i] / cap, xa[i] - cap, flag(xa[i]),
                        xb[i], xb[i] / cap, xb[i] - cap, flag(xb[i])])
    end
    Hr = only(r for r in plan_rows(reader, "data/plan/f2/labor_supply_H_by_origin.csv", prov) if r["origin"] == string(tau) && r["horizon"] == "1")
    H = parse(Float64, Hr["H_forecast_million_hours"]); H52 = parse(Float64, Hr["H52_forecast_diagnostic"])
    H == inst.H[1] || error("F4: H differs from the instance")
    over = [g for (i, g) in enumerate(G) if sha[i] > sstar[i] * (1 + 1e-9)]
    lxa = sum(inst.ell .* xa); lxb = sum(inst.ell .* xb)
    agg = Any[
        Any["ore_richieste_lettura_a", lxa, "milioni di ore"], Any["H_2015_origine_2014", H, "milioni di ore; ramo $(Hr["R0_branch"])"],
        Any["rapporto_H_su_ore_lettura_a", H / lxa, ""], Any["ore_richieste_lettura_b", lxb, "milioni di ore"],
        Any["rapporto_H_su_ore_lettura_b", H / lxb, ""], Any["H52_2015_diagnostico", H52, "milioni di ore"],
        Any["ore_implicite_2014_ell_x", sum(inst.ell .* xtau), "milioni di ore (x dell'origine 2014)"],
        Any["importazioni_lettura_a", sum(ma), "milioni di \$ 2014"], Any["B_est_origine_2014", inst.Best, "milioni di \$ 2014"],
        Any["importazioni_lettura_a_meno_B_est", sum(ma) - inst.Best, "milioni di \$ 2014"],
        Any["prodotti_lettura_a_sopra_sbar_star", length(over), join(over, ";")],
        Any["rapporto_massimo_quota_a_su_sbar_star", maximum(sha[i] / sstar[i] for i in 1:n if sstar[i] > 0),
            G[argmax([sstar[i] > 0 ? sha[i] / sstar[i] : 0.0 for i in 1:n])]],
        Any["importazioni_lettura_b", sum(mb), "milioni di \$ 2014"], Any["importazioni_lettura_b_meno_B_est", sum(mb) - inst.Best, "milioni di \$ 2014"],
        Any["produzione_totale_lettura_a", sum(xa), "milioni di \$ 2014"], Any["produzione_totale_lettura_b", sum(xb), "milioni di \$ 2014"],
        Any["produzione_totale_origine_2014", sum(xtau), "milioni di \$ 2014"],
        Any["consumo_previsto_2015", sum(chat), "milioni di \$ 2014"], Any["f_exo_2014", sum(inst.fexo), "milioni di \$ 2014"],
        Any["residuo_massimo_sistema_lettura_a", ra, "milioni di \$"], Any["residuo_massimo_sistema_lettura_b", rb, "milioni di \$"]]
    prod = [Any[g, chat[i], f[i], xtau[i], xa[i], ma[i], sha[i], sstar[i], xb[i], mb[i]] for (i, g) in enumerate(G)]
    outdir = joinpath(repo, "data", "plan", "f4"); rm(outdir; force = true, recursive = true); mkpath(outdir)
    W(fn, h, r) = write_csv(joinpath(outdir, fn), h, r)
    W("screening_2015_capacity.csv", ["order", "s32", "x_2014", "ubar", "C_december_2014", "ubar_C", "x_2014_over_ubar_C", "x_req_a", "ratio_a",
                                      "excess_a", "flag_a", "x_req_b_sbar_star", "ratio_b", "excess_b", "flag_b"], rows)
    W("screening_2015_aggregates.csv", ["item", "value", "unit"], agg)
    W("screening_2015_products.csv", ["s32", "chat_2015", "demand_f", "x_2014", "x_req_a", "imports_a", "import_share_a", "sbar_star",
                                      "x_req_b", "imports_b"], prod)
    W("provenance.csv", ["file", "sha256", "origin"], [Any[p["file"], p["sha256"], get(p, "origin", tau)] for p in prov])
    (length(WINDOW_REGISTER), length(SOLVE_REGISTER)) == n0 || error("F4 called the optimizer")
    R = Dict{String,Any}("started_utc" => string(started), "finished_utc" => string(now(UTC)), "rows" => rows, "agg" => agg,
                         "prov" => prov, "solves" => 0, "over" => over)
    write_receipt_f4(repo, f4cfg, R)
    return R
end

function write_receipt_f4(repo, f4cfg, R)
    rdir = joinpath(repo, "receipts", "F4"); mkpath(rdir); outdir = joinpath(repo, "data", "plan", "f4")
    head, dirty = git_state(repo)
    outs = [(joinpath("data/plan/f4", f), filesize(joinpath(outdir, f)), sha256_file(joinpath(outdir, f))) for f in sort(readdir(outdir))]
    inputs = [(f, sha256_file(joinpath(repo, f))) for f in ("config/f4.toml", "config/f3.toml", "receipts/F2/manifest_F2.toml",
              "receipts/F1/manifest_F1.toml", "receipts/F3/manifest_F3.toml", "src/f4_screening.jl", "src/f3_instances.jl")]
    write_csv(joinpath(rdir, "impronte_F4.csv"), ["kind", "path", "bytes", "sha256"],
              vcat([Any["input", f, filesize(joinpath(repo, f)), h] for (f, h) in inputs], [Any["plan_input", p["file"], missing, p["sha256"]] for p in R["prov"]],
                   [Any["plan_output", f, b, h] for (f, b, h) in outs]))
    manifest = Dict{String,Any}("contract" => "S32-PP2", "phase" => "F4", "status" => "delivered_pending_approval", "built_utc" => R["finished_utc"],
        "git_head_at_build" => head, "git_uncommitted_code_changes_at_build" => String.(dirty), "lp_solves" => 0, "year" => f4cfg["year"],
        "origin" => f4cfg["origin"], "inputs" => Dict(f => h for (f, h) in inputs),
        "plan_outputs" => [Dict("path" => f, "bytes" => b, "sha256" => h) for (f, b, h) in outs])
    open(io -> TOML.print(io, manifest; sorted = true), joinpath(rdir, "manifest_F4.toml"), "w")
    vers, _ = manifest_versions(repo)
    open(io -> JSON.json(io, Dict("phase" => "F4", "started_utc" => R["started_utc"], "finished_utc" => R["finished_utc"], "git_head" => head,
        "git_uncommitted" => String.(dirty), "julia" => string(VERSION), "packages" => vers, "lp_solves" => 0); pretty = true),
        joinpath(rdir, "registro_esecuzione_F4.json"), "w")
    write(joinpath(rdir, "ricevuta_F4.md"), receipt_text_f4(f4cfg, R, head, dirty))
end

function receipt_text_f4(f4cfg, R, head, dirty)
    io = IOBuffer(); p(x...) = println(io, x...)
    A = Dict(r[1] => r[2] for r in R["agg"]); U = Dict(r[1] => r[3] for r in R["agg"])
    f3_(x; d = 3) = replace(string(round(x; digits = d)), "." => ",")
    p("# Ricevuta della fase F4 — screening del 2015 all'origine 2014 (diagnostico)")
    p()
    p("Contratto S32-PP2, par. 9. **Stato: consegnata, in attesa di approvazione.** Solo diagnostico: nessuna ottimizzazione ($(R["solves"]) risoluzioni), ",
      "nessun effetto su parametri, limiti o schede, nessun esito classificato (solo il LP classifica, par. 8).  ")
    p("Costruita il $(R["finished_utc"][1:19]) UTC · commit `$(head[1:min(end, 12)])`", isempty(dirty) ? "" : " · codice non committato al momento della build", ".")
    p()
    p("## Confronto")
    p()
    p("Produzione richiesta nel 2015 dalla previsione piena (λ = 1, R0 all'origine 2014, ai prezzi del 2014) contro ū · C di dicembre 2014 (raccordo L-03) sugli 11 settori con capacità. ",
      "Domanda f = ĉ(2015) + f^exo(2014) + Σ_j (m_j + π_j d_j κ_j) C_j: tutta la capacità attiva con manutenzione piena e reintegro dell'ammortamento, come nei requisiti terminali. Due letture, come nella F4 di S32-PP1:")
    p()
    p("- **a** — struttura d'importazione dell'anno d'origine: x = (I − D·Bᵈ)⁻¹·D·(1 − s)·f;")
    p("- **b** — importazioni al tetto per quota s̄* su ogni impiego: x = (I − D·diag(1 − s̄*)·B)⁻¹·D·diag(1 − s̄*)·f, limite inferiore diagnostico senza B^est, V7 ed espansione.")
    p()
    p("| # | S32 | ū | ū·C dic. 2014 | x 2014 / ū·C | x richiesta (a) | (a) / ū·C | esito (a) | x richiesta (b) | (b) / ū·C | esito (b) |")
    p("|---|---|---|---|---|---|---|---|---|---|---|")
    for r in R["rows"]
        p("| $(r[1]) | $(r[2]) | $(f3_(r[4])) | $(fmt_n(r[6])) | $(f3_(r[7])) | $(fmt_n(r[8])) | $(f3_(r[9])) | $(r[11]) | $(fmt_n(r[12])) | $(f3_(r[13])) | $(r[15]) |")
    end
    na = [r[2] for r in R["rows"] if r[11] == "superamento"]; nb = [r[2] for r in R["rows"] if r[15] == "superamento"]
    p()
    p("Superamenti: lettura a $(length(na)) su 11", isempty(na) ? "" : " ($(join(na, ", ")))", "; lettura b $(length(nb)) su 11", isempty(nb) ? "" : " ($(join(nb, ", ")))", ".")
    p()
    p("## Aggregati")
    p()
    p("| Voce | Valore | Unità |")
    p("|---|---|---|")
    for r in R["agg"]
        v = r[2] isa Integer ? string(r[2]) : abs(r[2]) >= 1000 ? fmt_n(r[2]) : f3_(r[2]; d = 4)
        p("| `$(r[1])` | $v | $(r[3]) |")
    end
    p()
    p("## Lettura")
    p()
    p("- **Ore**: con la lettura a il piano pieno del 2015 richiede $(fmt_n(A["ore_richieste_lettura_a"])) milioni di ore contro H = $(fmt_n(A["H_2015_origine_2014"])) ",
      "(rapporto H / ore $(f3_(A["rapporto_H_su_ore_lettura_a"]; d = 4))); H del 2015 è la persistenza del 2014 (4 osservazioni, par. 3), il limite già segnalato nell'approvazione della F2 per V7 nelle prime finestre.")
    p("- **Importazioni**: la lettura a implica $(fmt_n(A["importazioni_lettura_a"])) milioni contro B^est = $(fmt_n(A["B_est_origine_2014"])) (differenza $(fmt_n(A["importazioni_lettura_a_meno_B_est"]))); ",
      "prodotti con quota implicita sopra s̄*: $(A["prodotti_lettura_a_sopra_sbar_star"])$(isempty(R["over"]) ? "" : " ($(join(R["over"], ", ")))"), ",
      "con rapporto massimo quota / s̄* = $(f3_(A["rapporto_massimo_quota_a_su_sbar_star"]; d = 4)) ($(U["rapporto_massimo_quota_a_su_sbar_star"])). ",
      "Ordine dei rapporti in `screening_2015_products.csv`. La lettura a applica la quota s a tutta la domanda finale e le quote di cella dell'origine agli impieghi intermedi, ",
      "con manutenzione e reintegro su tutta la capacità: quando la composizione della domanda differisce da quella del 2014 la quota implicita non riproduce quella osservata. ",
      "Lo screening non scompone la differenza. Nel LP V8 limita queste importazioni: produzione interna o λ devono compensare.")
    p("- Un superamento segnala che λ = 1 è probabilmente insostenibile per quel settore; non lo dimostra, perché il LP può importare entro i tetti, usare la capacità con un utilizzo fino a ū e scegliere J. ",
      "Un valore entro ū·C non garantisce λ = 1, perché ore e importazioni sono vincoli congiunti.")
    p()
    p("Limiti dichiarati: la produzione è una media annua contro la capacità d'apertura di dicembre 2014; la domanda considera tutta la capacità attiva (nessuna capacità ferma); ",
      "lo screening non vede la finestra di 2 anni né il terminale V6.")
    p()
    p("## File")
    p()
    p("`data/plan/f4/`: `screening_2015_capacity.csv`, `screening_2015_aggregates.csv`, `screening_2015_products.csv`, `provenance.csv`.  ")
    p("`receipts/F4/`: `manifest_F4.toml`, `impronte_F4.csv`, `registro_esecuzione_F4.json`, questa ricevuta.")
    p()
    p("In attesa di approvazione del committente. Nessuna ottimizzazione eseguita.")
    return String(take!(io))
end
