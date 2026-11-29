# Assembla le 40 istanze di PP3 (8 configurazioni di config/pp3/f3.toml x 5 origini) con le aperture sostitutive dell'inventario
# della F6 e le scrive in forma testuale canonica (repr: Float64 a ritroso esatto). Argomento: file d'uscita. Nessuna solve.
using S32PP2, TOML
const S = S32PP2
repo = S.REPO_ROOT; out = ARGS[1]
cfg3 = TOML.parsefile(joinpath(repo, "config", "pp3", "f3.toml"))
cls = S.load_classification(joinpath(repo, "config", "s32_classification.toml"))
reader = S.PlanReader(repo); pr2 = S.load_prereg(repo); D = S.pp3_data(repo)
function dump(io, x, pre)
    if x isa Number || x isa AbstractString || x isa Symbol || x === nothing
        println(io, pre, " = ", repr(x))
    elseif x isa AbstractArray
        println(io, pre, " size ", size(x)); for (i, y) in pairs(IndexCartesian(), x); dump(io, y, "$pre[$(Tuple(i))]"); end
    elseif x isa AbstractDict
        for k in sort(collect(keys(x)); by = string); dump(io, x[k], "$pre{$(repr(k))}"); end
    else
        for f in fieldnames(typeof(x)); f in (:provenance,) && continue; dump(io, getfield(x, f), "$pre.$f"); end
    end
end
n = 0
open(out, "w") do io
    for c in cfg3["configuration"], tau in cfg3["origins"]["years"]
        cid = c["id"]
        Cs, C0o = S.inventory_openings(repo, reader, cls, cfg3, D, cid, tau)
        inst, o = S.assemble_pp3(repo, reader, cls, pr2, cfg3, D, cid, tau; Cstar = Cs, C0open = C0o)
        dump(io, inst, "$(cid).$(tau).inst"); dump(io, o, "$(cid).$(tau).opt"); global n += 1
    end
end
println("istanze: ", n, "; righe: ", countlines(out))
