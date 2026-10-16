# Source fingerprints. Every input is read from the archived copy and its SHA-256 is checked
# against the archive manifest before any table is built. A mismatch stops the build.

sha256_file(path::AbstractString) = open(io -> bytes2hex(sha256(io)), path)
sha256_bytes(b::AbstractVector{UInt8}) = bytes2hex(sha256(b))

function resolve_root(root::AbstractString, cfg)
    root == "archive" && return cfg["paths"]["archive_root"]
    root == "workspace" && return cfg["paths"]["workspace_root"]
    root == "repo" && return REPO_ROOT
    error("unknown source root: $root")
end

source_path(s, cfg) = normpath(joinpath(resolve_root(s["root"], cfg), s["path"]))

"""Expected (sha256, bytes) of `key` in an archive manifest (release JSON or S15 TOML list)."""
function manifest_expected(manifest_path::AbstractString, key::AbstractString)
    if endswith(manifest_path, ".json")
        m = JSON.parsefile(manifest_path)
        files = m["file"]
        haskey(files, key) || return (nothing, nothing)
        e = files[key]
        return (String(e["sha256"]), Int(e["bytes"]))
    else
        m = TOML.parsefile(manifest_path)
        for s in get(m, "source", [])
            if get(s, "file", "") == key && haskey(s, "sha256")
                return (s["sha256"], get(s, "bytes", nothing))
            end
        end
        return (nothing, nothing)
    end
end

"""Verify every `[[source]]` and fingerprint every `[[reference]]`. Returns a vector of records."""
function verify_sources(cfg, srccfg)
    out = Vector{Dict{String,Any}}()
    for s in srccfg["source"]
        path = source_path(s, cfg)
        rec = Dict{String,Any}(
            "id" => s["id"], "kind" => "source", "path" => path,
            "contract_row" => s["contract_row"], "content_release" => s["content_release"],
            "used_in_f0" => s["used_in_f0"])
        if !isfile(path)
            rec["status"] = "missing"
            push!(out, rec); continue
        end
        rec["bytes"] = filesize(path)
        rec["sha256"] = sha256_file(path)
        mpath = normpath(joinpath(resolve_root(s["root"], cfg), s["manifest"]))
        rec["manifest"] = mpath
        rec["manifest_sha256"] = isfile(mpath) ? sha256_file(mpath) : missing
        exp_sha, exp_bytes = isfile(mpath) ? manifest_expected(mpath, s["manifest_key"]) : (nothing, nothing)
        rec["expected_sha256"] = something(exp_sha, missing)
        ok = exp_sha !== nothing && lowercase(exp_sha) == rec["sha256"] &&
             (exp_bytes === nothing || exp_bytes == rec["bytes"])
        if haskey(s, "meta")
            meta = JSON.parsefile(normpath(joinpath(resolve_root(s["root"], cfg), s["meta"])))
            rec["meta_sha256_raw"] = String(meta["sha256_raw"])
            rec["meta_retrieved_utc"] = String(get(meta, "retrieved_utc", ""))
            ok &= lowercase(rec["meta_sha256_raw"]) == rec["sha256"]
        end
        rec["status"] = ok ? "verified" : (exp_sha === nothing ? "not_in_manifest" : "MISMATCH")
        push!(out, rec)
    end
    for r in get(srccfg, "reference", [])
        path = source_path(r, cfg)
        rec = Dict{String,Any}("id" => r["id"], "kind" => "reference", "path" => path,
                               "contract_row" => "", "content_release" => "", "used_in_f0" => r["role"])
        if isfile(path)
            rec["bytes"] = filesize(path); rec["sha256"] = sha256_file(path)
            rec["status"] = "recorded_no_archive_manifest"
        else
            rec["status"] = "missing"
        end
        push!(out, rec)
    end
    return out
end

"""SHA-256 of every entry of the I-O ZIP, so that each workbook read has its own fingerprint."""
function zip_entry_hashes(zr)
    return [(name, length(zip_readentry(zr, name)), sha256_bytes(zip_readentry(zr, name))) for name in zip_names(zr)]
end
