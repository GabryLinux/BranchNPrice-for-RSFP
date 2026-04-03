using RSFP, Test

# Data structure for managing colored lists of edges in the pricing problem
struct ColoredList
    # Never directly modify _data, use pushColorList! and dropColor! to maintain consistency
    _data::Vector{Set{Tuple{Int, Int, Int}}}
    # Set used to keep track of used colors
    _usedColors::BitSet
end

# Generates a new ColoredList from a list of edges, where each edge is a tuple (u, v, color)
# The parameter t indicates the total number of colors (or types) of edges
function getColorListFromEdges(t::Int, edges::Vector{Tuple{Int, Int, Int}})
    colors = [Set{Tuple{Int, Int, Int}}() for _ in 1:t]
    
    for edge in edges
        color = edge[3]
        push!(colors[color], edge)
    end
    return ColoredList(colors, BitSet())
end

# This version of getColorListFromEdges is a wrapper that tries to convert the input to the correct type
function getColorListFromEdges(t::Int, d::Vector{Any})
    try
        edges = Vector{Tuple{Int, Int, Int}}(d)
        return getColorListFromEdges(t, edges)
    catch e
        error("Error converting input to Vector{Tuple{Int, Int, Int}}: ", e)
    end
end

# Push a list of edges into the ColoredList
# Edges with already used colors will be ignored
function pushColorList!(cl::ColoredList, genericVector::Vector{Tuple{Int, Int, Int}})
    for tuple in genericVector
        color = tuple[3]
        # Se il colore è già stato usato/disattivato, ignoriamo l'arco
        if !(color in cl._usedColors)
            push!(cl._data[color], tuple)
        end
    end
end




# Push a set of edges for a specific color into the ColoredList
# Edges with already used colors will be ignored
# Edges in the set MUST all have the same color
function pushColorList!(cl::ColoredList, colorlist::Set{Tuple{Int, Int, Int}})
    if isempty(colorlist)
        return
    end
    
    # Prendiamo il colore dal primo elemento
    color = first(colorlist)[3]
    
    if !(color in cl._usedColors)
        cl._data[color] = union(cl._data[color], colorlist)
    end
end

# Push a list of edges for each color into the ColoredList
# Edges with already used colors will be ignored
# Edges in the same set MUST all have the same color
function pushColorList!(cl::ColoredList, coloredLists::Vector{Set{Tuple{Int, Int, Int}}})
    for color in 1:length(coloredLists)
        pushColorList!(cl, coloredLists[color])
    end
end

# Empties the list of edges for the specific color
# Marks the color as used, so that future pushes with that color will be ignored
function dropColor!(cl::ColoredList, color::Int)
    if color > length(cl._data) || color < 1
        error("Color index out of bounds")
    end
    push!(cl._usedColors, color)
    empty!(cl._data[color])   
end



# Creates a deep copy of the ColoredList, including the sets of edges and the used colors
function Base.copy(cl::ColoredList)
    newData = [Base.copy(s) for s in cl._data]
    newUsed = Base.copy(cl._usedColors)
    
    return ColoredList(newData, newUsed)
end