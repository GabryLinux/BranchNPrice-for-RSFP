import Base: hash, ==

function transformInstance(::AbstractTransformedPricing, trans::AbstractPricingConstraint)
    error("transformInstance not implemented for transformation type $(typeof(trans))")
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

function detransformColumn(col::Column, tp::NodesTogether)
    new_vertices = copy(col.nodes)
    if tp.node1 in col.nodes
        push!(new_vertices, tp.node2)
    end
    

    return Column(
        0.0,
        new_vertices,
        []
    )
end

function detransformColumn(col::Column, tp::NodesSeparated)
    return col  # La detrasformazione di una separazione non cambia la colonna, perché i nodi erano già distinti
end

function detransformColumn(col::Column, tp::Vector{AbstractPricingConstraint})
    new_col = col
    for constraint in tp
        new_col = detransformColumn(new_col, constraint)
    end
    return new_col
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
    return hash(bn.transformations, h)
end

Base.:(==)(tp1::BranchNode, tp2::BranchNode) =  hash(tp1) == hash(tp2)
#####################################################################################################