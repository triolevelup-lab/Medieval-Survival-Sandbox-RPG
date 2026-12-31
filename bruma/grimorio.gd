extends RefCounted
# Receitas e talentos se materializam uma linha por vez. Cada combinação
# possui ID estável. Só itens obtidos e escolhas de talento vão ao save.
const Mat=preload("materiais.gd")
const ORES=Mat.ORES
const NAMES=["Cobre","Ferro","Carvão","Prata","Ouro","Lápis-lazúli","Diamante","Rubi","Esmeralda","Ametista","Safira","Titânio"]
const ART=["Espada","Machado","Arco","Cajado","Lança","Adaga","Escudo","Broquel","Botas","Anel","Amuleto","Picareta"]
const SLOT=[0,0,0,0,0,0,1,1,2,3,3,4]
const SLOTS=["Arma","Defesa","Pés","Talismã","Ferramenta"]
const RUNES=["da Aurora","dos Ecos","da Geada","das Dunas","da Lua","do Ocaso","da Maré","dos Ventos","das Cinzas","do Céu","da Seiva","das Estrelas","do Vazio","da Bruma","da Tempestade","da Chama"]
const STAT=["ataque","proteção","velocidade","magia","extração","vitalidade"]
const POWER=[0,0,0,3,0,0,1,1,2,3,5,4]
const RES={"madeira":"Madeira","pedra":"Pedra","essencia":"Essência","carne":"Carne","pocao":"Poção de vida","chave":"Pedra dimensional","fibra":"Fibra","ambar":"Junco âmbar","vidro":"Orquídea vítrea","lua":"Lírio lunar","corda":"Corda","sela":"Sela"}
const BASIC={"pocao":{"fibra":2,"essencia":1},"chave":{"pedra":4,"essencia":3},"corda":{"fibra":3},"sela":{"corda":1,"madeira":4}}
const CLASSES=["Guerreiro","Mago","Patrulheiro","Artífice"]
const SCHOOLS=[["Lâminas","Baluarte","Fúria","Sentinela"],["Piromancia","Criomancia","Druidismo","Tempestade"],["Caçador","Nômade","Atirador","Vigia"],["Geologia","Metalurgia","Alquimia","Runas"]]
const FORMS=["Rajada","Pulso","Aura","Estilhaço"]
const FOCUS=["Impacto","Rapidez","Resistência","Restauração"]
const FINISH=["Eclipse","Vendaval","Renascimento","Apogeu"]
const LEVELS=["Vocação","Escola","Técnica","Foco","Ascensão","Vínculo","Doutrina","Selo","Legado","Constelação"]
const BRANCHES=[
	["Lâmina viva","Maré","Quartzo","Alvorada"],
	["Ímpeto","Vigília","Ritual","Torrente"],
	["Abundância","Ígneo","Aurora","Sangue"],
	["Runa solar","Runa lunar","Runa do sal","Runa vital"],
	["Dragão","Falcão","Tartaruga","Fênix"]
]
const BONUSES=[[0,3,2,4],[0,1,5,3],[3,0,1,4],[0,2,1,5],[3,2,5,0],[0,2,1,5],[0,1,3,2],[4,3,2,5],[0,3,4,5],[0,2,1,5]]
const COUNT=2304
# Uma mesma runa não acumula o efeito especial. Os atributos somam por peça.
const SIGILS=[
	"+2 de vida ao colher flores", "+3 de mana ao lançar magia", "Golpes físicos causam lentidão",
	"+1 na extração de rochas", "Recuperação de mana mais rápida", "+4 de vida por vitória",
	"+8 de mana por vitória", "+12% na corrida", "+6 de dano com fogo",
	"+48 de alcance de magia", "+1 de vida ao cortar árvores", "+3 XP por vitória",
	"+6 de dano contra feridos", "+3 de mana ao bloquear", "+5 de dano elétrico", "+4 de dano corpo a corpo"
]
const USES=[
	"Golpe amplo em arco", "Rende mais madeira", "Atira a 216 px", "Gasta menos mana",
	"Estocada a 156 px", "Ataque mais rápido", "Guarda ampla", "Guarda ágil",
	"Acelera o passo", "Fortalece a magia", "Eleva a vida máxima", "Rende mais minério"
]
# Cada valor é um par (atributo, bônus). Mesmo a pedra sem veio pode virar
# ferramenta cedo, com especializações próprias em lugar de imitar cobre.
const GRAIN={
	"carvalho":[1,2],"betula":[2,3],"nogueira":[0,2],"pinho":[4,2],
	"cedro":[5,3],"cerejeira":[3,2],"mangue":[4,3],"lunar":[3,3],
	"pedra":[1,1],"granito":[1,3],"xisto":[0,3],"marmore":[5,4],
	"arenito":[2,4],"quartzito":[3,4],"basalto":[4,4]
}

static func form(s:Dictionary,slot:int=0)->int:
	return number(s.gear[slot])%12 if s.gear.has(slot) else -1

static func has_sigil(s:Dictionary,rune:int)->bool:
	for item in s.gear.values():
		if int(number(item)/144)==rune:return true
	return false

# Uma receita pronta tem forma + mineral + runa. O sufixo opcional identifica
# a madeira e, em peças lapidadas, a rocha usada no lugar do metal.
static func equipment(id:String) -> bool:
	var base:=id.get_slice("@",0)
	if not base.is_valid_int() or int(base)<0 or int(base)>=COUNT:return false
	var n:=int(base)
	return id==design(n%12,Mat.head(id),int(n/144),Mat.finish(id))

static func number(id:String)->int:
	return int(id.get_slice("@",0))

static func design(form:int, mineral:String, rune:int, timber:String)->String:
	if not Mat.wood(timber) or form<0 or form>=12 or rune<0 or rune>=16:return ""
	var rock:=Mat.stone(mineral)
	if not rock and mineral not in ORES:return ""
	var n:=str(form+12*(0 if rock else ORES.find(mineral))+144*rune)
	if rock:return n+"@"+timber+"@"+mineral
	return n if timber=="madeira" else n+"@"+timber

static func title(id:String)->String:
	if id in Mat.NAMES:return Mat.NAMES[id]
	if id in RES:return RES[id]
	if id in ORES:return NAMES[ORES.find(id)]
	var base:=id.get_slice("@",0)
	if base in BASIC:return RES[base]+" · "+title(Mat.finish(id))
	if not equipment(id):return "Desconhecido"
	var n:=number(id)
	var label:String=ART[n%12]+" de "+title(Mat.head(id))+" "+RUNES[int(n/144)]
	if Mat.finish(id)!="madeira":label+=" · "+title(Mat.finish(id))
	return label

static func recipe(id:String)->Dictionary:
	var base:=id.get_slice("@",0)
	if base in BASIC:
		if base==id:return BASIC[base]
		if id.get_slice_count("@")!=2:return {}
		var key:=Mat.finish(id)
		if base=="sela" and Mat.wood(key):return {"corda":1,key:4}
		if base=="chave" and Mat.stone(key):return {"essencia":3,key:4}
		return {}
	if not equipment(id):return {}
	var n:=number(id)
	var rune=int(n/144)
	var cost={Mat.head(id):2+n%3,Mat.finish(id):1+(n%12)%4}
	if rune:
		cost[["essencia","ambar","vidro","lua"][rune%4]]=1+int(rune/4)
	return cost

static func available(s,base:String)->String:
	if s.bag.get(base,0)>0:return base
	for id in s.bag:
		if id.begins_with(base+"@") and s.bag[id]>0:return id
	return ""

static func props(id)->Array:
	var n=number(id)
	var mat=int(n/12)%12
	var rune=int(n/144)
	var p=[0,0,0,0,0,0]
	p[POWER[n%12]]=2+mat+(n%12)%4
	p[(rune+1)%6]+=1+int(rune/3)
	p[(mat+3)%6]+=1+n%2
	for k in [Mat.finish(id),Mat.head(id)]:
		if GRAIN.has(k):
			var pair:Array=GRAIN[k]
			p[pair[0]]+=pair[1]
	return p

static func describe(id):
	var values=props(id)
	var parts=[]
	for i in 6:
		if values[i]:parts.append("+%d %s"%[values[i],STAT[i]])
	return "   ".join(parts)

static func tier_names(path):
	if path.size()>=5:return BRANCHES[path.size()-5]
	return [CLASSES,SCHOOLS[0 if path.is_empty() else path[0]],FORMS,FOCUS,FINISH][path.size()]

static func benefit(path:Array,i:int)->int:
	if path.size()==1:
		return [[0,1,0,5],[3,1,5,2],[0,2,0,1],[4,1,5,3]][path[0]][i]
	return BONUSES[path.size()][i]

static func level(xp)->int:
	return 1+int(sqrt(xp/22.))

static func stats(s:Dictionary)->Array:
	var effects=[0,0,0,0,0,0]
	for id in s.gear.values():
		var roll=props(id)
		for i in 6:effects[i]+=roll[i]
	var trail=[]
	for i in s.path:
		effects[benefit(trail,i)]+=3+trail.size()
		trail.append(i)
	return effects

static func enough(s,cost):
	for item in cost:
		if s.bag.get(item,0)<cost[item]:return false
	return true

static func consume(s,cost):
	for item in cost:
		s.bag[item]-=cost[item]

static func add(s,item,amount=1):
	s.bag[item]=s.bag.get(item,0)+amount
