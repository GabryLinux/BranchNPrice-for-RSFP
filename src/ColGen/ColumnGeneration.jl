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
    set_attribute(model, "solver", "ipm")           # Use the primal simplex for more stable duals
    set_attribute(model, "simplex_strategy", 2)         # 2 = dual
    set_attribute(model, "parallel", "off")             # Avoid overhead
    set_attribute(model, "output_flag", false)          # Nonactive outputs
    set_attribute(model, "primal_feasibility_tolerance", 1e-8)
    set_attribute(model, "dual_feasibility_tolerance", 1e-8)
    return model
end
######################################################################################

##################################### COLUMN GENERATION LOGIC #####################################

# Column Generation initialized using the DummyCGInitialization strategy: 
# it creates a column for each vertex, i.e., a rainbow tree of cardinality 1 covering only that vertex.
function initColumnGeneration(::DummyCGInitialization, instance::RSFPInstance)
    model = modelInitialization()
    columns = Vector{Column}()
    vars = Vector{JuMP.VariableRef}()
    for i in 1:instance.n
        nodes = BitSet()           
        push!(nodes, i)     
        push!(columns, Column(-1.0, nodes, Vector{Tuple{Int, Int, Int}}()))  # Dummy column with cost 1 and no edges
    end
    
    # Column initialization
    n_cols = length(columns)
    for i in 1:n_cols
        var = @variable(model, lower_bound = 0, upper_bound = 1, base_name = "theta_$i")
        push!(vars, var)
    end
    
    
    # Constraints initialization
    for i in 1:instance.n
        @constraint(model, sum(vars[j] for (j, col) in enumerate(columns) if i in col.nodes) >= 1)
    end
    
    # Objective initialization
    @objective(model, Min, sum(vars[j] for (j, col) in enumerate(columns)))
    
    return colgenContext(model, instance, columns, vars, 0.2) # 0.05
end

function solveMasterProblem(node::RSFP.BranchNode, globalState::RSFP.GlobalState, pricingAlg::AbstractPricingAlgorithm)
    # Problem preprocessing (e.g., update the instance based on the branching decisions taken to reach this node)

    colgen = initColumnGeneration(DummyCGInitialization(), RSFP.getInstance(node.instance))
    #@info "Starting column generation..."

    # Adding columns from pool
    colsFromPool = RSFP.getColumnsFromPool(globalState.colPool, node.instance)
    for col in colsFromPool
        addColumnToModel!(colgen, col)
        push!(colgen.columns, col)
    end
    println("Column Saved:", length(colsFromPool))

    while true
        JuMP.optimize!(colgen.model)
        obj_val = JuMP.objective_value(colgen.model)
        duals = JuMP.shadow_price.(JuMP.all_constraints(colgen.model, include_variable_in_set_constraints=false))
        #duals = RSFP.stabilizedLambda(colgen.stabilization, duals)

        newColumn = solvePricingProblem(pricingAlg, colgen.instance, duals, colgen)
        lb = obj_val + min(newColumn.cost, 0)  # lower bound lagrangiano (scrivere l'equazione corretta)

        if lb > globalState.upperbound + 1e-6
            println("Node pruned by upper bound: LB = $lb, UB = $(globalState.upperbound)")
            break
        end
        RSFP.updateStabilityCenter!(colgen.stabilization, lb, duals)

        if newColumn.cost >= -1e-6
            newColumn = solvePricingProblem(ExactPricingAlgorithm(1e-2), colgen.instance, duals, colgen)
            if newColumn.cost >= -1e-6
                @info "Columns : $(length(colgen.columns))"
                
                break
            end
        end
        #detrasformo la colonna 
        detransformedColumn = RSFP.detransformColumn(newColumn, node.instance)

        push!(colgen.columns, detransformedColumn)
        #@info "Master Problem Value: $(JuMP.objective_value(colgen.model)).\nNumber of columns: $(length(colgen.columns))."
        addColumnToModel!(colgen, detransformedColumn)
        addColumn!(globalState.colPool, RSFP.OriginalPricing(globalState.instance), detransformedColumn)
    end
    
    return colgen
end

function addColumnToModel!(colgen::colgenContext, newColumn::Column)
        var = @variable(colgen.model, lower_bound=0, upper_bound=1)
        push!(colgen.vars, var)
        constraints = JuMP.all_constraints(colgen.model, include_variable_in_set_constraints=false)
        for (i, constr) in enumerate(constraints)
            if i in newColumn.nodes
                set_normalized_coefficient(constr, var, 1)
            end
        end
        JuMP.set_objective_coefficient(colgen.model, var, 1.0)
end

function getMasterSolutionValue(colgenCtx::colgenContext)
    return JuMP.objective_value(colgenCtx.model)
end

function getMasterSolution(colgenCtx::colgenContext, tp::TransformedPricing)

    col_indices = [i for i in 1:length(colgenCtx.vars) if JuMP.value(colgenCtx.vars[i]) >= 1 - 1e-6]
    active_cols = colgenCtx.columns[col_indices]
    #println([col.nodes for col in active_cols])
    #println([col.edges for col in active_cols])
    # Restituisce le colonne completamente detrasformate
    #verteces = [RSFP.detransformColumn(c, tp).nodes for c in active_cols]
    verteces = [c.nodes for c in active_cols]
    return verteces
    #findOriginalEdges
end

function getMasterSolution(colgenCtx::colgenContext, tp::OriginalPricing)
    col_indices = [i for i in 1:length(colgenCtx.vars) if JuMP.value(colgenCtx.vars[i]) >= 1 - 1e-6]
    active_cols = colgenCtx.columns[col_indices]
    #println([col.nodes for col in active_cols])
    #println([col.edges for col in active_cols])
    # Restituisce le colonne completamente detrasformate
    verteces = [c.nodes for c in active_cols]
    return verteces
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
        instance.vertexK,
        instance.E,
        -duals,
        instance.vertexColors,
    )
    pr = Pricing.TimeoutExtremePruning(pricingInstance, tlpa.MAX_SECONDS, tlpa.epsilon)
    results = Pricing.solvePricingProblem(pricingInstance, pr)
    sortedResults = sort(results, by = r -> r.cost, rev = true)
    sortedResults = filter(r -> !isinf(r.cost), sortedResults)  # Filter out infeasible solutions
    bestState = sortedResults[1]
    
    return Column(1 -bestState.cost, bestState.visitedNodes, bestState.edges)
end



function solvePricingProblem(hpa::HeuristicPricingAlgorithm, instance::RSFPInstance, duals::Vector{Float64}, colgenCtx::RSFP.colgenContext)
    pricingInstance = Pricing.PricingInstance(
        instance.n,
        instance.k,
        instance.vertexK,
        instance.E,
        -duals,
        instance.vertexColors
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
        instance.vertexK,
        instance.E,
        -duals,
        instance.vertexColors
    )
     #println(instance.vertexColors)
    results = Pricing.solvePricingProblem(pricingInstance, Pricing.ExactEpsilonPruning(pricingInstance, 1e-1))
    sortedResults = sort(results, by = r -> r.cost, rev = true)
    bestState = sortedResults[1]
    
    return Column(1 -bestState.cost, bestState.visitedNodes, bestState.edges)
end
####################################################################################################################
