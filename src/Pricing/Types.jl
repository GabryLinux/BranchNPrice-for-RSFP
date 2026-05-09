using DataStructures
using RSFP.Pricing
################################## Pricing Instance #####################################
struct PricingInstance
    n::Int                                      # Number of vertices
    k::Int                                      # Number of colors
    vertexK::Int                                # The color of each vertex (for quick access, not strictly necessary)
    E::Dict{Int, Vector{Tuple{Int, Int, Int}}}  # Adjacency list of edges v => u, color
    lambda::Vector{Float64}                     # Lambda values for each vertex
    vertexColors::Vector{BitSet}                # The colors of each vertex

    PricingInstance(n::Int, k::Int, vertexK::Int, E::Dict{Int, Vector{Tuple{Int, Int, Int}}}, lambda::Vector{Float64}, vertexColors::Vector{BitSet}) = new(n, k, vertexK, E, lambda, vertexColors)
    PricingInstance(n::Int, k::Int, E::Dict{Int, Vector{Tuple{Int, Int, Int}}}, lambda::Vector{Float64}) = new(n, k, 0, E, lambda, [BitSet() for _ in 1:n])
    PricingInstance(n::Int, k::Int, E::Dict{Int, Vector}, lambda::Vector{Float64}) = new(n, k, 0, Dict{Int, Vector{Tuple{Int, Int, Int}}}(v => Vector{Tuple{Int, Int, Int}}(E[v]) for v in 1:n), lambda, [BitSet() for _ in 1:n])
end

mutable struct ColoredList
    _data::Vector{Set{Tuple{Int, Int, Int}}} # Never directly modify _data, use pushColorList! and dropColor! to maintain consistency
    _usedColors::BitSet                      # Set used to keep track of used colors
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
    primalState::State  # The best primal solution found
    t::Int              # The cardinality of the tree

    GreatestNodesUpperbound(t::Int) = new(State(0, getColorListFromEdges(0, Tuple{Int, Int, Int}[]), BitSet(), Tuple{Int, Int, Int}[], -Inf), t)
end

mutable struct DummyUpperbound <: AbstractUpperbound 
    primalState::State  # The best primal solution found
    t::Int              # The cardinality of the tree

    DummyUpperbound(t::Int) = new(State(0, getColorListFromEdges(0, Tuple{Int, Int, Int}[]), BitSet(), Tuple{Int, Int, Int}[], -Inf), t)
end

mutable struct GreatestReachableNodesUpperbound <: AbstractUpperbound 
    reachableNodes::Vector{Vector{BitSet}}  # reachableNodes[node, depth] = BitSet of nodes reachable from 'node' within 'depth' steps
    primalState::State                      # The best primal solution found    
    t::Int                                  # The cardinality of the tree

    GreatestReachableNodesUpperbound(reachableNodes::Vector{Vector{BitSet}}, t::Int) = new(reachableNodes, State(0, getColorListFromEdges(0, Tuple{Int, Int, Int}[]), BitSet(), Tuple{Int, Int, Int}[], -Inf), t)
end

mutable struct GreatestReachableNodesUpperboundWithColors <: AbstractUpperbound 
    primalState::State                      # The best primal solution found    
    t::Int                                  # The cardinality of the tree

    GreatestReachableNodesUpperboundWithColors(t::Int) = new(State(0, getColorListFromEdges(0, Tuple{Int, Int, Int}[]), BitSet(), Tuple{Int, Int, Int}[], -Inf), t)
    GreatestReachableNodesUpperboundWithColors() = new(State(0, getColorListFromEdges(0, Tuple{Int, Int, Int}[]), BitSet(), Tuple{Int, Int, Int}[], -Inf), 0)
end

#############################################################################

############################### Dominance Relations ############################
abstract type AbstractDominance end

struct NonDominance <: AbstractDominance end

struct ExactDominance <: AbstractDominance end

struct SSRDominance <: AbstractDominance end

struct GreedyDominance <: AbstractDominance end
################################################################################

################################ Pruning Strategies ############################
abstract type AbstractPruning end

struct NoPruning <: AbstractPruning 
    upperbounding::DummyUpperbound # Used only to keep track of the best primal solution found.

    # t is the cardinality of the tree, needed to initialize the upperbound
    NoPruning(t::Int) = new(DummyUpperbound(t))
end

mutable struct ExactEpsilonPruning <: AbstractPruning
    t::Int                              # The cardinality of the tree   
    instance::PricingInstance      # The original instance of the problem, needed to compute the upperbound
    dominance::AbstractDominance        # The dominance relation used to prune the states
    upperbounding::AbstractUpperbound   # The upperbound used to prune the states
    epsilon::Float64                    # The precision value used for pruning, states with cost less than (upperbound - epsilon) will be pruned
    PrimalDualGap::Float64              # After the termination of the algorithm, the gap between the best primal solution found and the best dual solution found, used to evaluate the quality of the solutions found

    ExactEpsilonPruning(t::Int,instance::PricingInstance, epsilon::Float64) = new(t, instance, ExactDominance(), GreatestReachableNodesUpperboundWithColors( t), epsilon, Inf)
    ExactEpsilonPruning(t::Int,instance::PricingInstance, epsilon::Float64, dominance::AbstractDominance) = new(t, instance, dominance, GreatestReachableNodesUpperboundWithColors( t), epsilon, Inf)
    ExactEpsilonPruning(instance::PricingInstance, epsilon::Float64, dominance::AbstractDominance) = new(0, instance, dominance, GreatestReachableNodesUpperboundWithColors( 0), epsilon, Inf)
    ExactEpsilonPruning(instance::PricingInstance, epsilon::Float64) = new(0, instance, ExactDominance(), GreatestReachableNodesUpperboundWithColors( 0), epsilon, Inf)
end

mutable struct TimeoutExtremePruning <: AbstractPruning 
    t::Int                              # The cardinality of the tree   
    instance::PricingInstance      # The original instance of the problem, needed to compute the upperbound
    dominance::AbstractDominance        # The dominance relation used to prune the states
    upperbounding::AbstractUpperbound   # The upperbound used to prune the states
    MAX_SECONDS::Float64                    # The MAX SECONDS the algorithm is allowed to run.
    epsilon::Float64                    # The precision value used for pruning, states with cost less than (upperbound - epsilon) will be pruned
    start_time::Float64                 # The time at which the exact pruning process started, used to check for timeout
    timed_out::Bool                     # A flag to indicate whether the timeout has occurred
    PrimalDualGap::Float64              # After the termination of the algorithm, the gap between the best primal solution found and the best dual solution found, used to evaluate the quality of the solutions found

    TimeoutExtremePruning(t::Int, instance::PricingInstance, MAX_SECONDS::Float64, epsilon::Float64) = new(t, instance, ExactDominance(), initGRNUpperbound(instance, t), MAX_SECONDS, epsilon, time(), false, Inf)

    # It creates a TimeoutExtremePruning without a specified t. It is intended to be used when 
    # we want to update the t value of the pruning strategy using update_t 
    TimeoutExtremePruning(instance::PricingInstance, MAX_SECONDS::Float64, epsilon::Float64) = new(0, instance, ExactDominance(), initGRNUpperbound(instance, 0), MAX_SECONDS, epsilon, time(), false, Inf)
end

# Exact with Random Primal generation (ERP) Pruning
mutable struct ERP <: AbstractPruning 
    exPruning::ExactEpsilonPruning # The exact epsilon pruning used to prune the states
    upperbounding::AbstractUpperbound # The upperbound used to prune the states, we keep it here to be able to update the primal bound with the random solutions generated
    probability::Float64 # The probability of generating a random primal solution at each iteration, 
    # used to balance exploration and exploitation
    ERP(t::Int, instance::PricingInstance, epsilon::Float64, probability::Float64) = new(ExactEpsilonPruning(t, instance,  epsilon), GreatestReachableNodesUpperboundWithColors( t), probability)
    ERP(instance::PricingInstance, epsilon::Float64, probability::Float64) = new(ExactEpsilonPruning(0, instance, epsilon), GreatestReachableNodesUpperboundWithColors( 0), probability)
end


#############################################################################################