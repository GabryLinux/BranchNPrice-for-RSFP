import Test
import JuMP
import RSFP

@testset "mostfractional_test" begin
    activeColumns = [
        (BitSet([1, 2, 3]), 0.5),
        (BitSet([2, 3, 4]), 0.7),
        (BitSet([1, 4]), 0.2),
        (BitSet([3, 4]), 0.9),
    ]

    instance = RSFP.PricingInstance(
            4,
            1,
            Dict(
                1 => [(1, 2, 1), (1, 3, 1)], 
                2 => [(2, 3, 1), (2, 4, 1)], 
                3 => [(3, 4, 1), (3, 1, 1)], 
                4 => [(4, 2, 1), (4, 1, 1)]),
            [0.0, 0.0, 0.0, 0.0]
        )

    """Co-occorrence Matrix
    [
        [0.0, 0.5, 0.5, 0.2],
        [0.5, 0.0, 0.8, 0.3],
        [0.5, 0.8, 0.0, 0.4],
        [0.2, 0.3, 0.4, 0.0]
    ]

    """

    sortedPairs = RSFP.mostFractionalCandidateSelection(activeColumns, instance)
    @test [(2, 3), (1, 2), (1, 3), (3, 4), (2, 4)] == sortedPairs
end