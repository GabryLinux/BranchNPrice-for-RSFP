import JuMP

########################################### STABILIZATION ######################################################

mutable struct singleParameterStabilization
    alpha::Float64
    stabilityCenter::Vector{Float64}
    centerUpperbound::Float64
    singleParameterStabilization(alpha::Float64, n_variables::Int) = new(alpha, zeros(n_variables), 0.0)
end

################################################################################################################

########################################### MAIN DATA STRUCTURES ############################################

# It represents a column in the master problem, i.e., a rainbow tree with its cost and the set of nodes it covers
struct Column 
    cost::Float64   # The reduced cost of the column (rainbow tree)
    nodes::BitSet   # The set of nodes covered by the rainbow tree
    edges::Vector{Tuple{Int, Int, Int}}  # The edges in the rainbow tree (node1, node2, color)
end

function Base.:(==)(col1::Column, col2::Column)
    return col1.nodes == col2.nodes 
end

function Base.hash(col::Column, h::UInt)
    # Converti BitSet in array ordinato per garantire hash consistente
    sorted_nodes = sort(collect(col.nodes))
    return hash(sorted_nodes, h)  # Hash basato sui nodi coperti
end

# It represents the context of the column generation, i.e., the master problem and the current set of columns
struct colgenContext
    model::JuMP.Model               # The JuMP model representing the master problem
    instance::RSFPInstance          # The original instance of the problem
    columns::Vector{Column}         # List of columns (rainbow trees) currently in the master problem
    vars::Vector{JuMP.VariableRef}  # List of variables in the model
    stabilization::singleParameterStabilization  # The stabilization strategy used in the column generation

    function colgenContext(model, instance, columns, vars)
        stabilization = singleParameterStabilization(0.5, length(vars))  # Example: alpha = 0.5
        new(model, instance, columns, vars, stabilization)
    end

    function colgenContext(model, instance, columns, vars, alpha)
        stabilization = singleParameterStabilization(alpha, length(vars))
        new(model, instance, columns, vars, stabilization)
    end
end

##############################################################################################################

########################################### COLUMN GENERATION INIZIALIZATIONS ################################
# It represents the initialization strategy for the column generation, i.e., how to generate the initial columns to start the algorithm
abstract type CGInitialization end

# Dummy initialization strategy just add a column for each vertex
# The initial feasible solution is the one where each vertex is covered by a single rainbow tree (column)
struct DummyCGInitialization <: CGInitialization end

################################################################################################################


########################################### PRICING ALGORITHMS ##############################################
# It represents the algorithm used to solve the pricing problem, 
# i.e., how to find new columns (rainbow trees) with negative reduced cost to add to the master problem.
# It has to return only one column.
abstract type AbstractPricingAlgorithm end

# It is the Pricing Algorithm with TimeoutExtremePruning as pruning strategy.
struct TimeLimitPricingAlgorithm <: AbstractPricingAlgorithm
    MAX_SECONDS::Float64       # The maximum number of seconds the algorithm is allowed to run
    epsilon::Float64       # The precision value used for pruning
    TimeLimitPricingAlgorithm(MAX_SECONDS::Float64, epsilon::Float64) = new(MAX_SECONDS, epsilon)
end


struct HeuristicPricingAlgorithm <: AbstractPricingAlgorithm
    epsilon::Float64       # The precision value used for pruning
    HeuristicPricingAlgorithm(epsilon::Float64) = new(epsilon)
end

struct ExactPricingAlgorithm <: AbstractPricingAlgorithm
    epsilon::Float64       # The precision value used for pruning
    ExactPricingAlgorithm(epsilon::Float64) = new(epsilon)
end

################################################################################################################


############################################# COLUMN POOL ##############################################
struct ColumnPool
    columns::Set{Column}

    function ColumnPool()
        new(Set{Column}())
    end
end

############################################################################################################################