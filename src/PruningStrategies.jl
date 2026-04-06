using RSFP


############################## ABSTRACT PRUNING ##############################
# Defines the conditions for upperbounding a solution
# It returns an upperbound value if the solution is not bounded and feasible, and -Inf if it is.
function upperbounding_pruning(pruningStrat::AbstractPruning, state::State)
    error("ABSTRACT METHOD")
end

# Defines the conditions for pruning a solution based on dominance. Modifies the solution set by removing 
# dominated solutions if the new solution dominates them.
function dominance_pruning!(pruningStrat::AbstractPruning, newSolution::State, solutionSet::PriorityQueue{State, Float64})
    error("ABSTRACT METHOD")
end

# Returns true if the algorithm can be terminated, false otherwise.
function termination_condition(pruningStrat::AbstractPruning, state::State)
    error("ABSTRACT METHOD")
end

##############################################################################


############################## NO PRUNING ##############################
function upperbounding_pruning(pruningStrat::NoPruning, state::State)
    return state.cost
end

function dominance_pruning!(pruningStrat::NoPruning, newSolution::State, solutionSet::PriorityQueue{State, Float64})
    return 
end

function termination_condition(pruningStrat::NoPruning, state::State)
    return false
end
##############################################################################


############################### EXACT EPSILON PRUNING ############################
function upperbounding_pruning(pruningStrat::ExactEpsilonPruning, state::State)
    ub = compute_upperbound(pruningStrat.upperbounding, state, pruningStrat.instance)
    if ub <= get_primal_bound(pruningStrat.upperbounding).cost + pruningStrat.epsilon
        return -Inf
    else
        return ub
    end
end

function dominance_pruning!(pruningStrat::ExactEpsilonPruning, newSolution::State, solutionSet::PriorityQueue{State, Float64})
    keys_to_delete = State[]
    
    for s1 in keys(solutionSet)
        dominance = dominance_check(pruningStrat.dominance, newSolution, s1)
        if dominance == 1
            # newSolution dominates s1, so we mark s1 for deletion
            push!(keys_to_delete, s1)
        elseif dominance == -1
            # s1 dominates newSolution, so we can stop checking further
            return
        end
    end
    
    for k in keys_to_delete
        delete!(solutionSet, k)
    end
end


function termination_condition(pruningStrat::ExactEpsilonPruning, state::State)
    if state.cost - get_primal_bound(pruningStrat.upperbounding).cost <= pruningStrat.epsilon
        return true
    else
        return false
    end
end
##############################################################################