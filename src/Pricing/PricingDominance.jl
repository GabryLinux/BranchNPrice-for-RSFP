using RSFP

########################## ABSTRACT DOMINANCE #################################

# Function to check if state1 dominates state2 according to the dominance relation defined
# It returns 1 if state1 dominates state2, -1 if state2 dominates state1, and 0 if neither dominates the other.
function dominance_check(dom::AbstractDominance, state1::State, state2::State)
    error("ABSTRACT METHOD")
end
###############################################################################





########################### NON_DOMINANCE ###############################
function dominance_check(_::NonDominance, state1::State, state2::State)
    return 0
end
#########################################################################





########################### EXACT DOMINANCE ###############################
function dominance_check(_::ExactDominance, state1::State, state2::State)
    # Let's check if state1 dominates state2
    if left_dominate_right(state1, state2)
        return 1
    # Let's check if state2 dominates state1
    elseif right_dominate_left(state1, state2) 
        return -1
    else
        return 0
    end
end

# Left dominates right if it has strictly higher cost and at least the same available edges (or more)
function left_dominate_right(s1::State, s2::State)

    if s1.cost <= s2.cost
        return false
    end

    if !(s1.availableEdges._usedColors ⊆ s2.availableEdges._usedColors)
        return false
    end

    cl1 = s1.availableEdges
    cl2 = s2.availableEdges

    for i in 1:length(cl1._data)
        if length(cl2._data[i]) > length(cl1._data[i])
            return false
        end
            
        for edge in cl2._data[i]
            if !(edge in cl1._data[i])
                return false
            end
        end
    end

    return true
end

# Right dominates left if it has strictly higher cost and at least the same available edges (or more)
function right_dominate_left(s1::State, s2::State)
    return left_dominate_right(s2, s1)
end

##################################################################################


############################## STATE SPACE RELAXATION DOMINANCE ##############################
## S1 dominates S2 if it has higher cost and at least the same available edges (or more)

function dominance_check(_::SSRDominance, state1::State, state2::State)
    # Let's check if state1 dominates state2
    if left_dominateRelaxed_right(state1, state2)
        return 1
    # Let's check if state2 dominates state1
    elseif left_dominateRelaxed_right(state2, state1) 
        return -1
    else
        return 0
    end
end

function left_dominateRelaxed_right(s1::State, s2::State)
    if s1.cost > s2.cost && length(s1.availableEdges) >= length(s2.availableEdges) || 
        s1.cost >= s2.cost && length(s1.availableEdges) > length(s2.availableEdges)
        return true
    else
        return false
    end
end
###################################################################################



################################ GREEDY DOMINANCE #################################
## S1 dominates S2 if it has higher cost and at least the same available edges (or more)

function dominance_check(_::GreedyDominance, state1::State, state2::State)
    # Let's check if state1 dominates state2
    if left_dominateGreedy_right(state1, state2)
        return 1
    # Let's check if state2 dominates state1
    elseif left_dominateGreedy_right(state2, state1) 
        return -1
    else
        return 0
    end
end

function left_dominateGreedy_right(s1::State, s2::State)
    if s1.cost >= s2.cost 
        return true
    else
        return false
    end
end