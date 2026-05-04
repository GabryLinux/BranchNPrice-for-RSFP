


"""
Select a couple of points for rf-branching based on the fractional values of the variables in the current solution of the master problem. The idea is to select the pair of points that appear together in the most fractional columns, i.e., the pair of points that are most "entangled" in the current solution.
"""
function mostFractionalCandidateSelection(activeColumns::Vector{Tuple{BitSet, Float64}}, instance::RSFPInstance, transformations::Vector{AbstractPricingConstraint})
    # Implementazione di esempio: seleziona il punto più frazionario
    # Matrice di co-occorrenza tra coppie di punti che compaiono i colonne attive
    cooccurrenceMatrix = zeros(instance.n, instance.n)
    for (colIndex, col) in enumerate(activeColumns)
        (colNodes, fractionalValue) = col
        for i in colNodes
            for (_, j, c) in instance.E[i]
                i, i_color = getMergedNodeAndColors(i, instance, transformations)
                j, j_color = getMergedNodeAndColors(j, instance, transformations)

                if  i == 0 || j == 0
                    println("SKIPPING PAIR ($i, $j) BECAUSE OF TRANSFORMATIONS. Merged node for $i: $i with colors $i_color, Merged node for $j: $j with colors $j_color. Transformations: $transformations")
                    continue  # Se uno dei nodi è stato fuso con un altro nodo con cui
                    #println("Vertex colors for node $i: $i_color, Vertex colors for node $j: $j_color, Edge color: $c")
                end

                if j in colNodes && 
                    !(c in i_color || c in j_color) &&
                    intersect(i_color, j_color) == BitSet() &&  # Verifica che i punti non condividano già un colore (cioè non siano già forzati a stare insieme da una trasformazione precedente)
                    !isPairAlreadyTogether(i, j, transformations) && 
                    !isPairAlreadySeparated(i, j, transformations)  # Verifica che i punti non siano già stati forzati insieme da una trasformazione precedente
                    cooccurrenceMatrix[i, j] += min(1 - fractionalValue, fractionalValue)  # Incrementa la co-occorrenza pesata dalla frazionalità della colonna
                end
            end
        end
    end

    # Seleziona la coppia di punti con la massima co-occorrenza frazionaria
    sortedPairs = sort([(i, j) for i in 1:instance.n for j in i+1:instance.n], by = x -> cooccurrenceMatrix[x[1], x[2]], rev = true)
    sortedPairs = filter(pair -> cooccurrenceMatrix[pair[1], pair[2]] > 0, sortedPairs)  # Filtra solo le coppie con co-occorrenza positiva
    return sortedPairs
end

function isPairAlreadyTogether(u::Int, v::Int, transformations::Vector{AbstractPricingConstraint})
    return any(t -> t isa NodesTogether && ((t.node1 == u && t.node2 == v) || (t.node1 == v && t.node2 == u)), transformations)
end

function isPairAlreadySeparated(u::Int, v::Int, transformations::Vector{AbstractPricingConstraint})
    return any(t -> t isa NodesSeparated && ((t.node1 == u && t.node2 == v) || (t.node1 == v && t.node2 == u)), transformations)
end

function getMergedNodeAndColors(n::Int, instance::RSFPInstance, transformations::Vector{AbstractPricingConstraint})
    realNode = n
    colors = BitSet()
    for t in transformations
        if t isa NodesTogether
            if (t.node2 == realNode)
                realNode = t.node1
            end
            color = findColor(t.node1, t.node2, instance)
            if color == 0
                error("No color found for edge between $(t.node1) and $(t.node2) in instance. This should not happen since the two nodes are together, so there must be an edge between them.")
            end
            if color in colors
                return 0, []
            end
            push!(colors, color)
        end
    end
    return realNode, colors
end

function findColor(u::Int, v::Int, instance::RSFPInstance)
    for (inp, neighbor, color) in instance.E[u]
        if neighbor == v
            return color
        end
    end

    for (inp, neighbor, color) in instance.E[v]
        if neighbor == u
            return color
        end
    end
    return 0  # Se non c'è un arco tra u e v, restituisci nothing
end
