import JuMP

struct Column 
    cost::Float64
    nodes::BitSet
end

struct colgenContext
    model::JuMP.Model
    instance::RSFPInstance
    columns::Vector{Column} # List of columns (rainbow trees) currently in the master problem
end

abstract type CGInitialization end

# Dummy initialization strategy just add a column for each vertex
# The initial feasible solution is the one where each vertex is covered by a single rainbow tree (column)
struct DummyCGInitialization <: CGInitialization end


abstract type AbstractPricingAlgorithm end

struct TimeLimitPricingAlgorithm <: AbstractPricingAlgorithm
end
