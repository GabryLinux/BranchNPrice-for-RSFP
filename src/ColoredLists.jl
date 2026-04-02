using RSFP, Test


struct ColoredList
    # This vector contains, at position i, the set of all edges colored with color i
    # Never directly accessed by the user, but only through the push! function
    _data::Vector{Set{Tuple{Int, Int, Int}}}
end

# Generates a new colorList from a list of edges, grouping them by color
function getColorListFromEdges(t::Int, edges::Vector{Tuple{Int, Int, Int}})
    colors = Vector{Set{Tuple{Int, Int, Int}}}(undef, t)
    for i in 1:t
        colors[i] = Set{Tuple{Int, Int, Int}}()
    end
    for edge in edges
        color = edge[3]
        push!(colors[color], edge)
    end
    return ColoredList(colors)
end


# Adds a vector of colored lists to the colored list, grouping them by color
function pushColorList!(cl::ColoredList, colorlists::Vector{Set{Tuple{Int, Int, Int}}})
    for i in 1:length(colorlists)
        cl._data[i] = union(cl._data[i], colorlists[i])
    end
end

# Remove the edges of a given color from the colored list
function dropColor!(cl::ColoredList, color::Int)
    cl._data[color] = Set{Tuple{Int, Int, Int}}()
end

