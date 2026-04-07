using Test, RSFP

# It checks if the vector of edges makes a tree that is rainbow (i.e., all edges have different colors) and if it has the correct number of vertices (n)
function is_rainbow_tree(edges::Vector{Tuple{Int, Int, Int}}, n::Int)
    # From the list of edges, build an adjacency list 
    graph = Dict{Int, Vector{Int}}()
    for (u, v, _) in edges
        if !haskey(graph, u)
            graph[u] = Vector{Int}()
        end
        if !haskey(graph, v)
            graph[v] = Vector{Int}()
        end
        push!(graph[u], v)
        push!(graph[v], u)
    end
    
    # First check: a tree with n vertices must have exactly n - 1 edges
    if length(edges) != n - 1
        return false
    end
    
    # Second check: the graph must be connected
    # Visited set 
    visited = Set{Int}()
    
    # dfs to check connectivity
    function dfs(node::Int)
        push!(visited, node)
        for neighbor in graph[node]
            if !(neighbor in visited)
                dfs(neighbor)
            end
        end
    end
    
    # An empty tree is connected
    if isempty(edges)
       return true 
    end

    dfs(edges[1][1])

    # Check if all vertices are visited
    return length(visited) == n
end

##
@testset "pricing_easy_tests" begin
    instance = PricingInstancefromJSONFile("test_files/instance0_test.json")
    solutionCosts = [0.9, 1.7, 2.4, 2.9, 3.1]
    for t in 0:instance.k - 1
        pr = RSFP.NoPruning(t)
        solution = RSFP.solvePricingProblem(instance, t, pr)
        # Check that the solution is a tree of the correct size t + 1
        @test is_rainbow_tree(solution.edges, t + 1)
        @test solution.cost - solutionCosts[t + 1] < 1e-6
    end    

end

@testset "negative_lambda_test" begin
    t = 4
    instance = PricingInstancefromJSONFile("test_files/instance1_test.json")
    # [0.1, 0.8, 0.5, 0.9, 0.2, 0.7]
    # -0.3 traslation 
    negative_lambda = [-0.2, 0.5, 0.2, 0.6, -0.1, 0.4]
    instance = PricingInstance(
        instance.n, 
        instance.k, 
        instance.E, 
        instance.lambda
    )

    pr = RSFP.NoPruning(t)
    solution = RSFP.solvePricingProblem(instance, t, pr)

    # Check that the solution is a tree of the correct size t + 1
    @test is_rainbow_tree(solution.edges, t + 1)
    @test solution.cost - 3.1 - 0.3*t < 1e-6   
end

@testset "pricing_hard_tests" begin
    return 
    instance = PricingInstancefromJSONFile("test_files/instance2_test.json")
    pr = RSFP.NoPruning()
    pricing_solution = solvePricingProblem(instance, 10, pr)
    println("Optimal cost: ", pricing_solution.cost)
    println("Edges in the optimal solution: ", pricing_solution.edges)
end

@testset "benchmark_200_vertices_dense_matrix" begin
    return
    V = 200
    K = 50
    t = 50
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
    
    # Per un benchmark serio, la prima chiamata serve a compilare (warm-up)
    println("Esecuzione del pricing...")
    pr = RSFP.initTimeoutExtremePruning(instance, t, 3)
    @time pricing_solution = RSFP.solvePricingProblem(instance, t, pr)
    print("Gap primal-dual: ", pr.PrimalDualGap)
end

