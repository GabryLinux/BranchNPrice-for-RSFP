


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
                i = getMergedNode(i, transformations)
                j = getMergedNode(j, transformations)
                
                if j in colNodes && 
                    isColorAvailable(c, instance, transformations) &&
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

function getMergedNode(n::Int, transformations::Vector{AbstractPricingConstraint})
    realNode = n
    for t in transformations
        if t isa NodesTogether
            if (t.node2 == realNode)
                realNode = t.node1
            end
        end
    end
    return realNode
end

function findColor(u::Int, v::Int, instance::RSFPInstance)
    for (inp, neighbor, color) in instance.E[u]
        if neighbor == v
            return color
        end
    end
    return 0  # Se non c'è un arco tra u e v, restituisci nothing
end

function isColorAvailable(color::Int,instance::RSFPInstance, transformations::Vector{AbstractPricingConstraint})
    for t in transformations
        if t isa NodesTogether
            cc = findColor(t.node1, t.node2, instance)
            if cc == color
                return false
            end
        end
    end
    return true
end