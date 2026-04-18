

abstract type PricingConstraint end

struct NodesInSameTree <: PricingConstraint 
    node1::Int
    node2::Int
end

struct NodesInDifferentTrees <: PricingConstraint 
    node1::Int
    node2::Int
end

# It represents a node in the branch-and-price tree.
struct TreeNode
    parent::Union{Nothing, TreeNode}        # Reference to the parent node (nothing for the root)
    children::Vector{TreeNode}              # List of child nodes (initially empty, will be populated as we expand the tree)
    constraints::Vector{PricingConstraint}  # List of constraints for the Ryan Foster Branching
end


# This struct can hold any global information needed during the tree search
struct GlobalState
    activeTreeNodes::Vector{TreeNode}   # List of nodes in the bnb to be explored
    primalSolutionIp::Vector{Int}       # The best solution found so far
    primalCost::Float64                 # The best cost found so far
    threshold::Float64                  # A threshold for pruning branches (e.g., upper bound on cost)
    instance::RSFPInstance              # The original problem instance (if needed for reference)
end






