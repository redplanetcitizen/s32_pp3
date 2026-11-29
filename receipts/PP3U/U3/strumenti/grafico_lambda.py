# Grafico di lambda(s) del rapporto U3 (S32-PP3-U): tutti i valori di s della griglia e tutte le origini, senza selezione
# (condizione 4 dell'approvazione U1b). Legge data/pp3u/u3/lambda_s.csv; i punti senza lambda certificata (catena interrotta o
# origine non valutabile per dipendenza) restano vuoti: la linea si interrompe, nessuna interpolazione.
# Uso: python3 -I receipts/PP3U/U3/strumenti/grafico_lambda.py <repo>
import csv, sys, os
repo = sys.argv[1]
rows = list(csv.DictReader(open(os.path.join(repo, "data/pp3u/u3/lambda_s.csv"))))
O = sorted({r["origin"] for r in rows}); S = sorted({float(r["s"]) for r in rows})
val = {(float(r["s"]), r["origin"]): (float(r["lambda"]) if r["lambda"] and r["certified_L1"] == "true" else None) for r in rows}
COL = ["#257de0", "#f47230", "#00b894", "#f2a600", "#ee7fac"]          # palette categorica di riferimento, ordine fisso (validata)
SHAPE = ["circle", "square", "diamond", "triangle", "triangle_down"]   # codifica secondaria: forma del marcatore
W, H = 760, 470; L, R, T, B = 70, 150, 56, 64
ymin, ymax = 0.70, 1.01
X = lambda s: L + (W - L - R) * s
Y = lambda v: T + (H - T - B) * (ymax - v) / (ymax - ymin)
def marker(shape, x, y, c, r=4.5):
    if shape == "circle": return f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r}" fill="{c}" stroke="#ffffff" stroke-width="2"/>'
    if shape == "square": return f'<rect x="{x-r:.1f}" y="{y-r:.1f}" width="{2*r}" height="{2*r}" rx="1" fill="{c}" stroke="#ffffff" stroke-width="2"/>'
    if shape == "diamond": return f'<path d="M{x:.1f},{y-r-1:.1f} L{x+r+1:.1f},{y:.1f} L{x:.1f},{y+r+1:.1f} L{x-r-1:.1f},{y:.1f} Z" fill="{c}" stroke="#ffffff" stroke-width="2"/>'
    if shape == "triangle": return f'<path d="M{x:.1f},{y-r-1:.1f} L{x+r+1:.1f},{y+r:.1f} L{x-r-1:.1f},{y+r:.1f} Z" fill="{c}" stroke="#ffffff" stroke-width="2"/>'
    return f'<path d="M{x:.1f},{y+r+1:.1f} L{x+r+1:.1f},{y-r:.1f} L{x-r-1:.1f},{y-r:.1f} Z" fill="{c}" stroke="#ffffff" stroke-width="2"/>'
out = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" width="{W}" height="{H}" font-family="Helvetica, Arial, sans-serif" role="img" aria-labelledby="t d">',
       '<title id="t">S32-PP3-U: lambda in funzione di s, per origine</title>',
       '<desc id="d">Una linea per origine 2014-2018; i punti mancanti sono catene interrotte o origini non valutabili per dipendenza. Valori nella tavola del rapporto.</desc>',
       f'<rect width="{W}" height="{H}" fill="#ffffff"/>',
       f'<text x="{L}" y="24" font-size="15" font-weight="600" fill="#1f1f1f">λ in funzione di s (quota del margine di capacità dell\'industria totale)</text>',
       f'<text x="{L}" y="42" font-size="12" fill="#5f5f5f">Tutti i valori di s e tutte le origini; punti mancanti = λ non certificata o non valutabile; nessuna interpolazione</text>']
for v in [0.70, 0.75, 0.80, 0.85, 0.90, 0.95, 1.00]:
    y = Y(v); dash = ' stroke-dasharray="4 3"' if v == 1.0 else ''
    out.append(f'<line x1="{L}" x2="{W-R}" y1="{y:.1f}" y2="{y:.1f}" stroke="{"#9c9c9c" if v == 1.0 else "#ececec"}" stroke-width="1"{dash}/>')
    out.append(f'<text x="{L-8}" y="{y+4:.1f}" font-size="11" fill="#5f5f5f" text-anchor="end">' + f'{v:.2f}'.replace(".", ",") + '</text>')
for s in S:
    out.append(f'<text x="{X(s):.1f}" y="{H-B+18}" font-size="11" fill="#5f5f5f" text-anchor="middle">' + f'{s:.1f}'.replace(".", ",") + '</text>')
out.append(f'<line x1="{L}" x2="{W-R}" y1="{H-B}" y2="{H-B}" stroke="#9c9c9c" stroke-width="1"/>')
out.append(f'<text x="{(L+W-R)/2:.1f}" y="{H-18}" font-size="12" fill="#3f3f3f" text-anchor="middle">s (0 = C2, u = 1; 1 = C3, u = utilizzo dell\'industria totale)</text>')
out.append(f'<text x="18" y="{(T+H-B)/2:.1f}" font-size="12" fill="#3f3f3f" text-anchor="middle" transform="rotate(-90 18 {(T+H-B)/2:.1f})">λ (quota del consumo previsto sostenuta)</text>')
for k, o in enumerate(O):
    c = COL[k]; seg = []; segs = []
    for s in S:
        v = val[(s, o)]
        if v is None:
            if seg: segs.append(seg); seg = []
        else: seg.append((X(s), Y(v)))
    if seg: segs.append(seg)
    for sg in segs:
        if len(sg) > 1: out.append('<polyline fill="none" stroke="%s" stroke-width="2" stroke-linejoin="round" points="%s"/>' % (c, " ".join(f"{x:.1f},{y:.1f}" for x, y in sg)))
    for s in S:
        v = val[(s, o)]
        if v is None: continue
        sl = f'{s:.1f}'.replace(".", ","); vl = f'{v:.6f}'.replace(".", ",")
        out.append(f'<g>{marker(SHAPE[k], X(s), Y(v), c)}<title>origine {o}, s = {sl}: λ = {vl}</title></g>')
# legenda (sempre presente per piu serie) con forma e colore; etichette dirette a s = 0, dove le linee sono separate
ly = T + 6
out.append(f'<text x="{W-R+18}" y="{ly}" font-size="12" font-weight="600" fill="#1f1f1f">Origine</text>')
for k, o in enumerate(O):
    y = ly + 20 * (k + 1)
    out.append(marker(SHAPE[k], W - R + 26, y - 4, COL[k]))
    out.append(f'<text x="{W-R+38}" y="{y}" font-size="12" fill="#1f1f1f">{o}</text>')
    v0 = val[(0.0, o)]
    if v0 is not None: out.append(f'<text x="{L+8}" y="{Y(v0)+4:.1f}" font-size="11" fill="#3f3f3f">{o}</text>')
out.append('</svg>')
dst = os.path.join(repo, "rapporto/grafici/lambda_s_U3.svg"); os.makedirs(os.path.dirname(dst), exist_ok=True)
open(dst, "w").write("\n".join(out) + "\n"); print(dst)
