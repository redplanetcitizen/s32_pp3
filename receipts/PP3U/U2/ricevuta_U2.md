# Ricevuta della fase U2 — preregistrazione e bozza dell'autorizzazione U3 (linea S32-PP3-U)

**Stato: consegnata, in attesa di approvazione; nessun tag.** Nessuna risoluzione: né sui dati reali né sul giocattolo. Avvio della U2 e chiarimento a U1b del committente del 29/11/2026 alla lettera in `receipts/PP3U/U2/avvio_U2.toml`. Costruita dal commit `e27d19e0a45e`. Tag `s32-pp3-F6` (oggetto `4b3171f`, commit `ef89bf8`) e `main` (`ef89bf8`) verificati invariati all'avvio, in locale e sul remoto.

## 1. Tag locali (punto 1)

Dopo il push del committente, i tag locali sono quelli remoti, scaricati; nessuna modifica al remoto (riga 17 del registro dei push): `s32-pp3-u-U1` = `287636c` → `3276493` (era già il remoto, riscaricato invariato); `s32-pp3-u-U1b` = `17acb1d` → `58729dc` (il locale `2923dda` è cancellato).

## 2. Condizioni (1) e (3) dell'approvazione U1b, prima delle impronte

**Condizione (1), superata.** Senza risoluzioni: il valutatore della linea U (`eval_production_u` con il riferimento delle tavole F6 di C2) è alimentato con la produzione pianificata di C2 (per s = 0) e di C3 (per s = 1) della F6 (`settori.csv`, anno τ+1); pianificata a prezzi 2017 e rapporto piano/osservato confrontati con `valutatore_produzione.csv` della F6 per la stessa configurazione, a ogni origine e gruppo. **320 confronti superati su 320** (160 per s = 0 contro C2, 160 per s = 1 contro C3); scarto relativo massimo 2.45e-16 sulla pianificata e 2.82e-16 sul rapporto, contro una tolleranza di 1e-6. Per s = 0 la prova è un'identità (x_U = x_C2); per s = 1 verifica la derivazione (x_C3 / x_C2 con il livello di prezzo di C2). Dettaglio in `data/pp3u/u2/controllo_valutatore.csv`. La derivazione si dichiarerà nel rapporto U3 (preregistrazione, `evaluator.derivation_declared_in_report`).

**Condizione (3), applicata.** La tavola `valutatore_produzione` di U3 ha le colonne `configuration`, `origin`, `year`, `s32`, `planned_2017_prices`, `ratio`: niente osservata né differenza. Nota: dalla pianificata e dal rapporto l'osservata si ricava come pianificata / rapporto; la condizione chiede esattamente queste due colonne e così è fatto.

**Modifiche rispetto al commit `4786977`** (consegna U1b approvata) in `src`, `scripts`, `test`, `config` (la preregistrazione e l'autorizzazione sono nuove e si descrivono nelle sezioni 3 e 4):

```
 src/pp3u_receipts.jl      | 139 ++++++++++++++++++++++++++++++++++++++++++++++
 src/pp3u_run.jl           |  49 ++++++++++++++--
 test/runtests_pp3u_u1b.jl |   7 ++-
 test/runtests_pp3u_u2.jl  |  66 ++++++++++++++++++++++
 4 files changed, 255 insertions(+), 6 deletions(-)
```

- `src/pp3u_run.jl`: sezione `evaluator` della preregistrazione con il controllo e la regola della tavola; sezione `report` con il grafico di λ(s) (tutti i valori di s e tutte le origini, senza selezione: condizione 4); `eval_production_u` senza osservata e differenza; nuova `pp3u_evaluator_check`.
- `src/pp3u_receipts.jl`: costruzione della U2 (questa ricevuta).
- `test/runtests_pp3u_u1b.jl`: intestazione attesa della tavola del valutatore; guardiano con la bozza dell'autorizzazione presente. `test/runtests_pp3u_u2.jl`: nuove prove.

```diff
diff --git a/src/pp3u_receipts.jl b/src/pp3u_receipts.jl
index 7564f6f..8de9e97 100644
--- a/src/pp3u_receipts.jl
+++ b/src/pp3u_receipts.jl
@@ -138,3 +138,142 @@ function write_receipt_pp3u_u1b(; repo::AbstractString = REPO_ROOT)
     write(joinpath(rdir, "ricevuta_U1b.md"), String(take!(io)))
     return Dict("commit" => head, "proof_commit" => proof_commit, "toy_solves" => length(reg), "checks" => (np, length(chk)), "files" => length(rows))
 end
+
+# ------------------------------------------------------------------------------------------------------------
+# Phase U2: conditions (1) and (3) of the approval of U1b, preregistration sealed with the fingerprints of the 130 files, draft of the
+# U3 authorization (not approved), receipt. No solve.
+
+const PP3U_U2_DIR = "receipts/PP3U/U2"
+const PP3U_U2_BASE = "478697725e1b148d30eadecb157538f5ece8aa6d"     # commit of the approved U1b delivery
+
+function build_pp3u_u2(; repo::AbstractString = REPO_ROOT)
+    head, dirty = git_state(repo); isempty(dirty) || error("U2 rifiutata: modifiche al codice non registrate ($(join(dirty, ", ")))")
+    pre = joinpath(repo, PP3U_PREREG); aut = joinpath(repo, PP3U_AUTH)
+    (isfile(pre) || isfile(aut)) && error("U2: preregistrazione o autorizzazione gia presenti")
+    started = now(UTC); pr = pp3u_prereg_draft(repo)
+    # (a) condition 1: evaluator against F6 at s = 0 and s = 1; condition 3: table without observed levels
+    rows, ok = pp3u_evaluator_check(repo, pr)
+    out = joinpath(repo, "data", "pp3u", "u2"); mkpath(out); write_csv(joinpath(out, "controllo_valutatore.csv"), PP3U_EVAL_CHECK_HEADER, rows)
+    ok || error("U2 non si chiude: il valutatore non riproduce i rapporti della F6 a s = 0 e s = 1 entro 1e-6 (data/pp3u/u2/controllo_valutatore.csv)")
+    h = pr["tables"]["valutatore_produzione"]
+    c3 = !any(c -> occursin("observed", c) || c == "difference", h)
+    c3 || error("U2 non si chiude: la tavola del valutatore contiene livelli osservati")
+    # (b) preregistration sealed
+    pr["meta"]["data"] = "2026-11-29"
+    pr["meta"]["riferimenti"] = Dict{String,Any}(
+        "tag_U1" => "s32-pp3-u-U1 (287636c2aae3487646a2b3d457c920670b0f2c04 -> 327649372c422313262c864c16a6b817cc90f77a)",
+        "tag_U1b" => "s32-pp3-u-U1b (17acb1d8f933481054a2de6eae407845745afe96 -> 58729dc72e18ff149914f5251acb3e930d322be8)",
+        "approvazione_U1b_sha256" => sha256_file(joinpath(repo, "receipts", "PP3U", "U1b", "approvazione_U1b.toml")),
+        "manifest_U1b_sha256" => sha256_file(joinpath(repo, "receipts", "PP3U", "U1b", "manifest_U1b.toml")),
+        "avvio_U2_sha256" => sha256_file(joinpath(repo, PP3U_U2_DIR, "avvio_U2.toml")))
+    runs = planned_runs_pp3u(pr); pr["run"] = runs
+    fp = fingerprints_pp3u(repo, head); nfp = sum(length(fp[k]) for k in ("code", "configs", "documents", "manifests"))
+    nfp == 130 || error("U2: i file nelle impronte sono $(nfp), non 130")
+    pr["fingerprints"] = fp
+    hdr = """
+    # Preregistrazione della U3 della linea S32-PP3-U (contract/S32_PP3_U_Contratto.md, par. 4, 5, 6 con l'emendamento U1b), fissata nella
+    # U2 il 29/11/2026 prima di qualsiasi risoluzione sui dati reali. Nessun parametro, tolleranza, misura o regola cambia dopo gli esiti.
+    # L'esecutore della U3 (run_pp3u_u3 in src/pp3u_run.jl) legge solo questo file, e solo con config/pp3u/u3_autorizzazione.toml
+    # approvato. Le sezioni real_data, solver, limits, tolerances, lex, scale, units, origins, iexo, sequence, chain, dependencies,
+    # outcomes, attribution, l3_informativeness e archive_rules sono quelle della preregistrazione sigillata della F6 di PP3 (identiche
+    # a C2 e C3). Griglia s = 0; 0,1; ...; 1; al piu 440 risoluzioni, un tentativo ciascuna, 60 secondi; piattaforma dichiarata in
+    # [platform]; elenco sigillato delle esecuzioni in [[run]]; impronte dei 130 file in [fingerprints].
+    """
+    open(pre, "w") do io; print(io, hdr); TOML.print(io, pr; sorted = true); end
+    # (c) draft of the U3 authorization, not approved
+    a = Dict{String,Any}("contratto" => "S32-PP3-U", "fase" => "U3", "approvata" => false, "stato" => "bozza, non approvata",
+                         "preregistration" => PP3U_PREREG, "preregistration_sha256" => sha256_file(pre), "data_bozza" => "2026-11-29",
+                         "nota" => "La U3 si esegue solo con approvata = true scritto dal committente, con una sua riga di autorizzazione registrata, e con la preregistrazione e le impronte invariate.")
+    open(aut, "w") do io
+        print(io, "# Autorizzazione della U3 della linea S32-PP3-U: BOZZA, NON APPROVATA. Con approvata diversa da true l'esecutore si ferma prima\n",
+              "# di costruire qualsiasi modello (pp3u_u3_authorization). Solo il committente puo approvarla.\n")
+        TOML.print(io, a; sorted = true)
+    end
+    # verification of the seal and of the guard (no model is built)
+    bad = check_fingerprints_pp3u(repo, TOML.parsefile(pre)["fingerprints"]); isempty(bad) || error("U2: impronte non valide: $(join(bad, ", "))")
+    eg = try pp3u_u3_authorization(repo); "nessun errore" catch x; sprint(showerror, x) end
+    occursin("approvata diversa da true", eg) || error("U2: il guardiano non si ferma sulla bozza: $(eg)")
+    # receipt and manifest
+    rdir = joinpath(repo, PP3U_U2_DIR); mkpath(rdir)
+    diffstat = readchomp(`git -C $repo diff --stat $PP3U_U2_BASE $head -- src scripts test config`)
+    difftxt = readchomp(`git -C $repo diff $PP3U_U2_BASE $head -- src scripts test config`)
+    outs = [Dict("path" => p, "sha256" => sha256_file(joinpath(repo, p))) for p in ("data/pp3u/u2/controllo_valutatore.csv", PP3U_PREREG, PP3U_AUTH)]
+    m = Dict{String,Any}("contract" => "S32-PP3-U", "phase" => "U2", "status" => "delivered_pending_approval", "git_head_at_build" => head,
+                         "real_data_solves" => 0, "toy_solves" => 0, "outputs" => outs, "fingerprinted_files" => nfp, "planned_runs" => length(runs),
+                         "started_utc" => string(started), "finished_utc" => string(now(UTC)))
+    open(io -> TOML.print(io, m; sorted = true), joinpath(rdir, "manifest_U2.toml"), "w")
+    nrow = length(rows); worst(i) = maximum(r[i] for r in rows)
+    io = IOBuffer(); w(x...) = println(io, x...)
+    w("# Ricevuta della fase U2 — preregistrazione e bozza dell'autorizzazione U3 (linea S32-PP3-U)")
+    w()
+    w("**Stato: consegnata, in attesa di approvazione; nessun tag.** Nessuna risoluzione: né sui dati reali né sul giocattolo. Avvio della U2 e chiarimento ",
+      "a U1b del committente del 29/11/2026 alla lettera in `receipts/PP3U/U2/avvio_U2.toml`. Costruita dal commit `$(head[1:12])`. Tag `s32-pp3-F6` ",
+      "(oggetto `4b3171f`, commit `ef89bf8`) e `main` (`ef89bf8`) verificati invariati all'avvio, in locale e sul remoto.")
+    w()
+    w("## 1. Tag locali (punto 1)")
+    w()
+    w("Dopo il push del committente, i tag locali sono quelli remoti, scaricati; nessuna modifica al remoto (riga 17 del registro dei push): ",
+      "`s32-pp3-u-U1` = `287636c` → `3276493` (era già il remoto, riscaricato invariato); `s32-pp3-u-U1b` = `17acb1d` → `58729dc` (il locale `2923dda` è cancellato).")
+    w()
+    w("## 2. Condizioni (1) e (3) dell'approvazione U1b, prima delle impronte")
+    w()
+    w("**Condizione (1), superata.** Senza risoluzioni: il valutatore della linea U (`eval_production_u` con il riferimento delle tavole F6 di C2) è ",
+      "alimentato con la produzione pianificata di C2 (per s = 0) e di C3 (per s = 1) della F6 (`settori.csv`, anno τ+1); pianificata a prezzi 2017 e rapporto ",
+      "piano/osservato confrontati con `valutatore_produzione.csv` della F6 per la stessa configurazione, a ogni origine e gruppo. **$(count(r -> r[end] === true, rows)) ",
+      "confronti superati su $(nrow)** (160 per s = 0 contro C2, 160 per s = 1 contro C3); scarto relativo massimo $(round(worst(8); sigdigits = 3)) sulla pianificata e ",
+      "$(round(worst(11); sigdigits = 3)) sul rapporto, contro una tolleranza di 1e-6. Per s = 0 la prova è un'identità (x_U = x_C2); per s = 1 verifica la ",
+      "derivazione (x_C3 / x_C2 con il livello di prezzo di C2). Dettaglio in `data/pp3u/u2/controllo_valutatore.csv`. La derivazione si dichiarerà nel rapporto U3 ",
+      "(preregistrazione, `evaluator.derivation_declared_in_report`).")
+    w()
+    w("**Condizione (3), applicata.** La tavola `valutatore_produzione` di U3 ha le colonne `", join(h, "`, `"), "`: niente osservata né differenza. ",
+      "Nota: dalla pianificata e dal rapporto l'osservata si ricava come pianificata / rapporto; la condizione chiede esattamente queste due colonne e così è fatto.")
+    w()
+    w("**Modifiche rispetto al commit `4786977`** (consegna U1b approvata) in `src`, `scripts`, `test`, `config` (la preregistrazione e l'autorizzazione ",
+      "sono nuove e si descrivono nelle sezioni 3 e 4):")
+    w()
+    w("```")
+    w(diffstat)
+    w("```")
+    w()
+    w("- `src/pp3u_run.jl`: sezione `evaluator` della preregistrazione con il controllo e la regola della tavola; sezione `report` con il grafico di λ(s) ",
+      "(tutti i valori di s e tutte le origini, senza selezione: condizione 4); `eval_production_u` senza osservata e differenza; nuova `pp3u_evaluator_check`.")
+    w("- `src/pp3u_receipts.jl`: costruzione della U2 (questa ricevuta).")
+    w("- `test/runtests_pp3u_u1b.jl`: intestazione attesa della tavola del valutatore; guardiano con la bozza dell'autorizzazione presente. `test/runtests_pp3u_u2.jl`: nuove prove.")
+    w()
+    w("```diff")
+    w(difftxt)
+    w("```")
+    w()
+    w("## 3. Preregistrazione (`$(PP3U_PREREG)`, SHA-256 `$(sha256_file(pre))`)")
+    w()
+    w("- Griglia s = ", join(pr["grid"]["s"], "; "), "; configurazioni `U_s0.0` … `U_s1.0` (W = 2, f^exo C2/C3, L3 lessicografico, coppie centrali).")
+    w("- **Al più $(pr["budget"]["total"]) risoluzioni**, un tentativo ciascuna (`solver.attempts` = $(pr["solver"]["attempts"])), **$(pr["solver"]["time_limit_seconds"]) secondi** ",
+      "(`solver.time_limit_seconds`), opzioni di HiGHS della F6 di PP3 (IPX, crossover, presolve spento, tolleranze 1e-8/1e-9, seme 0, un thread); nessuna riallocazione.")
+    w("- Piattaforma dichiarata: $(pr["platform"]["system"]), Julia $(pr["platform"]["julia"]), HiGHS_jll $(pr["platform"]["highs_jll"]). La prova ponte vale anche come prova di piattaforma (`bridge.platform_rule`).")
+    w("- Prova ponte: s = 0 contro C2, s = 1 contro C3 delle tavole F6, λ e L2 entro 1e-6 a ogni origine; se non è superata la U3 si ferma.")
+    w("- Ordine: catene di s = 0 e s = 1, poi s crescente. Elenco sigillato di $(length(runs)) esecuzioni in `[[run]]` (uguale a `planned_runs_pp3u`).")
+    w("- **Impronte di $(nfp) file** ($(length(fp["code"])) di codice, $(length(fp["configs"])) di configurazione, $(length(fp["documents"])) documenti, $(length(fp["manifests"])) manifest): ",
+      "gli stessi percorsi dei 130 di `impronte_da_fissare_U2.csv` della U1b; cambiano le impronte di `src/pp3u_run.jl` e `src/pp3u_receipts.jl` (sezione 2). ",
+      "Runtime: Julia $(fp["julia"]), HiGHS $(fp["highs_runtime"]), HiGHS.jl $(fp["highs_jl"]), HiGHS_jll $(fp["highs_jll"]). L'approvazione U1b, il manifest U1b e l'avvio della U2 ",
+      "non sono fra i 130: le loro impronte sono in `meta.riferimenti`. Verifica del sigillo sul repository: nessuna differenza.")
+    w()
+    w("## 4. Bozza dell'autorizzazione U3 (`$(PP3U_AUTH)`, SHA-256 `$(sha256_file(aut))`)")
+    w()
+    w("`approvata = false`, stato «bozza, non approvata»; cita la preregistrazione con la sua impronta. Verificato senza costruire modelli: ",
+      "`pp3u_u3_authorization` si ferma con «$(first(eg, 110))».")
+    w()
+    w("## 5. Push della fase")
+    w()
+    for r in read_csv_dicts(joinpath(repo, "receipts", "PP3U", "registro_push.csv"))
+        r["fase"] == "U2" && w("- n. $(r["n"]), `$(r["riferimento"])`, $(r["commit"]): $(r["nota"])")
+    end
+    w()
+    w("## 6. Riproduzione")
+    w()
+    w("`julia --project=. -e 'using S32PP2; S32PP2.build_pp3u_u2()'` su albero pulito, senza preregistrazione né autorizzazione presenti (nessun file ",
+      "di script nuovo, per non cambiare l'insieme dei 130 file). Prove: `julia --project=. test/runtests_pp3u_u2.jl` e `test/runtests_pp3u_u1b.jl` ",
+      "(risolutore bloccato).")
+    write(joinpath(rdir, "ricevuta_U2.md"), String(take!(io)))
+    return Dict("commit" => head, "check" => (count(r -> r[end] === true, rows), nrow), "fingerprints" => nfp, "runs" => length(runs),
+                "prereg_sha256" => sha256_file(pre), "auth_sha256" => sha256_file(aut))
+end
diff --git a/src/pp3u_run.jl b/src/pp3u_run.jl
index e4cc3f6..241f799 100644
--- a/src/pp3u_run.jl
+++ b/src/pp3u_run.jl
@@ -54,10 +54,16 @@ function pp3u_prereg_draft(repo; cu = TOML.parsefile(joinpath(repo, "config", "p
     pr["evaluator"] = Dict{String,Any}("production_reference_configuration" => "C2",
         "production_reference_tables" => ["data/pp3/f6/settori.csv", "data/pp3/f6/valutatore_produzione.csv"],
         "production_rule" => "pianificata a prezzi 2017 = pianificata di riferimento x x_U / x_rif (stesso gruppo, origine e anno); osservata dalla tavola F6",
-        "capacity_reference" => "data/pp3u/f2/capacita_J0.csv")
+        "capacity_reference" => "data/pp3u/f2/capacita_J0.csv",
+        "check_s0_s1" => "senza risoluzioni: con la produzione pianificata di C2 (s = 0) e di C3 (s = 1) delle tavole F6, la regola riproduce pianificata e rapporto piano/osservato della F6 entro la tolleranza (condizione 1 dell'approvazione U1b)",
+        "check_relative_tolerance" => 1e-6,
+        "table_without_observed_levels" => "la tavola valutatore_produzione di U3 ha la pianificata a prezzi 2017 e il rapporto, senza la osservata e senza la differenza (condizione 3 dell'approvazione U1b)",
+        "derivation_declared_in_report" => true)
+    pr["report"] = Dict{String,Any}("lambda_plot" => "grafico di lambda(s) nel rapporto U3 con tutti i valori di s e tutte le origini, senza selezione (condizione 4 dell'approvazione U1b)")
     pr["platform"] = Dict{String,Any}("system" => "Ubuntu 24.04", "julia" => "1.12.7", "highs_jll" => "1.15.1+3")
     pr["tables"] = Dict{String,Any}(k => p6["tables"][k] for k in vcat(PP3U_HARVEST_TABLES, ["stato_esecuzioni", "valutatore_produzione", "valutatore_capacita_J0"]))
     for (k, h) in PP3U_TABLES; pr["tables"][k] = h; end
+    pr["tables"]["valutatore_produzione"] = PP3U_EVAL_PROD_HEADER
     return pr
 end
 
@@ -281,17 +287,52 @@ function pp3u_production_reference(settori, valprod, cid_ref)
     return Dict(k => (x = xr[k], planned = numm(v["planned_2017_prices"]), observed = numm(v["observed_2017_prices"]), year = parse(Int, v["year"])) for (k, v) in vp if haskey(xr, k))
 end
 
-"""Production planned (first applied year) against observed at 2017 prices, as PP3, with the price level of the reference configuration."""
+"""
+Production planned (first applied year) against observed at 2017 prices, as PP3, with the price level of the reference configuration.
+The rows carry the planned value and the ratio only, without the observed level and the difference (condition 3 of the approval of U1b).
+"""
 function eval_production_u(plans_x, ref)
     rows = Vector{Vector{Any}}()
     for ((cid, tau, g), x) in sort(collect(plans_x); by = first)
         r = get(ref, (tau, g), nothing)
-        r === nothing && (push!(rows, Any[cid, tau, tau + 1, g, missing, missing, missing, missing]); continue)
+        r === nothing && (push!(rows, Any[cid, tau, tau + 1, g, missing, missing]); continue)
         p = (ismissing(r.planned) || r.x == 0) ? missing : r.planned * x / r.x; o = r.observed
-        push!(rows, Any[cid, tau, r.year, g, p, o, (ismissing(p) || ismissing(o) || o == 0) ? missing : p / o, (ismissing(p) || ismissing(o)) ? missing : p - o])
+        push!(rows, Any[cid, tau, r.year, g, p, (ismissing(p) || ismissing(o) || o == 0) ? missing : p / o])
     end
     return rows
 end
+const PP3U_EVAL_PROD_HEADER = ["configuration", "origin", "year", "s32", "planned_2017_prices", "ratio"]
+
+"""
+Check without solves of the production evaluator (condition 1 of the approval of U1b): fed with the planned production of C2 (s = 0)
+and of C3 (s = 1) of the F6 tables, the rule reproduces the planned value at 2017 prices and the ratio planned / observed of the F6
+table of the same configuration within the tolerance, for every origin and group. Returns the rows and whether it passes.
+"""
+function pp3u_evaluator_check(repo, pr)
+    tol = pr["evaluator"]["check_relative_tolerance"]
+    verify_outputs(repo, "receipts/PP3/F6/manifest_F6.toml", "outputs")
+    st, vp = (read_csv_dicts(joinpath(repo, f)) for f in pr["evaluator"]["production_reference_tables"])
+    ref = pp3u_production_reference(st, vp, pr["evaluator"]["production_reference_configuration"])
+    numm(x) = x == "" ? missing : parse(Float64, x)
+    d(a, b) = (ismissing(a) && ismissing(b)) ? 0.0 : (ismissing(a) || ismissing(b)) ? Inf : reldiff(a, b)
+    rows = Vector{Vector{Any}}(); ok = true
+    for p in pr["bridge"]["pairs"]
+        s = Float64(p["s"]); rc = p["reference_configuration"]; cid = pp3u_config_id(s)
+        plans_x = Dict((cid, parse(Int, r["origin"]), r["s32"]) => parse(Float64, r["x"]) for r in st
+                       if r["configuration"] == rc && parse(Int, r["year"]) == parse(Int, r["origin"]) + 1)
+        U = Dict((r[2], r[4]) => r for r in eval_production_u(plans_x, ref))
+        F = Dict((parse(Int, r["origin"]), r["s32"]) => r for r in vp if r["configuration"] == rc)
+        (!isempty(F) && keys(F) == keys(U)) || (ok = false; push!(rows, Any[s, cid, rc, missing, "", missing, missing, Inf, missing, missing, Inf, false]); continue)
+        for k in sort(collect(keys(F)))
+            u = U[k]; f = F[k]; pf = numm(f["planned_2017_prices"]); rf = numm(f["ratio"])
+            dp = d(u[5], pf); dr = d(u[6], rf); okk = dp <= tol && dr <= tol; ok &= okk
+            push!(rows, Any[s, cid, rc, k[1], k[2], u[5], pf, dp, u[6], rf, dr, okk])
+        end
+    end
+    return rows, ok
+end
+const PP3U_EVAL_CHECK_HEADER = ["s", "configuration_U", "configuration_F6", "origin", "s32", "planned_rule", "planned_F6", "planned_relative_difference",
+                                "ratio_rule", "ratio_F6", "ratio_relative_difference", "passed"]
 
 """Evaluator of par. 5: production planned / observed, capacity of J° passed / F2 reference of the same variant (as PP3)."""
 function pp3u_evaluator!(ctx)
diff --git a/test/runtests_pp3u_u1b.jl b/test/runtests_pp3u_u1b.jl
index 24efe3e..6e7333e 100644
--- a/test/runtests_pp3u_u1b.jl
+++ b/test/runtests_pp3u_u1b.jl
@@ -32,7 +32,9 @@ end
     @test pr["budget"]["total"] == 440 && pr["budget"]["per_chain"] == 40 && pr["order"]["s"][1:2] == [0.0, 1.0]
     @test pr["platform"] == Dict("system" => "Ubuntu 24.04", "julia" => "1.12.7", "highs_jll" => "1.15.1+3")
     @test pr["outputs"]["monotonicity_assumed"] === false && pr["outputs"]["interpolation"] === false
-    for k in ("esiti", "certificazioni", "attribuzione", "settori", "valutatore_produzione", "valutatore_capacita_J0"); @test pr["tables"][k] == p6["tables"][k]; end
+    for k in ("esiti", "certificazioni", "attribuzione", "settori", "valutatore_capacita_J0"); @test pr["tables"][k] == p6["tables"][k]; end
+    # condizione 3 dell'approvazione U1b (U2): tavola del valutatore senza livelli osservati
+    @test pr["tables"]["valutatore_produzione"] == ["configuration", "origin", "year", "s32", "planned_2017_prices", "ratio"]
 end
 
 @testset "Esecuzioni pianificate" begin
@@ -48,7 +50,8 @@ end
 end
 
 @testset "Guardiano: nessuna risoluzione sui dati reali senza U3" begin
-    @test !isfile(joinpath(REPOU, SU.PP3U_AUTH)) && !isfile(joinpath(REPOU, SU.PP3U_PREREG))
+    # prima della U2 l'autorizzazione non esiste; dalla U2 esiste come bozza con approvata = false: in entrambi i casi si ferma
+    @test !isfile(joinpath(REPOU, SU.PP3U_AUTH)) || TOML.parsefile(joinpath(REPOU, SU.PP3U_AUTH))["approvata"] === false
     e = try SU.run_pp3u_u3(); "nessun errore" catch x; sprint(showerror, x) end
     @test occursin("U3 non autorizzata", e) && occursin("nessun modello costruito", e)
     @test !isdir(joinpath(REPOU, "data", "pp3u", "u3")) && !isdir(joinpath(REPOU, "receipts", "PP3U", "U3"))
diff --git a/test/runtests_pp3u_u2.jl b/test/runtests_pp3u_u2.jl
new file mode 100644
index 0000000..fa464ea
--- /dev/null
+++ b/test/runtests_pp3u_u2.jl
@@ -0,0 +1,66 @@
+# Prove della fase U2 della linea S32-PP3-U, senza risoluzioni (risolutore bloccato): condizioni (1) e (3) dell'approvazione U1b,
+# preregistrazione sigillata (griglia, 440 esecuzioni, un tentativo, 60 secondi, piattaforma, impronte dei 130 file), bozza
+# dell'autorizzazione U3 non approvata e guardiano che si ferma.   julia --project=. test/runtests_pp3u_u2.jl
+
+using Test, TOML, JuMP, HiGHS, S32PP2
+const SU2 = S32PP2
+const R2 = SU2.REPO_ROOT
+const CALLS_U2 = Ref(0)
+JuMP.optimize!(m::JuMP.GenericModel; kw...) = (CALLS_U2[] += 1; error("risoluzione tentata in una prova senza risoluzioni"))
+HiGHS.Highs_run(p) = (CALLS_U2[] += 1; error("Highs_run tentata in una prova senza risoluzioni"))
+
+@testset "S32-PP3-U U2" begin
+
+@testset "Avvio e manifest" begin
+    a = TOML.parsefile(joinpath(R2, "receipts", "PP3U", "U2", "avvio_U2.toml"))
+    @test a["fase"] == "U2" && occursin("Avvio la fase U2", a["testo"])
+    m = TOML.parsefile(joinpath(R2, "receipts", "PP3U", "U2", "manifest_U2.toml"))
+    @test m["real_data_solves"] == 0 && m["toy_solves"] == 0 && m["fingerprinted_files"] == 130 && m["planned_runs"] == 440
+    @test all(o -> SU2.sha256_file(joinpath(R2, o["path"])) == o["sha256"], m["outputs"])
+end
+
+@testset "Condizione (1): valutatore contro la F6 a s = 0 e s = 1" begin
+    rows = SU2.read_csv_dicts(joinpath(R2, "data", "pp3u", "u2", "controllo_valutatore.csv"))
+    @test length(rows) == 320 && all(r -> r["passed"] == "true", rows)
+    @test count(r -> r["configuration_F6"] == "C2" && r["s"] == "0", rows) == 160 && count(r -> r["configuration_F6"] == "C3" && r["s"] == "1", rows) == 160
+    @test all(r -> parse(Float64, r["ratio_relative_difference"]) <= 1e-6 && parse(Float64, r["planned_relative_difference"]) <= 1e-6, rows)
+    pr = TOML.parsefile(joinpath(R2, SU2.PP3U_PREREG)); rr, ok = SU2.pp3u_evaluator_check(R2, pr)     # ripetuto ora, dalla preregistrazione
+    @test ok && length(rr) == 320
+end
+
+@testset "Condizione (3): tavola del valutatore senza livelli osservati" begin
+    pr = TOML.parsefile(joinpath(R2, SU2.PP3U_PREREG)); h = pr["tables"]["valutatore_produzione"]
+    @test h == ["configuration", "origin", "year", "s32", "planned_2017_prices", "ratio"]
+    @test !any(c -> occursin("observed", c) || c == "difference", h)
+    ref = Dict((2014, "AGR") => (x = 2.0, planned = 4.0, observed = 5.0, year = 2015))
+    r = only(SU2.eval_production_u(Dict(("U_s0.5", 2014, "AGR") => 3.0), ref))
+    @test length(r) == length(h) && r[5] == 6.0 && r[6] == 6.0 / 5.0
+end
+
+@testset "Preregistrazione sigillata" begin
+    pr = TOML.parsefile(joinpath(R2, SU2.PP3U_PREREG)); p6 = TOML.parsefile(joinpath(R2, SU2.PP3_PREREG))
+    @test pr["grid"]["s"] == [k / 10 for k in 0:10] && pr["budget"]["total"] == 440
+    @test pr["solver"]["attempts"] == 1 && pr["solver"]["time_limit_seconds"] == 60.0 && pr["solver"] == p6["solver"]
+    @test pr["platform"] == Dict("system" => "Ubuntu 24.04", "julia" => "1.12.7", "highs_jll" => "1.15.1+3")
+    @test pr["real_data"]["solve_authorized"] === false && pr["bridge"]["stop_on_failure"] === true && pr["bridge"]["relative_tolerance"] == 1e-6
+    @test occursin("tutti i valori di s e tutte le origini", pr["report"]["lambda_plot"])
+    @test length(pr["run"]) == 440 && Set(r["run_id"] for r in pr["run"]) == Set(r["run_id"] for r in SU2.planned_runs_pp3u(pr))
+    fp = pr["fingerprints"]; @test sum(length(fp[k]) for k in ("code", "configs", "documents", "manifests")) == 130
+    u1b = SU2.read_csv_dicts(joinpath(R2, "receipts", "PP3U", "U1b", "impronte_da_fissare_U2.csv"))
+    @test Set(r["path"] for r in u1b if r["kind"] != "prova_fuori_impronta") == Set(vcat([collect(keys(fp[k])) for k in ("code", "configs", "documents", "manifests")]...))
+    @test isempty(SU2.check_fingerprints_pp3u(R2, fp))
+    @test fp["julia"] == "1.12.7" && fp["highs_runtime"] == "1.15.1" && fp["highs_jll"] == "1.15.1+3"
+end
+
+@testset "Bozza dell'autorizzazione U3 e guardiano" begin
+    a = TOML.parsefile(joinpath(R2, SU2.PP3U_AUTH))
+    @test a["approvata"] === false && a["preregistration_sha256"] == SU2.sha256_file(joinpath(R2, SU2.PP3U_PREREG))
+    e = try SU2.pp3u_u3_authorization(R2); "nessun errore" catch x; sprint(showerror, x) end
+    @test occursin("approvata diversa da true", e) && occursin("nessun modello costruito", e)
+    e2 = try SU2.run_pp3u_u3(); "nessun errore" catch x; sprint(showerror, x) end
+    @test occursin("U3 non autorizzata", e2)
+    @test !isdir(joinpath(R2, "data", "pp3u", "u3")) && !isdir(joinpath(R2, "receipts", "PP3U", "U3"))
+    @test CALLS_U2[] == 0
+end
+
+end
```

## 3. Preregistrazione (`config/pp3u/u2_preregistrazione.toml`, SHA-256 `eed829f4958bfeef261952535742d26558b4ec33ca0485aab3c6ddb7add4c829`)

- Griglia s = 0.0; 0.1; 0.2; 0.3; 0.4; 0.5; 0.6; 0.7; 0.8; 0.9; 1.0; configurazioni `U_s0.0` … `U_s1.0` (W = 2, f^exo C2/C3, L3 lessicografico, coppie centrali).
- **Al più 440 risoluzioni**, un tentativo ciascuna (`solver.attempts` = 1), **60.0 secondi** (`solver.time_limit_seconds`), opzioni di HiGHS della F6 di PP3 (IPX, crossover, presolve spento, tolleranze 1e-8/1e-9, seme 0, un thread); nessuna riallocazione.
- Piattaforma dichiarata: Ubuntu 24.04, Julia 1.12.7, HiGHS_jll 1.15.1+3. La prova ponte vale anche come prova di piattaforma (`bridge.platform_rule`).
- Prova ponte: s = 0 contro C2, s = 1 contro C3 delle tavole F6, λ e L2 entro 1e-6 a ogni origine; se non è superata la U3 si ferma.
- Ordine: catene di s = 0 e s = 1, poi s crescente. Elenco sigillato di 440 esecuzioni in `[[run]]` (uguale a `planned_runs_pp3u`).
- **Impronte di 130 file** (99 di codice, 18 di configurazione, 6 documenti, 7 manifest): gli stessi percorsi dei 130 di `impronte_da_fissare_U2.csv` della U1b; cambiano le impronte di `src/pp3u_run.jl` e `src/pp3u_receipts.jl` (sezione 2). Runtime: Julia 1.12.7, HiGHS 1.15.1, HiGHS.jl 1.26.0, HiGHS_jll 1.15.1+3. L'approvazione U1b, il manifest U1b e l'avvio della U2 non sono fra i 130: le loro impronte sono in `meta.riferimenti`. Verifica del sigillo sul repository: nessuna differenza.

## 4. Bozza dell'autorizzazione U3 (`config/pp3u/u3_autorizzazione.toml`, SHA-256 `e57548151fd2dc8b4f6939470f9a27918cb69c371e81df755f61831c7aa55b28`)

`approvata = false`, stato «bozza, non approvata»; cita la preregistrazione con la sua impronta. Verificato senza costruire modelli: `pp3u_u3_authorization` si ferma con «U3 non autorizzata: approvata diversa da true in config/pp3u/u3_autorizzazione.toml; nessun modello costruito».

## 5. Push della fase

- n. 17, `refs/tags/s32-pp3-u-U1 e refs/tags/s32-pp3-u-U1b`, 3276493 e 58729dc: nessun push, nessuna modifica al remoto: tag locali sostituiti con quelli remoti scaricati. s32-pp3-u-U1: gia il tag remoto 287636c (riga 9), riscaricato invariato. s32-pp3-u-U1b: tag locale 2923dda cancellato, scaricato il remoto 17acb1d. Il riferimento dei tag di fase U1 e U1b e il tag remoto: 287636c -> 3276493 e 17acb1d -> 58729dc
- n. 18, `refs/heads/s32-pp3-u`, e27d19e: riuscito (avanzamento rapido c35d4b8..e27d19e): codice della U2 (condizioni 1 e 3), avvio alla lettera
- n. 19, `refs/heads/s32-pp3-u`, commit della consegna U2 che contiene questa riga (figlio di e27d19e): preregistrazione sigillata, bozza dell'autorizzazione U3, controllo del valutatore, ricevuta e manifest della U2; esito confermato nel commit successivo della linea U

## 6. Riproduzione

`julia --project=. -e 'using S32PP2; S32PP2.build_pp3u_u2()'` su albero pulito, senza preregistrazione né autorizzazione presenti (nessun file di script nuovo, per non cambiare l'insieme dei 130 file). Prove: `julia --project=. test/runtests_pp3u_u2.jl` e `test/runtests_pp3u_u1b.jl` (risolutore bloccato).
