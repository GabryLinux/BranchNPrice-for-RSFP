import networkx as nx
import matplotlib.pyplot as plt
import re

# I tuoi dati
data = """
[1,12,1], [1,8,3], [1,8,2], [1,2,3], [1,5,1], [2,16,1], [2,4,4], [2,6,1], [2,5,1], [2,10,2], [3,9,3], [3,17,4], [3,17,1], [3,8,3], [3,15,4], [4,3,4], [4,12,4], [4,17,1], [4,2,3], [4,8,2], [5,1,4], [5,9,1], [5,6,1], [5,18,1], [5,7,1], [6,8,2], [6,2,4], [6,18,1], [6,9,2], [6,8,3], [7,4,2], [7,17,2], [7,13,2], [7,4,3], [8,2,3], [8,19,1], [8,5,3], [8,4,1], [8,2,2], [9,19,3], [9,5,3], [9,12,2], [9,12,2], [9,13,2], [10,4,1], [10,7,4], [10,2,2], [10,6,2], [10,12,3], [11,10,3], [11,16,2], [11,15,2], [11,16,4], [11,19,1], [12,11,4], [12,8,1], [12,16,4], [12,11,3], [12,8,2], [13,15,1], [13,6,1], [13,10,3], [13,6,2], [13,10,1], [14,3,2], [14,3,4], [14,19,4], [14,13,4], [15,5,3], [15,4,1], [15,18,3], [15,8,3], [15,2,4], [16,9,4], [16,15,2], [16,3,2], [16,13,3], [16,7,3], [17,4,2], [17,18,3], [17,14,4], [17,18,1], [17,10,1], [18,14,1], [18,7,1], [18,10,4], [18,8,1], [19,3,2], [19,12,1], [19,1,4], [19,13,2], [20,6,1], [20,15,1], [20,2,1], [20,3,1], [20,8,4]
"""

# Estrai archi
pattern = r'\[(\d+),(\d+),(\d+)\]'
edges_with_colors = [(int(u), int(v), int(c)) for u, v, c in re.findall(pattern, data)]

# Mappa colori
color_map = {1: 'red', 2: 'blue', 3: 'green', 4: 'orange'}

# Crea grafo
G = nx.Graph()
for u, v, c in edges_with_colors:
    G.add_edge(u, v, color=color_map[c])

# Layout
pos = nx.spring_layout(G, seed=42, k=1, iterations=50)

# Disegna il grafo
plt.figure(figsize=(14, 10))

# Disegna archi per colore
for color_name in set(color_map.values()):
    edges = [(u, v) for u, v, d in G.edges(data=True) if d['color'] == color_name]
    if edges:
        nx.draw_networkx_edges(G, pos, edgelist=edges, edge_color=color_name, width=2)

# Disegna nodi
nx.draw_networkx_nodes(G, pos, node_color='lightblue', node_size=500, edgecolors='darkblue', linewidths=2)

# Disegna etichette
nx.draw_networkx_labels(G, pos, font_size=10, font_weight='bold')

# Titolo e legenda
plt.title("Grafo Colorato", fontsize=16, fontweight='bold')

# Crea legenda manuale
from matplotlib.patches import Patch
legend_elements = [Patch(facecolor=color_name, label=color_name, edgecolor='black') 
                   for color_name in color_map.values()]
plt.legend(handles=legend_elements, loc='upper right', title='Colori archi')

plt.axis('off')
plt.tight_layout()
plt.show()

# Stampa info
print(f"Nodi: {G.number_of_nodes()}")
print(f"Archi: {G.number_of_edges()}")