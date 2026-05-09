import json

import networkx as nx
import matplotlib.pyplot as plt
from matplotlib.patches import Patch
import re

# Importiamo i dati da un JSON
with open('test/benchmark/instances.json', 'r') as f:
    data = f.read()
    json_data = json.loads(data)

# I tuoi dati

K = json_data[0]['K']
# Estrai archi
pattern = r'\[(\d+),(\d+),(\d+)\]'
edges_with_colors = json_data[0]['E']

# Mappa colori
unique_colors = sorted(set(c for _, _, c in edges_with_colors))
palette = ['red', 'blue', 'green', 'orange', 'purple', 'brown', 'pink', 'gray', 'olive', 'cyan']
color_map = {val: palette[i % len(palette)] for i, val in enumerate(unique_colors)}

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