using RSFP
using OrderedCollections

struct RSFPInstance
    n::Int                              # Number of nodes
    k::Int                              # Number of colors allowed in each rainbow tree
    vertexK::Int                        # The color of each vertex (for quick access, not strictly necessary)
    E::Dict{Int, Vector{Tuple{Int, Int, Int}}} # Adjacency list (node => list of (node, neighbor, color))
    vertexColors::Vector{BitSet}        # The colors of each vertex (for quick access, not strictly necessary)

    function RSFPInstance(n::Int, k::Int, E::Dict{Int, Vector{Tuple{Int, Int, Int}}}, vertexColors::Vector{BitSet})
        new(n, k, 0, E, vertexColors)
    end

    function RSFPInstance(n::Int, k::Int, vK::Int, E::Dict{Int, Vector{Tuple{Int, Int, Int}}}, vertexColors::Vector{BitSet})
        new(n, k, vK, E, vertexColors)
    end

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
        new(n, k, 0, newEdges, [BitSet() for _ in 1:n])
    end
end