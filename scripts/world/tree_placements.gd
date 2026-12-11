# TREE_PLACEMENTS - Atualização 0.5.1 (Harvestable World Integration).
#
# Lista ESTÁTICA e DETERMINÍSTICA das 85 árvores que até o 0.5 eram só desenho no mapa (tiles das camadas
# Objects e Canopy) e que agora viram ResourceNodes coletáveis. Nada aqui é sorteado, gerado ou descoberto lendo
# pixels durante o jogo: o jogo apenas CONFERE se os 4 tiles de cada árvore estão onde esta lista diz que estão.
#
# Campos de cada entrada:
#   id       ID único e estável do nó. É a chave do registro no world_save.json (não mude depois de lançado).
#            Formato: oak_map_<coluna>_<linha> da coordenada de origem (2 dígitos cada).
#   cell     Coordenada de ORIGEM = célula do tile ESQUERDO do tronco na camada Objects (a copa fica na linha de cima).
#   variant  "A" ou "B": visual da árvore (define quais tiles são removidos e quais texturas o nó usa).
#   type     Tipo de ResourceNode. Hoje só "oak_tree" (mesmo Resource ID, vida, ferramenta e recompensa do carvalho).
#   reach    (opcional) alcance extra, em pixels, para as 20 árvores da fileira inferior do mapa (20 px; 28 px nos dois
#            cantos), cujo tronco fica encostado nas paredes invisíveis do limite do mundo (veja o README, "Árvores da borda").
#   bar_dy   (opcional, junto com reach) onde a barra de resistência é desenhada em relação à base do tronco (padrão +9 px,
#            abaixo). Na fileira inferior vale -14, porque abaixo da base já é fora do mapa e a barra não apareceria.
#
# Resumo: 85 árvores = 33 da variante A + 52 da variante B. Os 4 carvalhos que já existiam na
# cena (oak_01..oak_04) continuam com os seus IDs e NÃO entram nesta lista (total no mundo: 89).
extends RefCounted

const TREE_PLACEMENTS: Array = [
	{"id": "oak_map_00_01", "cell": Vector2i(0, 1), "variant": "A", "type": "oak_tree"},
	{"id": "oak_map_02_01", "cell": Vector2i(2, 1), "variant": "A", "type": "oak_tree"},
	{"id": "oak_map_04_01", "cell": Vector2i(4, 1), "variant": "B", "type": "oak_tree"},
	{"id": "oak_map_06_01", "cell": Vector2i(6, 1), "variant": "B", "type": "oak_tree"},
	{"id": "oak_map_08_01", "cell": Vector2i(8, 1), "variant": "A", "type": "oak_tree"},
	{"id": "oak_map_10_01", "cell": Vector2i(10, 1), "variant": "A", "type": "oak_tree"},
	{"id": "oak_map_12_01", "cell": Vector2i(12, 1), "variant": "A", "type": "oak_tree"},
	{"id": "oak_map_14_01", "cell": Vector2i(14, 1), "variant": "A", "type": "oak_tree"},
	{"id": "oak_map_16_01", "cell": Vector2i(16, 1), "variant": "B", "type": "oak_tree"},
	{"id": "oak_map_18_01", "cell": Vector2i(18, 1), "variant": "B", "type": "oak_tree"},
	{"id": "oak_map_20_01", "cell": Vector2i(20, 1), "variant": "B", "type": "oak_tree"},
	{"id": "oak_map_22_01", "cell": Vector2i(22, 1), "variant": "B", "type": "oak_tree"},
	{"id": "oak_map_24_01", "cell": Vector2i(24, 1), "variant": "B", "type": "oak_tree"},
	{"id": "oak_map_26_01", "cell": Vector2i(26, 1), "variant": "B", "type": "oak_tree"},
	{"id": "oak_map_28_01", "cell": Vector2i(28, 1), "variant": "B", "type": "oak_tree"},
	{"id": "oak_map_30_01", "cell": Vector2i(30, 1), "variant": "B", "type": "oak_tree"},
	{"id": "oak_map_32_01", "cell": Vector2i(32, 1), "variant": "B", "type": "oak_tree"},
	{"id": "oak_map_34_01", "cell": Vector2i(34, 1), "variant": "B", "type": "oak_tree"},
	{"id": "oak_map_36_01", "cell": Vector2i(36, 1), "variant": "A", "type": "oak_tree"},
	{"id": "oak_map_38_01", "cell": Vector2i(38, 1), "variant": "B", "type": "oak_tree"},
	{"id": "oak_map_00_03", "cell": Vector2i(0, 3), "variant": "B", "type": "oak_tree"},
	{"id": "oak_map_38_03", "cell": Vector2i(38, 3), "variant": "B", "type": "oak_tree"},
	{"id": "oak_map_03_04", "cell": Vector2i(3, 4), "variant": "B", "type": "oak_tree"},
	{"id": "oak_map_30_04", "cell": Vector2i(30, 4), "variant": "A", "type": "oak_tree"},
	{"id": "oak_map_00_05", "cell": Vector2i(0, 5), "variant": "B", "type": "oak_tree"},
	{"id": "oak_map_08_05", "cell": Vector2i(8, 5), "variant": "B", "type": "oak_tree"},
	{"id": "oak_map_38_05", "cell": Vector2i(38, 5), "variant": "B", "type": "oak_tree"},
	{"id": "oak_map_35_06", "cell": Vector2i(35, 6), "variant": "B", "type": "oak_tree"},
	{"id": "oak_map_00_07", "cell": Vector2i(0, 7), "variant": "B", "type": "oak_tree"},
	{"id": "oak_map_03_07", "cell": Vector2i(3, 7), "variant": "B", "type": "oak_tree"},
	{"id": "oak_map_29_07", "cell": Vector2i(29, 7), "variant": "B", "type": "oak_tree"},
	{"id": "oak_map_38_07", "cell": Vector2i(38, 7), "variant": "B", "type": "oak_tree"},
	{"id": "oak_map_32_08", "cell": Vector2i(32, 8), "variant": "A", "type": "oak_tree"},
	{"id": "oak_map_00_09", "cell": Vector2i(0, 9), "variant": "A", "type": "oak_tree"},
	{"id": "oak_map_06_09", "cell": Vector2i(6, 9), "variant": "B", "type": "oak_tree"},
	{"id": "oak_map_38_09", "cell": Vector2i(38, 9), "variant": "A", "type": "oak_tree"},
	{"id": "oak_map_03_10", "cell": Vector2i(3, 10), "variant": "A", "type": "oak_tree"},
	{"id": "oak_map_09_10", "cell": Vector2i(9, 10), "variant": "B", "type": "oak_tree"},
	{"id": "oak_map_29_10", "cell": Vector2i(29, 10), "variant": "B", "type": "oak_tree"},
	{"id": "oak_map_00_11", "cell": Vector2i(0, 11), "variant": "A", "type": "oak_tree"},
	{"id": "oak_map_38_11", "cell": Vector2i(38, 11), "variant": "A", "type": "oak_tree"},
	{"id": "oak_map_00_13", "cell": Vector2i(0, 13), "variant": "A", "type": "oak_tree"},
	{"id": "oak_map_26_13", "cell": Vector2i(26, 13), "variant": "B", "type": "oak_tree"},
	{"id": "oak_map_29_13", "cell": Vector2i(29, 13), "variant": "B", "type": "oak_tree"},
	{"id": "oak_map_38_13", "cell": Vector2i(38, 13), "variant": "B", "type": "oak_tree"},
	{"id": "oak_map_00_15", "cell": Vector2i(0, 15), "variant": "B", "type": "oak_tree"},
	{"id": "oak_map_38_15", "cell": Vector2i(38, 15), "variant": "A", "type": "oak_tree"},
	{"id": "oak_map_00_17", "cell": Vector2i(0, 17), "variant": "B", "type": "oak_tree"},
	{"id": "oak_map_38_17", "cell": Vector2i(38, 17), "variant": "A", "type": "oak_tree"},
	{"id": "oak_map_00_19", "cell": Vector2i(0, 19), "variant": "A", "type": "oak_tree"},
	{"id": "oak_map_38_19", "cell": Vector2i(38, 19), "variant": "B", "type": "oak_tree"},
	{"id": "oak_map_25_20", "cell": Vector2i(25, 20), "variant": "B", "type": "oak_tree"},
	{"id": "oak_map_34_20", "cell": Vector2i(34, 20), "variant": "A", "type": "oak_tree"},
	{"id": "oak_map_00_21", "cell": Vector2i(0, 21), "variant": "B", "type": "oak_tree"},
	{"id": "oak_map_03_21", "cell": Vector2i(3, 21), "variant": "A", "type": "oak_tree"},
	{"id": "oak_map_38_21", "cell": Vector2i(38, 21), "variant": "B", "type": "oak_tree"},
	{"id": "oak_map_00_23", "cell": Vector2i(0, 23), "variant": "B", "type": "oak_tree"},
	{"id": "oak_map_23_23", "cell": Vector2i(23, 23), "variant": "A", "type": "oak_tree"},
	{"id": "oak_map_28_23", "cell": Vector2i(28, 23), "variant": "B", "type": "oak_tree"},
	{"id": "oak_map_33_23", "cell": Vector2i(33, 23), "variant": "A", "type": "oak_tree"},
	{"id": "oak_map_38_23", "cell": Vector2i(38, 23), "variant": "B", "type": "oak_tree"},
	{"id": "oak_map_04_24", "cell": Vector2i(4, 24), "variant": "A", "type": "oak_tree"},
	{"id": "oak_map_09_24", "cell": Vector2i(9, 24), "variant": "A", "type": "oak_tree"},
	{"id": "oak_map_00_25", "cell": Vector2i(0, 25), "variant": "B", "type": "oak_tree"},
	{"id": "oak_map_38_25", "cell": Vector2i(38, 25), "variant": "B", "type": "oak_tree"},
	{"id": "oak_map_00_27", "cell": Vector2i(0, 27), "variant": "B", "type": "oak_tree", "reach": 28, "bar_dy": -14},
	{"id": "oak_map_02_27", "cell": Vector2i(2, 27), "variant": "A", "type": "oak_tree", "reach": 20, "bar_dy": -14},
	{"id": "oak_map_04_27", "cell": Vector2i(4, 27), "variant": "B", "type": "oak_tree", "reach": 20, "bar_dy": -14},
	{"id": "oak_map_06_27", "cell": Vector2i(6, 27), "variant": "A", "type": "oak_tree", "reach": 20, "bar_dy": -14},
	{"id": "oak_map_08_27", "cell": Vector2i(8, 27), "variant": "A", "type": "oak_tree", "reach": 20, "bar_dy": -14},
	{"id": "oak_map_10_27", "cell": Vector2i(10, 27), "variant": "B", "type": "oak_tree", "reach": 20, "bar_dy": -14},
	{"id": "oak_map_12_27", "cell": Vector2i(12, 27), "variant": "B", "type": "oak_tree", "reach": 20, "bar_dy": -14},
	{"id": "oak_map_14_27", "cell": Vector2i(14, 27), "variant": "B", "type": "oak_tree", "reach": 20, "bar_dy": -14},
	{"id": "oak_map_16_27", "cell": Vector2i(16, 27), "variant": "A", "type": "oak_tree", "reach": 20, "bar_dy": -14},
	{"id": "oak_map_18_27", "cell": Vector2i(18, 27), "variant": "B", "type": "oak_tree", "reach": 20, "bar_dy": -14},
	{"id": "oak_map_20_27", "cell": Vector2i(20, 27), "variant": "B", "type": "oak_tree", "reach": 20, "bar_dy": -14},
	{"id": "oak_map_22_27", "cell": Vector2i(22, 27), "variant": "A", "type": "oak_tree", "reach": 20, "bar_dy": -14},
	{"id": "oak_map_24_27", "cell": Vector2i(24, 27), "variant": "A", "type": "oak_tree", "reach": 20, "bar_dy": -14},
	{"id": "oak_map_26_27", "cell": Vector2i(26, 27), "variant": "B", "type": "oak_tree", "reach": 20, "bar_dy": -14},
	{"id": "oak_map_28_27", "cell": Vector2i(28, 27), "variant": "A", "type": "oak_tree", "reach": 20, "bar_dy": -14},
	{"id": "oak_map_30_27", "cell": Vector2i(30, 27), "variant": "A", "type": "oak_tree", "reach": 20, "bar_dy": -14},
	{"id": "oak_map_32_27", "cell": Vector2i(32, 27), "variant": "B", "type": "oak_tree", "reach": 20, "bar_dy": -14},
	{"id": "oak_map_34_27", "cell": Vector2i(34, 27), "variant": "B", "type": "oak_tree", "reach": 20, "bar_dy": -14},
	{"id": "oak_map_36_27", "cell": Vector2i(36, 27), "variant": "B", "type": "oak_tree", "reach": 20, "bar_dy": -14},
	{"id": "oak_map_38_27", "cell": Vector2i(38, 27), "variant": "A", "type": "oak_tree", "reach": 28, "bar_dy": -14},
]
