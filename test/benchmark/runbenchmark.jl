using BenchmarkTools
using JSON
using Base.Threads
using Logging, LoggingExtras

function getRSFPInstancesFromJSONFile(filename::String)
    open(filename) do file
        data = JSON.parse(file)
        instances = []
        for instance_data in data
            V = instance_data["V"]
            K = instance_data["K"]
            E = Dict{Int, Vector{Tuple{Int, Int, Int}}}()
            for u in 1:V
                E[u] = Vector{Tuple{Int, Int, Int}}()
            end
            for edge in instance_data["E"]
                u, v, color = edge
                push!(E[u], (u, v, color))
            end
            push!(instances, RSFP.RSFPInstance(V, K, E))
        end
        return instances
    end
end

function getPricingInstancesFromJSONFile(filename::String)
    open(filename) do file
        data = JSON.parse(file)
        instances = []
        for instance_data in data
            V = instance_data["V"]
            K = instance_data["K"]
            E = Dict{Int, Vector{Tuple{Int, Int, Int}}}()
            for u in 1:V
                E[u] = Vector{Tuple{Int, Int, Int}}()
            end
            for edge in instance_data["E"]
                u, v, color = edge
                push!(E[u], (u, v, color))
            end
            lambdas = [Float64(x) for x in instance_data["lambda_nodes"]]
            push!(instances, RSFP.PricingInstance(V, K, E, lambdas))
        end
        return instances
    end
end

function runPricingTests()
    instances = getPricingInstancesFromJSONFile("./benchmark/instances.json")
    for instance in instances
        println("Running instance with V=$(instance.n) and K=$(instance.k)")
        
        pruningStrategy = RSFP.Pricing.TimeoutExtremePruning(instance, 0.1, 1e-6)
        elapsed = @elapsed RSFP.Pricing.solvePricingProblem(instance, pruningStrategy)
        println("Time taken: $(elapsed) seconds")
        println("\n")
    end
end

function runRSFPTests()
    disableLogging()
    instances = getRSFPInstancesFromJSONFile("./benchmark/instances.json")
    for instance in instances
        println("Running instance with V=$(instance.n) and K=$(instance.k)")
        
        #elapsed = @elapsed RSFP.branchAndPrice(instance)
        (obj, solution), elapsed = @timed RSFP.branchAndPrice(instance)
        println("Optimal objective: $obj")
        println("Optimal solution: $solution")
        println("Time taken: $(elapsed) seconds")
        println("\n")
    end
end

function disableLogging()
    filtro_logger = EarlyFilteredLogger(global_logger()) do log
        # Se il modulo di provenienza è RSFP.Pricing, scarta il log (return false)
        if log._module == RSFP.Pricing
            return false
        end
        return true
    end

    # Imposta il filtro come logger globale
    global_logger(filtro_logger)
end

if nthreads() == 1
    error("Run this script with julia --threads auto to enable multithreading and speed up the execution of the tests.")
end
#runPricingTests()
runRSFPTests()