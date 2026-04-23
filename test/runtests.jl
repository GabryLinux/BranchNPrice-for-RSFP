using Test, RSFP, RSFP.Pricing
using DataStructures

#@testset "Pricing_tests" begin
#    include("pricing_tests/all_pricing_tests.jl")
#end

#@testset "colgen_tests" begin
#    include("colgen_tests/all_colgen_tests.jl")
#end

#@testset "RF_tests" begin
#    include("RF_tests/alltests.jl")
#end

#@testset "candidate_selection_tests" begin
#    include("candidate_tests/alltests.jl")
#end
@testset "branch_n_price_tests" begin
    #include("bnp_tests/alltests.jl")
end

@testset "benchmark_tests" begin
    include("benchmark/runbenchmark.jl")
end