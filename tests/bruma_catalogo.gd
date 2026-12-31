extends SceneTree
## Executar com renderização e -- --test-saves --menu. Valida cada combinação
## da oficina sem entrar em uma partida e sem pré-carregar o mundo.
const Book = preload("res://bruma/grimorio.gd")
const Mat = preload("res://bruma/materiais.gd")
const Arc = preload("res://bruma/arcanos.gd")
const Icon = preload("res://bruma/miniatura.gd")
const EQUIPMENT_COUNT = 32832
const PIECE_COUNT = 48
const TALENT_COUNT = 416

var checks := 0
var failures := 0
var icon := Icon.new()
var silhouettes := {}
var hashes := HashingContext.new()


func _initialize():
	var args := OS.get_cmdline_user_args()
	if "--test-saves" not in args or "--menu" not in args or DisplayServer.get_name() == "headless":
		printerr("Use Xvfb ou uma janela real com -- --test-saves --menu.")
		icon.free()
		quit(2)
		return
	call_deferred("run")


func check(ok: bool, what: String):
	checks += 1
	if not ok:
		failures += 1
		if failures <= 12:
			printerr("FALHA ", what)


func read_icon(id: String) -> bool:
	icon.show_item(id)
	if icon._icon == null:
		return false
	var img := icon._icon.get_image()
	if not img or img.is_empty():
		return false
	var rect := img.get_used_rect()
	if not rect.has_area() or not Rect2i(Vector2i.ONE, img.get_size()-2*Vector2i.ONE).encloses(rect):
		return false
	hashes.start(HashingContext.HASH_SHA256)
	hashes.update(img.get_data())
	var key := hashes.finish().hex_encode()
	if silhouettes.has(key):
		if failures < 12:
			printerr("Miniaturas idênticas ", silhouettes[key], " e ", id)
		return false
	silhouettes[key] = id
	return true


func check_craft(id: String, wood: String, head: String, form: int, rune: int) -> bool:
	var cost := Book.recipe(id)
	if cost.size() != (2 if rune == 0 else 3):
		return false
	if cost.get(wood) != 1 + form % 4 or cost.get(head) != 2 + form % 3:
		return false
	if rune and cost.get(["essencia","ambar","vidro","lua"][rune%4]) != 1 + rune/4:
		return false
	var state := {"bag": cost.duplicate(), "gear": {Book.SLOT[form]: id}, "path": []}
	for key in cost:
		state.bag[key] -= 1
		if Book.enough(state, cost):
			return false
		state.bag[key] += 1
	if not Book.enough(state, cost):
		return false
	Book.consume(state, cost)
	if state.bag.values().max() != 0 or state.bag.values().min() != 0:
		return false
	var stats := Book.props(id)
	return stats.size() == Book.STAT.size() and stats[Book.POWER[form]] > 0 and Book.stats(state) == stats


func equipment():
	var ids := {}
	var labels := {}
	var stats := {}
	var legacy := 0
	for wood in Mat.WOODS:
		for head in Mat.ORES + Mat.STONES:
			for rune in Book.RUNES.size():
				for form in Book.ART.size():
					var id := Book.design(form, head, rune, wood)
					var n := Book.number(id)
					var valid := Book.equipment(id) and n % 12 == form and n/144 == rune
					valid = valid and Mat.finish(id) == wood and Mat.head(id) == head
					if wood == "madeira" and head in Mat.ORES:
						valid = valid and id == str(form + 12 * Mat.ORES.find(head) + 144 * rune)
						legacy += 1
					check(valid and check_craft(id,wood,head,form,rune) and read_icon(id), "receita, bônus ou miniatura de " + id)
					ids[id] = true
					labels[Book.title(id)] = true
					stats[str(Book.props(id))] = true
	check(legacy == 2304, "identificadores originais")
	check(ids.size() == EQUIPMENT_COUNT, "IDs de equipamento")
	check(labels.size() == EQUIPMENT_COUNT, "nomes completos")
	check(silhouettes.size() == EQUIPMENT_COUNT, "imagens distintas sem cortes")
	print("EQUIPAMENTOS ", ids.size(), " IDs, ", labels.size(), " nomes, ", silhouettes.size(), " imagens, ", stats.size(), " conjuntos de atributos, ", legacy, " IDs clássicos")


func materials():
	var before := silhouettes.size()
	for material in Mat.WOODS + Mat.STONES:
		check(Mat.ORIGIN.has(material) and Mat.TONES.has(material), "origem e cor de " + material)
		for kind in Mat.SHAPES:
			var value := Mat.piece(kind, material)
			check(Mat.shape(value)==kind and Mat.material(value)==material and read_icon(value), "peça " + value)
		var base := "sela" if Mat.wood(material) else "chave"
		var product: String = base if material in ["madeira","pedra"] else base + "@" + material
		check(Book.recipe(product).get(material) == 4, "receita básica em " + material)
	check(silhouettes.size()-before == PIECE_COUNT, "peças sem repetição visual")
	check(Mat.piece("built","madeira") == "built", "parede histórica")
	check(Mat.source("tree",3,0) == "fibra" and Mat.source("tree",6,0) == "vidro", "cacto e cristal")
	var found := {}
	for biome in 8:
		for grain in 3:
			for resource in ["tree","rock"]:
				var material := Mat.source(resource, biome, grain)
				if Mat.wood(material) or Mat.stone(material):
					found[material] = true
	for material in Mat.WOODS + Mat.STONES:
		if material not in ["madeira","pedra"]:
			check(material in found, "origem natural de " + material)
	print("MATERIAIS ", Mat.NAMES.size(), " acabamentos, ", found.size(), " extraídos da natureza, ", silhouettes.size()-before, " peças")


func invalid_ids():
	for bad in ["", "-1", "2304", "0@desconhecida", "22@pedra", "0@pinho@ferro", "123@pinho@granito@lixo", "corda@ouro", "sela@pinho@extra", "chave@pedra@extra"]:
		check(Book.recipe(bad).is_empty(), "recusa receita inválida " + bad)
		check(not Book.equipment(bad), "recusa equipamento inválido " + bad)
	for bad in ["madeira", "ouro", "", "cerca:ouro", "trilho:pinho", "cerca:pinho:extra"]:
		check(Mat.shape(bad) == "", "recusa construção " + bad)
	check(Book.design(-1,"ouro",0,"pinho")=="" and Book.design(12,"ouro",0,"pinho")=="", "forma fora dos limites")
	check(Book.design(0,"ouro",-1,"pinho")=="" and Book.design(0,"ouro",16,"pinho")=="", "runa fora dos limites")
	check(Book.design(0,"pinho",0,"ouro")=="", "madeira e minério trocados")


func talents():
	var state := {"xp":0}
	var start := Arc.points(state)
	check(start == 2, "saldo inicial")
	check(not Arc.learn(state,0,1,false), "requer magia raiz")
	check(not Arc.learn(state,1,12,true), "sandbox também requer ramo")
	check(not Arc.learn(state,-1,0,true) and not Arc.learn(state,32,0,true) and not Arc.learn(state,0,13,true), "limites do catálogo arcano")
	state.xp = 22
	check(Book.level(state.xp)==2 and Arc.points(state)==start+2, "dois pontos ao subir um nível")
	var available := Arc.points(state)
	for i in available:
		check(Arc.learn(state,i,0,false) and Arc.points(state)==available-1-i, "gasto unitário com saldo")
	check(not Arc.learn(state,available,0,false) and Arc.points(state)==0, "recusa quando o saldo se esgota")
	check(Arc.learn(state,available,0,true), "sandbox livre com saldo zero")
	var total := 0
	state = {"xp":22*220*220}
	var initial := Arc.points(state)
	for spell in Arc.SPELLS.size():
		var mana := Arc.energy(state, spell)
		var reach := Arc.reach(state, spell)
		var power := Arc.potency(state, spell)
		for node in Arc.NODE.size():
			var cost := Arc.points(state)
			check(Arc.learn(state,spell,node,false) and Arc.has_node(state,spell,node) and state.spell==spell and Arc.points(state)==cost-1
				and not Arc.learn(state,spell,node,false) and Arc.points(state)==cost-1, "compra única %d/%d" % [spell,node])
			total += 1
		check(Arc.energy(state,spell)<mana and Arc.energy(state,spell)>0 and Arc.reach(state,spell)>reach and Arc.potency(state,spell)>power, "bônus da magia " + str(spell))
	check(total==TALENT_COUNT and Arc.points(state)==initial-total, "saldo dos 416 nós")
	var copy: Dictionary = bytes_to_var(var_to_bytes(state))
	check(Arc.points(copy)==initial-total and copy==state, "máscaras sobrevivem à serialização")
	print("ARTES ", Arc.SPELLS.size(), " magias, ", total, " nós, ", initial-Arc.points(state), " pontos gastos")


func run():
	root.add_child(icon)
	await process_frame
	invalid_ids()
	materials()
	silhouettes.clear()
	equipment()
	talents()
	print("CATÁLOGO ", checks, " provas, ", failures, " falhas")
	quit(1 if failures else 0)
