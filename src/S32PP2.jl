"""
    S32PP2

Pacchetto del contratto S32-PP2 (piano pluriennale con capacità ferma e orizzonte mobile). Fasi F0 (dati per le
origini 2014–2018 e dati osservati 2015–2019 per il valutatore, in aree separate) e F1 (previsioni R0). Nessun modello LP.
I file in src/pp1 sono copiati da S32-PP1 (commit b1260fb, tag s32-pp1-F6) senza modifiche: config/provenienza_S32PP1.toml.
"""
module S32PP2

using Dates
using JSON
using SHA
using TOML
using XLSX
using ZipArchives
using LinearAlgebra

const REPO_ROOT = normpath(joinpath(@__DIR__, ".."))

# Reused unchanged from S32-PP1.
include("pp1/csvio.jl")
include("pp1/sources.jl")
include("pp1/bea_io.jl")
include("pp1/classification.jl")
include("pp1/availability.jl")
include("pp1/f2_capacity.jl")
include("pp1/gaps.jl")
include("pp1/receipt.jl")
include("pp1/f1_selector.jl")
include("pp1/f1_data.jl")
include("pp1/f1_rules.jl")
include("pp1/f1_forecast.jl")
include("pp1/f2_io.jl")
include("pp1/f2_params.jl")
include("pp1/f3_lp.jl")
include("pp1/f3_toy.jl")
include("pp1_extracts/f6_certify.jl")
include("pp1_extracts/pref5_scaled_instance.jl")

# S32-PP2.
include("f0_tables.jl")
include("f0_series.jl")
include("f0_build.jl")
include("f0_receipt.jl")
include("f1_build.jl")
include("f1_receipt.jl")
include("f2_tables.jl")
include("f2_origin.jl")
include("f2_build.jl")
include("f2_receipt.jl")
include("f3_window.jl")
include("f3_instances.jl")
include("f3_toy_pp2.jl")
include("f3_build.jl")
include("f3_receipt.jl")
include("f3_toy_eps.jl")
include("f4_screening.jl")
include("f6_engine.jl")
include("f5_prereg.jl")
include("f5_receipt.jl")
include("t1_certification.jl")
include("t1_toy.jl")
include("t1_receipt.jl")
include("t2_ranking.jl")
include("t2_toy.jl")
include("t2_certify_point.jl")
include("t2_engine.jl")
include("t2_receipt.jl")
include("pp3_f0.jl")
include("pp3_f0_receipt.jl")
include("pp3_f1.jl")
include("pp3_f1_receipt.jl")
include("pp3_f2.jl")
include("pp3_f2_receipt.jl")
include("pp3_model.jl")
include("pp3_assemble.jl")
include("pp3_engine.jl")
include("pp3_analysis.jl")
include("pp3_evaluator.jl")
include("pp3_pilot.jl")
include("pp3_f3.jl")
include("pp3_f3_build.jl")
include("pp3_f3_receipt.jl")
include("pp3_f4.jl")
include("pp3_f4_receipt.jl")
include("pp3_f6.jl")
include("pp3_f5.jl")
include("pp3_f5_receipt.jl")
include("pp3u.jl")
include("pp3u_run.jl")
include("pp3u_receipts.jl")

export build_f0, build_f1, build_f2, build_f3, build_f4

end
