using JuMP 
import RSFP, GLPK, HiGHS

const solver = HiGHS.Optimizer



# From a pricing state, it returns the corresponding column with its reduced cost to be added to the master problem.
function getColumnFromPricingState(state::RSFP.State)
    return Column(state.cost, [i in state.visitedNodes ? 1 : 0 for i in 1:length(state.visitedNodes) - 1])
end


function initColumnGeneration(init::DummyCGInitialization, instance::RSFPInstance)
    model = JuMP.Model(solver)
    set_optimizer(
        model, 
        optimizer_with_attributes(
            HiGHS.Optimizer, 
            "threads" => 1  # Nota: è "threads", non "GLP_PARAM_THREADS" (quello è per GLPK)
        )
    )

    set_attribute(model, "presolve", "off")             # Non ricostruire il problema
    set_attribute(model, "solver", "simplex")           # Usa il primal simplex per avere duali più stabili
    set_attribute(model, "simplex_strategy", 2)         # 2 = duale
    set_attribute(model, "parallel", "off")             # Evita overhead
    set_attribute(model, "output_flag", true)  # Attiva output per vedere errori

    columns = Vector{Column}()
    for i in 1:instance.n
        nodes = BitSet()           # Set vuoto
        push!(nodes, i)            # Aggiunge solo il vertice i
        push!(columns, Column(0.0, nodes))
    end
    
    n_cols = length(columns)
    @variable(model, 0 <= theta[1:n_cols] <= 1)
    
    # Vincoli di copertura (un vincolo per vertice)
    for i in 1:instance.n
        @constraint(model, sum(theta[j] for (j, col) in enumerate(columns) if i in col.nodes) >= 1)
    end
    
    @objective(model, Min, sum(theta[j] for (j, col) in enumerate(columns)))
    
    return colgenContext(model, instance, columns)
end

# Implement the logic to solve the pricing problem using the provided state and duals
function solvePricingProblem(::AbstractPricingAlgorithm, ::RSFPInstance, ::Vector{Float64}, ::TreeNode)
    # Implement the logic to solve the pricing problem using the provided state and duals
    # This function should return a new column (rainbow tree) with its reduced cost
    # For now, we return a dummy column with a positive cost to indicate no improvement
    return Column(1.0, BitSet(1))  # Dummy column with positive cost (not improving)
end

function solvePricingProblem(::TimeLimitPricingAlgorithm, instance::RSFPInstance, duals::Vector{Float64}, colgenCtx::RSFP.colgenContext)
    pricingInstance = RSFP.PricingInstance(
        instance.n,
        instance.k,
        instance.edges,
        -duals,
    )

    print("\n\n\n\n\n\nENTERED!\n\n\n\n\n")

    results = RSFP.solveAllT(pricingInstance, instance.k, RSFP.NoPruning(1))
    bestState = RSFP.State(1, getColorListFromEdges(1, []), BitSet(), Vector{Tuple{Int,Int,Int}}[], -Inf)
    for state in results
        for (i, column) in enumerate(colgenCtx.columns)
            if all(column.nodes == state.visitedNodes)  # Verifica se la colonna è già presente
                continue
            end
        end 
        if state.cost > bestState.cost
            bestState = state
        end
    end
    return Column(1 -bestState.cost, bestState.visitedNodes)
end

# TODO: A COLUMN MUST BE MADE OF BITSET, NOT VECTOR{INT} (TO BE MORE EFFICIENT)
function solveMasterProblem(node::RSFP.TreeNode, globalState::RSFP.GlobalState, pricingAlg::AbstractPricingAlgorithm)
    # Problem preprocessing (e.g., update the instance based on the branching decisions taken to reach this node)

    colgen = initColumnGeneration(DummyCGInitialization(), globalState.instance)

    while true
        JuMP.optimize!(colgen.model)

        # 1. Verifica lo stato della soluzione
        status = termination_status(colgen.model)
        println("Termination status: ", status)

        # 2. Verifica se c'è una soluzione
        if has_values(colgen.model)
            println("Soluzione disponibile")
        else
            println("NESSUNA soluzione disponibile")
        end

        # 3. Verifica se ci sono duali
        if has_duals(colgen.model)
            println("Duali disponibili")
        else
            println("NESSUN duale disponibile")
        end

        # 4. Verifica il primal status
        pri_status = primal_status(colgen.model)
        println("Primal status: ", pri_status)

        # 5. Verifica il dual status

        
        duals = JuMP.shadow_price.(JuMP.all_constraints(colgen.model, include_variable_in_set_constraints=false))
        print("Duals: ", duals, "\n")
        newColumn = solvePricingProblem(pricingAlg, colgen.instance, duals, colgen)
        print("Column added: ", newColumn.nodes, "\n")


        # Add additional stopping criterion (e.g. the dual-primal gap with lagrangian relaxation)
        if newColumn.cost >= 0
            break
        end

        push!(colgen.columns, newColumn)
        var = @variable(colgen.model, lower_bound=0, upper_bound=1)
        constraints = JuMP.all_constraints(colgen.model, include_variable_in_set_constraints=false)
        for (i, constr) in enumerate(constraints)
            if i in newColumn.nodes
                set_normalized_coefficient(constr, var, 1)
            end
            num = length(JuMP.constraint_object(constr).func.terms)
            println("Constraint ", i, " has ", num, " terms after adding new column")
        end
        JuMP.set_objective_coefficient(colgen.model, var, 1.0)
        print("Objective has ", length(JuMP.objective_function(colgen.model).terms), " terms after adding new column\n")
    end
    
    return colgen
end



