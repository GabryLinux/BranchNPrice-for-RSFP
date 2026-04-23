using JuMP 
import RSFP, GLPK, HiGHS



############################ JuMP SOLVER INITIALIZATION ############################

function modelInitialization()
    model = JuMP.Model(HiGHS.Optimizer)
    set_optimizer(
        model, 
        optimizer_with_attributes(
            HiGHS.Optimizer, 
            "threads" => 1                              # 1 thread because models will be usually small
        )
    )

    set_attribute(model, "presolve", "off")             # Don't rebuild the model at each iteration
    set_attribute(model, "solver", "simplex")           # Use the primal simplex for more stable duals
    set_attribute(model, "simplex_strategy", 2)         # 2 = dual
    set_attribute(model, "parallel", "off")             # Avoid overhead
    set_attribute(model, "output_flag", false)          # Nonactive outputs
    return model
end
######################################################################################

##################################### COLUMN GENERATION LOGIC #####################################

# Column Generation initialized using the DummyCGInitialization strategy: 
# it creates a column for each vertex, i.e., a rainbow tree of cardinality 1 covering only that vertex.
function initColumnGeneration(::DummyCGInitialization, instance::RSFPInstance)
    model = modelInitialization()
    columns = Vector{Column}()

    for i in 1:instance.n
        nodes = BitSet()           
        push!(nodes, i)     
        push!(columns, Column(0.0, nodes, Vector{Tuple{Int, Int, Int}}()))  # Dummy column with cost 0 and no edges
    end
    
    # Column initialization
    n_cols = length(columns)
    @variable(model, 0 <= theta[1:n_cols] <= 1)
    
    # Constraints initialization
    for i in 1:instance.n
        @constraint(model, sum(theta[j] for (j, col) in enumerate(columns) if i in col.nodes) >= 1)
    end
    
    # Objective initialization
    @objective(model, Min, sum(theta[j] for (j, col) in enumerate(columns)))
    
    return colgenContext(model, instance, columns)
end

function solveMasterProblem(node::RSFP.BranchNode, globalState::RSFP.GlobalState, pricingAlg::AbstractPricingAlgorithm)
    # Problem preprocessing (e.g., update the instance based on the branching decisions taken to reach this node)

    colgen = initColumnGeneration(DummyCGInitialization(), RSFP.getInstance(node.instance))
    @info "Starting column generation..."
    while true
        JuMP.optimize!(colgen.model)
        duals = JuMP.shadow_price.(JuMP.all_constraints(colgen.model, include_variable_in_set_constraints=false))
        newColumn = solvePricingProblem(pricingAlg, colgen.instance, duals, colgen)

        # Add additional stopping criterion (e.g. the dual-primal gap with lagrangian relaxation)
        if newColumn.cost >= -0.0001
            # Checking if exact pricing can find an improving column before stopping the column generation process
            newColumn, primalDualGap = solvePricingProblem(TimeLimitPricingAlgorithm(10.0, 1e-6), colgen.instance, duals, colgen)
            @info "Try to find an improving column.\nPricing Primal-Dual Gap: $primalDualGap"
            if primalDualGap < 0.05 && newColumn.cost >= -0.0001
                
                break
            end
            if newColumn.cost >= -0.0001
                #@info "Heuristics Failing. Trying with exact pricing algorithm...\nActual Duals: $duals"
                newColumn = solvePricingProblem(ExactPricingAlgorithm(1e-2), colgen.instance, duals, colgen)
                break
            end
        end

        push!(colgen.columns, newColumn)
        @info "Master Problem Value: $(JuMP.objective_value(colgen.model)).\nNumber of columns: $(length(colgen.columns))."
        var = @variable(colgen.model, lower_bound=0, upper_bound=1)
        constraints = JuMP.all_constraints(colgen.model, include_variable_in_set_constraints=false)
        for (i, constr) in enumerate(constraints)
            if i in newColumn.nodes
                set_normalized_coefficient(constr, var, 1)
            end
        end
        JuMP.set_objective_coefficient(colgen.model, var, 1.0)
    end
    
    return colgen
end

function getMasterSolutionValue(colgenCtx::colgenContext)
    return JuMP.objective_value(colgenCtx.model)
end

function getMasterSolution(colgenCtx::colgenContext)
    return [colgenCtx.columns[i].edges for (i, var) in enumerate(JuMP.all_variables(colgenCtx.model)) if JuMP.value(var) >= 1 - 1e-6]
end

##################################################################################################################


########################################### PRICING PROBLEM SOLVERS ###########################################
# Implement the logic to solve the pricing problem using the provided state and duals
function solvePricingProblem(::AbstractPricingAlgorithm, ::RSFPInstance, ::Vector{Float64}, ::BranchNode)
    # Implement the logic to solve the pricing problem using the provided state and duals
    # This function should return a new column (rainbow tree) with its reduced cost
    # For now, we return a dummy column with a positive cost to indicate no improvement
    error("NOT IMPLEMENTED!")
end

# Pricing solver based on the pruning strategy TimeoutExtremePruning
function solvePricingProblem(tlpa::TimeLimitPricingAlgorithm, instance::RSFPInstance, duals::Vector{Float64}, colgenCtx::RSFP.colgenContext)
    pricingInstance = Pricing.PricingInstance(
        instance.n,
        instance.k,
        instance.E,
        -duals,
    )   
    pr = Pricing.TimeoutExtremePruning(pricingInstance, tlpa.MAX_SECONDS, tlpa.epsilon)
    results = Pricing.solvePricingProblem(pricingInstance, pr)
    sortedResults = sort(results, by = r -> r.cost, rev = true)
    sortedResults = filter(r -> !isinf(r.cost), sortedResults)  # Filter out infeasible solutions
    bestState = sortedResults[1]
    
    return (Column(1 -bestState.cost, bestState.visitedNodes, bestState.edges), pr.PrimalDualGap)
end



function solvePricingProblem(hpa::HeuristicPricingAlgorithm, instance::RSFPInstance, duals::Vector{Float64}, colgenCtx::RSFP.colgenContext)
    pricingInstance = Pricing.PricingInstance(
        instance.n,
        instance.k,
        instance.E,
        -duals,
    )

    results = Pricing.solvePricingProblem(pricingInstance, Pricing.ExactEpsilonPruning(pricingInstance, hpa.epsilon, Pricing.GreedyDominance()))
    sortedResults = sort(results, by = r -> r.cost, rev = true)
    bestState = sortedResults[1]
    
    return Column(1 -bestState.cost, bestState.visitedNodes, bestState.edges)
end

function solvePricingProblem(epa::ExactPricingAlgorithm, instance::RSFPInstance, duals::Vector{Float64}, colgenCtx::RSFP.colgenContext)
    pricingInstance = Pricing.PricingInstance(
        instance.n,
        instance.k,
        instance.E,
        -duals,
    )

    results = Pricing.solvePricingProblem(pricingInstance, Pricing.ExactEpsilonPruning(pricingInstance, 1e-6, Pricing.ExactDominance()))
    sortedResults = sort(results, by = r -> r.cost, rev = true)
    bestState = sortedResults[1]
    
    return Column(1 -bestState.cost, bestState.visitedNodes, bestState.edges)
end
####################################################################################################################
