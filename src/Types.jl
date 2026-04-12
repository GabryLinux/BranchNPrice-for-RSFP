using RSFP


struct RSFPInstance
    n::Int                              # Number of nodes
    m::Int                              # Number of edges   
    k::Int                              # Number of colors allowed in each rainbow tree
    edges::Dict{Int, Vector{Tuple{Int, Int, Int}}} # Adjacency list (node => list of (node, neighbor, color))
end