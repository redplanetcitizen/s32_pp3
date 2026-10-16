# Gap cards (contract par. 7): proposed proxy, source, preregistered sensitivity and point
# approval. A card never fills a value; an open card blocks only the instances it names.

const GAP_FIELDS = ["id", "titolo", "tipo", "stato", "input_mancante", "evidenza", "istanze_bloccate",
                    "proxy_proposta", "fonte_proxy", "sensibilita_preregistrata", "fase_di_risoluzione", "approvazione"]

function load_gaps(dir::AbstractString)
    cards = Dict{String,Any}[]
    for f in sort(readdir(dir))
        endswith(f, ".toml") || continue
        c = TOML.parsefile(joinpath(dir, f))
        for k in GAP_FIELDS
            haskey(c, k) || error("gap card $f lacks field '$k'")
        end
        ap = c["approvazione"]
        for k in ("richiesta", "approvata", "data", "nota")
            haskey(ap, k) || error("gap card $f: approvazione lacks '$k'")
        end
        c["_file"] = f
        push!(cards, c)
    end
    ids = [c["id"] for c in cards]
    length(unique(ids)) == length(ids) || error("duplicate gap card ids")
    return cards
end

function write_gap_index(cards, outdir)
    rows = [Any[c["id"], c["titolo"], c["tipo"], c["stato"], c["fase_di_risoluzione"],
                c["approvazione"]["approvata"], c["_file"]] for c in cards]
    write_csv(joinpath(outdir, "lacune_index.csv"),
              ["id", "titolo", "tipo", "stato", "fase_di_risoluzione", "approvata", "file"], rows)
end

"""Every gap id referenced by a derived table must have a card."""
function check_gap_refs(cards, tables...)
    known = Set(c["id"] for c in cards)
    missing_refs = String[]
    for t in tables, r in t, field in r
        field isa AbstractString || continue
        for m in eachmatch(r"\bL\d{2}\b", field)
            m.match in known || push!(missing_refs, m.match)
        end
    end
    return unique(missing_refs)
end
