"""
    S32PP2

Pacchetto del contratto S32-PP2 (piano pluriennale con capacità ferma e orizzonte mobile). Fase F0: dati per le
origini 2014–2018 e dati osservati 2015–2019 per il valutatore, in aree separate. Nessun modello LP.
I file in src/pp1 sono copiati da S32-PP1 (commit b1260fb, tag s32-pp1-F6) senza modifiche: config/provenienza_S32PP1.toml.
"""
module S32PP2

using Dates
using JSON
using SHA
using TOML
using XLSX
using ZipArchives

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

# S32-PP2.
include("f0_tables.jl")
include("f0_series.jl")
include("f0_build.jl")
include("f0_receipt.jl")

export build_f0

end
