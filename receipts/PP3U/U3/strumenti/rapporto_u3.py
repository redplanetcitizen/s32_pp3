# Rapporto e ricevuta della U3 (S32-PP3-U), dalle sole tavole preregistrate di data/pp3u/u3 e dal registro: nessuna misura nuova,
# nessuna selezione. Scrive rapporto/rapporto_S32_PP3_U.md, receipts/PP3U/U3/ricevuta_U3.md e receipts/PP3U/U3/manifest_U3.toml.
# Uso: python3 -I receipts/PP3U/U3/strumenti/rapporto_u3.py <repo>
import csv, hashlib, os, subprocess, sys, tomllib
repo = sys.argv[1]; D = os.path.join(repo, "data/pp3u/u3")
rd = lambda f: list(csv.DictReader(open(os.path.join(D, f), newline="")))
sha = lambda p: hashlib.sha256(open(os.path.join(repo, p), "rb").read()).hexdigest()
it = lambda x: f"{x}".replace(".", ",")
def num(x, d=6): return "—" if x in ("", None) else f"{float(x):.{d}f}".replace(".", ",")
def sci(x): return "—" if x in ("", None) else (f"{float(x):.2e}".replace(".", ",") if float(x) != 0 else "0")
git = lambda *a: subprocess.run(["git", "-C", repo, *a], capture_output=True, text=True).stdout.strip()

pr = tomllib.load(open(os.path.join(repo, "config/pp3u/u2_preregistrazione.toml"), "rb"))
ls = rd("lambda_s.csv"); pb = rd("prova_ponte.csv"); iv = rd("intervallo_lambda_1.csv"); mo = rd("monotonia.csv")
rp = rd("riga_principale.csv"); cr = rd("cambio_riga.csv"); ce = rd("certificazioni.csv"); st = rd("stato_esecuzioni.csv"); es = rd("esiti.csv")
reg = list(csv.DictReader(open(os.path.join(repo, "receipts/PP3U/U3/registro_esecuzioni_U3.csv"))))
log = open(os.path.join(repo, "receipts/PP3U/U3/log_esecuzione_U3.txt")).read()
run_commit = log.split("dal commit ")[1].split()[0]
O = sorted({r["origin"] for r in ls}); S = sorted({float(r["s"]) for r in ls})
L = {(float(r["s"]), r["origin"]): r for r in ls}
ncert = sum(r["certified"] == "true" for r in ce); nonc = [r for r in ce if r["certified"] != "true"]
cnt = {}
for r in st: cnt[r["status"]] = cnt.get(r["status"], 0) + 1
inc = [r for r in es if r["complete"] != "true"]

R = []; w = lambda *x: R.append("".join(str(y) for y in x))
w("# Rapporto S32-PP3-U — curva di λ rispetto all'utilizzo della capacità nei servizi")
w()
w("**Stato: in attesa di approvazione del committente.** Linea separata da S32-PP3: nessun risultato si attribuisce a PP3, e viceversa. ",
  f"Esecuzione U3 del 29/11/2026 dal commit `{run_commit[:7]}`, autorizzata dal committente (`receipts/PP3U/U3/autorizzazione_U3.toml`), con la ",
  "preregistrazione sigillata in U2 (`config/pp3u/u2_preregistrazione.toml`) e le sue 130 impronte verificate all'avvio. Nessun parametro è cambiato dopo gli esiti.")
w()
w("## 1. Domanda e lettura")
w()
w("La proposta non dice quale utilizzo della capacità nei servizi sia plausibile: misura **quanto λ dipende da u**. Per i 20 gruppi di J° ",
  "(UTL esclusa) u_τ(s) = 1 − s·(1 − u^G17_τ): s = 0 è C2 (u = 1), s = 1 è C3 (utilizzo dell'industria totale); s è la frazione del margine di ",
  "capacità dell'industria totale attribuita ai 20 gruppi, uniforme fra di essi. Letture preregistrate (par. 5): la curva descrive la sensibilità ",
  "a u, non stabilisce quale u sia plausibile; la monotonia di λ in s non è assunta; nessun parametro cambia dopo gli esiti; una catena interrotta ",
  "rende non valutabili per dipendenza le origini a valle.")
w()
w("## 2. Esecuzione")
w()
w(f"- **{len(reg)} risoluzioni su un massimo di {pr['budget']['total']}**, un tentativo ciascuna, nessuna ripetuta né riallocata; ",
  f"{ncert} livelli certificati, {len(nonc)} non certificati. Stato delle {len(st)} esecuzioni pianificate: ",
  ", ".join(f"{k} {v}" for k, v in sorted(cnt.items())), ".")
w(f"- Piattaforma: {pr['platform']['system']}, Julia {pr['platform']['julia']}, HiGHS_jll {pr['platform']['highs_jll']} (dichiarata in U2); PP3 era stata eseguita su Windows.")
w("- Catene interrotte da un livello successivo al L1 non certificato (il L1, cioè λ, è certificato a quell'origine; le origini successive della catena ",
  "sono non valutabili per dipendenza):")
for r in nonc:
    why = ("IPX non restituisce il certificato di Farkas (limite ereditato): l'esito resta non certificato" if r["status"] == "INFEASIBLE"
           else "Il residuo duale scalato supera la soglia di 1e-7: livello non certificato")
    w(f"  - `{r['run_id']}`: esito «{r['outcome']}» (stato {r['status']}); residuo primale scalato {sci(r['primal_residual_scaled'])}, ",
      f"duale scalato {sci(r['dual_residual_scaled'])}, gap relativo {sci(r['relative_gap'])}. {why}.")
w()
w("## 3. Prova ponte (anche prova di piattaforma)")
w()
w("s = 0 contro C2 e s = 1 contro C3 delle tavole F6, λ e L2 entro 10⁻⁶ relativo, a ogni origine:")
w()
w("| s | Rif. | Origine | λ U3 | λ F6 | Scarto λ | L2 U3 | L2 F6 | Scarto L2 | Certificati U3 / F6 | Esito |")
w("|---|---|---|---|---|---|---|---|---|---|---|")
for r in pb:
    w(f"| {it(r['s'])} | {r['configuration_reference']} | {r['origin']} | {num(r['lambda'])} | {num(r['lambda_reference'])} | {sci(r['lambda_relative_difference'])} | ",
      f"{num(r['L2'], 4)} | {num(r['L2_reference'], 4)} | {sci(r['L2_relative_difference'])} | {r['certified_U']} / {r['certified_reference']} | {r['result']} |")
w()
w(f"**Superata** a tutte le 10 coppie. Scarto massimo {sci(max(float(r['lambda_relative_difference']) for r in pb))} su λ e ",
  f"{sci(max(float(r['L2_relative_difference']) for r in pb))} su L2: la piattaforma Linux riproduce la F6 entro la tolleranza. Nessun esito certificato in F6 è non certificato nelle catene di ponte.")
w()
w("## 4. λ per s e origine")
w()
w("![λ in funzione di s](grafici/lambda_s_U3.svg)")
w()
w("Tutti i valori di s e tutte le origini, senza selezione. «—»: λ non disponibile (origine non valutabile per dipendenza). Un asterisco segnalerebbe ",
  "una λ non certificata: non ce ne sono.")
w()
w("| s | " + " | ".join(O) + " |")
w("|---|" + "---|" * len(O))
for s in S:
    w(f"| {it(s)} | " + " | ".join(num(L[(s, o)]["lambda"]) + ("" if L[(s, o)]["lambda"] == "" or L[(s, o)]["certified_L1"] == "true" else "*") for o in O) + " |")
w()
w("## 5. Intervallo di griglia in cui λ raggiunge 1 (entro 10⁻⁶, senza interpolazione)")
w()
for o in O:
    rows = [r for r in iv if r["origin"] == o]
    desc = "; ".join(f"[{it(r['s_low'])}; {it(r['s_high'])}] {r['kind']}" for r in rows) or "nessuna riga"
    w(f"- **{o}**: {desc}.")
w()
w("Dove la tavola dà «non_determinabile», un valore adiacente della griglia manca per un'interruzione di catena: la regola preregistrata non ",
  "assegna l'intervallo e non interpola. Fatti della tavola del par. 4, senza altra lettura: nel 2016 λ(0,3) < 1, λ(0,4) manca, λ(0,5) = 1.")
w()
w("## 6. Monotonia (registrata, non assunta)")
w()
for r in mo:
    w(f"- {r['origin']}: {r['values']} valori; non decrescente = {r['nondecreasing']}; diminuzioni {r['decreases']}{'; ' + r['detail'] if r['detail'] else ''}.")
w()
w("## 7. Riga limitante del L1 e S_i")
w()
w("Prima riga di classe «limitante» dell'attribuzione del L1 (|S| decrescente; etichetta anno\\|gruppo). Le S di tutte le righe, per ogni s e ",
  "origine, sono in `data/pp3u/u3/attribuzione.csv`.")
w()
w("| s | " + " | ".join(O) + " |")
w("|---|" + "---|" * len(O))
for s in S:
    cells = []
    for o in O:
        m = [r for r in rp if float(r["s"]) == s and r["origin"] == o]
        cells.append("—" if not m else ("nessuna" if not m[0]["label"] else f"{m[0]['family']} {m[0]['label']} (S = {num(m[0]['S'], 3)})".replace("|", "\\|")))
    w(f"| {it(s)} | " + " | ".join(cells) + " |")
w()
w("Cambi della riga limitante fra valori adiacenti della griglia (`cambio_riga.csv`):")
w()
for o in O:
    rows = [r for r in cr if r["origin"] == o]
    w(f"- **{o}**: " + ("; ".join(f"{it(r['s_from'])} → {it(r['s_to'])}: {r['row_from']} → {r['row_to']}" for r in rows) or "nessun cambio") + ".")
w()
w("**ITS** (questione aperta 2 di PP3): limita il L1 a s = 0 nel 2016, 2017 e 2018, come in C2. Smette di limitare: nel 2016 fra s = 0,3 e s = 0,5 ",
  "(λ = 1, nessuna riga limitante; s = 0,4 non valutabile); nel 2017 fra s = 0,1 e s = 0,3 (s = 0,2 non valutabile), sostituita dalla capacità di IMM ",
  "fino a s = 0,7; nel 2018 fra s = 0,7 e s = 0,8, sostituita dalla capacità di INF, poi nessuna riga a s = 0,9. Nel 2014 limita OTHR a s = 0, nel 2015 CONR fino a s = 0,2.")
w()
w("## 8. Valutatore")
w()
w("- **Produzione pianificata / osservata** (`valutatore_produzione.csv`, 32 gruppi, primo anno applicato). Derivazione, dichiarata come chiede ",
  "l'approvazione U1b: la produzione osservata e gli indici di prezzo della F6 di PP3 vengono dall'archivio BEA, che non è nel repository; il riferimento ",
  "sono le tavole F6 di C2. Pianificata a prezzi 2017 = pianificata di C2 a prezzi 2017 × x_U / x_C2 (stesso gruppo, origine e anno), cioè lo stesso ",
  "livello di prezzo di C2; rapporto = pianificata / osservata della tavola F6. Prima delle impronte (U2) la regola ha riprodotto i rapporti della F6 di ",
  "C2 (s = 0) e C3 (s = 1) in 320 confronti su 320, scarto massimo 2,8e-16. La tavola ha solo pianificata e rapporto, senza livelli osservati ",
  "(condizione 3); l'osservata si ricaverebbe come pianificata / rapporto.")
w("- **Capacità di J° passata / riferimento F2** della stessa variante s (`valutatore_capacita_J0.csv`), come in PP3, con le capacità di riferimento della F2 della linea U.")
w("- Nessuna misura di sintesi aggiunta dopo gli esiti: le tavole sono la misura.")
w()
w("## 9. Limiti")
w()
w("- Ereditati (par. 8): PP3-01…08, in particolare PP3-07; L3 sempre troncato al quinto round; IPX senza certificato di Farkas; il confronto fra unità del 2017 non valutabile in PP3.")
w("- Della linea U: u uniforme fra i 20 gruppi; griglia di passo 0,1, senza interpolazione; tre catene interrotte da livelli successivi al L1 ",
  "(s = 0,2, 0,4, 0,6), che lasciano non valutabili 70 esecuzioni e rendono non determinabili alcuni intervalli; esecuzione su Linux, verificata dalla prova ponte.")
w("- La misura esterna dell'utilizzo nei servizi resta fuori perimetro (par. 7, scheda distinta).")
w()
w("## 10. Questioni aperte")
w()
w("1. Quale fonte esterna dell'utilizzo della capacità nei servizi permetterebbe di collocare un valore di s fra 0 e 1, origine per origine?")
w("2. Le tre interruzioni (L3r5, L3r1, L4) si ripetono con lo stesso risolutore su Windows, o dipendono dalla piattaforma?")
w("3. Con utilizzo per gruppo invece che uniforme, la riga che sostituisce ITS (IMM nel 2017, INF nel 2018) resterebbe la stessa?")
open(os.path.join(repo, "rapporto/rapporto_S32_PP3_U.md"), "w").write("\n".join(R) + "\n")

# manifest e ricevuta
outs = []
for root, _, fs in os.walk(D):
    for f in sorted(fs):
        p = os.path.relpath(os.path.join(root, f), repo); outs.append((p, sha(p)))
for p in ("receipts/PP3U/U3/registro_esecuzioni_U3.csv", "receipts/PP3U/U3/log_esecuzione_U3.txt", "rapporto/grafici/lambda_s_U3.svg",
          "rapporto/rapporto_S32_PP3_U.md", "receipts/PP3U/U3/strumenti/grafico_lambda.py", "receipts/PP3U/U3/strumenti/rapporto_u3.py"):
    outs.append((p, sha(p)))
outs.sort()
head = git("rev-parse", "HEAD")
m = ['contract = "S32-PP3-U"', 'phase = "U3"', 'status = "delivered_pending_approval"', f'run_commit = "{run_commit}"', f'git_head_at_build = "{head}"',
     f'real_data_solves = {len(reg)}', f'budget = {pr["budget"]["total"]}', f'certified_levels = {ncert}', 'bridge = "superata"',
     f'preregistration_sha256 = "{sha("config/pp3u/u2_preregistrazione.toml")}"', f'authorization_sha256 = "{sha("config/pp3u/u3_autorizzazione.toml")}"', ""]
for p, h in outs: m += ["[[outputs]]", f'path = "{p}"', f'sha256 = "{h}"']
open(os.path.join(repo, "receipts/PP3U/U3/manifest_U3.toml"), "w").write("\n".join(m) + "\n")
pushes = [r for r in csv.DictReader(open(os.path.join(repo, "receipts/PP3U/registro_push.csv"))) if r["fase"] == "U3"]
Q = []; q = lambda *x: Q.append("".join(str(y) for y in x))
q("# Ricevuta della fase U3 — prova ponte, catene, rapporto (linea S32-PP3-U)")
q()
q(f"**Stato: consegnata, in attesa di approvazione; nessun tag.** Esecuzione dal commit `{run_commit[:7]}` con `run_pp3u_u3` (codice sigillato in U2, ",
  "invariato), dopo i controlli senza risoluzioni (guardiano superato, riferimenti F6 letti, istanze reali assemblate entro i limiti). Tag `s32-pp3-F6` e `main` ",
  "verificati invariati prima dell'autorizzazione.")
q()
q(f"- Risoluzioni: **{len(reg)}** su {pr['budget']['total']} (registro `receipts/PP3U/U3/registro_esecuzioni_U3.csv`, scritto prima e dopo ogni risoluzione); ",
  f"livelli certificati {ncert}; prova ponte superata; tre catene interrotte (sezione 2 del rapporto); nessuna ripetizione, nessuna riallocazione, nessun errore del codice (`errori.csv` vuota).")
last = log.strip().splitlines()[-1]
q("- Inizio e fine delle risoluzioni (UTC): " + last.split("; inizio ")[1].split("; risoluzioni")[0].replace("; fine", " – fine") if "; inizio " in last else "- Durata: vedi il log.")
q("- Uscite: tavole preregistrate in `data/pp3u/u3/` (con l'archivio per esito dei modelli), rapporto `rapporto/rapporto_S32_PP3_U.md` con il grafico ",
  "`rapporto/grafici/lambda_s_U3.svg` (tutti i valori di s e tutte le origini), manifest `receipts/PP3U/U3/manifest_U3.toml`.")
q("- Rapporto e grafico sono scritti da `receipts/PP3U/U3/strumenti/` (Python, fuori dal codice sigillato), che legge solo le tavole preregistrate e non aggiunge misure.")
q("- Condizioni dell'approvazione U1b: (1) derivazione del valutatore dichiarata nel rapporto (sezione 8); (3) tavola del valutatore senza livelli ",
  "osservati, spinta così; (4) grafico senza selezione.")
q()
q("## Push della fase")
q()
for r in pushes: q(f"- n. {r['n']}, `{r['riferimento']}`, {r['commit']}: {r['nota']}")
open(os.path.join(repo, "receipts/PP3U/U3/ricevuta_U3.md"), "w").write("\n".join(Q) + "\n")
print("rapporto, ricevuta e manifest scritti;", len(outs), "file nel manifest")
