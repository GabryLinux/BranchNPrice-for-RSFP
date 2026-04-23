# SCRIPT FOR INSTANCE GENERATION of the RSFP problem.

import random as rand

def generate_instance_RSFP(V, K, deg):
    # V: number of vertices
    # K: number of colors
    # deg: degree of the graph (number of edges per vertex)
    # output_file: path to the output file where the instance will be saved
    
    # generate edges
    edges = []
    for i in range(1,V+1):
        for _ in range(1, deg+1):  # ensure at least 1 edge per vertex
            j = 0
            while j == 0:
                j = (i + rand.randint(1, V)) % V  # ensure j != i
            k = rand.randint(1, K)  # color of the edge
            edges.append((i, j, k))
    

    return {
        "V": V,
        "K": K,
        "E": edges
    }

def generate_instance_Pricing(V, K, deg,):
    # V: number of vertices
    # K: number of colors
    # deg: degree of the graph (number of edges per vertex)
    # output_file: path to the output file where the instance will be saved
    
    
    inst = generate_instance_RSFP(V, K, deg)
    # generate lambda values for nodes
    inst["lambda_nodes"] = [rand.random() for _ in range(V)]

    return inst

############################################################################

n = 20 # number of vertices
K = [4, 8, 16] # number of colors
deg = [5, 10, 20] # degree of the graph

instances = []

for k in K:
    for d in deg:
        instance = generate_instance_Pricing(n, k, d)
        instances.append(instance)

# Save instances to a file
import json
with open('instances.json', 'w') as f:
    json.dump(instances, f, indent=4)