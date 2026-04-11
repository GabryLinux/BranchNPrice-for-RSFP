using Test

include("../../src/Pricing/Types.jl")
include("../../src/Pricing/ColoredLists.jl")

@testset "colored_list_init_test" begin
    cl1 = getColorListFromEdges(3, [(1,2,1)])
    cl2 = getColorListFromEdges(3, [(1,2,1), (2,3,2), (3,4,3), (4,5,1)])

    @test length(cl1._data[1]) == 1
    @test length(cl1._data[2]) == 0
    @test length(cl1._data[3]) == 0
    @test length(cl2._data[1]) == 2
    @test length(cl2._data[2]) == 1
    @test length(cl2._data[3]) == 1
end

@testset "colored_list_push_test" begin
    cl = getColorListFromEdges(3, [(1,2,1), (2,3,2)])
    cl2 = getColorListFromEdges(3, [(3,4,3), (4,5,1)])
    pushColorList!(cl, cl2._data)
    @test length(cl._data[1]) == 2
    @test length(cl._data[2]) == 1
    @test length(cl._data[3]) == 1

    pushColorList!(cl, getColorListFromEdges(3, [(1,2,1)])._data)
    @test length(cl._data[1]) == 2
end

@testset "colored_list_drop_test" begin
    cl = getColorListFromEdges(3, [(1,2,1), (2,3,2), (3,4,3)])
    @test length(cl._data[2]) == 1
    dropColor!(cl, 2)
    @test length(cl._data[1]) == 1
    @test length(cl._data[2]) == 0
    @test length(cl._data[3]) == 1
end

@testset "push_after_drop_test" begin
    cl = getColorListFromEdges(3, [(1,2,1), (2,3,2), (3,4,3)])
    dropColor!(cl, 2)
    
    pushColorList!(cl, [(2,3,2)], BitSet())
    @test length(cl._data[1]) == 1
    @test length(cl._data[2]) == 0
    @test length(cl._data[3]) == 1
end

@testset "vertex_color_push_test" begin
    cl = getColorListFromEdges(5, [(1,2,1), (2,3,2), (3,4,3)])
    pushColorList!(cl, [(5,6,4), (6,7,5)], BitSet([5]))
    @test length(cl._data[1]) == 1
    @test length(cl._data[2]) == 1
    @test length(cl._data[3]) == 1
    @test length(cl._data[4]) == 1
    @test length(cl._data[5]) == 0
end