using RSFP
using DataStructures



############################################## DATA STRUCTURES ################################################

struct State
    root::Int # Root of the tree
    availableEdges::Vector{Tuple{Int, Int, Int}} # List of available edges that can be added to the tree
    edges::Vector{Tuple{Int, Int, Int}} # List of edges currently in the tree
    cost::Float64 # Cost of the current state
end

struct PricingProblem
    instance::PricingInstance # The pricing instance
    priceTraslation::Float64 # Used to get nonnegative prices
    solutionSet::PriorityQueue{State, Float64} # Set of all active solutions ordered with their cost
end

##############################################################################################################

include("PricingDominance.jl")

################################################ ALGORITHMS ##################################################

# Function to initialize the solutions set, creating a state for each vertex as root of the tree
function baseRainbowTrees(instance::PricingInstance)
    # The priority queue is in descending order of price (since we want to maximize it).
    solutionSet = PriorityQueue{State, Float64}( Base.Order.Reverse )

    for v in 1:instance.n
        available = Tuple{Int, Int, Int}[]
        for (in, out, color) in instance.E[v]
            push!(available, (in, out, color))
        end

        initial_cost = instance.lambda[v]
        
        state = State(v, available, Tuple{Int, Int, Int}[], initial_cost)
        
        Base.push!(solutionSet, state => initial_cost)
    end

    return PricingProblem(instance, 0.0, solutionSet)
end

# Main DP function to compute the optimal rainbow tree
function optimalRainbowTree(problem::PricingProblem, t, dominanceRelation::RSFP.AbstractDominance)
    # Dummy state
    optState = State(0, Tuple{Int, Int, Int}[], Tuple{Int, Int, Int}[], -Inf)
    
    while !isempty(problem.solutionSet)
        state = (Base.popfirst!(problem.solutionSet))[1]

        # Checking for dominance
        for s1 in keys(problem.solutionSet)
            dominance = dominance_check(dominanceRelation, state, s1)
            # If state dominates s1, we remove s1 from the solution set.
            if dominance == 1
                delete!(problem.solutionSet, s1)
            # If s1 dominates state, we skip to the next iteration.
            elseif dominance == -1
                continue
            end
        end

        for (u_curr, v_curr, color_curr) in state.availableEdges
            # Edge set with the new edge (u_curr, v_curr, color_curr) added
            newEdges = [state.edges; (u_curr, v_curr, color_curr)]

            newCost = state.cost + problem.instance.lambda[v_curr]

            # If we reached the correct cardinality, we check if it's the best solution found so far
            if length(newEdges) == t
                if newCost > optState.cost
                    optState = State(state.root, Tuple{Int, Int, Int}[], newEdges, newCost)
                end
                continue
            end

            # Update available edges
            potentialEdges = [state.availableEdges; problem.instance.E[v_curr]]

            # Check for infeasible available edges (no cycles allowed, no repeated colors allowed)
            vertexSet = Set{Int}([state.root])
            colorSet = Set{Int}()
            for (_, v, c) in newEdges
                push!(vertexSet, v)
                push!(colorSet, c)
            end
            newAvailableEdges = filter(e -> !(e[2] in vertexSet) && !(e[3] in colorSet), potentialEdges)

            # Add the new state
            newState = State(state.root, newAvailableEdges, newEdges, newCost)
            Base.push!(problem.solutionSet, newState => newCost)
        end
    end
    
    return optState
end


function solvePricingProblem(instance::PricingInstance, t::Int, dominanceRelation::RSFP.AbstractDominance)
    minLambda = minimum(instance.lambda)
    minLambda = min(minLambda, 0.0) # We only care about negative values for the translation
    newInstance = instance
    if minLambda < 0
        newLambda = [l + abs(minLambda) for l in instance.lambda]
        newInstance =  PricingInstance(
            instance.n, 
            instance.k, 
            instance.E, 
            newLambda
        )
    end
    problem = baseRainbowTrees(newInstance)
    optSolution = optimalRainbowTree(problem, t, dominanceRelation)
    retraslated_optSolution = State(
        optSolution.root, 
        optSolution.availableEdges, 
        optSolution.edges, 
        optSolution.cost - (t + 1) * abs(minLambda)
    )
    return retraslated_optSolution
end

