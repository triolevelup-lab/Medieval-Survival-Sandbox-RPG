extends RefCounted
## Chave estável = escola × 4 + gesto. Cada bit representa um nó daquela magia.
## Não instanciamos árvores completas no menu ou no mundo.
const Book = preload("grimorio.gd")
const SCHOOLS = ["Ruptura","Fogo","Gelo","Tempestade","Natureza","Luz","Sombra","Éter"]
const HUES = [Color("ffbc6b"),Color("ff7654"),Color("95e5ff"),Color("adb1ff"),Color("70dd97"),Color("ffe695"),Color("d997ff"),Color("52dbd8")]
const SPELLS = [
	"Fenda","Abalo","Lenhador","Escavação",
	"Brasa","Explosão","Cone de fogo","Cinzas",
	"Agulha","Nevasca","Estase","Geada",
	"Raio","Corrente","Vendaval","Trovão",
	"Raízes","Colheita","Espinhos","Seiva",
	"Alento","Aurora","Clarão","Sentinela",
	"Dreno","Pavor","Ceifa","Eclipse",
	"Passo","Refluxo","Pulso","Transfusão"
]
const DESCS = [
	"Rompe até 4 obstáculos naturais em linha e recolhe os materiais.",
	"Estilhaça rochas e veios em cruz. Protege sua casa.",
	"Corta árvores próximas do alvo e guarda a madeira.",
	"Abre uma galeria reta na rocha. Recolhe até 6 blocos.",
	"Concentra fogo em uma criatura.",
	"Incendeia um grupo ao redor do alvo.",
	"Queima inimigos à sua frente em leque.",
	"Atinge e afugenta o grupo perto do alvo.",
	"Perfura e desacelera um inimigo por 6 s.",
	"Reduz a velocidade dos inimigos em área por 4 s.",
	"Congela uma criatura no lugar por 3 s.",
	"Congela por 2 s os inimigos ao seu redor.",
	"Um raio potente atinge um alvo distante.",
	"O raio salta entre até 4 criaturas próximas.",
	"Empurra inimigos em leque sem atravessar barreiras.",
	"Atordoa inimigos perto do impacto por 2 s.",
	"Prende inimigos junto ao alvo por 4 s.",
	"Recolhe flores em um canteiro de 5 × 5.",
	"Espinhos atingem os inimigos em linha.",
	"Restaura vida e consome uma fibra.",
	"Restaura a vida da equipe.",
	"Cura a equipe e atinge inimigos próximos.",
	"Assusta e fere inimigos num círculo amplo.",
	"Reduz os golpes recebidos por 8 s.",
	"Absorve parte do dano de um alvo como vida.",
	"Dispersa inimigos em volta por 7 s.",
	"Golpe reforçado contra inimigos com pouca vida.",
	"Drena a vida de inimigos em área.",
	"Avança até o alvo sem atravessar obstáculos.",
	"Movimenta o alvo na sua direção com colisão.",
	"A onda afasta e atinge inimigos ao seu redor.",
	"Troca 10 de vida por mana sem causar morte."
]
const NODE = ["Despertar","Potência","Alcance","Eficiência","Vigor","Eco","Reserva","Horizonte","Ímpeto","Refúgio","Sintonia","Fôlego","Amparo"]
const EFFECT = [
	"Aprende a magia e a equipa.", "Aumenta o efeito principal em 20%.", "Estende a mira em 48 px.",
	"Reduz o custo em 4 de mana.", "Cura 3 ao conjurar.", "Aumenta o efeito principal em mais 25%.",
	"Recupera 5 de mana após o uso.", "Estende a mira em mais 72 px.", "Acelera a caminhada por 3 s.",
	"Reduz o dano recebido por 3 s.", "Reduz o custo em mais 4 de mana.", "Cura 5 ao conjurar.",
	"Reduz o dano recebido por mais 4 s."
]
const COST = [22,26,30,32,14,26,22,27,16,26,21,32,18,29,22,30,24,18,22,12,20,32,25,27,24,22,18,35,18,16,23,12]

static func parent(node:int) -> int:
	if node==0:return -1
	return 0 if node<=3 else 1+int((node-4)/3)

static func has_node(s:Dictionary,spell:int,node:int) -> bool:
	return spell>=0 and spell<SPELLS.size() and node>=0 and node<NODE.size() and (s.get("arts",{}).get(spell,0) & (1<<node))!=0

static func points(s:Dictionary) -> int:
	var total:=Book.level(s.xp)*2
	for mask in s.get("arts",{}).values():
		for i in NODE.size():
			if mask & (1<<i):total-=1
	return maxi(0,total)

static func can_learn(s,spell:int,node:int,free:bool) -> bool:
	if spell<0 or spell>=SPELLS.size() or node<0 or node>=NODE.size() or has_node(s,spell,node):return false
	return (node==0 or has_node(s,spell,parent(node))) and (free or points(s)>0)

static func learn(s,spell:int,node:int,free:bool) -> bool:
	if not can_learn(s,spell,node,free):return false
	if not s.has("arts"):s.arts={}
	s.arts[spell]=s.arts.get(spell,0) | (1<<node)
	s.spell=spell
	return true

static func energy(s,spell:int) -> int:
	if spell<0 or spell>=SPELLS.size():return 19
	return COST[spell]-(2 if s.has("gear") and Book.form(s)==3 else 0)-4*int(has_node(s,spell,3))-4*int(has_node(s,spell,10))

static func reach(s,spell:int) -> int:
	return (430 if spell==12 else 288)+(48 if s.has("gear") and Book.has_sigil(s,9) else 0)+48*int(has_node(s,spell,2))+72*int(has_node(s,spell,7))

static func potency(s,spell:int) -> float:
	return 1.+.2*int(has_node(s,spell,1))+.25*int(has_node(s,spell,5))

# Os feitiços centrados no conjurador trocam alcance de mira por área ou duração.
const AREA_SELF = [11,21,22,25,30]
const SELF = [19,20,23,31]

static func enhancement(s,spell:int)->int:
	return int(has_node(s,spell,2))+2*int(has_node(s,spell,7))

static func hint(spell:int,node:int)->String:
	if node in [2,7]:
		var steps:=1 if node==2 else 2
		if spell in AREA_SELF:return "Amplia o raio do efeito em %d px."%(steps*24)
		if spell in [19,20]:return "Restaura mais %d de vida."%(steps*6)
		if spell==23:return "Prolonga a proteção em %d s."%(steps*2)
		if spell==31:return "Restaura mais %d de mana."%(steps*6)
	if node in [1,5]:
		if spell in [2,17]:return "Expande a coleta em uma casa por lado."
		if spell==1:return "Estende os quatro braços da cruz em 1."
		if spell==28:return "Acelera o passo após a chegada."
	return EFFECT[node]
