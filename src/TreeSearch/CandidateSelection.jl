


"""
Select a couple of points for rf-branching based on the fractional values of the variables in the current solution of the master problem. The idea is to select the pair of points that appear together in the most fractional columns, i.e., the pair of points that are most "entangled" in the current solution.
"""
function mostFractionalCandidateSelection(activeColumns::Vector{Tuple{BitSet, Float64}}, instance::RSFPInstance)
    # Implementazione di esempio: seleziona il punto più frazionario
    # Matrice di co-occorrenza tra coppie di punti che compaiono i colonne attive
    cooccurrenceMatrix = zeros(instance.n, instance.n)
    for (colIndex, col) in enumerate(activeColumns)
        (colNodes, fractionalValue) = col
        for i in colNodes
            for (_, j, _) in instance.E[i]
                if j in colNodes
                    if isempty(intersect(instance.vertexColors[i], instance.vertexColors[j]))  # Solo se i punti non sono ancora separati.
                        cooccurrenceMatrix[i, j] += min(1 - fractionalValue, fractionalValue)  # Incrementa la co-occorrenza pesata dalla frazionalità della colonna
                    end
                end
            end
        end
    end

    # Seleziona la coppia di punti con la massima co-occorrenza frazionaria
    sortedPairs = sort([(i, j) for i in 1:instance.n for j in i+1:instance.n], by = x -> cooccurrenceMatrix[x[1], x[2]], rev = true)
    sortedPairs = filter(pair -> cooccurrenceMatrix[pair[1], pair[2]] > 0, sortedPairs)  # Filtra solo le coppie con co-occorrenza positiva
    return sortedPairs
end