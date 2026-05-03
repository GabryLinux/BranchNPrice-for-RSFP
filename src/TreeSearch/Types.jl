import RSFP
import Base: hash, ==
abstract type AbstractPricingConstraint end

struct NodesTogether <: AbstractPricingConstraint 
    node1::Int
    node2::Int
end

struct NodesSeparated <: AbstractPricingConstraint 
    node1::Int
    node2::Int
end

struct NullTransformation <: AbstractPricingConstraint end



abstract type AbstractTransformation end

# Caso "Together": i nodi u e v devono stare nella stessa componente
struct NodeTogetherTransformation <: AbstractTransformation
    u::Int
    v::Int
    edgeColor::Int
    #oldLambdaU::Float64
    #oldLambdaV::Float64
    oldEdgesU::Vector{Tuple{Int, Int, Int}}
    oldEdgesV::Vector{Tuple{Int, Int, Int}}
    oldColorsU::BitSet
    oldColorsV::BitSet
    allOldEdges::Dict{Int, Vector{Tuple{Int, Int, Int}}}
end

# Caso "Separate": i nodi u e v NON possono stare nella stessa componente
struct NodeSeparatedTransformation <: AbstractTransformation
    u::Int
    v::Int
    oldColorsU::BitSet
    oldColorsV::BitSet
end


# TODO: cambiare instance da pricingInstance a RSFPInstance, e gestire la trasformazione direttamente su RSFPInstance (in modo da non dover fare il wrap in TransformedPricing)
abstract type AbstractTransformedPricing end

# TODO: cambiare transfomation in transfo-R-mation
struct TransformedPricing <: AbstractTransformedPricing
    instance::RSFP.RSFPInstance
    #transformation::Stack{AbstractTransformation}
    transfomation::AbstractTransformation
    parent::AbstractTransformedPricing
    hash_cache::UInt # <--- Calcolato alla creazione

    # Costruttore interno per calcolare l'hash una volta sola
    function TransformedPricing(inst, trans, parent)
        h = hash(trans, hash(parent))
        return new(inst, trans, parent, h)
    end
end

struct OriginalPricing <: AbstractTransformedPricing
    instance::RSFP.RSFPInstance
end






abstract type PricingConstraint end

# It represents a node in the branch-and-price tree.
struct BranchNode
    parent::Union{Nothing, BranchNode}              # Reference to the parent node (nothing for the root)
    parent_bound::Float64                           # The bound of the parent node (used for sorting nodes)
    #instance::RSFP.AbstractTransformedPricing       # The problem instance associated with this node (after applying branching decisions)
    transformations::Vector{AbstractPricingConstraint}  # The vector of transformations applied to reach this node
end


# This struct can hold any global information needed during the tree search
mutable struct GlobalState
    activeTreeNodes::OrderedSet{BranchNode}   # List of nodes in the bnb to be explored
    optimalObjective::Int       # The best solution found so far
    optimalSolution::Vector{Vector{Tuple{Int, Int, Int}}}  # The best solution found so far (list of rainbow trees)
    threshold::Float64                  # A threshold for pruning branches (e.g., upper bound on cost)
    instance::RSFPInstance              # The original problem instance (if needed for reference)
    upperbound::Float64
    colPool::RSFP.ColumnPool

    function GlobalState(activeTreeNodes, optimalObjective, optimalSolution, threshold, instance)
        new(activeTreeNodes, optimalObjective, optimalSolution, threshold, instance, Inf, RSFP.ColumnPool())
    end
end

import Base: isless
#isless(a::BranchNode, b::BranchNode) = a.parent_bound < b.parent_bound



####################################################################################################