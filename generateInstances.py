# SCRIPT FOR INSTANCE GENERATION of the RSFP problem.

import random as rand

from numpy import sqrt

def generate_instance_RSFP(V, K, deg):
    edges = set()  # Usiamo un set per evitare duplicati identici (i, j, k)
    
    # 1. Generazione base degli archi
    for i in range(1, V + 1):
        for _ in range(deg):
            # Garantiamo i != j scegliendo un offset
            j = i
            while j == i:
                j = rand.randint(1, V)
            
            # Condizione i < j: ordiniamo u e v
            u, v = (i, j) if i < j else (j, i)
            
            # Usiamo colori nell'intervallo [2, K] 
            # Riserviamo il colore '1' per l'unicità
            k = rand.randint(2, max(2, K))
            edges.add((u, v, k))

    # Convertiamo in lista per poter modificare un elemento specifico
    edges_list = list(edges)

    # 2. Garantiamo l'esistenza di un arco con un colore unico
    if edges_list:
        # Prendiamo un arco a caso (o il primo) e gli assegniamo il colore riservato 1
        target_idx = rand.randint(0, len(edges_list) - 1)
        u, v, _ = edges_list[target_idx]
        edges_list[target_idx] = (u, v, 1) # Il colore 1 sarà l'unico nel set
    

    return {
        "V": V,
        "K": K,
        "E": edges_list,
        "deg": deg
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
### FOR BRANCH N PRICE TESTING
n = 40 # number of vertices
K = [5, 10, 20] # number of colors
deg = [10, 20, 30] # degree of the graph

# n = 100
# K = [25, 50, 75, 100] # number of colors
# deg = [25, 50, 100] # degree of the graph
instances = []

for k in K:
    for d in deg:
        instance = generate_instance_Pricing(n, k, d)
        instances.append(instance)

# Save instances to a file
import json
with open('instancesPricing.json', 'w') as f:
    json.dump(instances, f, indent=4)