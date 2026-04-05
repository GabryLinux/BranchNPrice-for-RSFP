using RSFP
using DataStructures

################################## Pricing Instance #####################################
struct PricingInstance
    n::Int # Number of vertices
    k::Int # Number of colors
    E::Dict{Int, Vector{Tuple{Int, Int, Int}}} # Adjacency list of edges v => u, color
    lambda::Vector{Float64} # Lambda values for each vertex
end

struct ColoredList
    _data::Vector{Set{Tuple{Int, Int, Int}}} # Never directly modify _data, use pushColorList! and dropColor! to maintain consistency
    _usedColors::BitSet # Set used to keep track of used colors
end

struct State
    root::Int                           # The root of the tree associated with the state
    availableEdges::ColoredList         # The edges available for expansion
    visitedNodes::BitSet                # The set of nodes already included in the tree (to check for cycles)
    edges::Vector{Tuple{Int, Int, Int}} # The edges currently in the tree (tuples of the form (u, v, color))
    cost::Float64                       # The cost of the current tree (sum of lambda of visited nodes)
end

struct PricingProblem
    instance::PricingInstance                   # The original instance of the problem
    priceTraslation::Float64                    # The amount by which we translated the prices to handle negative lambdas (used for re-translation at the end)
    solutionSet::PriorityQueue{State, Float64}  # The set of states to explore, ordered by their cost (decrescent, since we want to maximize it)
end




##############################################################################################


############################## Upperbounds ################################
abstract type AbstractUpperbound end

struct GreatestNodesUpperbound <: AbstractUpperbound end

struct DummyUpperbound <: AbstractUpperbound end

struct GreatestReachableNodesUpperbound <: AbstractUpperbound 
    reachableNodes::Vector{Vector{BitSet}} # reachableNodes[node, depth] = BitSet of nodes reachable from 'node' within 'depth' steps
end
#############################################################################

############################### Dominance Relations ############################
abstract type AbstractDominance end

struct NonDominance <: AbstractDominance end

struct ExactDominance <: AbstractDominance end
################################################################################