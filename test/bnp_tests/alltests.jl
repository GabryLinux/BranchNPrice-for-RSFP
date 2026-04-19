
using Logging, LoggingExtras

@testset "branch_n_price_easy_test" begin
    instance = RSFP.RSFPInstance(
        4,
        4,
        Dict(
            1 => [(1, 2, 1), (1, 3, 2)], 
            2 => [(2, 3, 3), (2, 4, 2)], 
            3 => [(3, 4, 2), (3, 1, 2)], 
            4 => [(4, 2, 1), (4, 1, 4)]),
    )

    filtro_logger = EarlyFilteredLogger(global_logger()) do log
        # Se il modulo di provenienza è RSFP.Pricing, scarta il log (return false)
        if log._module == RSFP.Pricing
            return false
        end
        return true
    end

    # Imposta il filtro come logger globale
    global_logger(filtro_logger)
    obj, sol =  RSFP.branchAndPrice(instance)
    println(sol)
    println(obj)
end

@testset "branch_n_price_benchmark" begin
    return
    V = 30
    K = 10
    
    # Inizializza correttamente la lista di adiacenza per ogni nodo
    # E è un vettore di 200 elementi, ognuno dei quali è un vettore di tuple
    E = Dict{Int, Vector{Tuple{Int, Int, Int}}}()
    for u in 1:V
        E[u] = Vector{Tuple{Int, Int, Int}}()
    end
    for u in 1:V
        for v in (u + 1):V
            # Genera un colore casuale tra 1 e K
            color = rand(1:K)
            
            # Aggiungi l'arco bidirezionale (u, v, color)
            # Formato: (Sorgente, Destinazione, Colore)
            push!(E[u], (u, v, color))
        end
    end

    instance = RSFP.RSFPInstance(V, K, E)

    obj, sol = RSFP.branchAndPrice(instance)
    println(sol)
    println(obj)
end