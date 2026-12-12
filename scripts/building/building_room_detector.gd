extends RefCounted
## Detecção de cômodos (0.7). Cômodo = região de células cercada por paredes, portas, janelas e arcos
## (grupos "wall_*"), em qualquer formato (quadrado, retângulo, L, com divisões internas).
## Como funciona: separa as paredes em grupos ligados (0.8.0); para cada grupo pega o retângulo que o contém
## (+1 célula de folga), espalha o "lado de fora"
## a partir da borda desse retângulo sem atravessar paredes, e o que sobrar são cômodos (cada pedaço ligado é um).
## Portas abertas ou fechadas contam como parte do contorno: abrir a porta não faz a casa deixar de ser casa.
## Também diz quais telhados ficam transparentes para o jogador não sumir embaixo da cobertura.

const Grid = preload("res://scripts/building/building_grid.gd")
const MAX_SIDE := 160

var room_of: Dictionary = {}     # Vector2i -> id do cômodo
var room_cells: Dictionary = {}  # id -> Array[Vector2i]


func rebuild(grid: Grid, is_boundary: Callable) -> void:
	room_of.clear()
	room_cells.clear()
	var walls: Dictionary = {}
	for e in grid.edges.keys():
		var sid: String = str(grid.edges[e])
		if bool(is_boundary.call(sid)):
			walls[e] = true
	if walls.is_empty():
		return
	# 0.8.0: as paredes são separadas em grupos ligados (paredes que se tocam num canto). Antes era um único
	# retângulo em volta de TODAS as paredes: com duas casas longe uma da outra no mundo grande ele passava de
	# MAX_SIDE e nenhum cômodo era detectado (os telhados paravam de ficar transparentes). Um cômodo fechado é
	# sempre cercado por paredes do mesmo grupo, então procurar grupo a grupo dá o mesmo resultado de antes.
	var next_id: int = 1
	for group in _wall_groups(walls):
		next_id = _rooms_in_group(group, walls, next_id)


## Grupos de paredes ligadas pelos vértices (união-busca simples).
func _wall_groups(walls: Dictionary) -> Array:
	var parent: Dictionary = {}
	var vert_owner: Dictionary = {}
	for e in walls.keys():
		parent[e] = e
	for e in walls.keys():
		for v in Grid.edge_vertices(e):
			if vert_owner.has(v):
				_union(parent, e, vert_owner[v])
			else:
				vert_owner[v] = e
	var groups: Dictionary = {}
	for e in walls.keys():
		var root: Variant = _find(parent, e)
		if not groups.has(root):
			groups[root] = []
		(groups[root] as Array).append(e)
	return groups.values()


func _find(parent: Dictionary, x: Variant) -> Variant:
	var r: Variant = x
	while parent[r] != r:
		r = parent[r]
	var c: Variant = x
	while parent[c] != r:
		var nxt: Variant = parent[c]
		parent[c] = r
		c = nxt
	return r


func _union(parent: Dictionary, a: Variant, b: Variant) -> void:
	var ra: Variant = _find(parent, a)
	var rb: Variant = _find(parent, b)
	if ra != rb:
		parent[ra] = rb


## Cômodos dentro do retângulo de um grupo de paredes (o "lado de fora" se espalha a partir da borda do retângulo).
func _rooms_in_group(group: Array, walls: Dictionary, next_id: int) -> int:
	var min_c := Vector2i(1 << 20, 1 << 20)
	var max_c := Vector2i(-(1 << 20), -(1 << 20))
	for e in group:
		for c in Grid.edge_cells(e):
			var cc: Vector2i = c
			min_c = Vector2i(mini(min_c.x, cc.x), mini(min_c.y, cc.y))
			max_c = Vector2i(maxi(max_c.x, cc.x), maxi(max_c.y, cc.y))
	min_c -= Vector2i.ONE
	max_c += Vector2i.ONE
	if max_c.x - min_c.x > MAX_SIDE or max_c.y - min_c.y > MAX_SIDE:
		return next_id
	var outside: Dictionary = {}
	var queue: Array = []
	for x in range(min_c.x, max_c.x + 1):
		for y in [min_c.y, max_c.y]:
			queue.append(Vector2i(x, y))
	for y in range(min_c.y, max_c.y + 1):
		for x in [min_c.x, max_c.x]:
			queue.append(Vector2i(x, y))
	for c in queue:
		outside[c] = true
	var head: int = 0
	while head < queue.size():
		var c: Vector2i = queue[head]
		head += 1
		for step in _steps(c, walls):
			var n: Vector2i = step
			if n.x < min_c.x or n.y < min_c.y or n.x > max_c.x or n.y > max_c.y or outside.has(n):
				continue
			outside[n] = true
			queue.append(n)
	for x in range(min_c.x, max_c.x + 1):
		for y in range(min_c.y, max_c.y + 1):
			var start := Vector2i(x, y)
			if outside.has(start) or room_of.has(start):
				continue
			var cells: Array = [start]
			room_of[start] = next_id
			var h2: int = 0
			while h2 < cells.size():
				var cur: Vector2i = cells[h2]
				h2 += 1
				for step in _steps(cur, walls):
					var nb: Vector2i = step
					if outside.has(nb) or room_of.has(nb):
						continue
					room_of[nb] = next_id
					cells.append(nb)
			room_cells[next_id] = cells
			next_id += 1
	return next_id


## Vizinhos de uma célula que dá para alcançar sem atravessar parede.
func _steps(c: Vector2i, walls: Dictionary) -> Array:
	var out: Array = []
	var dirs: Array = Grid.cell_edges(c)   # norte, leste, sul, oeste
	var offs: Array = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
	for i in 4:
		if not walls.has(dirs[i]):
			out.append(c + offs[i])
	return out


func room_at(c: Vector2i) -> int:
	return int(room_of.get(c, 0))


## Telhados que devem ficar transparentes com o jogador na célula `player_cell`:
## - dentro de um cômodo: todos os telhados ligados aos telhados que cobrem o cômodo;
## - fora, mas embaixo de um telhado (varanda, beiral): o telhado ligado que está por cima dele.
func roofs_to_fade(grid: Grid, player_cell: Vector2i) -> Dictionary:
	var seeds: Array = []
	var rid: int = room_at(player_cell)
	if rid != 0:
		for c in room_cells[rid]:
			if grid.roofs.has(c):
				seeds.append(c)
	# O telhado é desenhado 56 px acima: as células logo abaixo do jogador também o cobrem na tela.
	for dy in [0, 1, 2]:
		var c2 := Vector2i(player_cell.x, player_cell.y + dy)
		if grid.roofs.has(c2):
			seeds.append(c2)
	var result: Dictionary = {}
	var queue: Array = seeds.duplicate()
	for s in seeds:
		result[s] = true
	var head: int = 0
	while head < queue.size():
		var c3: Vector2i = queue[head]
		head += 1
		for d in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
			var n: Vector2i = c3 + d
			if grid.roofs.has(n) and not result.has(n):
				result[n] = true
				queue.append(n)
	return result
