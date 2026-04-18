import RSFP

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
    mergedNode::Int
    oldLambdaU::Float64
    oldLambdaV::Float64
    oldEdgesU::Vector{Tuple{Int, Int, Int}}
    oldEdgesV::Vector{Tuple{Int, Int, Int}}
    oldColorsU::BitSet
    oldColorsV::BitSet
end

# Caso "Separate": i nodi u e v NON possono stare nella stessa componente
struct NodeSeparatedTransformation <: AbstractTransformation
    u::Int
    v::Int
    oldColorsU::BitSet
    oldColorsV::BitSet
end

abstract type AbstractTransformedPricing end

struct TransformedPricing <: AbstractTransformedPricing
    instance::RSFP.PricingInstance
    transformation::AbstractTransformation
    parent::AbstractTransformedPricing
end

struct OriginalPricing <: AbstractTransformedPricing
    instance::RSFP.PricingInstance
end






abstract type PricingConstraint end

# It represents a node in the branch-and-price tree.
struct TreeNode
    parent::Union{Nothing, TreeNode}          # Reference to the parent node (nothing for the root)
    children::Vector{TreeNode}                # List of child nodes (initially empty, will be populated as we expand the tree)
    instance::RSFP.AbstractTransformedPricing # The problem instance associated with this node (after applying branching decisions)
end


# This struct can hold any global information needed during the tree search
struct GlobalState
    activeTreeNodes::Vector{TreeNode}   # List of nodes in the bnb to be explored
    primalSolutionIp::Vector{Int}       # The best solution found so far
    primalCost::Float64                 # The best cost found so far
    threshold::Float64                  # A threshold for pruning branches (e.g., upper bound on cost)
    instance::RSFPInstance              # The original problem instance (if needed for reference)
end



