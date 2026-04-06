using Test, RSFP


@testset "nonDominance_test" begin
    nonDominance = RSFP.NonDominance()
    state1 = State(1, RSFP.getColorListFromEdges(1, Vector{Tuple{Int, Int, Int}}([(1,2,1)])), BitSet(), [(1,2,1)], 0.5)
    state2 = State(1, RSFP.getColorListFromEdges(1, Vector{Tuple{Int, Int, Int}}([])), BitSet(), [], 0.8)
    @test dominance_check(nonDominance, state1, state2) == 0
    @test dominance_check(nonDominance, state2, state1) == 0
    @test dominance_check(nonDominance, state2, state2) == 0
end

@testset "ExactDominance_test" begin
    exactDominance = RSFP.ExactDominance()
    state1 = State(1, RSFP.getColorListFromEdges(4, Vector{Tuple{Int, Int, Int}}([(1,2,1)])), BitSet(), [(1,2,1)], 0.5)
    state2 = State(1, RSFP.getColorListFromEdges(4, Vector{Tuple{Int, Int, Int}}([])), BitSet(), [], 0.8)
    state3 = State(2, RSFP.getColorListFromEdges(4, Vector{Tuple{Int, Int, Int}}([(1,2,1),(2,3,4)])), BitSet(), [(2,2,2)], 0.6)
    state4 = State(1, RSFP.getColorListFromEdges(4, Vector{Tuple{Int, Int, Int}}([(3,2,1)])), BitSet(), [], 0.6)
    state5 = State(1, RSFP.getColorListFromEdges(4, Vector{Tuple{Int, Int, Int}}([(1,2,1)])), BitSet(), [], 0.8)

    @test dominance_check(exactDominance, state1, state2) == 0
    @test dominance_check(exactDominance, state1, state1) == 0

    @test dominance_check(exactDominance, state3, state1) == 1
    @test dominance_check(exactDominance, state1, state3) == -1

    @test dominance_check(exactDominance, state4, state1) == 0

    @test dominance_check(exactDominance, state5, state3) == 0
    
end


@testset "SSRDominance_test" begin
    ssrDominance = RSFP.SSRDominance()
    state1 = State(1, RSFP.getColorListFromEdges(4, Vector{Tuple{Int, Int, Int}}([(1,2,1)])), BitSet(), [(1,2,1)], 0.5)
    state2 = State(1, RSFP.getColorListFromEdges(4, Vector{Tuple{Int, Int, Int}}([])), BitSet(), [], 0.8)
    state3 = State(2, RSFP.getColorListFromEdges(4, Vector{Tuple{Int, Int, Int}}([(1,2,1),(2,3,4)])), BitSet(), [(2,2,2)], 0.6)
    state4 = State(1, RSFP.getColorListFromEdges(4, Vector{Tuple{Int, Int, Int}}([(3,2,1)])), BitSet(), [], 0.6)
    state5 = State(1, RSFP.getColorListFromEdges(4, Vector{Tuple{Int, Int, Int}}([(2,2,1), (2,3,2)])), BitSet(), [], 0.8)

    @test dominance_check(ssrDominance, state1, state2) == 0
    @test dominance_check(ssrDominance, state1, state1) == 0

    @test dominance_check(ssrDominance, state3, state1) == 1
    @test dominance_check(ssrDominance, state1, state3) == -1

    @test dominance_check(ssrDominance, state5, state1) == 1

    @test dominance_check(ssrDominance, state5, state3) == 1
end