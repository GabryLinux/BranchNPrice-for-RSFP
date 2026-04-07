using Test, RSFP
using DataStructures

@testset "instance_loading" begin
    include("instanceLoading_tests.jl")
end

@testset "pricing_tests" begin
    include("pricing_tests.jl")
end

@testset "dominance_tests" begin
    include("dominance_tests.jl")
end

@testset "pricing_tests_w_dominance" begin
    include("pricing_tests_w_dominance.jl")
end

@testset "colored_list_tests" begin
    include("colored_list_tests.jl")
end

@testset "pricing_upperbound_tests" begin
    include("pricing_upperbound_tests.jl")
end

@testset "pricing_tests_w_upperbound" begin
    include("pricing_tests_w_upperbound.jl")
end

@testset "pricing_pruning_tests" begin
    include("pricing_pruning_tests.jl")
end