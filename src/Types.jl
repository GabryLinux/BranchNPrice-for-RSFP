using RSFP


struct RSFPInstance
    n::Int                              # Number of nodes
    k::Int                              # Number of colors allowed in each rainbow tree
    edges::Dict{Int, Vector{Tuple{Int, Int, Int}}} # Adjacency list (node => list of (node, neighbor, color))

    # Constructor accept only the edges in one direction (from node to neighbor), 
    # and automatically add the reverse edge for undirected graph
    function RSFPInstance(n::Int, k::Int, edges::Dict{Int, Vector{Tuple{Int, Int, Int}}})
        newEdges = Dict{Int, Vector{Tuple{Int, Int, Int}}}()
        for i in 1:n
            newEdges[i] = Vector{Tuple{Int, Int, Int}}()
        end
        for i in 1:n
            for (node, neighbors, color) in edges[i]
                push!(newEdges[node], (node, neighbors, color))
                push!(newEdges[neighbors], (neighbors, node, color))  # Add the reverse edge for undirected graph
            end
        end
        new(n, k, newEdges)
    end
end