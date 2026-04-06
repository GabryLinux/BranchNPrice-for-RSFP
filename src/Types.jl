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

mutable struct GreatestNodesUpperbound <: AbstractUpperbound
    primalState::State
    t::Int
    GreatestNodesUpperbound(t::Int) = new(State(0, getColorListFromEdges(0, Tuple{Int, Int, Int}[]), BitSet(), Tuple{Int, Int, Int}[], -Inf), t)
end

mutable struct DummyUpperbound <: AbstractUpperbound 
    primalState::State
    t::Int
    DummyUpperbound(t::Int) = new(State(0, getColorListFromEdges(0, Tuple{Int, Int, Int}[]), BitSet(), Tuple{Int, Int, Int}[], -Inf), t)
end

mutable struct GreatestReachableNodesUpperbound <: AbstractUpperbound 
    reachableNodes::Vector{Vector{BitSet}} # reachableNodes[node, depth] = BitSet of nodes reachable from 'node' within 'depth' steps
    primalState::State
    t::Int
    GreatestReachableNodesUpperbound(reachableNodes::Vector{Vector{BitSet}}, t::Int) = new(reachableNodes, State(0, getColorListFromEdges(0, Tuple{Int, Int, Int}[]), BitSet(), Tuple{Int, Int, Int}[], -Inf), t)
end
#############################################################################

############################### Dominance Relations ############################
abstract type AbstractDominance end

struct NonDominance <: AbstractDominance end

struct ExactDominance <: AbstractDominance end
################################################################################

################################ Pruning Strategies ############################
abstract type AbstractPruning end

struct NoPruning <: AbstractPruning 
    upperbounding::DummyUpperbound
    NoPruning(t::Int) = new(DummyUpperbound(t))
end

struct ExactEpsilonPruning <: AbstractPruning
    t::Int
    instance::RSFP.PricingInstance
    dominance::AbstractDominance
    upperbounding::AbstractUpperbound
    epsilon::Float64

    ExactEpsilonPruning(t::Int,instance::RSFP.PricingInstance, epsilon::Float64) = new(t, instance, RSFP.ExactDominance(), RSFP.initGRNUpperbound(instance, t), epsilon)
end

struct TimedStandardPruning <: AbstractPruning 
    t::Int
    time_limit::Float64
    dominance::AbstractDominance
    upperbounding::AbstractUpperbound
    epsilon::Float64
end