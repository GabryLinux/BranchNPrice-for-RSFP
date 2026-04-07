using Test, RSFP

@testset "TimeoutExtremePruning_test" begin
    seconds = 1
    instance = PricingInstancefromJSONFile("test_files/instance0_test.json")
    pruningStrategy = RSFP.TimeoutExtremePruning(4, instance, seconds, 1e-6)
    @test pruningStrategy.dominance isa RSFP.ExactDominance
    sleep(seconds + 0.5) # Wait for the timeout to trigger
    RSFP.checkTimeout(pruningStrategy) # Manually trigger the timeout check
    @test pruningStrategy.dominance isa RSFP.SSRDominance
end

@testset "GreedyRainbowTree_test" begin
    n = 9
    edges = Dict(
            1 => [(1,2,5), (1,3,6), (1,7,1), ], 
            2 => [(2,4,1)], 
            3 => [(3,5,2), (3,4,3)], 
            4 => [], 
            5 => [(5,3,6)], 
            6 => [(6,7,4)],
            7 => [(7,8,3), (7,9,2)],
            8 => [],
            9 => []
        )
    # For each edge add its opposite to make the graph undirected
    for u in 1:n
        for edge in edges[u]
            v = edge[2]
            color = edge[3]
            push!(edges[v], (v, u, color))
        end
    end
    instance = RSFP.PricingInstance(
        n, 
        6, 
        edges,
        [0.2, 0.1, 0.1, 10.0, 10.0, 0.2, 0.2, 0.2, 0.2]
        #  1    2    3    4     5     6    7    8    9
    )
    initial_state = RSFP.State(1, RSFP.getColorListFromEdges(instance.k, instance.E[1]), BitSet([1]), Tuple{Int, Int, Int}[], instance.lambda[1])
    t = 4
    greedy_solution = RSFP.greedyRainbowTree(instance, t, initial_state)
    @test is_rainbow_tree(greedy_solution.edges, t + 1)
    @test greedy_solution.cost == 1.0
end

@testset "ParallelVSSingleThread_test" begin
    return
    V = 100
    K = 50
    t = 20
    lambda_nodes = rand(Float64, V)
    
    # Inizializza correttamente la lista di adiacenza per ogni nodo
    # E è un vettore di 200 elementi, ognuno dei quali è un vettore di tuple
    E = Dict{Int, Vector{Tuple{Int, Int, Int}}}()
    for u in 1:V
        E[u] = Vector{Tuple{Int, Int, Int}}()
    end
    for u in 1:V
        for v in (u + 1):V
            # Genera un colore casuale tra 1 e K
            color = rand(1:K)
            
            # Aggiungi l'arco bidirezionale (u, v, color)
            # Formato: (Sorgente, Destinazione, Colore)
            push!(E[u], (u, v, color))
        end
    end

    instance = RSFP.PricingInstance(V, K, E, lambda_nodes)
    pruningStrategy = RSFP.ExactEpsilonPruning(t, instance, 10^-6)
    
    RSFP.solveAllT(instance, t, pruningStrategy)
end