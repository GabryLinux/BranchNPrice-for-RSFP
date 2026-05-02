#Aggiungere criterio di uguaglianza per columns




"""
    It returns true if the column satisfies the node-merging transformation, false otherwise.
"""
function satisfyConstraint(col::Column, tp::NodeTogetherTransformation)
    u = tp.u
    v = tp.v
    if (u in col.nodes) && (v in col.nodes) || !(u in col.nodes) && !(v in col.nodes)
        return true
    else        
        return false
    end
end

"""
    It returns true if the column satisfies the node-separation transformation, false otherwise.
"""
function satisfyConstraint(col::Column, tp::NodeSeparatedTransformation)
    u = tp.u
    v = tp.v
    if (u in col.nodes) && !(v in col.nodes) || 
        !(u in col.nodes) && (v in col.nodes) || 
        !(u in col.nodes) && !(v in col.nodes)
        return true
    else        
        return false
    end
end


function satisfyConstraint(col::Column, tp::TransformedPricing)
    return satisfyConstraint(col, tp.transfomation) && satisfyConstraint(col, tp.parent)
end

function satisfyConstraint(col::Column, tp::OriginalPricing)
    return true
end

function addColumn!(pool::ColumnPool, tp::TransformedPricing, col::Column)
    vertices = RSFP.detransformColumn(col, tp).nodes
    detransformedCol = Column(0.0, vertices, [])
    push!(pool.columns, detransformedCol)
end

function addColumn!(pool::ColumnPool, tp::OriginalPricing, col::Column)
    detransformedCol = Column(0.0, col.nodes, [])
    push!(pool.columns, detransformedCol)
end

function addColumn!(pool::ColumnPool, instance::RSFP.AbstractTransformedPricing, col::Vector{Column})
    for c in col
        addColumn!(pool, instance, c)
    end
end

function getColumnsFromPool(pool::ColumnPool, tp::AbstractTransformedPricing)
    possibleColumns = Vector{Column}()
    for col in pool.columns
        if satisfyConstraint(col, tp)
            push!(possibleColumns, deepcopy(col))
        end
    end
    return possibleColumns
end