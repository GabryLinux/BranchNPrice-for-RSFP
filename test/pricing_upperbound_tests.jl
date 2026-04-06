using RSFP, Test

include("../src/Types.jl")

@testset "greatest_nodes_upperbound" begin
    instance = RSFP.PricingInstance(
        6, 
        4, 
        Dict(
            1 => [(1,2,1), (1,3,2)], 
            2 => [(2,3,3), (2,4,4)], 
            3 => [(3,5,1)], 
            4 => [(4,5,2), (4,6,1)], 
            5 => [(5,6,3)], 
            6 => []
        ), 
        [0.1, 0.8, 0.5, 0.9, 0.2, 0.7]
    )
    
    problem = RSFP.PricingProblem(instance, 0.0, PriorityQueue{RSFP.State, Float64}(Base.Order.Reverse))
    state = RSFP.State(1, RSFP.getColorListFromEdges(instance.k, instance.E[1]), BitSet([1]), Tuple{Int, Int, Int}[], instance.lambda[1])
    t = 3
    ub = RSFP.GreatestNodesUpperbound(t)
    ubb = RSFP.compute_upperbound(ub, state, instance)
    @test ubb ≈ 0.1 + 0.8 + 0.9 + 0.7 atol=1e-6
end

@testset "greatest_reachable_nodes_upperbound" begin
    instance = RSFP.PricingInstance(
        6, 
        4, 
        Dict(
            1 => [(1,2,1), (1,3,2)], 
            2 => [(2,3,3), (2,4,4)], 
            3 => [(3,5,1)], 
            4 => [(4,5,2), (4,6,1)], 
            5 => [(5,6,3)], 
            6 => []
        ), 
        [0.1, 0.8, 0.5, 0.9, 0.2, 0.7]
    )
    
    problem = RSFP.PricingProblem(instance, 0.0, PriorityQueue{RSFP.State, Float64}(Base.Order.Reverse))
    state = RSFP.State(1, RSFP.getColorListFromEdges(instance.k, instance.E[1]), BitSet([1]), Tuple{Int, Int, Int}[], instance.lambda[1])
    t = 3
    ub = RSFP.initGRNUpperbound(instance, t)
    
    ubb = RSFP.compute_upperbound(ub, state, instance)
    @test ubb ≈ 0.1 + 0.9 + 0.8 + 0.7 atol=1e-6

    # Add the node 3 to the state and recompute the upper bound
    new_state = RSFP.State(3, RSFP.getColorListFromEdges(instance.k, instance.E[3]), BitSet([1, 3]), Tuple{Int, Int, Int}[(1,3,2)], instance.lambda[1] + instance.lambda[3])
    ub.t = 1 # Update the upper bound to consider only 2 more steps
    ubb2 = RSFP.compute_upperbound(ub, new_state, instance)
    @test ubb2 ≈ 0.1 + 0.5 atol=1e-6
end