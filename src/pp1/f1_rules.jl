# Forecast rules of par. 4 on a univariate series at origin prices. `vals` holds the observations
# up to the origin, oldest first; the last element is c_tau. Truncation at zero follows the combination.

function median_of(v)
    s = sort(collect(v)); n = length(s)
    return isodd(n) ? s[(n + 1) ÷ 2] : (s[n ÷ 2] + s[n ÷ 2 + 1]) / 2
end

"""Drift slope g_n = (c_tau - c_(tau-n)) / n over n intervals (n + 1 observations)."""
drift_slope(vals, n) = (vals[end] - vals[end - n]) / n

"""History fallback of par. 4 shared by R0 and R1: (raw forecast, fallback label) or nothing."""
function history_fallback(vals, h, rcfg)
    n = length(vals)
    n >= rcfg["full_history_min"] && return nothing
    if n >= rcfg["short_history_min"]
        return (vals[end] + h * (drift_slope(vals, 3) + drift_slope(vals, 5)) / 2, "mean_D3_D5")
    end
    return (vals[end], "persistence")
end

"""R0: c_tau + h * median(g3, g5, g10)."""
function rule_R0(vals, h, rcfg)
    fb = history_fallback(vals, h, rcfg)
    raw, label = fb === nothing ?
        (vals[end] + h * median_of(drift_slope(vals, n) for n in rcfg["drift_windows"]), "") : fb
    return (forecast = max(0.0, raw), raw = raw, fallback = label, s_method = "")
end

"""R1: median(D3, D5, D10, P), the mean of the two central values."""
function rule_R1(vals, h, rcfg)
    fb = history_fallback(vals, h, rcfg)
    if fb === nothing
        members = vcat([vals[end] + h * drift_slope(vals, n) for n in rcfg["drift_windows"]], [vals[end]])
        raw, label = median_of(members), ""
    else
        raw, label = fb
    end
    return (forecast = max(0.0, raw), raw = raw, fallback = label, s_method = "")
end

"""P: persistence, c_tau."""
rule_P(vals, h, rcfg) = (forecast = max(0.0, vals[end]), raw = vals[end], fallback = "", s_method = "")

"""S: the S15 P1 selector, unmodified, with the release parameters."""
function rule_S(years, vals, h, scfg)
    r = S15Selector.forecast_at_origin(collect(years), collect(Float64, vals), last(years), h;
                                       lookback_years = scfg["lookback_years"],
                                       minimum_training_years = scfg["minimum_training_years"])
    return (forecast = r.forecast, raw = r.raw_forecast, fallback = "", s_method = r.selected_method)
end

const RULES = ["R0", "R1", "S", "P"]

function apply_rule(rule, years, vals, h, rcfg)
    rule == "R0" && return rule_R0(vals, h, rcfg)
    rule == "R1" && return rule_R1(vals, h, rcfg)
    rule == "P" && return rule_P(vals, h, rcfg)
    rule == "S" && return rule_S(years, vals, h, rcfg["S"])
    error("unknown rule $rule")
end

"""
Par. 5 decision rule, as written: R0 is replaced only if one alternative A has
WAPE_R0,h > threshold * WAPE_A,h for every horizon; if several qualify, the lowest mean WAPE wins.
`wape` maps (rule, h) to a value, or to `missing` when the denominator is not positive.
"""
function decide_rule(wape, dcfg, horizons)
    thr = dcfg["threshold"]
    unevaluable = [k for (k, v) in wape if ismissing(v)]
    if !isempty(unevaluable)
        return (chosen = "R0", qualifying = String[], reason = "metric_not_evaluable", unevaluable = unevaluable)
    end
    qualifying = [A for A in dcfg["alternatives"] if all(wape[("R0", h)] > thr * wape[(A, h)] for h in horizons)]
    if isempty(qualifying)
        return (chosen = "R0", qualifying = qualifying, reason = "no_alternative_beats_R0_by_threshold_on_both_horizons", unevaluable = unevaluable)
    elseif length(qualifying) == 1
        return (chosen = qualifying[1], qualifying = qualifying, reason = "single_alternative_qualifies", unevaluable = unevaluable)
    end
    means = Dict(A => sum(wape[(A, h)] for h in horizons) / length(horizons) for A in qualifying)
    best = minimum(values(means))
    return (chosen = first(A for A in qualifying if means[A] == best), qualifying = qualifying,
            reason = "several_qualify_lowest_mean_WAPE", unevaluable = unevaluable)
end
