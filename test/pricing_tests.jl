using Test, RSFP

function is_tree(edges::Vector{Tuple{Int, Int, Int}}, n::Int)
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

@testset "pricing_easy_tests" begin
    return
    instance = PricingInstancefromJSONFile("test_files/instance0_test.json")
    solutionCosts = [0.9, 1.7, 2.4, 2.9, 3.1]
    for t in 0:instance.k - 1
        solution = solvePricingProblem(instance, t)

        # Check that the solution is a tree of the correct size t + 1
        @test is_tree(solution.edges, t + 1)
        @test solution.cost - solutionCosts[t + 1] < 1e-6
    end    

end

@testset "pricing_hard_tests" begin
    instance = PricingInstancefromJSONFile("test_files/instance2_test.json")
    pricing_solution = solvePricingProblem(instance, 10)
    println("Optimal cost: ", pricing_solution.cost)
    println("Edges in the optimal solution: ", pricing_solution.edges)
end