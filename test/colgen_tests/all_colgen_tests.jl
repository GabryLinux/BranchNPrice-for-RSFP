using RSFP, Test, JuMP


@testset "colgen_dummy_init" begin
    
    instance = RSFP.RSFPInstance(
        1, 
        1, 
        1, 
        Dict(
            1 => Vector{Tuple{Int,Int,Int}}([(1, 1, 1)]), 
        )
    )
    colgen = RSFP.initColumnGeneration(RSFP.DummyCGInitialization(), instance)
    
    @test length(colgen.columns) == instance.n
    for i in 1:instance.n
        @test colgen.columns[i].cost == 0.0
        @test colgen.columns[i].nodes == BitSet([i])
    end
end

struct DummyPositivePricingAlgorithm <: RSFP.AbstractPricingAlgorithm end
mutable struct DummyNegativePricingAlgorithm <: RSFP.AbstractPricingAlgorithm 
    count::Int

    function DummyNegativePricingAlgorithm()
        new(0)
    end
end
function RSFP.solvePricingProblem(alg::DummyPositivePricingAlgorithm, instance::RSFPInstance, duals::Vector{Float64}, ctx::RSFP.colgenContext)
    return RSFP.Column(1.0, BitSet(1))  # Dummy column with positive cost (not improving)
end

function RSFP.solvePricingProblem(alg::DummyNegativePricingAlgorithm, instance::RSFPInstance, duals::Vector{Float64}, ctx::RSFP.colgenContext)
    if alg.count < 2
        alg.count+=1
        return RSFP.Column(-1.0, BitSet(1))  # Dummy column with negative cost (improving)
    end
    return RSFP.Column(1.0, BitSet(1))  # Dummy column with positive cost (not improving)
end

@testset "colgen_not_adding_positivecost_columns" begin
    instance = RSFP.RSFPInstance(
        2, 
        1, 
        1, 
        Dict(
            1 => Vector{Tuple{Int,Int,Int}}([(1, 2, 1)]), 
            2 => Vector{Tuple{Int,Int,Int}}([])
        )
    )
    node = RSFP.TreeNode(nothing, Vector{RSFP.TreeNode}(), Vector{RSFP.PricingConstraint}())
    colgen = RSFP.solveMasterProblem(node, RSFP.GlobalState([1], Inf, 0.0, instance), DummyPositivePricingAlgorithm())
    
    @test length(colgen.columns) == instance.n
end

@testset "colgen_adding_negativecost_columns" begin
    instance = RSFP.RSFPInstance(
        2, 
        1, 
        1, 
        Dict(
            1 => Vector{Tuple{Int,Int,Int}}([(1, 2, 1)]), 
            2 => Vector{Tuple{Int,Int,Int}}([])
        )
    )
    node = RSFP.TreeNode(nothing, Vector{RSFP.TreeNode}(), Vector{RSFP.PricingConstraint}())
    colgen = RSFP.solveMasterProblem(node, RSFP.GlobalState([1], Inf, 0.0, instance), DummyNegativePricingAlgorithm())
    
    @test length(colgen.columns) == instance.n + 2
    @test length(JuMP.all_variables(colgen.model)) == instance.n + 2
    @test length(JuMP.all_constraints(colgen.model, include_variable_in_set_constraints=false)) == instance.n
    constraints = JuMP.all_constraints(colgen.model, include_variable_in_set_constraints=false)
    all_vars = JuMP.all_variables(colgen.model)

    constr1 = constraints[1]
    last_var = all_vars[end]
    second_last_var = all_vars[end-1]

    @test JuMP.normalized_coefficient(constr1, last_var) == 1.0
    @test JuMP.normalized_coefficient(constr1, second_last_var) == 1.0
end


@testset "colgen_termination_on_optimality" begin
    instance = RSFP.RSFPInstance(
        6, 
        8,
        4, 
        Dict(
            1 => Vector{Tuple{Int,Int,Int}}([(1,2,1), (1,3,2)]), 
            2 => Vector{Tuple{Int,Int,Int}}([(2,3,3), (2,4,4)]), 
            3 => Vector{Tuple{Int,Int,Int}}([(3,5,1)]), 
            4 => Vector{Tuple{Int,Int,Int}}([(4,5,2), (4,6,1)]), 
            5 => Vector{Tuple{Int,Int,Int}}([(5,6,3)]), 
            6 => Vector{Tuple{Int,Int,Int}}([])
        ), 
    )
    node = RSFP.TreeNode(nothing, Vector{RSFP.TreeNode}(), Vector{RSFP.PricingConstraint}())
    colgen = RSFP.solveMasterProblem(node, RSFP.GlobalState([1], Inf, 0.0, instance), TimeLimitPricingAlgorithm())
    #column = solvePricingProblem(TimeLimitPricingAlgorithm(), instance, [-0.0, -0.0, 0.0, -1.0, -0.0, -1.0], RSFP.colgenContext(JuMP.Model(), instance, Vector{RSFP.Column}()))
    all_vars = JuMP.all_variables(colgen.model)

    # Valori corrispondenti
    all_values = value.(all_vars)

    # Stampa
    for (idx, var) in enumerate(all_vars)
        println("Variabile $idx: ", value(var))
    end

    # Stampa
    for (idx, var) in enumerate(all_vars)
        if value(var) == 1.0
            println(colgen.columns[idx].nodes)
        end
    end
end


@testset "colgen_termination_on_optimality_harder" begin
    return
    instance = RSFP.RSFPInstance(
        15,
        23,
        8,
        Dict(
            1 => Vector{Tuple{Int,Int,Int}}([(1, 3, 1), (1, 2, 3)]), 
            2 => Vector{Tuple{Int,Int,Int}}([(2, 4, 8), (2, 15, 1)]), 
            3 => Vector{Tuple{Int,Int,Int}}([(3, 5, 2), (3, 4, 5), (3, 10, 5)]), 
            4 => Vector{Tuple{Int,Int,Int}}([(4, 7, 7), (4, 11, 2)]), 
            5 => Vector{Tuple{Int,Int,Int}}([(5, 9, 3), (5, 6, 1), (5, 12, 6)]), 
            6 => Vector{Tuple{Int,Int,Int}}([(6, 13, 3)]), 
            7 => Vector{Tuple{Int,Int,Int}}([(7, 4, 7), (7, 8, 2)]), 
            8 => Vector{Tuple{Int,Int,Int}}([(8, 1, 4)]), 
            9 => Vector{Tuple{Int,Int,Int}}([(9, 13, 4), (9,14 ,1)]), 
            10 => Vector{Tuple{Int,Int,Int}}([(10 ,7 ,6)]), 
            11 => Vector{Tuple{Int,Int,Int}}([(11 ,12 ,6)]), 
            12 => Vector{Tuple{Int,Int,Int}}([(12 ,5 ,6), (12 ,9 ,1)]), 
            13 => Vector{Tuple{Int,Int,Int}}([(13 ,10 ,5)]) , 
            14 => Vector{Tuple{Int,Int,Int}}([(14 ,9 ,1)]) , 
            15 => Vector{Tuple{Int,Int,Int}}([(15 ,1 ,8)])  
        ),
    )
    node = RSFP.TreeNode(nothing, Vector{RSFP.TreeNode}(), Vector{RSFP.PricingConstraint}())
    colgen = RSFP.solveMasterProblem(node, RSFP.GlobalState([1], Inf, 0.0, instance), TimeLimitPricingAlgorithm())
    #column = solvePricingProblem(TimeLimitPricingAlgorithm(), instance, [-0.0, -0.0, 0.0, -1.0, -0.0, -1.0], RSFP.colgenContext(JuMP.Model(), instance, Vector{RSFP.Column}()))
    all_vars = JuMP.all_variables(colgen.model)

    # Valori corrispondenti
    all_values = value.(all_vars)

    # Stampa
    for (idx, var) in enumerate(all_vars)
        println("Variabile $idx: ", value(var))
    end

    # Stampa
    for (idx, var) in enumerate(all_vars)
        if value(var) == 1.0
            println(colgen.columns[idx].nodes)
        end
    end
end