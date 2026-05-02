import Base: hash, ==

function transformInstance(::AbstractTransformedPricing, trans::AbstractPricingConstraint)
    error("transformInstance not implemented for transformation type $(typeof(trans))")
end

# --- ALGORITMI DI TRASFORMAZIONE ---
"""
Trasforma l'istanza fondendo i nodi u e v (ramo TOGETHER).
Il nodo v viene "assorbito" da u. Salvo le informazioni necessarie per poter tornare indietro (detrasformare) in futuro.
"""
function transformInstance(tp::AbstractTransformedPricing, trans::NodesTogether)
    # 1. Copia profonda per non sporcare i rami paralleli dell'albero di ricerca
    inst = deepcopy(getInstance(tp))
    u, v = trans.node1, trans.node2
    newEdges = Dict{Int, Vector{Tuple{Int, Int, Int}}}()
    for vertex in keys(inst.E)
        newEdges[vertex] = Vector{Tuple{Int, Int, Int}}()
    end

    # 2. Salvo le informazioni necessarie per la detrasformazione
    oldEdgesU = [(in, out, id) for (in, out, id) in inst.E[u]]
    oldEdgesV = [(in, out, id) for (in, out, id) in inst.E[v]]
    oldColorsU = copy(inst.vertexColors[u])
    oldColorsV = copy(inst.vertexColors[v])
    color = 0
    for (in, out, c) in oldEdgesU
        if out == v && in == u || out == u && in == v
            color = c
            break
        end
    end
    trans = NodeTogetherTransformation(u, v, color, oldEdgesU, oldEdgesV, oldColorsU, oldColorsV, inst.E)

    # Aggiorno i profitti
    #inst.lambda[u] += inst.lambda[v]
    #inst.lambda[v] = 0.0

    # Aggrego i colori
    u_colors = copy(inst.vertexColors[u])
    v_colors = copy(inst.vertexColors[v])
    union!(u_colors, v_colors)
    inst.vertexColors[u] = u_colors

    # Aggiungo tutti gli altri archi che non coinvolgono u o v
    for vertex in keys(inst.E)
        for (in, out, id) in inst.E[vertex]
            if in != v && out != v
                push!(newEdges[vertex], (in, out, id))
            end
        end
    end

    # Aggiungiamo gli archi uscenti da v a u
    for (in, out, id) in inst.E[v]
        if in != out
            push!(newEdges[u], (u, out, id))
        end
        #deleteat!(inst.E[v], findfirst(x -> x == (in, out, id), inst.E[v]))
    end
    # Aggiungiamo gli archi entranti a v su u
    for vertex in keys(inst.E)
        for (in, out, id) in inst.E[vertex]
            if out == v && in != out
                push!(newEdges[vertex], (in, u, id))
                #deleteat!(inst.E[vertex], findfirst(x -> x == (in, out, id), inst.E[vertex]))
            end
        end
    end
    # Aggiungiamo gli archi uscenti da u
    for (in, out, id) in inst.E[u]
        if in != out
            push!(newEdges[u], (in, out, id))
        end
    end
    

    # Rimuoviamo la lista di adiacenza di v
    #inst.E[v] = Tuple{Int, Int, Int}[]

    return TransformedPricing(RSFPInstance(inst.n, inst.k, inst.vertexK, newEdges, inst.vertexColors ), trans, tp)
end

"""
Trasforma l'istanza forzando u e v a non stare insieme (ramo SEPARATED).
"""
function transformInstance(tp::AbstractTransformedPricing, trans::NodesSeparated)
    # 1. Recuperiamo l'istanza originale
    old_inst = getInstance(tp)
    
    # 2. CLONIAMO il vettore dei colori per non modificare l'originale
    # Usiamo copy() su ogni elemento per avere BitSet indipendenti
    new_colors = [copy(c) for c in old_inst.vertexColors]
    
    u, v = trans.node1, trans.node2
    #println("Separating nodes $u and $v by assigning them a new unique color.")
    # 3. Definiamo il nuovo colore unico
    # Se vertexK è l'indice massimo attuale, il nuovo colore è vertexK + 1
    new_color_idx = old_inst.vertexK + 1 + getInstance(tp).k  # Assicuriamoci di non sovrapporre con i colori esistenti

    # 4. Assegniamo il colore (modificando solo la nostra copia locale new_colors)
    push!(new_colors[u], new_color_idx)
    push!(new_colors[v], new_color_idx)
    
    # 5. Prepariamo l'oggetto per il backtracking (se necessario)
    # Salviamo i colori originali per poterli ripristinare
    transformation = NodeSeparatedTransformation(u, v, copy(old_inst.vertexColors[u]), copy(old_inst.vertexColors[v]))

    # 6. Creiamo la nuova istanza con i dati aggiornati
    new_instance = RSFPInstance(
        old_inst.n,            
        old_inst.k,             # k aggiornato
        old_inst.vertexK + 1,   # vertexK aggiornato
        old_inst.E,             # Gli archi rimangono gli stessi (riferimento ok)
        new_colors              # Il nuovo vettore di BitSet indipendenti
    )
    
    return TransformedPricing(
        new_instance,
        transformation,
        tp
    )
end

function getInstance(tp::AbstractTransformedPricing)
    error("getInstance not implemented for type $(typeof(tp))")
end

function getInstance(tp::TransformedPricing)
    return tp.instance
end

function getInstance(tp::OriginalPricing)
    return tp.instance
end

# --- ALGORITMO DI DETRASFORMAZIONE ---

"""
Recupera l'istanza genitore. 
In un sistema a oggetti con deepcopy, basta tornare al parent.
Se devi mappare i risultati indietro, questa funzione funge da interfaccia.
"""
function detransformInstance(tp::AbstractTransformedPricing)
    error("detransformInstance not implemented for type $(typeof(tp))")
end

function detransformInstance(tp::TransformedPricing)
    # Se siamo alla radice, non c'è nulla da detrasformare
    if isnothing(tp.parent)
        return tp.instance
    end
    
    # Restituisce l'istanza così com'era prima dell'ultima trasformazione
    return detransformInstance(tp.parent)
end

function detransformInstance(tp::OriginalPricing)
    return tp.instance
end


function mapSolutionToOriginal(nodesInSolution::Vector{Int}, trans::NodeTogetherTransformation)
    # Se il nodo fuso 'u' è presente, allora nell'originale c'erano sia 'u' che 'v'
    if trans.u in nodesInSolution
        push!(nodesInSolution, trans.v)
    end
    return nodesInSolution
end

function detransformColumn(col::Column, tp::NodeTogetherTransformation)
    new_vertices = copy(col.nodes)
    push!(new_vertices, tp.v)
    new_edges = []
    oldEdge = (tp.u, tp.v, tp.edgeColor)
    push!(new_edges, oldEdge)
    usedColors = BitSet()
    push!(usedColors, tp.edgeColor)
    for (input, output, color) in col.edges
        if input != tp.u && output != tp.u
            push!(usedColors, color)
        end
    end


    for (input, output, color) in col.edges
        if input == tp.u
        allCandidateArcsRtoV = [e for e in tp.oldEdgesV if e[2] == output && e[3] == color]
        allCandidateArcsUtoR = [e for e in tp.oldEdgesU if e[2] == output && e[3] == color]
        allCandidateArcs = union(allCandidateArcsRtoV, allCandidateArcsUtoR)
        #println("Candidate arcs: $allCandidateArcs")
        allCandidateArcs = [e for e in allCandidateArcs if !(e[3] in tp.oldColorsU || e[3] in tp.oldColorsV) && !(e[3] in usedColors)]
        #println("Filtered candidate arcs: $allCandidateArcs\n\n\n")
        if !isempty(allCandidateArcs) # Se possibili archi tra da r a v
            # Filtro in base ai colori in u e v
            # Filtro in base ad altri colori presenti già nel set di archi
            push!(new_edges, allCandidateArcs[1])
            push!(usedColors, allCandidateArcs[1][3])
        else # Se nessun arco possibile, aggiungo direttamente
            push!(new_edges, (input, output, color))
            push!(usedColors, color)
        end
        elseif output == tp.u
            allCandidateArcsRtoV = [e for e in tp.oldEdgesV if e[1] == input && e[3] == color]
            allCandidateArcsUtoR = [e for e in tp.oldEdgesU if e[1] == input && e[3] == color]
            allCandidateArcs = union(allCandidateArcsRtoV, allCandidateArcsUtoR)

            #println("Candidate arcs: $allCandidateArcs")
            allCandidateArcs = [e for e in allCandidateArcs if !(e[3] in tp.oldColorsU || e[3] in tp.oldColorsV) && !(e[3] in usedColors)]
            #println("Filtered candidate arcs: $allCandidateArcs\n\n\n")
            if !isempty(allCandidateArcs) # Se possibili archi tra da r a v
                # Filtro in base ai colori in u e v
                # Filtro in base ad altri colori presenti già nel set di archi
                push!(new_edges, allCandidateArcs[1])
                push!(usedColors, allCandidateArcs[1][3])
            else # Se nessun arco possibile, aggiungo direttamente
                push!(new_edges, (input, output, color))
                push!(usedColors, color)
            end
        else
            push!(new_edges, (input, output, color))
            push!(usedColors, color)
        end
    end


    return Column(
        0.0,
        new_vertices,
        new_edges
    )
end

function detransformColumn(col::Column, tp::NodeSeparatedTransformation)
    return col  # La detrasformazione di una separazione non cambia la colonna, perché i nodi erano già distinti
end

function detransformColumn(col::Column, tp::TransformedPricing)
    transformedCol = detransformColumn(col, tp.transfomation)
    #println("Detrasformazione con trasformazione: $(transformedCol.edges)")
    #println("Tipo trasformazione: $(tp.parent.instance.E)\n")
    return detransformColumn(transformedCol, tp.parent)
end

function findOriginalEdges(inst::RSFPInstance, verteces::BitSet)
    newEdges = Dict{Int, Vector{Tuple{Int, Int, Int}}}()
    for vertex in keys(inst.E)
            newEdges[vertex] = Vector{Tuple{Int, Int, Int}}()
    end

    for vertex in verteces
        for (u, v, color) in inst.E[vertex]
            if u in verteces && v in verteces
                push!(newEdges[vertex], (u, v, color))
            end
        end
    end
    
    newInstance = RSFP.Pricing.PricingInstance(inst.n, inst.k, newEdges, [1.0 for _ in 1:inst.n])
    t = length(verteces) - 1
    solution = RSFP.Pricing.solvePricingProblem(newInstance, t, RSFP.Pricing.ExactEpsilonPruning(t, newInstance, 1e-6))
    return solution.edges
end

function detransformColumn(col::Column, tp::OriginalPricing)
    #println("Detrasformazione con trasformazione: $(col.edges)")
    return col  # La colonna originale non ha trasformazioni da detrasformare
end

############################################# HASHING TRANSFORMED PRICING ###########################################

# 1. TRASFORMAZIONI (Simmetriche senza usare stringhe)
function Base.hash(tr::NodeSeparatedTransformation, h::UInt)
    # Ordiniamo i nodi per garantire la simmetria (hash(1,2) == hash(2,1))
    n1, n2 = tr.u < tr.v ? (tr.u, tr.v) : (tr.v, tr.u)
    # Combiniamo un simbolo identificativo con i nodi e il seme h
    return hash(:NodesSeparated, hash(n1, hash(n2, h)))
end

function Base.hash(tr::NodeTogetherTransformation, h::UInt)
    n1, n2 = tr.u < tr.v ? (tr.u, tr.v) : (tr.v, tr.u)
    return hash(:NodesTogether, hash(n1, hash(n2, h)))
end

function Base.hash(nt::NodesTogether, h::UInt)
    n1, n2 = nt.node1 < nt.node2 ? (nt.node1, nt.node2) : (nt.node2, nt.node1)
    return hash(:NodesTogetherConstraint, hash(n1, hash(n2, h)))
end

function Base.hash(ns::NodesSeparated, h::UInt)
    n1, n2 = ns.node1 < ns.node2 ? (ns.node1, ns.node2) : (ns.node2, ns.node1)
    return hash(:NodesSeparatedConstraint, hash(n1, hash(n2, h)))
end

# 2. PRICING ORIGINALE
# Usiamo un valore costante ma tipizzato (hash di un simbolo) invece di 0
function Base.hash(tp::OriginalPricing, h::UInt)
    return hash(:OriginalPricing, h)
end

# 2. TransformedPricing
function Base.hash(tp::TransformedPricing, h::UInt)
    # Calcoliamo l'hash della trasformazione attuale
    current_trans_hash = hash(tp.transfomation, UInt(0))
    
    # Lo sommiamo all'hash del genitore (che a sua volta ha sommato i suoi)
    # Nota: usiamo l'operatore XOR (⊻) o la Somma (+) per la commutatività
    return hash(tp.parent, h) + current_trans_hash
end

# 4. BRANCH NODE
function Base.hash(bn::BranchNode, h::UInt)
    # L'hash del nodo dipende interamente dallo stato dell'istanza di pricing
    return hash(bn.instance, h)
end

Base.:(==)(tp1::BranchNode, tp2::BranchNode) =  hash(tp1) == hash(tp2)
#####################################################################################################