extends RefCounted
## O mesmo identificador acompanha o veio ou tronco, a pilha, o acabamento e a peça.
## "madeira", "pedra", "built" e os índices decimais continuam com o sentido antigo.
const WOODS = ["madeira","carvalho","betula","nogueira","pinho","cedro","cerejeira","mangue","lunar"]
const STONES = ["pedra","granito","xisto","marmore","arenito","quartzito","basalto"]
const ORES = ["cobre","ferro","carvao","prata","ouro","lapis","diamante","rubi","esmeralda","ametista","safira","titanio"]
const NAMES = {
	"madeira":"Madeira","carvalho":"Carvalho","betula":"Bétula","nogueira":"Nogueira",
	"pinho":"Pinho","cedro":"Cedro","cerejeira":"Cerejeira","mangue":"Mangue","lunar":"Madeira lunar",
	"pedra":"Pedra","granito":"Granito","xisto":"Xisto","marmore":"Mármore",
	"arenito":"Arenito","quartzito":"Quartzito","basalto":"Basalto"
}
const ORIGIN = {
	"madeira":"Provisões iniciais ou Darim, a oeste.","pedra":"Provisões iniciais ou Darim, a oeste.",
	"carvalho":"Troncos dourados nas Campinas.","betula":"Troncos claros nas Campinas.",
	"nogueira":"Troncos escuros nas Campinas.","pinho":"Pinheiros no Bosque e na Neve.",
	"cedro":"Árvores de copa larga no Bosque.","cerejeira":"Troncos rosados nas Cerejeiras.",
	"mangue":"Árvores do Mangue de âmbar.","lunar":"Árvores da Mata lunar.",
	"granito":"Rochas nas Campinas.","xisto":"Rochas do Bosque e das Cerejeiras.",
	"marmore":"Rochas da Neve.","arenito":"Rochas do Sertão e do Mangue.",
	"quartzito":"Rochas dos Campos de vidro.","basalto":"Rochas da Mata lunar e paredes de gruta.",
	"fibra":"Corte árvores, cactos ou colha flores comuns.","essencia":"Vença criaturas em combate.",
	"corda":"Trance três fibras em Criar.","ambar":"Colha juncos no Mangue de âmbar.",
	"vidro":"Extraia cristais ou flores nos Campos de vidro.","lua":"Colha lírios na Mata lunar."
}
const TONES = {
	"madeira":Color("a2643f"),"carvalho":Color("b67842"),"betula":Color("e2bc84"),
	"nogueira":Color("794443"),"pinho":Color("cf9953"),"cedro":Color("ad5237"),
	"cerejeira":Color("df8884"),"mangue":Color("a76930"),"lunar":Color("8972b0"),
	"pedra":Color("85828e"),"granito":Color("a18b8e"),"xisto":Color("61768b"),
	"marmore":Color("c3d3df"),"arenito":Color("c8754d"),"quartzito":Color("5ba1b0"),
	"basalto":Color("594e70"),"fibra":Color("a9b65c"),"vidro":Color("8de3da"),
	"cobre":Color("ef8554"), "ferro":Color("a9afb9"), "carvao":Color("393447"),
	"prata":Color("e8f2ff"), "ouro":Color("ffbc31"), "lapis":Color("507bff"),
	"diamante":Color("78f4fc"), "rubi":Color("f3426c"), "esmeralda":Color("36df9d"),
	"ametista":Color("bf75ff"), "safira":Color("3cb1ff"), "titanio":Color("c49387")
}
const SHAPES = {"built":"Parede", "piso":"Piso", "cerca":"Cerca"}

static func color(id:String) -> Color:
	return TONES.get(id,Color("e5c87a"))

static func wood(id:String) -> bool:
	return id in WOODS

static func stone(id:String) -> bool:
	return id in STONES

static func source(value:String,b:int,n:int) -> String:
	if value=="tree":
		if b==0:return ["carvalho","betula","nogueira"][n%3]
		if b==1:return "pinho" if n%3==1 else "cedro"
		return ["","","pinho","fibra","cerejeira","mangue","vidro","lunar"][b]
	if value=="rock":return ["granito","xisto","marmore","arenito","xisto","arenito","quartzito","basalto"][b]
	if value=="wall":return "basalto"
	if value.begins_with("ore:"):return value.substr(4)
	if value=="flower":return {5:"ambar",6:"vidro",7:"lua"}.get(b,"fibra")
	return ""

static func shape(value:String) -> String:
	if value=="built":return value
	if value.get_slice_count(":")!=2:return ""
	var kind:=value.get_slice(":",0)
	return kind if kind in SHAPES and value.get_slice(":",1) in NAMES else ""

static func material(value:String) -> String:
	return "madeira" if value=="built" else value.get_slice(":",1)

static func piece(kind:String,id:String) -> String:
	if not kind in SHAPES or not id in NAMES:return ""
	return "built" if kind=="built" and id=="madeira" else kind+":"+id

static func finish(id:String) -> String:
	return id.get_slice("@",1) if "@" in id else "madeira"

static func head(id:String) -> String:
	if id.get_slice_count("@")==3:return id.get_slice("@",2)
	return ORES[int(int(id.get_slice("@",0))/12)%12]
