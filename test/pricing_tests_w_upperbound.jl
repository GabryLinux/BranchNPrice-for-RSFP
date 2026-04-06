using Test, RSFP


@testset "GRNU_pricing_easy_tests" begin
    instance = PricingInstancefromJSONFile("test_files/instance0_test.json")
    solutionCosts = [0.9, 1.7, 2.4, 2.9, 3.1]
    for t in 0:instance.k - 1

        solution = solvePricingProblem(instance, t, RSFP.ExactEpsilonPruning(t, instance, 10^-6))

        # Check that the solution is a tree of the correct size t + 1
        @test is_rainbow_tree(solution.edges, t + 1)
        @test solution.cost - solutionCosts[t + 1] < 1e-6
    end    

end

@testset "GRNU_negative_lambda_test" begin
    t = 4
    instance = PricingInstancefromJSONFile("test_files/instance1_test.json")
    # [0.1, 0.8, 0.5, 0.9, 0.2, 0.7]
    # -0.3 traslation 
    negative_lambda = [-0.2, 0.5, 0.2, 0.6, -0.1, 0.4]
    instance = RSFP.PricingInstance(
        instance.n, 
        instance.k, 
        instance.E, 
        instance.lambda
    )

    pr = RSFP.ExactEpsilonPruning(t, instance, 10^-6)
    solution = RSFP.solvePricingProblem(instance, t, pr)

    # Check that the solution is a tree of the correct size t + 1
    @test is_rainbow_tree(solution.edges, t + 1)
    @test solution.cost - 3.1 - 0.3*t < 1e-6   
end

@testset "GRNU_pricing_hard_tests" begin
    return 
    instance = RSFP.PricingInstancefromJSONFile("test_files/instance2_test.json")
    t = 10
    pr = RSFP.ExactEpsilonPruning(t, instance, RSFP.NonDominance(), RSFP.initGRNUpperbound(instance, t))
    pricing_solution = RSFP.solvePricingProblem(instance, t, pr)
    println("Optimal cost: ", pricing_solution.cost)
    println("Edges in the optimal solution: ", pricing_solution.edges)
end