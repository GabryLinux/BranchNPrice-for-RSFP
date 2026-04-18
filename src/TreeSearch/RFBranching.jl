abstract type AbstractPricingConstraint end

struct NodesTogether <: AbstractPricingConstraint 
    node1::Int
    node2::Int
end

struct NodesSeparated <: AbstractPricingConstraint 
    node1::Int
    node2::Int
end

struct NullTransformation <: AbstractPricingConstraint end



abstract type AbstractTransformation end

# Caso "Together": i nodi u e v devono stare nella stessa componente
struct NodeTogetherTransformation <: AbstractTransformation
    u::Int
    v::Int
    mergedNode::Int
    oldLambdaU::Float64
    oldLambdaV::Float64
    oldEdgesU::Vector{Tuple{Int, Int, Int}}
    oldEdgesV::Vector{Tuple{Int, Int, Int}}
    oldColorsU::BitSet
    oldColorsV::BitSet
end

# Caso "Separate": i nodi u e v NON possono stare nella stessa componente
struct NodeSeparatedTransformation <: AbstractTransformation
    u::Int
    v::Int
    oldColorsU::BitSet
    oldColorsV::BitSet
end

abstract type AbstractTransformedPricing end

struct TransformedPricing <: AbstractTransformedPricing
    instance::PricingInstance
    transformation::AbstractTransformation
    parent::AbstractTransformedPricing
end

struct OriginalPricing <: AbstractTransformedPricing
    instance::PricingInstance
end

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
    inst = deepcopy(tp.instance)
    u, v = trans.node1, trans.node2

    # 2. Salvo le informazioni necessarie per la detrasformazione
    oldEdgesU = [(in, out, id) for (in, out, id) in inst.E[u]]
    oldEdgesV = [(in, out, id) for (in, out, id) in inst.E[v]]
    oldColorsU = copy(inst.vertexColors[u])
    oldColorsV = copy(inst.vertexColors[v])
    trans = NodeTogetherTransformation(u, v, u, inst.lambda[u], inst.lambda[v], oldEdgesU, oldEdgesV, oldColorsU, oldColorsV)

    # Aggiorno i profitti
    inst.lambda[u] += inst.lambda[v]
    inst.lambda[v] = 0.0

    # Aggrego i colori
    union!(inst.vertexColors[u], inst.vertexColors[v])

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
    inst = getInstance(tp)
    colors = inst.vertexColors
    u, v = trans.node1, trans.node2
    transformation = NodeSeparatedTransformation(u, v, copy(colors[u]), copy(colors[v]))
    c_new = tp.instance.k + 1  # Nuovo colore unico per u e v
    k = inst.k

    # Per impedire che u e v stiano nella stessa componente eterocromatica,
    # assegniamo a entrambi un colore identico e unico. 
    # Poiché la componente DEVE avere colori distinti, non potrà mai includere entrambi.
    
    push!(colors[u], c_new)
    push!(colors[v], c_new)
    
    # Aggiorniamo il conteggio totale dei colori se necessario
    if c_new > inst.k
        k = c_new
    end


    
    return TransformedPricing(
        PricingInstance(inst.n, k, inst.E, inst.lambda, colors),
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