using RSFP
using Distributions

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

# Return a new instance of pruning strategy with a new maximum cardinality.
function update_t(pruningStrat::AbstractPruning, new_t::Int)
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
    if ub <= get_primal_bound(pruningStrat.upperbounding).cost + pruningStrat.epsilon || length(state.edges) > pruningStrat.t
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
    update_primal_bound(pruningStrat.upperbounding, state) # Aggiorniamo il miglior primale trovato finora, in modo da avere un gap più preciso
    ub = compute_upperbound(pruningStrat.upperbounding, state, pruningStrat.instance)
    pruningStrat.PrimalDualGap = min(pruningStrat.PrimalDualGap, abs(ub - get_primal_bound(pruningStrat.upperbounding).cost)/(abs(ub) + 1e-6)) # Aggiungiamo un piccolo valore per evitare divisioni per zero
    
    if pruningStrat.PrimalDualGap <= pruningStrat.epsilon
        @info "PRIMAL-DUAL GAP: $(pruningStrat.PrimalDualGap) | t: $(pruningStrat.t)\n"
        return true
    else
        return false
    end
end
##############################################################################



############################# TIMEOUT EXTREME PRUNING ############################

function checkTimeout(tep::TimeoutExtremePruning)
    if tep.timed_out
        return 
    end

    elapsed = time() - tep.start_time

    if elapsed >= tep.MAX_SECONDS
        @warn "MAX TIME LIMIT. Returning best primal."
        tep.timed_out = true
    elseif elapsed >= tep.MAX_SECONDS/2 && !(tep.dominance isa SSRDominance)
        @warn "HALF TIME LIMIT. Relaxing Dominance Conditions."
        tep.dominance = SSRDominance()
        tep.epsilon = sqrt(tep.epsilon) # Extreme pruning
    end
end

function upperbounding_pruning(pruningStrat::TimeoutExtremePruning, state::State)
    ub = compute_upperbound(pruningStrat.upperbounding, state, pruningStrat.instance)
    checkTimeout(pruningStrat) # Check for timeout

    if ub <= get_primal_bound(pruningStrat.upperbounding).cost + pruningStrat.epsilon
        return -Inf
    else
        return ub
    end
end

function update_t(pruningStrat::TimeoutExtremePruning, new_t::Int)
    return TimeoutExtremePruning(new_t, pruningStrat.instance, pruningStrat.MAX_SECONDS, pruningStrat.epsilon)
end

function update_t(pruningStrat::ExactEpsilonPruning, new_t::Int)
    return ExactEpsilonPruning(new_t, pruningStrat.instance, pruningStrat.epsilon, pruningStrat.dominance)
end

function update_t(pruningStrat::ERP, new_t::Int)
    new_exPruning = update_t(pruningStrat.exPruning, new_t)
    return ERP(new_t, new_exPruning.instance, new_exPruning.epsilon, pruningStrat.probability)
end

function dominance_pruning!(pruningStrat::TimeoutExtremePruning, newSolution::State, solutionSet::PriorityQueue{State, Float64})
    keys_to_delete = State[]
    
    for s1 in keys(solutionSet)
        checkTimeout(pruningStrat) # Check for timeout
        if pruningStrat.timed_out
            return # If timed out, we stop the dominance check and return, to avoid wasting time on it.
        end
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

# Given a state with less than t edges, it completes the tree by adding, iteratively, the edges with the highest lambda among the available ones, 
# until we reach t edges. It returns the completed state.
function greedyRainbowTree(instance::PricingInstance, t::Int, state::State)
    # Calcoliamo quanti archi mancano per arrivare a t
    rem_edges = t - length(state.edges)
    if rem_edges <= 0
        return state
    end

    # Copiamo i dati per non sporcare lo stato originale
    visited = copy(state.visitedNodes)
    edges = copy(state.edges)
    current_cost = state.cost
    
    # PriorityQueue per scegliere l'arco con lambda del nodo destinazione massimo
    # Nota: memorizziamo (arco_tuple => lambda)
    nodes_pq = PriorityQueue{Tuple{Int,Int,Int}, Float64}(Base.Order.Reverse)

    # Inizializziamo la PQ con gli archi attualmente disponibili nella "frontiera"
    # Assumiamo che state.availableEdges sia iterabile (es. un vettore di archi)
    for list in state.availableEdges._data
        for edge in list
            if edge[2] ∉ visited
                nodes_pq[edge] = instance.lambda[edge[2]]
            end
        end
    end

    while rem_edges > 0 && !isempty(nodes_pq)
        # 1. ESTRAZIONE (popfirst! invece di peek)
        (edge, _) = Base.popfirst!(nodes_pq)

        # Controllo di sicurezza: se nel frattempo il nodo destinazione 
        # è stato visitato da un altro arco estratto prima, saltiamo.
        if edge[2] in visited
            continue
        end

        # 2. AGGIORNAMENTO STATO
        push!(visited, edge[2])
        push!(edges, edge) # Usiamo l'arco REALE, non uno finto verso la radice
        current_cost += instance.lambda[edge[2]]
        rem_edges -= 1

        # 3. ESPANSIONE FRONTIERA
        # Aggiungiamo i vicini del nodo appena inserito
        if haskey(instance.E, edge[2])
            for next_edge in instance.E[edge[2]]
                if next_edge[2] ∉ visited
                    # Se l'arco è già in PQ con un valore, viene aggiornato o ignorato
                    nodes_pq[next_edge] = instance.lambda[next_edge[2]]
                end
            end
        end
    end

    # Restituiamo un nuovo stato. 
    # Nota: availableEdges qui è "congelato" o andrebbe ricalcolato se serve per passi successivi.
    return State(state.root, state.availableEdges, visited, edges, current_cost)
end


function termination_condition(pruningStrat::TimeoutExtremePruning, state::State)
    ub = compute_upperbound(pruningStrat.upperbounding, state, pruningStrat.instance)
    pruningStrat.PrimalDualGap = min(pruningStrat.PrimalDualGap, abs(ub - get_primal_bound(pruningStrat.upperbounding).cost)/(abs(ub) + 1e-6)) # Aggiungiamo un piccolo valore per evitare divisioni per zero
    
    # If timed out, we return true and return the best primal solution found so far
    if pruningStrat.timed_out
        @warn "TIME OUT!"
        if isinf(pruningStrat.PrimalDualGap)
            # If no primal solution found: starting from the best solution found so far
            # We compute the greedy rainbow tree, to return a good primal solution.
            greedy_solution = greedyRainbowTree(pruningStrat.instance, pruningStrat.t, state)
            update_primal_bound(pruningStrat.upperbounding, greedy_solution)
            pruningStrat.PrimalDualGap = min(pruningStrat.PrimalDualGap, abs(ub - get_primal_bound(pruningStrat.upperbounding).cost)/(abs(ub) + 1e-6))
        end
    end

    if pruningStrat.PrimalDualGap <= pruningStrat.epsilon || pruningStrat.timed_out
        @info "PRIMAL-DUAL GAP: $(pruningStrat.PrimalDualGap) | t: $(pruningStrat.t)\n"
        return true
    else
        return false
    end
end

####################################################################################################

######################################### ERP Pruning #############################################


function upperbounding_pruning(pruningStrat::ERP, state::State)
    return upperbounding_pruning(pruningStrat.exPruning, state)
end

function dominance_pruning!(pruningStrat::ERP, newSolution::State, solutionSet::PriorityQueue{State, Float64})
    if length(solutionSet) > 1e3
        #println("Dominance pruning in ERP is activated! Solution set size: ", length(solutionSet))
        return
    end
    dominance_pruning!(pruningStrat.exPruning, newSolution, solutionSet)
end


function termination_condition(pruningStrat::ERP, state::State)
    p = Binomial(1, pruningStrat.probability)
    if rand(p, 1)[1] == 1
        # Generate a random primal solution by completing the current state with the greedy algorithm
        @info "Generating random primal solution with greedy algorithm..."
        greedy_solution = greedyRainbowTree(pruningStrat.exPruning.instance, pruningStrat.exPruning.t, state)
        update_primal_bound(pruningStrat.exPruning.upperbounding, greedy_solution)
    end
    return termination_condition(pruningStrat.exPruning, state)
end


####################################################################################################

