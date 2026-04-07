using Test, RSFP
using DataStructures

@testset "Pricing_tests" begin
    include("pricing_tests/all_pricing_tests.jl")
end