# Selector S: the S15 P1 release selector, loaded unmodified from vendor/s15 (hash checked at build).
module S15Selector
include(joinpath(@__DIR__, "..", "vendor", "s15", "DemandForecast.jl"))
end
