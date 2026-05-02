module RSFP

# 1. CARICA I TIPI FONDAMENTALI PRIMA DI TUTTO
# Questi devono essere visibili a tutti i sottomoduli
using DataStructures

include("Types.jl")
include("ColGen/Types.jl")
include("TreeSearch/Types.jl")

# Esporta i tipi che vuoi siano visibili ovunque
export RSFPInstance, colgenContext, DummyCGInitialization, TimeLimitPricingAlgorithm

# 2. DEFINISCI IL SOTTOMODULO PRICING
module Pricing
    # Questo permette a Pricing di vedere i tipi definiti sopra in RSFP
    using ..RSFP 
    using Logging
    # Disattiva tutti i log da Info in giù per questo modulo
    disable_logging(Logging.Info)

    include("Pricing/Types.jl")
    include("Pricing/ColoredLists.jl")
    include("Pricing/PricingInstance.jl")
    include("Pricing/PricingProblem.jl")
    include("Pricing/PricingDominance.jl")
    include("Pricing/PricingUpperbound.jl")
    include("Pricing/PruningStrategies.jl")

    export PricingProblem, solvePricingProblem, State
    export PricingInstance, PricingInstanceFromJSON, PricingInstancefromJSONFile
    export NonDominance, ExactDominance, dominance_check, AbstractDominance
end # module Pricing

# 3. IMPORTA PRICING NEL MODULO PRINCIPALE
using .Pricing
# 4. INCLUDI LA LOGICA CHE USA SIA I TIPI CHE IL PRICING
include("TreeSearch/TreeSearch.jl")
include("TreeSearch/RFBranching.jl")
include("TreeSearch/CandidateSelection.jl")
include("ColGen/ColumnGeneration.jl")
include("ColGen/Stabilization.jl")
include("ColGen/ColumnPool.jl")

end # module RSFP