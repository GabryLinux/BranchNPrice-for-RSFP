
import RSFP, Test


@testset "nodemerging_test" begin
    # Creiamo un'istanza di test
    n = 5
    k = 3
    E = Dict{Int, Vector{Tuple{Int, Int, Int}}}()
    E[1] = [(1, 2, 1), (1, 3, 2)]
    E[2] = [(2, 3, 1), (2, 4, 3)]
    E[3] = [(1, 2, 2), (5, 1, 4)]
    E[4] = [(4, 3, 3)]
    E[5] = [(3, 4, 4)]
    lambda = [10.0, 20.0, 30.0, 40.0, 50.0]
    instance = RSFP.PricingInstance(n, k, E, lambda)
    
    # Applichiamo la trasformazione NodeTogether su (2,4)
    transformedInstance = RSFP.OriginalPricing(instance)
    transformedInstance = RSFP.transformInstance(transformedInstance, RSFP.NodesTogether(2, 4))
    @test transformedInstance.parent == RSFP.OriginalPricing(instance)
    actualTransformation = transformedInstance.transformation
    @test actualTransformation.u == transformedInstance.transformation.u == 2
    @test actualTransformation.v == transformedInstance.transformation.v == 4
    @test actualTransformation.mergedNode == transformedInstance.transformation.mergedNode == 2
    @test actualTransformation.oldLambdaU == transformedInstance.transformation.oldLambdaU == 20.0
    @test actualTransformation.oldLambdaV == transformedInstance.transformation.oldLambdaV == 40.0
    @test actualTransformation.oldEdgesU == transformedInstance.transformation.oldEdgesU == [(2, 3, 1), (2, 4, 3)]
    @test actualTransformation.oldEdgesV == transformedInstance.transformation.oldEdgesV == [(4, 3, 3)]
    @test actualTransformation.oldColorsU == transformedInstance.transformation.oldColorsU == BitSet()
    @test actualTransformation.oldColorsV == transformedInstance.transformation.oldColorsV == BitSet()

    @test transformedInstance.instance.E[5] == [(3, 2, 4)]  # L'arco (3,5) è stato aggiornato a (3,2)
    @test transformedInstance.instance.lambda[2] == 60.0  # La lambda di 2 è la somma di 2 e 4
    @test transformedInstance.instance.lambda[4] == 0.0   # La lambda di 4 è stata azzerata
    @test transformedInstance.instance.E[4] == []  # Il nodo 4 non ha più archi
end

@testset "nodeseparation_test" begin
    # Creiamo un'istanza di test
    n = 5
    k = 3
    E = Dict{Int, Vector{Tuple{Int, Int, Int}}}()
    E[1] = [(1, 2, 1), (1, 3, 2)]
    E[2] = [(2, 3, 1), (2, 4, 3)]
    E[3] = [(1, 2, 2), (5, 1, 4)]
    E[4] = [(2, 3, 3)]
    E[5] = [(3, 4, 4)]
    lambda = [10.0, 20.0, 30.0, 40.0, 50.0]
    instance = RSFP.PricingInstance(n, k, E, lambda)
    
    # Applichiamo la trasformazione NodeSeparated su (2,4)
    transformedInstance = RSFP.OriginalPricing(instance)
    transformedInstance = RSFP.transformInstance(transformedInstance, RSFP.NodesSeparated(2, 4))
    @test transformedInstance.parent == RSFP.OriginalPricing(instance)
    actualTransformation = transformedInstance.transformation
    @test actualTransformation.u == transformedInstance.transformation.u == 2
    @test actualTransformation.v == transformedInstance.transformation.v == 4
    @test actualTransformation.oldColorsU == transformedInstance.transformation.oldColorsU == BitSet()
    @test actualTransformation.oldColorsV == transformedInstance.transformation.oldColorsV == BitSet()

    @test transformedInstance.instance.k == instance.k + 1  # Il numero di colori è aumentato di 1
    @test transformedInstance.instance.vertexColors[2] == BitSet([instance.k + 1])  # Il nodo 2 ha il nuovo colore
    @test transformedInstance.instance.vertexColors[4] == BitSet([instance.k + 1])  # Il nodo 4 ha il nuovo colore
end