using Test, RSFP
using DataStructures

@testset "CorrectJSONLoadingInstance" begin
    # Test code for loading a correct JSON instance
    instance = PricingInstanceFromJSON("""{
    "V": 6,
    "K": 4,
    "lambda_nodes": [0.1, 0.8, 0.5, 0.9, 0.2, 0.7],
    "E": [
      [1, 2, 1], [1, 3, 2], [2, 3, 3], [2, 4, 4], 
      [3, 5, 1], [4, 5, 2], [5, 6, 3], [4, 6, 1]
    ]
}""")
    @test instance.n == 6
    @test instance.k == 4
    @test instance.E[1] == [(1,2,1), (1,3,2)]
    @test instance.E[2] == [(2,1,1), (2,3,3), (2,4,4)]
    @test instance.E[3] == [(3,1,2), (3,2,3), (3,5,1)]
    @test instance.E[4] == [(4,2,4), (4,5,2), (4,6,1)]
    @test instance.E[5] == [(5,3,1), (5,4,2), (5,6,3)]
    @test instance.E[6] == [(6, 5, 3), (6, 4, 1)]
    @test instance.lambda == [0.1, 0.8, 0.5, 0.9, 0.2, 0.7]

end