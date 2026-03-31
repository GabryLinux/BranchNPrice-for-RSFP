using Test, RSFP
using DataStructures

@testset "CorrectJSONLoadingInstance" begin
    return
    # Test code for loading a correct JSON instance
    instance = PricingInstanceFromJSON("""{
    "V": 6,
    "K": 4,
    "t": 4,
    "lambda_nodes": [0.1, 0.8, 0.5, 0.9, 0.2, 0.7],
    "E": [
      [1, 2, 1], [1, 3, 2], [2, 3, 3], [2, 4, 4], 
      [3, 5, 1], [4, 5, 2], [5, 6, 3], [4, 6, 1]
    ]
}""")
    @test instance.n == 6
    @test instance.t == 4
    @test instance.k == 4
    @test instance.E[1] == [(2,1), (3,2)]
    @test instance.E[2] == [(3,3), (4,4)]
    @test instance.E[3] == [(5,1)]
    @test instance.E[4] == [(5,2), (6,1)]
    @test instance.E[5] == [(6,3)]
    @test instance.E[6] == []
    @test instance.lambda == [0.1, 0.8, 0.5, 0.9, 0.2, 0.7]

end


@testset "baseProblemTEST" begin
    return
    instance = PricingInstance(
        6, 
        4, 
        4, 
        Dict(
            1 => [(2,1), (3,2)], 
            2 => [(3,3), (4,4)], 
            3 => [(5,1)], 
            4 => [(5,2), (6,1)], 
            5 => [(6,3)], 
            6 => []
        ), 
        [0.1, 0.8, 0.5, 0.9, 0.2, 0.7]
    )
    problem = RSFP.baseProblem(instance)
    ordered_lambda = sort(instance.lambda)
    for i in 1:instance.n
        state = dequeue!(problem.solutionSet)
        @test state.cost == ordered_lambda[i]
    end

end


@testset "pricing_tests" begin
    include("pricing_tests.jl")
end
