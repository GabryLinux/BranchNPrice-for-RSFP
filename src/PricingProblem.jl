using RSFP
using DataStructures

############################################## DATA STRUCTURES ################################################
# The state is defined as a tuple containing:
struct State
    root::Int                           # The root of the tree associated with the state
    availableEdges::ColoredList         # The edges available for expansion
    visitedNodes::BitSet                # The set of nodes already included in the tree (to check for cycles)
    edges::Vector{Tuple{Int, Int, Int}} # The edges currently in the tree (tuples of the form (u, v, color))
    cost::Float64                       # The cost of the current tree (sum of lambda of visited nodes)
end

# The pricing problem is defined by the instance and the set of solutions (states) to explore
struct PricingProblem
    instance::PricingInstance                   # The original instance of the problem
    priceTraslation::Float64                    # The amount by which we translated the prices to handle negative lambdas (used for re-translation at the end)
    solutionSet::PriorityQueue{State, Float64}  # The set of states to explore, ordered by their cost (decrescent, since we want to maximize it)
end

##############################################################################################################



################################################ ALGORITHMS ##################################################
include("PricingDominance.jl")

# Initializes the solution set with a state for each node as root, 
# containing only the edges from that node and the cost equal to lambda of the root
function baseRainbowTrees(instance::PricingInstance)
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

        Base.push!(solutionSet, state => initial_cost)
    end

    return PricingProblem(instance, 0.0, solutionSet)
end

# This function checks if the new solution dominates any of the existing solutions in the solution set according to the given dominance relation.
# If it does, the dominated solutions are removed from the solution set.
function prune_dominated_solutions!(problem::PricingProblem, newSolution::State, dominanceRelation::RSFP.AbstractDominance)
    keys_to_delete = State[]
    
    for s1 in keys(problem.solutionSet)
        dominance = dominance_check(dominanceRelation, newSolution, s1)
        if dominance == 1
            # newSolution dominates s1, so we mark s1 for deletion
            push!(keys_to_delete, s1)
        elseif dominance == -1
            # s1 dominates newSolution, so we can stop checking further
            return
        end
    end
    
    for k in keys_to_delete
        delete!(problem.solutionSet, k)
    end
end

# From the initial states, we expand by adding edges of different colors until we empty the solution set.
function optimalRainbowTree(problem::PricingProblem, t, dominanceRelation::RSFP.AbstractDominance)
    # Dummy states
    empty_cl = getColorListFromEdges(problem.instance.k, Tuple{Int, Int, Int}[])
    optState = State(0, empty_cl, BitSet(), Tuple{Int, Int, Int}[], -Inf)
    
    while !isempty(problem.solutionSet)
        # Take the state with the highest cost from the priority queue
        state = (Base.popfirst!(problem.solutionSet))[1] 

        # --- DOMINANCE CHECK ---
        prune_dominated_solutions!(problem, state, dominanceRelation)

        # --- STATE EXTENSION ---
        for i in 1:length(state.availableEdges._data)
            for edge in state.availableEdges._data[i]
                
                # If node is already visited, we can skip it
                if edge[2] in state.visitedNodes
                    continue
                end
                
                # Starting build the next state
                newCost = state.cost + problem.instance.lambda[edge[2]]

                newVisitedNodes = copy(state.visitedNodes)
                push!(newVisitedNodes, edge[2])
                
                newEdges = copy(state.edges)
                push!(newEdges, edge)
                
                newAvailable = copy(state.availableEdges)
                dropColor!(newAvailable, edge[3])
                pushColorList!(newAvailable, problem.instance.E[edge[2]])
                
                newState = State(
                    state.root, 
                    newAvailable, 
                    newVisitedNodes, 
                    newEdges, 
                    newCost
                )

                # If the new state has t edges, we get a primal solution
                if length(newState.edges) == t
                    # Keep track of the best primal solution found
                    if newState.cost > optState.cost
                        optState = newState
                    end
                else
                    # If the state is not complete, we add it to the solution set for further expansion
                    Base.push!(problem.solutionSet, newState => newState.cost)
                end
            end
        end
    end
    
    return optState
end

# The main function to solve the pricing problem. 
# Always call this function from the outside.
function solvePricingProblem(instance::PricingInstance, t::Int, dominanceRelation::RSFP.AbstractDominance)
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
    problem = baseRainbowTrees(newInstance)
    optSolution = optimalRainbowTree(problem, t, dominanceRelation)
    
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