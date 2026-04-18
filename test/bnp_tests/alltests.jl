


@testset "branch_n_price_easy_test" begin
    instance = RSFP.RSFPInstance(
        4,
        4,
        Dict(
            1 => [(1, 2, 1), (1, 3, 2)], 
            2 => [(2, 3, 3), (2, 4, 2)], 
            3 => [(3, 4, 2), (3, 1, 2)], 
            4 => [(4, 2, 1), (4, 1, 4)]),
    )

    obj, sol =  RSFP.branchAndPrice(instance)
    print(sol)
    print(obj)
end