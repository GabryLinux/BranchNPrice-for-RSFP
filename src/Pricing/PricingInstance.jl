
using JSON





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
    lambda = convert(Vector{Float64}, json["lambda_nodes"])

    vertexColors = [BitSet() for _ in 1:n]
    if haskey(json, "vertex_colors")
        for (v, colors) in json["vertex_colors"]
            vertexColors[v] = BitSet(colors)
        end
    end
    return PricingInstance(n, k, E, lambda, vertexColors)
end

function PricingInstancefromJSONFile(filename::String)
    open(filename) do file
        fileContent = read(file, String)
        return PricingInstanceFromJSON(fileContent)
    end
end

function Base.copy(state::State)
    return State(
        state.root, 
        copy(state.availableEdges), 
        copy(state.visitedNodes), 
        copy(state.edges), 
        state.cost
    )
end