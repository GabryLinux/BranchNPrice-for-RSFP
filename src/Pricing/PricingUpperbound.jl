using RSFP

################################ Abstract Upperbound ##################################
# It returns the upper bound value for the given state and instance
function compute_upperbound(_::AbstractUpperbound, _::State, _::PricingInstance)
    error("ABSTRACT METHOD")
end

# It updates the primal bound if the given state is a better solution than the current primal bound
function update_primal_bound(_::AbstractUpperbound, _::State)
    error("ABSTRACT METHOD")
end

# It returns the current primal state
function get_primal_bound(ub::AbstractUpperbound)
    error("ABSTRACT METHOD")
end

########################################################################

############################# Greatest Nodes Upperbound ##################################
# This upper bound simply takes the best lambda values among the unvisited nodes, without considering reachability.
##########################################################################################

function compute_upperbound(gn::GreatestNodesUpperbound, state::State, instance::PricingInstance)
    t = gn.t
    visitedNodes = state.visitedNodes
    remaining_nodes= setdiff(1:instance.n, visitedNodes)
    if isempty(remaining_nodes)
        return state.cost
    end

    ordered_nodes = sort(remaining_nodes, by = x -> instance.lambda[x], rev=true)
    ub = state.cost
    ub += sum(instance.lambda[ordered_nodes[1:min(t - length(state.edges), length(ordered_nodes))]])

    return ub
end

function update_primal_bound(ub::GreatestNodesUpperbound, state::State)
    if length(state.edges) == ub.t && state.cost > ub.primalState.cost
        ub.primalState = state
    end
end

function get_primal_bound(ub::GreatestNodesUpperbound)
    return ub.primalState
end

#########################################################################

############################# Greatest Reachable Nodes Upperbound ##################################
# This upper bound considers only the nodes that are reachable from the current tree within the remaining number of steps, 
# and takes the best lambda values among those.
##########################################################################################

# BFS that returns a BitSet of nodes reachable from startNode within max_depth steps
function BFS_BitSet(instance::PricingInstance, startNode::Int, max_depth::Int)
    visited = BitSet()
    queue = [(startNode, 0)]  # (current_node, current_depth)
    
    while !isempty(queue)
        current_node, current_depth = popfirst!(queue)
        
        if current_depth > max_depth
            continue
        end
        
        push!(visited, current_node)
        
        for edge in instance.E[current_node]
            neighbor = edge[2]
            if !(neighbor in visited)
                push!(queue, (neighbor, current_depth + 1))
            end
        end
    end
    
    return visited
end

# Initializes the Greatest Reachable Nodes Upperbound by precomputing the reachable nodes for each node and depth
function initGRNUpperbound(instance::PricingInstance, t::Int)
    reachableNodes = Vector{Vector{BitSet}}(undef, instance.n)
    
    for i in 1:instance.n
        reachableNodes[i] = Vector{BitSet}(undef, t)
        for d in 1:t
            reachableNodes[i][d] = BFS_BitSet(instance, i, d)
        end
    end
    
    return GreatestReachableNodesUpperbound(reachableNodes, t)
end

# Computes the upper bound by considering only the nodes that are reachable from the current tree within the remaining number of steps, and taking the best lambda values among those.
function compute_upperbound(ubf::GreatestReachableNodesUpperbound, state::State, instance::PricingInstance)
    n_rem = ubf.t - length(state.visitedNodes) + 1 # remaining nodes to visit (including the current one)
    
    if length(state.edges) > ubf.t
        return -Inf
    end

    if n_rem <= 0
        return state.cost
    end

    # Add all reachable nodes from the visited nodes within n_rem steps
    availableNodes = BitSet()
    for node in state.visitedNodes
        union!(availableNodes, ubf.reachableNodes[node][n_rem])
    end

    # Remove already visited nodes from the available nodes
    setdiff!(availableNodes, state.visitedNodes)

    # If there are no more available nodes to visit, we cannot improve the solution
    if length(availableNodes) < n_rem
        return -Inf
    end

    # Sort the lambda values of the available nodes in descending order and take the sum of the best n_rem values
    candidates_lambda = [instance.lambda[node] for node in availableNodes]
    sort!(candidates_lambda, rev=true)
    
    ub = state.cost + sum(candidates_lambda[1:n_rem])

    return ub
end

function update_primal_bound(ub::GreatestReachableNodesUpperbound, state::State)
    if length(state.edges) == ub.t && state.cost > ub.primalState.cost
        ub.primalState = copy(state)
    end
end

function get_primal_bound(ub::GreatestReachableNodesUpperbound)
    return ub.primalState
end

##########################################################################


############################### Dummy Upperbound #############################
# This is a dummy upper bound that always returns +Inf, used when we don't want to use any upper bound.
#############################################################################
function compute_upperbound(_::DummyUpperbound, _::State, _::PricingInstance)
    return +Inf
end

function update_primal_bound(dummy::DummyUpperbound, state::State)
    if length(state.edges) == dummy.t && state.cost > dummy.primalState.cost
        dummy.primalState = state
    end
end

function get_primal_bound(dummy::DummyUpperbound)
    return dummy.primalState
end
##########################################################################


##################################### Greatest Reachable Nodes Upperbound with Colors #####################################
# This upper bound is similar to the Greatest Reachable Nodes Upperbound, but it also considers the colors of the nodes and 
# the available colors in the state, to further restrict the set of reachable nodes.
##########################################################################################################################

function BFS_BitSet_With_Colors(instance::PricingInstance, startNode::Int, max_depth::Int, colorsToAvoid::BitSet)
    visited = BitSet()
    queue = [(startNode, 0)]  # (current_node, current_depth)
    
    while !isempty(queue)
        current_node, current_depth = popfirst!(queue)
        
        if current_depth > max_depth
            continue
        end
        
        push!(visited, current_node)
        
        for edge in instance.E[current_node]
            neighbor = edge[2]
            if !(neighbor in visited) && !(edge[3] in colorsToAvoid) # Check if the color of the edge is not in the colors to avoid
                push!(queue, (neighbor, current_depth + 1))
            end
        end
    end
    
    return visited
end


function compute_upperbound(ubf::GreatestReachableNodesUpperboundWithColors, state::State, instance::PricingInstance)
    n_rem = ubf.t - length(state.visitedNodes) + 1 # remaining nodes to visit (including the current one)
    
    if length(state.edges) > ubf.t
        return -Inf
    end

    if n_rem <= 0
        return state.cost
    end

    # Add all reachable nodes from the visited nodes within n_rem steps
    availableNodes = BitSet()
    for node in state.visitedNodes
        union!(availableNodes, BFS_BitSet_With_Colors(instance, node, n_rem, state.availableEdges._usedColors))
    end

    # Remove already visited nodes from the available nodes
    setdiff!(availableNodes, state.visitedNodes)

    # If there are no more available nodes to visit, we cannot improve the solution
    if length(availableNodes) < n_rem
        return -Inf
    end

    # Sort the lambda values of the available nodes in descending order and take the sum of the best n_rem values
    candidates_lambda = [instance.lambda[node] for node in availableNodes]
    sort!(candidates_lambda, rev=true)
    
    ub = state.cost + sum(candidates_lambda[1:n_rem])

    return ub
end

function update_primal_bound(ub::GreatestReachableNodesUpperboundWithColors, state::State)
    if length(state.edges) == ub.t && state.cost > ub.primalState.cost
        ub.primalState = copy(state)
    end
end

function get_primal_bound(ub::GreatestReachableNodesUpperboundWithColors)
    return ub.primalState
end