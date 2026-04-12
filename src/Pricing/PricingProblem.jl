using RSFP
using DataStructures
using ThreadsX
import Base.Threads


# Initializes the solution set with a state for each node as root, 
# containing only the edges from that node and the cost equal to lambda of the root
function baseRainbowTrees(instance::PricingInstance, pruningStrategy::RSFP.AbstractPruning)
    solutionSet = PriorityQueue{State, Float64}(Base.Order.Reverse)

    for v in 1:instance.n
        available = Tuple{Int, Int, Int}[]
        for edge in instance.E[v]
            push!(available, edge)
        end

        initial_cost = instance.lambda[v]
        initial_list = getColorListFromEdges(instance.k, available)
        
        state = State(
            v, 
            initial_list, 
            BitSet([v]),
            Tuple{Int, Int, Int}[], 
            initial_cost
        )

        ub = RSFP.upperbounding_pruning(pruningStrategy, state)

        Base.push!(solutionSet, state => ub)
    end
    return PricingProblem(instance, 0.0, solutionSet)
end

# Extends the old state with the new edge. 
# If the new node is already visited, it returns a state with -Inf cost, which will be pruned immediately.
function generateState(instance::PricingInstance, oldState::State, newEdge::Tuple{Int, Int, Int})
    if newEdge[2] in oldState.visitedNodes
        return State(
            oldState.root, 
            oldState.availableEdges, 
            oldState.visitedNodes, 
            oldState.edges, 
            -Inf
        )
    end

    newCost = oldState.cost + instance.lambda[newEdge[2]]

    newVisitedNodes = copy(oldState.visitedNodes)
    push!(newVisitedNodes, newEdge[2])
    
    newEdges = copy(oldState.edges)
    push!(newEdges, newEdge)
    
    newAvailable = copy(oldState.availableEdges)
    dropColor!(newAvailable, newEdge[3])
    # If the colors of the new vertex are not available, we cannot add it to the tree 
    if !areColorsAvailable(newAvailable, instance.vertexColors[newEdge[2]])
        return State(
            oldState.root, 
            oldState.availableEdges, 
            oldState.visitedNodes, 
            oldState.edges, 
            -Inf
        )
    end

    pushColorList!(newAvailable, instance.E[newEdge[2]], instance.vertexColors[newEdge[2]])
    

    return State(
        oldState.root, 
        newAvailable, 
        newVisitedNodes, 
        newEdges, 
        newCost
    )
end

# From the initial states, we expand by adding edges of different colors until we empty the solution set.
function optimalRainbowTree(problem::PricingProblem, pruningStrategy::RSFP.AbstractPruning)
    #print("\n\nStarting the search...\n")
    while !isempty(problem.solutionSet)
        # Take the state with the highest cost from the priority queue
        (state, ub) = Base.popfirst!(problem.solutionSet)         
        
        for i in 1:length(state.availableEdges._data)
            for edge in state.availableEdges._data[i]
                # --- STATE EXTENSION ---
                newState = generateState(problem.instance, state, edge)
                if newState.cost == -Inf
                    continue
                end
                    
                # --- DOMINANCE CHECK ---
                dominance_pruning!(pruningStrategy, newState, problem.solutionSet)

                # -- PRIMAL BOUND UPDATE ---
                update_primal_bound(pruningStrategy.upperbounding, newState)

                # -- TERMINATION CHECK ---
                if termination_condition(pruningStrategy, newState)
                    return RSFP.get_primal_bound(pruningStrategy.upperbounding)
                end
                ub = upperbounding_pruning(pruningStrategy, newState)
                !isinf(ub) && Base.push!(problem.solutionSet, newState => ub)
            end
        end

        state = nothing # Liberiamo memoria, visto che state è già stato rimosso dalla coda e non ci serve più
    end
    
    return RSFP.get_primal_bound(pruningStrategy.upperbounding)
end



# It finds the optimal rainbow tree of cardinality t (edges) using the given pruning strategy
function solvePricingProblem(instance::PricingInstance, t::Int, pruningStrategy::RSFP.AbstractPruning)
    # Price Normalization
    minLambda = minimum(instance.lambda)
    minLambda = min(minLambda, 0.0) 
    
    newInstance = instance
    newLambda = [l + abs(minLambda) for l in instance.lambda]
    newInstance = PricingInstance(
        instance.n, 
        instance.k, 
        instance.E, 
        newLambda
    )

    
    # Solving the problem with normalized lambdas
    problem = baseRainbowTrees(newInstance, pruningStrategy)
    optSolution = optimalRainbowTree(problem, pruningStrategy)
    
    # From normalized back to original cost
    final_cost = optSolution.cost - (t + 1) * abs(minLambda)
    
    retraslated_optSolution = State(
        optSolution.root, 
        optSolution.availableEdges,
        optSolution.visitedNodes, 
        optSolution.edges, 
        final_cost
    )
    
    return retraslated_optSolution
end

# Solves the pricing problem for all t from 2 to T in parallel, using the given pruning strategy. 
# It uses a parallized implementation of solvePricingProblem.
function solveAllT(instance::PricingInstance, T::Int, pruningStrategy::RSFP.AbstractPruning)
    t_values = 2:T
    
    println("Avvio risoluzione parallela per t da 2 a $T su $(Threads.nthreads()) thread...")
    
    # Risolviamo ogni t in parallelo
    # Nota: deepcopy(pruningStrategy) è importante se la strategia mantiene stati interni 
    # (come il miglior costo trovato finora) per evitare interferenze tra thread.
    results = ThreadsX.map(t_values) do t
        # Se la strategia ha un bound globale, meglio passarne una copia pulita
        local_strategy = TimeoutExtremePruning(t, instance, 1, 10^-4) 
        solution = solvePricingProblem(instance, t, local_strategy)
        @info "Solved for t = $t with cost = $(solution.cost)"
        return solution
    end
    
    return results # Ritorna un vettore di State, uno per ogni t
end

