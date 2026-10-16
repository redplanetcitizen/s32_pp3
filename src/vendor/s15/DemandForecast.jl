const FORECAST_METHODS = ["persistence", "drift", "moving_average_3", "linear_trend"]
const FORECAST_TIE_ORDER = ["persistence", "moving_average_3", "drift", "linear_trend"]

struct CandidateScore
    method::String
    scaled_absolute_error::Float64
    absolute_error_sum::Float64
    scale_sum::Float64
    fold_count::Int
end

struct ForecastResult
    origin_year::Int
    target_year::Int
    horizon::Int
    lookback_years::Int
    selected_method::String
    raw_forecast::Float64
    forecast::Float64
    nonnegative_correction::Float64
    training_first_year::Int
    training_last_year::Int
    validation_first_target::Int
    validation_last_target::Int
    validation_last_origin::Int
    candidate_scores::Vector{CandidateScore}
    validation_rows::Vector{NamedTuple}
end

"""Compute one of the four preregistered candidates from annual training data."""
function candidate_forecast(method::AbstractString, years::Vector{Int}, values::Vector{Float64}, target_year::Int)
    length(years) == length(values) || throw(ArgumentError("Year/value lengths differ"))
    length(years) >= 3 || throw(ArgumentError("Candidate needs at least three observations"))
    all(isfinite, values) || throw(ArgumentError("Nonfinite training value"))
    all(diff(years) .== 1) || throw(ArgumentError("Training years must be consecutive"))
    target_year > last(years) || throw(ArgumentError("Target must follow the training origin"))
    horizon = target_year - last(years)
    if method == "persistence"
        last(values)
    elseif method == "drift"
        last(values) + horizon * (last(values) - first(values)) / (length(values) - 1)
    elseif method == "moving_average_3"
        sum(values[end-2:end]) / 3
    elseif method == "linear_trend"
        mean_year = sum(years) / length(years)
        mean_value = sum(values) / length(values)
        slope = sum((years .- mean_year) .* (values .- mean_value)) / sum((years .- mean_year).^2)
        mean_value + slope * (target_year - mean_year)
    else
        throw(ArgumentError("Unknown forecast method: $method"))
    end
end

function require_plan_measure(metadata::AbstractDict, origin_year::Int)
    get(metadata, "measure_kind", "") == "fixed_origin_prices" || throw(ArgumentError("Plan prior requires fixed-origin-price history"))
    get(metadata, "price_origin_year", 0) == origin_year || throw(ArgumentError("Wrong price origin"))
    get(metadata, "product_deflators_verified", false) === true || throw(ArgumentError("Unverified product deflators"))
    get(metadata, "valuation_bridge_verified", false) === true || throw(ArgumentError("Unverified valuation bridge"))
    get(metadata, "source_reference_year_max", typemax(Int)) <= origin_year || throw(ArgumentError("Future source observation in plan history"))
    get(metadata, "data_kind", "") == "observed_or_verified_derived" || throw(ArgumentError("Demonstration data cannot enter the observed plan prior"))
    nothing
end

"""
Select a candidate at one origin and horizon, using validation targets already
observed at that origin. Future input rows are discarded before fitting/scoring.
lookback_years controls both fit length and the most recent validation targets;
earlier source years can support training inside those validation folds.
"""
function forecast_at_origin(years::Vector{Int}, values::Vector{Float64}, origin_year::Int,
                            horizon::Int; lookback_years::Int=10,
                            minimum_training_years::Int=5,
                            methods::Vector{String}=copy(FORECAST_METHODS),
                            tie_order::Vector{String}=copy(FORECAST_TIE_ORDER),
                            tie_absolute_tolerance::Float64=1e-12,
                            tie_relative_tolerance::Float64=1e-10)
    length(years) == length(values) || throw(ArgumentError("Year/value lengths differ"))
    horizon >= 1 || throw(ArgumentError("Horizon must be positive"))
    lookback_years >= minimum_training_years >= 5 || throw(ArgumentError("At least five training years required"))
    Set(methods) == Set(FORECAST_METHODS) && length(methods) == 4 || throw(ArgumentError("Contract candidate set mismatch"))
    Set(tie_order) == Set(methods) && length(tie_order) == length(methods) || throw(ArgumentError("Invalid tie order"))
    tie_absolute_tolerance >= 0 && tie_relative_tolerance >= 0 || throw(ArgumentError("Negative tie tolerance"))
    retained = findall(year -> year <= origin_year, years)
    isempty(retained) && throw(ArgumentError("No observations at the requested origin"))
    history_years = years[retained]
    history_values = values[retained]
    order = sortperm(history_years)
    history_years = history_years[order]
    history_values = history_values[order]
    all(diff(history_years) .== 1) || throw(ArgumentError("Missing or duplicate historical year"))
    last(history_years) == origin_year || throw(ArgumentError("Origin observation is missing"))
    all(isfinite, history_values) || throw(ArgumentError("Missing/nonfinite history"))
    all(value -> value >= 0, history_values) || throw(ArgumentError("Signed adjustment must be classified outside nonnegative demand"))
    length(history_years) >= minimum_training_years || throw(ArgumentError("Insufficient history"))
    validation_rows = NamedTuple[]
    errors = Dict(method => 0.0 for method in methods)
    scale_sum = 0.0
    fold_count = 0
    target_first = max(first(history_years) + minimum_training_years - 1 + horizon,
                       origin_year - lookback_years + 1)
    target_first <= origin_year || throw(ArgumentError("No admissible internal validation fold; no silent fallback"))
    for validation_target in target_first:origin_year
        validation_origin = validation_target - horizon
        indices = findall(year -> validation_origin-lookback_years+1 <= year <= validation_origin, history_years)
        length(indices) >= minimum_training_years || throw(ArgumentError("Insufficient fold history"))
        training_years = history_years[indices]
        training_values = history_values[indices]
        actual = history_values[findfirst(==(validation_target), history_years)]
        scale = sum(abs.(diff(training_values))) / (length(training_values) - 1)
        scale_sum += scale
        fold_count += 1
        for method in methods
            raw = candidate_forecast(method, training_years, training_values, validation_target)
            isfinite(raw) || throw(ArgumentError("Nonfinite candidate prediction"))
            prediction = max(0.0, raw)
            absolute_error = abs(actual - prediction)
            errors[method] += absolute_error
            push!(validation_rows, (; method, validation_origin, validation_target,
                   training_first_year=first(training_years), training_last_year=last(training_years),
                   training_observations=length(training_values), raw_forecast=raw,
                   forecast=prediction, actual, absolute_error, scale))
        end
    end
    scores = [CandidateScore(method, scale_sum == 0 ? (errors[method] == 0 ? 0.0 : Inf) : errors[method]/scale_sum,
                             errors[method], scale_sum, fold_count) for method in methods]
    minimum_score = minimum(score.scaled_absolute_error for score in scores)
    eligible = if isinf(minimum_score)
        Set(score.method for score in scores if isinf(score.scaled_absolute_error))
    else
        tolerance = tie_absolute_tolerance + tie_relative_tolerance * abs(minimum_score)
        Set(score.method for score in scores if score.scaled_absolute_error <= minimum_score + tolerance)
    end
    selected_method = first(method for method in tie_order if method in eligible)
    final_indices = findall(year -> year >= origin_year-lookback_years+1, history_years)
    final_years = history_years[final_indices]
    final_values = history_values[final_indices]
    raw_forecast = candidate_forecast(selected_method, final_years, final_values, origin_year+horizon)
    isfinite(raw_forecast) || throw(ArgumentError("Nonfinite final prediction"))
    forecast = max(0.0, raw_forecast)
    ForecastResult(origin_year, origin_year+horizon, horizon, lookback_years, selected_method,
                   raw_forecast, forecast, forecast-raw_forecast,
                   first(final_years), last(final_years), target_first, origin_year,
                   origin_year-horizon, scores, validation_rows)
end
