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



############################# Timeout Extreme Pruning ############################
function initTimeoutExtremePruning(instance::PricingInstance, t::Int, time_limit::Int)
    return TimeoutExtremePruning(t, instance, ExactDominance(), initGRNUpperbound(instance, t), time_limit, 10^(-6), time(), false, Inf)
end

function checkTimeout(tep::TimeoutExtremePruning)
    # Aggiorniamo i parametri per lo switch della strategia
    if time() - tep.start_time < tep.time_limit || tep.timed_out
        return # Se il tempo limite non è ancora stato raggiunto, non facciamo nulla
    end

    if time() - tep.start_time < 2*tep.time_limit && time() - tep.start_time >= tep.time_limit
        @info "\nTime limit of $(tep.time_limit) s reached. Switched to SSR Pruning.\n"
        tep.dominance = SSRDominance()
        tep.epsilon = 10^(-1)
    else
        @info "\n[WARNING] Time limit of $(2 * tep.time_limit) s will be reached soon. Switched to Greedy Pruning.\n"
        tep.dominance = GreedyDominance()
        tep.epsilon = 10^(2)
        tep.timed_out = true
    end
end

function upperbounding_pruning(pruningStrat::TimeoutExtremePruning, state::State)
    ub = compute_upperbound(pruningStrat.upperbounding, state, pruningStrat.instance)

    if ub <= get_primal_bound(pruningStrat.upperbounding).cost + pruningStrat.epsilon
        return -Inf
    else
        return ub
    end
end

function dominance_pruning!(pruningStrat::TimeoutExtremePruning, newSolution::State, solutionSet::PriorityQueue{State, Float64})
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


function termination_condition(pruningStrat::TimeoutExtremePruning, state::State)
    checkTimeout(pruningStrat) # Controlla se è il momento di switchare la strategia di pruning
    ub = compute_upperbound(pruningStrat.upperbounding, state, pruningStrat.instance)
    pruningStrat.PrimalDualGap = min(pruningStrat.PrimalDualGap, ub - get_primal_bound(pruningStrat.upperbounding).cost)
    
    # Accetto la prima soluzione ammissibile se è timed out
    #if length(keys(pruningStrat.upperbounding.primalState.edges)) == pruningStrat.t && pruningStrat.timed_out
    #    return true
    #end

    if pruningStrat.PrimalDualGap <= pruningStrat.epsilon
        print("Current primal-dual gap: ", pruningStrat.PrimalDualGap, "\n")
        return true
    else
        return false
    end
end