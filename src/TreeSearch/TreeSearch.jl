

struct TreeNode
    state::State
    parent::Union{Nothing, TreeNode}
    children::Vector{TreeNode}
    constraints::Vector{PricingConstraint}
end

abstract type PricingConstraint end

struct NodesInSameTree <: PricingConstraint 
    node1::Int
    node2::Int
end
struct NodesInDifferentTrees <: PricingConstraint 
    node1::Int
    node2::Int
end