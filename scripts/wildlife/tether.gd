extends RefCounted
## A corda liga pontos no chão. Somente o desenho sobe até o encaixe do quadro.
## Não há referências a nós nas rotas. Obstáculos locais vêm do índice de construção
## e dos volumes dos troncos. Um percurso irresolúvel bloqueia o passo.
const LIMIT := 128.0
const MAX_BENDS := 6
const CLEARANCE := 0.75
const EPS := 0.001
var _obstacles := []
var _frame := -1
var _box := Rect2()
var _key := ""
var route := PackedVector2Array()
var used := 0.0
var cost_us := 0
var peak_us := 0

static func face(rect: Rect2, from: Vector2) -> Vector2:
	var p := from.clamp(rect.position,rect.end)
	if p == from:
		return rect.get_center()
	# Pequena folga evita que o gancho fique dentro do colisor.
	return p + p.direction_to(from) * 1.25


# Intervalo comum dos dois eixos, inclusive quando um extremo está dentro.
static func crosses(box: Rect2, a: Vector2, b: Vector2) -> bool:
	var enter := 0.0
	var leave := 1.0
	for axis in 2:
		var delta := b[axis]-a[axis]
		if absf(delta)<.000001:
			if a[axis]<box.position[axis] or a[axis]>box.end[axis]:
				return false
			continue
		var lo := (box.position[axis]-a[axis])/delta
		var hi := (box.end[axis]-a[axis])/delta
		enter = maxf(enter,minf(lo,hi))
		leave = minf(leave,maxf(lo,hi))
		if enter>leave:
			return false
	return true


static func clear(a: Vector2, b: Vector2, solids: Array) -> bool:
	for r: Rect2 in solids:
		if crosses(r,a,b):
			return false
	return true


static func length_of(path: PackedVector2Array) -> float:
	var n := 0.0
	for i in range(1,path.size()):
		n += path[i-1].distance_to(path[i])
	return n


# Grafo local de visibilidade. Só expande as quinas de sólidos que bloquearam
# uma aresta acessível. Sem caminho em até seis contatos, retorna vazio.
static func solve(start: Vector2, end: Vector2, solids: Array) -> PackedVector2Array:
	if clear(start,end,solids):
		return PackedVector2Array([start,end])
	var points := PackedVector2Array([start,end])
	var expanded := {}
	for attempt in MAX_BENDS + 1:
		var count := points.size()
		var distance := PackedFloat32Array()
		distance.resize(count)
		distance.fill(INF)
		distance[0] = 0
		var prev := PackedInt32Array()
		prev.resize(count)
		var seen := {}
		var hits := {}
		for step in count:
			var at := -1
			for i in count:
				if not seen.has(i) and distance[i] < INF and (at < 0 or distance[i] < distance[at]):
					at = i
			if at < 0:
				break
			if at == 1:
				var path := PackedVector2Array([end])
				while at != 0:
					at = prev[at]
					path.append(points[at])
				if path.size() > MAX_BENDS + 2:
					return PackedVector2Array()
				path.reverse()
				return path
			seen[at] = true
			for j in range(1,count):
				if seen.has(j):
					continue
				var next := distance[at]+points[at].distance_to(points[j])
				if next >= distance[j]:
					continue
				var free := true
				for rect: Rect2 in solids:
					if crosses(rect,points[at],points[j]):
						if not expanded.has(rect):
							hits[rect] = true
						free = false
						break
				if free:
					prev[j] = at
					distance[j] = next
		if hits.is_empty():
			break
		for rect: Rect2 in hits:
			if expanded.size() >= 16:
				return PackedVector2Array()
			expanded[rect] = true
			var r := rect.grow(CLEARANCE)
			for corner in [r.position,r.end,Vector2(r.end.x,r.position.y),Vector2(r.position.x,r.end.y)]:
				if clear(corner,corner,solids):
					points.append(corner)
	return PackedVector2Array()


func obstacles(sim, start: Vector2, end: Vector2, row: Dictionary) -> Array:
	var rect := Rect2(start,Vector2.ZERO).expand(end).grow(4)
	var key: String = row.tie+":"+row.anchor
	if _frame == Engine.get_physics_frames() and _key == key and _box.encloses(rect):
		return _obstacles
	_frame = Engine.get_physics_frames()
	_key = key
	_box = rect.grow(LIMIT*.5+4)
	_obstacles = sim.world.building.stream.blockers(_box)
	for n in sim.world.chunks.nodes_near(_box.grow(96)):
		if not n.has_method("get_required_tool"):
			continue
		var r: Rect2 = n.get_blocking_rect()
		if r.has_area() and r.intersects(_box):
			_obstacles.append(r)
	for solid: Rect2 in sim.world.current_map.landmark_solids:
		if solid.intersects(_box):
			_obstacles.append(solid)
	var first := Vector2i((_box.position/32).floor())
	var last := Vector2i((_box.end/32).floor())
	for tiles: Rect2i in sim.world.current_map.blocked_rects(Rect2i(first,last-first+Vector2i.ONE)):
		_obstacles.append(Rect2(tiles.position*32,tiles.size*32))
	# As âncoras antigas ficavam no centro do sólido. Conservar a localização
	# persistida e deixar o corpo impedido de cruzar pela própria colisão.
	if row.tie != "player" and not row.has("post_x"):
		for r: Rect2 in _obstacles.duplicate():
			if r.has_point(start):
				_obstacles.erase(r)
	return _obstacles


# O centro é um segundo limite conservador. A projeção estável da coleira
# sobre o último segmento depende do porte, nunca do balanço de um quadro.
static func collar(a, dir: Vector2, last: Vector2) -> float:
	return maxf(0,dir.dot(last)) * a.radius * .45


func distance(a, path: PackedVector2Array, dir: Vector2) -> float:
	if path.size()<2:
		return INF
	return length_of(path) + collar(a,dir,path[-2].direction_to(path[-1]))


func refresh(a) -> void:
	var start: Vector2 = a.manager.anchor(a.row)
	var end: Vector2 = a.global_position
	var t := Time.get_ticks_usec()
	var path := solve(start,end,obstacles(a.manager,start,end,a.row))
	var elapsed := Time.get_ticks_usec()-t
	cost_us += elapsed
	peak_us = maxi(peak_us,elapsed)
	# Uma porta fechada pode invalidar toda a polilinha anterior.
	route = path
	used = distance(a,path,a.facing)
	a.queue_redraw()


func constrain(a, step: Vector2, pulling: bool, dir: Vector2) -> Vector2:
	var t := Time.get_ticks_usec()
	var result := _project(a,step,pulling,dir)
	var elapsed := Time.get_ticks_usec()-t
	cost_us += elapsed
	peak_us = maxi(peak_us,elapsed)
	return result


func _project(a, step: Vector2, pulling: bool, dir: Vector2) -> Vector2:
	var start: Vector2 = a.manager.anchor(a.row)
	var end: Vector2 = a.global_position
	var solids := obstacles(a.manager,start,end,a.row)
	var path := solve(start,end,solids)
	if path.is_empty():
		return Vector2.ZERO
	var before := distance(a,path,a.facing)
	var point := start if pulling else end
	var pivot := path[1] if pulling else path[-2]
	var radial := pivot.direction_to(point)
	var excess := maxf(0,step.dot(radial))
	var room := maxf(0,LIMIT-distance(a,path,dir))
	step -= radial*maxf(0,excess-room)
	# A projeção no círculo deixa o movimento tangencial, mesmo sob tensão.
	var next := point+step
	if excess>0 or room < step.length():
		var radius := point.distance_to(pivot) + room
		step = pivot + (next-pivot).limit_length(radius)-point
	for i in 5:
		var trial := solve(start+step if pulling else start,end if pulling else end+step,solids)
		var length := distance(a,trial,dir)
		if length <= LIMIT+EPS or (before>LIMIT and length<before-EPS):
			return step
		step *= .5
	return Vector2.ZERO


func draw(a) -> void:
	if route.size() < 2:
		return
	var slack := clampf(1.0-used/LIMIT,0,1)
	var p: Vector2 = a.manager.world.player.global_position
	var point: Vector2 = route[0]-a.global_position
	if a.row.tie=="player":
		point = p-a.global_position+Vector2(-7 if p.x>a.global_position.x else 7,-20)
	else:
		point.y -= 10 if a.row.tie=="fence" else 8
	var knot := point
	for i in range(1,route.size()):
		var end: Vector2 = a.sockets.rope if i==route.size()-1 else route[i]-a.global_position-Vector2(0,9)
		var segments := clampi(ceili(point.distance_to(end)/10),3,13)
		var origin := point
		var fall := minf(slack*14.0,point.distance_to(end)*.28)
		var points := PackedVector2Array([point])
		for j in range(1,segments+1):
			var u := float(j)/segments
			var sag := sin(PI*u)*fall
			var drift: float = minf(1,a.velocity.length()/100)*sin(a.manager.clock*7+u*3)
			point = origin.lerp(end,u)+Vector2(drift*sag*.11,sag)
			points.append(point)
		a.draw_polyline(points,Color("493225"),2.7)
		a.draw_polyline(points,Color("c28d52"),1.5)
		for j in range(1,points.size(),2):
			a.draw_line(points[j-1],points[j-1].lerp(points[j],.55),Color("f3ce89"),1)
	for x in [knot,point]:
		a.draw_circle(x,2.4,Color("503421"))
		a.draw_circle(x,1.6,Color("dbab68"))
