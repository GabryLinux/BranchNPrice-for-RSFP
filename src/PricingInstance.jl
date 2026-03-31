
using JSON


struct PricingInstance
    n::Int # Number of vertices
    k::Int # Number of colors
    E::Dict{Int, Vector{Tuple{Int, Int, Int}}} # Adjacency list of edges v => u, color
    lambda::Vector{Float64} # Lambda values for each vertex
end


function PricingInstanceFromJSON(jsonString::String)
    json = JSON.parse(jsonString)
    n = json["V"]
    k = json["K"]
    E = Dict{Int, Vector{Tuple{Int, Int, Int}}}()
    for v in 1:n
        E[v] = Vector{Tuple{Int, Int, Int}}()
    end
    for edge in json["E"]
        u, v, color = edge
        if !haskey(E, u)
            E[u] = Vector{Tuple{Int, Int, Int}}()
        end
        push!(E[u], (u, v, color))
        push!(E[v], (v, u, color))
    end
    lambda = json["lambda_nodes"]
    return PricingInstance(n, k, E, lambda)
end

function PricingInstancefromJSONFile(filename::String)
    open(filename) do file
        fileContent = read(file, String)
        return PricingInstanceFromJSON(fileContent)
    end
end

