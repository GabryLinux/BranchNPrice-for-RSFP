using RSFP

###############################################################
abstract type AbstractDominance end

# Function to check if state1 dominates state2 according to the dominance relation defined
# It returns 1 if state1 dominates state2, -1 if state2 dominates state1, and 0 if neither dominates the other.
function dominance_check(dom::AbstractDominance, state1::State, state2::State)
    error("ABSTRACT METHOD")
end
##############################################################





####################################################################
struct NonDominance <: AbstractDominance end

function dominance_check(_::NonDominance, state1::State, state2::State)
    return 0
end
####################################################################




##################################################################
struct ExactDominance <: AbstractDominance end

function dominance_check(_::ExactDominance, state1::State, state2::State)
    # Check if the available edges of state1 are a subset of those of state2
    availableEdges1 = Set(state1.availableEdges)
    availableEdges2 = Set(state2.availableEdges)

    if left_dominate_right(state1, state2, availableEdges1, availableEdges2)
        return 1
    elseif right_dominate_left(state1, state2, availableEdges1, availableEdges2)
        return -1
    else
        return 0
    end
end

function left_dominate_right(state1::State, state2::State, availableEdges1::Set, availableEdges2::Set)
    if length(availableEdges2) > length(availableEdges1)
        return false
    end

    for edge in availableEdges2
        if !(edge in availableEdges1)
            return false
        end
    end

    if state1.cost > state2.cost
        return true
    else
        return false
    end
end 

function right_dominate_left(state1::State, state2::State, availableEdges1::Set, availableEdges2::Set)
    if length(availableEdges2) <= length(availableEdges1)
        return false
    end

    for edge in availableEdges1
        if !(edge in availableEdges2)
            return false
        end
    end

    if state2.cost > state1.cost
        return true
    else
        return false
    end
end 

##################################################################################




