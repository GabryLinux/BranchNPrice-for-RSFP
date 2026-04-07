using Test, RSFP

@testset "TimeoutExtremePruning_test" begin
    seconds = 1
    instance = PricingInstancefromJSONFile("test_files/instance0_test.json")
    pruningStrategy = RSFP.initTimeoutExtremePruning(instance, 4, seconds)
    @test pruningStrategy.dominance isa RSFP.ExactDominance
    sleep(seconds + 0.5) # Wait for the timeout to trigger
    RSFP.checkTimeout(pruningStrategy) # Manually trigger the timeout check
    @test pruningStrategy.dominance isa RSFP.SSRDominance
end