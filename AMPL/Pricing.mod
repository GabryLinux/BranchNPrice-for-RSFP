# DATA
param N; #number of nodes
param k; #number of colors
param t; #cardinality of the tree
set V := 1..N; # Set of vertices
set K := 1..k; # Set of colors
param E{V,V,K}; # Set of colored non-oriented edges (at most 1 color per edge)
param lambda {V}; #Prices for each node

#VARIABLES
var f{V,V} >= 0; # Flow from node i to node j
var x{i in V,j in V} binary <= sum{kk in K} E[i,j,kk]; # Edge Assignment Variable
var y{V} binary; # Covering node variable
var r{V} binary; # Root variable

#OBJECTIVE
# We want to minimize the price of the covered nodes
# minimize z: 1 - sum{i in V} lambda[i]*y[i]*sum{j in V, kk in K} E[i,j,kk];

# OR

#maximize the total price
maximize z: sum{i in V} lambda[i]*y[i];


#CONSTRAINTS

s.t. exactlyOneRoot:
	sum{i in V} r[i] = 1;

#Ensure to find edges that made up a tree
s.t. connectivity{i in V}:
	sum{j in V} (f[j,i] - f[i,j]) >= y[i] - (t + 1)*r[i];

s.t. treeCardinalityOnEdges:
	sum{i in V, j in V} x[i,j] = t;

s.t. treeCardinalityOnVertices:
	sum{i in V} y[i] = t + 1;

s.t. rootIsAChosenNode{i in V}:
	r[i] <= y[i];
	
subject to capacity {i in V, j in V}:
    f[i,j] <= t * x[i,j];

# The resulting tree can't contain equally colored edges
s.t. colorConstraint{kk in K}:
	sum{i in V, j in V} x[i,j]*E[i,j,kk] <= 1;
	
	
	
	

