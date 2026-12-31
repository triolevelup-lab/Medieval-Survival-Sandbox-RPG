extends RefCounted
## Janelas transitórias da oficina e da construção. Só a combinação selecionada
## ganha miniatura, nome, custos e atributos.
const Mat=preload("materiais.gd")
const UI=preload("ui.gd")
const Book=preload("grimorio.gd")
const Icon=preload("miniatura.gd")
const HEADS=Mat.ORES+Mat.STONES
const FORMS=["Equipamento","Poção","Pedra do portal","Corda","Sela"]
const HINTS=["","Recupera 44 pontos de vida.","Abre uma dimensão por palavra no portal.","Trance fibras para fabricar uma sela.","Aproxime-se do cavalo e toque em Montar."]
var category:=0
var form:=0
var mineral:=0
var rune:=0
var timber:=0
var stone:=0
var shape:="built"
var material_id:="madeira"
var hud

static func icon(p,key:String,x:int,y:int,w:int):
	var art:=Icon.new()
	UI.place(p,art,x,y,w,w)
	art.show_item(key)
	return art

func construction(owner):
	hud=owner
	var p=hud.window("build","Construir")
	var i:=0
	for k in Mat.SHAPES:
		UI.button(p,Mat.SHAPES[k],32+i*205,85,195,53,select_piece.bind(k,material_id),k==shape,19)
		i+=1
	UI.label(p,"Escolha o material",32,143,540,36,17,UI.FAINT)
	var bag:Dictionary=hud.game.state.bag
	var free:bool=hud.game.meta.free
	i=0
	for k in Mat.WOODS+Mat.STONES:
		var x:=32+(i%3)*203
		var y:=183+int(i/3)*62
		var active:bool=k==material_id
		var btn=UI.button(p,"",x,y,195,55,select_piece.bind(shape,k),active)
		icon(btn,k,5,6,42)
		UI.label(btn,Book.title(k),51,4,142,24,15,UI.INK if active else UI.IVORY)
		UI.label(btn,"Livre" if free else "%d na bolsa"%bag.get(k,0),51,27,137,21,14,UI.INK if active else UI.FAINT)
		i+=1
	var art=UI.panel(p,655,85,289,350,"122f38","597470")
	icon(art,Mat.piece(shape,material_id),60,10,168)
	UI.label(art,Mat.SHAPES[shape]+" de "+Book.title(material_id).to_lower(),6,174,277,43,22,UI.GOLD,1,true)
	UI.label(art,"Passagem livre" if shape=="piso" else "Bloqueia a passagem",6,217,277,32,16,UI.GREEN,1)
	UI.label(art,Mat.ORIGIN[material_id],14,256,261,78,16,UI.IVORY,1).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var ok=free or bag.get(material_id,0)>0
	UI.label(p,"Sem custo" if free else "Custa 1 por peça",655,445,289,42,18,UI.GOLD,1)
	UI.button(p,"Posicionar" if ok else "Falta material",655,496,289,62,place,true).disabled=not ok
	UI.button(p,"Desmontar",235,493,398,55,dismantle,false,19)

func select_piece(k,id):
	shape=k
	material_id=id
	construction(hud)

func place():
	hud.close()
	hud.placing=true
	hud.build_button.text="Cancelar"
	hud.note(Mat.SHAPES[shape]+" de "+Book.title(material_id).to_lower()+" · Toque no chão para construir.")

func dismantle():
	hud.close()
	hud.removing=true
	hud.build_button.text="Cancelar"
	hud.note("Toque na peça para desmontá-la e recuperar seu material.")

func select(i):
	category=i
	open(hud)

func step(key,count,delta):
	set(key,posmod(get(key)+delta,count))
	open(hud)

func selector(p,caption,key,title,count,y):
	UI.button(p,"‹",473,y,64,51,step.bind(key,count,-1))
	UI.label(p,caption,547,y,115,51,16,UI.FAINT)
	UI.label(p,title,662,y,204,51,18,UI.IVORY,2)
	UI.button(p,"›",879,y,64,51,step.bind(key,count,1))

func product()->String:
	if category==0:return Book.design(form,HEADS[mineral],rune,Mat.WOODS[timber])
	if category==2 and stone:return "chave@"+Mat.STONES[stone]
	if category==4 and timber:return "sela@"+Mat.WOODS[timber]
	return Book.BASIC.keys()[category-1]

func open(owner):
	hud=owner
	var p=hud.window("craft","Criação livre" if hud.game.meta.free else "Oficina de viagem")
	for i in FORMS.size():
		UI.button(p,FORMS[i],32+184*i,81,176,48,select.bind(i),category==i,16)
	var key:=product()
	var card=UI.panel(p,32,143,420,229,"122e3a","527077")
	icon(card,key,158,1,104)
	var label=Book.title(key).get_slice(" · ",0)
	UI.label(card,label,5,102,410,31,22 if label.length()<32 else 19,UI.GOLD,1,true)
	var line=Book.describe(key) if category==0 else HINTS[category]
	UI.label(card,line,9,132,402,50,15,UI.GREEN,1).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	if category==0:
		UI.label(card,Book.USES[form]+"  ·  "+Book.SIGILS[rune],9,180,402,45,15,UI.FAINT,1).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		selector(p,"Forma","form",Book.ART[form],Book.ART.size(),143)
		selector(p,"Lâmina" if form in [0,5] else "Material","mineral",Book.title(HEADS[mineral]),HEADS.size(),202)
		selector(p,"Madeira","timber",Book.title(Mat.WOODS[timber]),Mat.WOODS.size(),261)
		selector(p,"Runa","rune",Book.RUNES[rune],Book.RUNES.size(),320)
	else:
		UI.label(p,"Ingredientes",475,157,466,44,24,UI.GOLD)
		if category==2:
			selector(p,"Rocha","stone",Book.title(Mat.STONES[stone]),Mat.STONES.size(),225)
		elif category==4:
			selector(p,"Madeira","timber",Book.title(Mat.WOODS[timber]),Mat.WOODS.size(),225)
		else:
			UI.label(p,"Busque os materiais indicados abaixo para fazer "+("uma poção." if category==1 else "uma corda."),475,216,450,75,19,UI.IVORY).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		UI.label(p,"Produção por receita   ·   1 unidade",475,310,463,50,17,UI.FAINT)
	var cost=Book.recipe(key)
	var n:=0
	for k in cost:
		var have=hud.game.state.bag.get(k,0)
		var ok=have>=cost[k] or hud.game.meta.free
		var box=UI.panel(p,32+307*n,389,299,112,"10323b","557874" if ok else "a96952")
		icon(box,k,9,6,42)
		UI.label(box,Book.title(k),60,9,165,36,16,UI.IVORY)
		UI.label(box,("∞" if hud.game.meta.free else str(have))+" / "+str(cost[k]),199,9,87,36,15,UI.GREEN if ok else Color("ffaa83"),2)
		var where=Mat.ORIGIN.get(k,"Quebre veios de "+Book.title(k).to_lower()+" na parede da gruta.")
		UI.label(box,where,12,46,275,58,15,UI.FAINT).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		n+=1
	var enough=hud.game.meta.free or Book.enough(hud.game.state,cost)
	var desc="Fabricar e equipar" if category==0 else "Fabricar"
	if not enough:desc="Faltam recursos"
	if hud.game.guest:desc="O anfitrião fabrica"
	UI.button(p,"Ver bolsa",32,519,300,58,hud.bag)
	UI.button(p,desc,346,519,597,58,hud.make.bind(key),true).disabled=hud.game.guest or not enough
