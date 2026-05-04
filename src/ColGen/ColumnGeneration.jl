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
    
    return colgenContext(model, instance, columns, vars, 0.05) # 0.05
end

function solveMasterProblem(node::RSFP.BranchNode, globalState::RSFP.GlobalState, pricingAlg::AbstractPricingAlgorithm)
    # Problem preprocessing (e.g., update the instance based on the branching decisions taken to reach this node)

    colgen = initColumnGeneration(DummyCGInitialization(), globalState.instance)
    #@info "Starting column generation..."

    # Adding columns from pool
    colsFromPool = RSFP.getColumnsFromPool(globalState.colPool, node.transformations)
    for col in colsFromPool
        addColumnToModel!(colgen, col)
        push!(colgen.columns, col)
    end
    println("Column Saved:", length(colsFromPool))

    while true
        JuMP.optimize!(colgen.model)
        obj_val = JuMP.objective_value(colgen.model)
        original_duals = JuMP.shadow_price.(JuMP.all_constraints(colgen.model, include_variable_in_set_constraints=false))
        duals = RSFP.stabilizedLambda(colgen.stabilization, original_duals)
        newInstance = RSFP.transformInstance(deepcopy(globalState.instance), node.transformations, duals)
        newColumn = solvePricingProblem(pricingAlg, newInstance)
        if isinf(newColumn.cost)
            break
        end
        true_rc = 1.0 - sum(original_duals[i] for i in newColumn.nodes)
        lb = obj_val + min(true_rc, 0)

        if lb > globalState.upperbound + 1e-6
            println("Node pruned by upper bound: LB = $lb, UB = $(globalState.upperbound)")
            break
        end
        RSFP.updateStabilityCenter!(colgen.stabilization, lb, duals)

        if newColumn.cost >= -1e-6 || isinf(newColumn.cost)
            newColumn = solvePricingProblem(ExactPricingAlgorithm(1e-1), newInstance)

            if newColumn.cost >= -1e-6 || isinf(newColumn.cost)
                @info "Columns : $(length(colgen.columns))"
                break
            end
        end
        #detrasformo la colonna 
        detransformedColumn = RSFP.detransformColumn(newColumn, node.transformations)
        if length(detransformedColumn.nodes) > globalState.instance.k + 1
            error("""
            Generated column with more than $(globalState.instance.k + 1) nodes. 
            Original Column nodes: $(newColumn.nodes), 
            Detrasformed Column nodes: $(detransformedColumn.nodes),
            Transformation: $(node.transformations).
            Vertex colors in original instance: $(newInstance.vertexColors[1]),
            Edges in instance: $(newInstance.E[1]),
            Edges in column: $(newColumn.edges)
            """)
        end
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

function getMasterSolution(colgenCtx::colgenContext)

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
function solvePricingProblem(tlpa::TimeLimitPricingAlgorithm, pricingInstance::RSFPInstance)
    pr = Pricing.TimeoutExtremePruning(pricingInstance, tlpa.MAX_SECONDS, tlpa.epsilon)
    results = Pricing.solvePricingProblem(pricingInstance, pr)
    sortedResults = sort(results, by = r -> r.cost, rev = true)
    sortedResults = filter(r -> !isinf(r.cost), sortedResults)  # Filter out infeasible solutions
    bestState = sortedResults[1]
    
    return Column(1 -bestState.cost, bestState.visitedNodes, bestState.edges)
end



function solvePricingProblem(hpa::HeuristicPricingAlgorithm, pricingInstance::Pricing.PricingInstance)
    #println("HEURISTIC Vertex colors in transformed instance: ", pricingInstance.vertexColors, "\n\n\n\n\n")
    results = Pricing.solvePricingProblem(pricingInstance, Pricing.ExactEpsilonPruning(pricingInstance, hpa.epsilon, Pricing.GreedyDominance()))
    sortedResults = sort(results, by = r -> r.cost, rev = true)
    bestState = sortedResults[1]
    
    return Column(1 -bestState.cost, bestState.visitedNodes, bestState.edges)
end

function solvePricingProblem(epa::ExactPricingAlgorithm, pricingInstance::Pricing.PricingInstance)
    #println("EXACT Vertex colors in transformed instance: ", pricingInstance.vertexColors, "\n\n\n\n\n")
    results = Pricing.solvePricingProblem(pricingInstance, Pricing.ERP(pricingInstance, epa.epsilon, 1e-1))
    sortedResults = sort(results, by = r -> r.cost, rev = true)
    bestState = sortedResults[1]
    
    return Column(1 -bestState.cost, bestState.visitedNodes, bestState.edges)
end
####################################################################################################################

###################################### INSTANCE TRANSFORMATION LOGIC #####################################

function transformInstance(instance::RSFPInstance, transformations::Vector{AbstractPricingConstraint}, lambdas::Vector{Float64})
    transformedInstance = Pricing.PricingInstance(
        instance.n,
        instance.k,
        instance.vertexK,
        instance.E,
        -lambdas,
        instance.vertexColors,
    )
    
    for transformation in transformations # Applichiamo le trasformazioni in ordine inverso per detrasformare correttamente
        transformedInstance = RSFP.transformInstance(transformedInstance, transformation)
    end
    return transformedInstance
end

function transformInstance(instance::RSFP.Pricing.PricingInstance, trans::NodesTogether)
    # 1. Copia profonda per non sporcare i rami paralleli dell'albero di ricerca
    inst = deepcopy(instance)
    u, v = trans.node1, trans.node2
    newEdges = Dict{Int, Vector{Tuple{Int, Int, Int}}}()
    for vertex in keys(inst.E)
        newEdges[vertex] = Vector{Tuple{Int, Int, Int}}()
    end

    color = 0
    for (in, out, c) in union(instance.E[u], instance.E[v])
        if out == v && in == u || out == u && in == v
            color = c
            break
        end
    end

    if color == 0
        error("Error: No edge found between nodes $u and $v in the original instance. $u arcs are $(inst.E[u]) and $v arcs are $(inst.E[v])")
    end

    # Aggiorno i profitti
    inst.lambda[u] += inst.lambda[v]
    inst.lambda[v] = 0.0

    # Aggrego i colori
    vertexColors = deepcopy(inst.vertexColors)
    u_colors = copy(vertexColors[u])
    v_colors = copy(vertexColors[v])
    union!(u_colors, v_colors)
    vertexColors[u] = u_colors
    push!(vertexColors[u], color) # Aggiungo il colore dell'arco che unisce u e v alla lista dei colori di u (che ora è un sottoinsieme di quelli di v)


    # Aggiungo tutti gli altri archi che non coinvolgono u o v
    for vertex in keys(inst.E)
        for (in, out, id) in inst.E[vertex]
            if in != v && out != v
                push!(newEdges[vertex], (in, out, id))
            end
        end
    end

    # Aggiungiamo gli archi uscenti da v a u
    for (in, out, id) in inst.E[v]
        if in != out
            push!(newEdges[u], (u, out, id))
        end
        #deleteat!(inst.E[v], findfirst(x -> x == (in, out, id), inst.E[v]))
    end
    # Aggiungiamo gli archi entranti a v su u
    for vertex in keys(inst.E)
        for (in, out, id) in inst.E[vertex]
            if out == v && in != out
                push!(newEdges[vertex], (in, u, id))
                #deleteat!(inst.E[vertex], findfirst(x -> x == (in, out, id), inst.E[vertex]))
            end
        end
    end
    # Aggiungiamo gli archi uscenti da u
    for (in, out, id) in inst.E[u]
        if in != out
            push!(newEdges[u], (in, out, id))
        end
    end
    

    #Rimuoviamo la lista di adiacenza di v
    inst.E[v] = Tuple{Int, Int, Int}[]

    return RSFP.Pricing.PricingInstance(
        inst.n,            
        inst.k,             
        inst.vertexK,       
        newEdges,           
        inst.lambda,        
        vertexColors,
    )
end

function transformInstance(old_inst::RSFP.Pricing.PricingInstance, trans::NodesSeparated)
    # 1. Recuperiamo l'istanza originale
    
    # 2. CLONIAMO il vettore dei colori per non modificare l'originale
    # Usiamo copy() su ogni elemento per avere BitSet indipendenti
    new_colors = [copy(c) for c in old_inst.vertexColors]
    
    u, v = trans.node1, trans.node2
    #println("Separating nodes $u and $v by assigning them a new unique color.")
    # 3. Definiamo il nuovo colore unico
    # Se vertexK è l'indice massimo attuale, il nuovo colore è vertexK + 1
    new_color_idx = old_inst.vertexK + 1 + old_inst.k  # Assicuriamoci di non sovrapporre con i colori esistenti

    # 4. Assegniamo il colore (modificando solo la nostra copia locale new_colors)
    push!(new_colors[u], new_color_idx)
    push!(new_colors[v], new_color_idx)
    
    # 5. Prepariamo l'oggetto per il backtracking (se necessario)
    # Salviamo i colori originali per poterli ripristinare
    transformation = NodeSeparatedTransformation(u, v, copy(old_inst.vertexColors[u]), copy(old_inst.vertexColors[v]))

    # 6. Creiamo la nuova istanza con i dati aggiornati
    return RSFP.Pricing.PricingInstance(
        old_inst.n,            
        old_inst.k,             # k aggiornato
        old_inst.vertexK + 1,   # vertexK aggiornato
        old_inst.E,             # Gli archi rimangono gli stessi (riferimento ok)
        old_inst.lambda,        # I profitti rimangono gli stessi
        new_colors,              # Il nuovo vettore di BitSet indipendenti
    )

end