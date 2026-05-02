

function stabilizedLambda(stabilization::singleParameterStabilization, lambdas::Vector{Float64})
    return [(1 - stabilization.alpha) * lambdas[i] + (stabilization.alpha) * stabilization.stabilityCenter[i] for i in eachindex(lambdas)]
end

 function updateStabilityCenter!(stab::singleParameterStabilization, newLB::Float64, lambdas::Vector{Float64})
        if newLB < stab.centerUpperbound + 1e-9  # piccola tolleranza per sicurezza numerica
            stab.stabilityCenter = copy(lambdas)
            stab.centerUpperbound = newLB
        end
    end