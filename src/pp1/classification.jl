# S32 classification: 32 groups, Used and Other kept as separate accounts.
# A summary code is either attributed whole to one group, or is a split parent whose detail
# children go to named groups and whose remaining children go to one residual group.

const SPECIAL_ACCOUNTS = ("Used", "Other")

struct S32Classification
    groups::Vector{String}
    name_it::Dict{String,String}
    attribution::Dict{String,String}
    capacity_active::Dict{String,Bool}
    summary_group::Dict{String,String}                 # whole summary code -> group
    split_detail::Dict{String,Dict{String,String}}     # split parent -> (detail code -> group)
    split_residual::Dict{String,String}                # split parent -> residual group
    special_detail::Dict{String,String}                # detail code -> Used / Other
    raw::Dict{String,Any}
end

function load_classification(path::AbstractString)
    cfg = TOML.parsefile(path)
    groups = String[]; name_it = Dict{String,String}(); attribution = Dict{String,String}()
    capacity = Dict{String,Bool}(); summary_group = Dict{String,String}()
    split_detail = Dict{String,Dict{String,String}}(); split_residual = Dict{String,String}()
    for g in cfg["group"]
        code = g["code"]
        code in groups && error("duplicate S32 group $code")
        push!(groups, code)
        name_it[code] = g["name_it"]; attribution[code] = g["attribution"]
        capacity[code] = get(g, "capacity_active", false)
        for s in get(g, "summary", String[])
            haskey(summary_group, s) && error("summary code $s attributed to $(summary_group[s]) and $code")
            summary_group[s] = code
        end
        if haskey(g, "split_parent")
            p = g["split_parent"]
            d = get!(split_detail, p, Dict{String,String}())
            for dc in get(g, "detail", String[])
                haskey(d, dc) && error("detail code $dc attributed twice")
                d[dc] = code
            end
            if get(g, "residual", false)
                haskey(split_residual, p) && error("split parent $p has two residual groups")
                split_residual[p] = code
            end
        end
    end
    for p in keys(split_detail)
        haskey(summary_group, p) && error("split parent $p is also attributed whole")
        haskey(split_residual, p) || error("split parent $p has no residual group")
    end
    special_detail = Dict{String,String}()
    for (acc, spec) in cfg["special_products"]
        acc in SPECIAL_ACCOUNTS || error("unknown special account $acc")
        for d in spec["detail"]; special_detail[d] = acc; end
    end
    length(groups) == 32 || error("S32 must have 32 groups, found $(length(groups))")
    return S32Classification(groups, name_it, attribution, capacity, summary_group, split_detail,
                             split_residual, special_detail, cfg)
end

is_split_parent(c::S32Classification, code) = haskey(c.split_detail, code)
split_groups(c::S32Classification, parent) = unique(vcat(collect(values(c.split_detail[parent])), [c.split_residual[parent]]))
"""Groups that receive any part of a split parent: their summary-level values are not identified."""
split_affected_groups(c::S32Classification) = Set(g for p in keys(c.split_detail) for g in split_groups(c, p))

"""Group of a summary code: a group, "Used"/"Other", `:split` for a split parent, `nothing` if unattributed."""
function summary_attribution(c::S32Classification, code::AbstractString)
    code in SPECIAL_ACCOUNTS && return code
    haskey(c.summary_group, code) && return c.summary_group[code]
    is_split_parent(c, code) && return :split
    return nothing
end

"""Group of a detail code given its summary parent; `nothing` if unattributed."""
function detail_attribution(c::S32Classification, detail::AbstractString, parent)
    haskey(c.special_detail, detail) && return c.special_detail[detail]
    parent === nothing && return nothing
    if is_split_parent(c, parent)
        return get(c.split_detail[parent], detail, c.split_residual[parent])
    end
    return get(c.summary_group, parent, nothing)
end
