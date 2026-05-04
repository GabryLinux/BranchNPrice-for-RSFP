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
    instances = getPricingInstancesFromJSONFile("./benchmark/instancesPricing.json")
    for instance in instances
        
        pruningStrategy = RSFP.Pricing.ERP(instance, 1e-2, 1e-4)
        elapsed = @elapsed RSFP.Pricing.solvePricingProblem(instance, pruningStrategy)
        @info "\nSolved instance with V=$(instance.n) and K=$(instance.k) and degree=$(instance.E[1] |> length)"
        @info "Time taken: $(elapsed) seconds\n\n\n"
        println("\n")
    end
end

function runRSFPTests()
    disableLogging()
    instances = getRSFPInstancesFromJSONFile("./benchmark/instances.json")
    for instance in instances

        
        #elapsed = @elapsed RSFP.branchAndPrice(instance)
        (obj, solution), elapsed = @timed RSFP.branchAndPrice(instance)
        @info "\n\nRunning instance with V=$(instance.n) and K=$(instance.k) and degree=$(instance.E[1] |> length)"
        @info "Optimal objective: $obj"
        @info "Optimal solution: $solution"
        verticesInSolution = []
        for component in solution
            verteces = BitSet()
            for (u, v, color) in component
                push!(verteces, u)
                push!(verteces, v)
            end
            push!(verticesInSolution, verteces)
        end
        @info "Vertices in solution: $verticesInSolution"
        @info "Time taken: $(elapsed) seconds"
        @info "\n\n"

    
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

function enableLoggingOnFile(filename::String)
    file_logger = FileLogger(filename)
    global_logger(file_logger)
end

enableLoggingOnFile("benchmarkBNP.txt")
#runPricingTests()
runRSFPTests()