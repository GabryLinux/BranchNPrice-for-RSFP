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
    trans = NodeTogetherTransformation(u, v, color, oldEdgesU, oldEdgesV, oldColorsU, oldColorsV)

    # Aggiorno i profitti
    #inst.lambda[u] += inst.lambda[v]
    #inst.lambda[v] = 0.0

    # Aggrego i colori
    u_colors = copy(inst.vertexColors[u])
    v_colors = copy(inst.vertexColors[v])
    union!(u_colors, v_colors)
    inst.vertexColors[u] = u_colors



    # Aggiungiamo gli archi uscenti da v a u
    for (in, out, id) in inst.E[v]
        
        if out == v 
            push!(inst.E[u], (in, u, id))
            deleteat!(inst.E[v], findfirst(x -> x == (in, out, id), inst.E[v]))
        end
    end
    # Aggiungiamo gli archi entranti a v su u
    for vertex in keys(inst.E)
        for (in, out, id) in inst.E[vertex]
            if out == v
                push!(inst.E[vertex], (in, u, id))
                deleteat!(inst.E[vertex], findfirst(x -> x == (in, out, id), inst.E[vertex]))
            end
        end
    end

    # Rimuoviamo la lista di adiacenza di v
    inst.E[v] = Tuple{Int, Int, Int}[]

    return TransformedPricing(inst, trans, tp)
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
    # 1. Ripristiniamo i nodi: u c'è già, aggiungiamo v
    new_nodes = copy(col.nodes)
    push!(new_nodes, tp.v)
    new_edges = Tuple{Int, Int, Int}[]
    sizehint!(new_edges, length(col.edges) + 1)
    println("edgeColor: ", tp.edgeColor)
    # 2. Analisi degli archi
    for (n1, n2, color) in col.edges
        if n1 == tp.u || n2 == tp.u
            # Troviamo il nodo all'altro capo dell'arco
            neighbor = (n1 == tp.u) ? n2 : n1
            
            # Verifichiamo se v aveva un arco verso questo 'neighbor' con questo 'color'
            # Cerchiamo (v, neighbor, color) o (neighbor, v, color)
            is_from_v = any(e -> 
                            ((e[1] == tp.v && e[2] == neighbor) || (e[2] == tp.v && e[1] == neighbor)), 
                            tp.oldEdgesV)
            
            if is_from_v
                # L'arco apparteneva a v, lo riassegniamo a v
                push!(new_edges, (tp.v, neighbor, color))
            else
                # Altrimenti lo lasciamo su u
                push!(new_edges, (n1, n2, color))
            end
        else
            # L'arco non tocca u, lo teniamo così com'è
            push!(new_edges, (n1, n2, color))
        end
    end

    # 3. Il "Ponte" tra u e v
    # Per ripristinare l'albero, dobbiamo aggiungere l'arco originale tra u e v
    # Lo cerchiamo tra gli archi di u che puntavano a v (o viceversa)
    idx_uv = findfirst(e -> (e[1] == tp.u && e[2] == tp.v) || 
                            (e[2] == tp.u && e[1] == tp.v), tp.oldEdgesU)
    
    if idx_uv !== nothing
        push!(new_edges, tp.oldEdgesU[idx_uv])
    end

    return Column(0.0, new_nodes, new_edges)
end

function detransformColumn(col::Column, tp::NodeSeparatedTransformation)
    return col  # La detrasformazione di una separazione non cambia la colonna, perché i nodi erano già distinti
end

function detransformColumn(col::Column, tp::TransformedPricing)
    transformedCol = detransformColumn(col, tp.transfomation)
    return detransformColumn(transformedCol, tp.parent)
end

function detransformColumn(col::Column, tp::OriginalPricing)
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