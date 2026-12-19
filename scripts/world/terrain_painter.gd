extends RefCounted
## 0.8.0: desenha o terreno de um chunk.
##
## Grade dupla (CORNER16): as camadas de terreno ficam deslocadas meio tile para cima/esquerda. Cada célula
## desenhada tem nos seus 4 cantos o centro de 4 tiles do mapa. O terreno de menor prioridade entre os 4
## preenche a célula inteira (camada Base); cada terreno de prioridade maior desenha por cima a parte dele
## (camadas Over1..Over3), usando o tile de borda cuja máscara marca os cantos que são dele OU de prioridade maior.
## Isso resolve qualquer junção (2, 3 ou 4 terrenos diferentes na mesma esquina) sem tiles especiais.
##
## Caminhos (EDGE4) ficam na grade normal, por cima, com o tile escolhido pelos 4 vizinhos (igual ao mapa antigo).

const TerrainDefinition = preload("res://scripts/world/data/terrain_definition.gd")
const TerrainTileset = preload("res://scripts/world/terrain_tileset.gd")

const TILE := 32
## Lado do bloco de terrenos lido para um chunk de N tiles: N + 2 (uma volta a mais de cada lado).
const PAD := 1


## Prepara as tabelas por terreno (feito uma vez por mapa).
## Retorna {"dual": PackedInt32Array (terreno usado na grade dupla), "prio": PackedInt32Array, "edge4": PackedByteArray}.
static func make_tables(terrains: Array, terrain_index: Dictionary) -> Dictionary:
	var dual := PackedInt32Array()
	var prio := PackedInt32Array()
	var edge4 := PackedByteArray()
	for i in terrains.size():
		var t: TerrainDefinition = terrains[i]
		var is_edge4: bool = t.mode == TerrainDefinition.Mode.EDGE4
		edge4.append(1 if is_edge4 else 0)
		dual.append(int(terrain_index.get(t.base_terrain_id, i)) if is_edge4 else i)
		prio.append(t.priority)
	return {"dual": dual, "prio": prio, "edge4": edge4}


## Hash inteiro determinístico (mesmo resultado em qualquer aparelho).
static func hash4(a: int, b: int, c: int, d: int) -> int:
	var h: int = (a * 73856093) ^ (b * 19349663) ^ (c * 83492791) ^ (d * 50331653)
	h &= 0xFFFFFFFF
	h ^= h >> 16
	h = (h * 0x45d9f3b) & 0xFFFFFFFF
	h ^= h >> 16
	h = (h * 0x45d9f3b) & 0xFFFFFFFF
	h ^= h >> 16
	return h


static func hash01(a: int, b: int, c: int, d: int) -> float:
	return float(hash4(a, b, c, d)) / 4294967296.0


## Pinta o chunk. `origin` = primeiro tile GLOBAL do chunk; `n` = lado do chunk em tiles;
## `block` = terrenos de (origin - PAD) com lado n + 2*PAD. `layers` = {"base", "over": [3 camadas], "paths"}.
## Retorna o número de células pintadas.
static func paint(origin: Vector2i, n: int, block: PackedByteArray, tables: Dictionary, tiles: TerrainTileset,
		layers: Dictionary, seed_value: int) -> int:
	var dual: PackedInt32Array = tables["dual"]
	var prio: PackedInt32Array = tables["prio"]
	var edge4: PackedByteArray = tables["edge4"]
	var base: TileMapLayer = layers["base"]
	var over: Array = layers["over"]
	var paths: TileMapLayer = layers["paths"]
	var bw: int = n + PAD * 2
	var painted: int = 0
	# ---- grade dupla: célula (i, j) tem cantos nos tiles (i-1, j-1), (i, j-1), (i-1, j), (i, j)
	for j in n:
		for i in n:
			var gx: int = origin.x + i
			var gy: int = origin.y + j
			# no bloco, o tile (gx-1, gy-1) fica em (i + PAD - 1, j + PAD - 1) = (i, j)
			var k: int = j * bw + i
			var c0: int = dual[block[k]]
			var c1: int = dual[block[k + 1]]
			var c2: int = dual[block[k + bw]]
			var c3: int = dual[block[k + bw + 1]]
			var cell := Vector2i(i, j) + origin
			var low: int = c0
			if prio[c1] < prio[low]:
				low = c1
			if prio[c2] < prio[low]:
				low = c2
			if prio[c3] < prio[low]:
				low = c3
			var ft: Vector2i = tiles.full_tile_at(low, hash4(seed_value, gx, gy, 3), gx, gy)
			if ft.x >= 0:
				base.set_cell(cell - origin, tiles.full_source[low], ft)
			painted += 1
			if c0 == c1 and c1 == c2 and c2 == c3:
				continue
			# terrenos acima da base, em ordem crescente de prioridade
			var done: Array = [low]
			var layer_i: int = 0
			while layer_i < 3:
				var next: int = -1
				for c in [c0, c1, c2, c3]:
					if done.has(c):
						continue
					if next == -1 or prio[c] < prio[next]:
						next = c
				if next == -1:
					break
				done.append(next)
				var p: int = prio[next]
				var mask: int = (1 if prio[c0] >= p else 0) | (2 if prio[c1] >= p else 0) | (4 if prio[c2] >= p else 0) | (8 if prio[c3] >= p else 0)
				if tiles.edge_source[next] >= 0:
					var sid: int = tiles.edge_source[next]
					var ac: Vector2i = tiles.edge_tile_at(next, mask, gx, gy)
					# 0.10.1: margem (ex.: flores da grama rosa na beira do rio dourado), quando todos os cantos que
					# não são deste terreno são de um terreno parceiro
					if tiles.shore_source[next] >= 0:
						var pm: PackedByteArray = tiles.shore_partners[next]
						var pmask: int = (1 if pm[c0] != 0 else 0) | (2 if pm[c1] != 0 else 0) | (4 if pm[c2] != 0 else 0) | (8 if pm[c3] != 0 else 0)
						if pmask != 0 and pmask == (15 ^ mask):
							sid = tiles.shore_source[next]
							ac = tiles.shore_tile(next, mask, gx, gy, hash4(seed_value, gx >> 1, gy, 5))
					(over[layer_i] as TileMapLayer).set_cell(cell - origin, sid, ac)
				layer_i += 1
	# ---- caminhos na grade normal
	for j in n:
		for i in n:
			var k2: int = (j + PAD) * bw + (i + PAD)
			var t: int = block[k2]
			if edge4[t] != 1:
				continue
			var m: int = 0
			if block[k2 - bw] != t:
				m |= 1
			if block[k2 + 1] != t:
				m |= 2
			if block[k2 + bw] != t:
				m |= 4
			if block[k2 - 1] != t:
				m |= 8
			paths.set_cell(Vector2i(i, j), tiles.edge_source[t], tiles.edge_tile(t, m))
	return painted
