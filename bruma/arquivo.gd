extends RefCounted
# O menu abre exclusivamente fichas curtas. O estado do mundo só entra na memória em Jogar.
const SIDES=[256,512,1024,2048]
const SIZES=["Pequeno","Médio","Grande","Imenso"]
const MAGIC=0x42525531
const VERSION=1

static func root()->String:
	return "user://test_sandbox/vespera/" if "--test-saves" in OS.get_cmdline_user_args() else "user://vespera/"

static func _read(path:String)->Dictionary:
	var f=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()<40 or f.get_32()!=MAGIC:return {}
	var n=f.get_32()
	if n!=f.get_length()-40 or n>67108864:return {}
	var expected=f.get_buffer(32)
	var bytes=f.get_buffer(n)
	if digest(bytes)!=expected:return {}
	var v=bytes_to_var(bytes)
	return v if v is Dictionary else {}

static func digest(data:PackedByteArray):
	var ctx=HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(data)
	return ctx.finish()

static func read(key:String)->Dictionary:
	var result=_read(root()+key)
	if result.is_empty():result=_read(root()+key+".bak")
	return result

static func write(key:String,value:Dictionary)->bool:
	if DirAccess.make_dir_recursive_absolute(root())!=OK:return false
	var target=root()+key
	var tmp=target+".tmp"
	var data=var_to_bytes(value)
	if data.size()>67108864:return false
	var f=FileAccess.open(tmp,FileAccess.WRITE)
	if not f:return false
	f.store_32(MAGIC)
	f.store_32(data.size())
	f.store_buffer(digest(data))
	f.store_buffer(data)
	f.flush()
	var failed=f.get_error()!=OK
	f.close()
	if failed or _read(tmp).is_empty():return false
	if FileAccess.file_exists(target) and not _read(target).is_empty():
		if DirAccess.rename_absolute(target,target+".bak")!=OK:return false
	return DirAccess.rename_absolute(tmp,target)==OK

static func list_worlds()->Array:
	var rows=[]
	var dir=DirAccess.open(root())
	if dir:
		var ids={}
		for path in dir.get_files():
			var name=path.trim_suffix(".bak")
			if name.ends_with(".meta"):ids[name]=true
		for path in ids:
			var m=read(path)
			if m.get("version")==VERSION and path==m.get("id","")+".meta" and m.get("side") in SIDES:
				rows.append(m)
		rows.sort_custom(func(a,b):return a.created>b.created)
	return rows

static func create(title:String,word:String,idx:int,free:bool)->Dictionary:
	if title.strip_edges().is_empty() or idx<0 or idx>=SIDES.size():return {}
	var gen=Crypto.new()
	var id=gen.generate_random_bytes(12).hex_encode()
	var seed_text=word.strip_edges()
	if seed_text.is_empty():seed_text=gen.generate_random_bytes(6).hex_encode()
	var meta={"version":VERSION,"title":title.strip_edges().left(32),"id":id,"seed":seed_text.left(56),
		"side":SIDES[idx],"free":free,"created":Time.get_unix_time_from_system()}
	var state=fresh(meta)
	if not write(id+".world",state) or not write(id+".meta",meta):return {}
	return meta

static func fresh(meta):
	return {"id":meta.id,"version":VERSION,"pos":Vector2(24,24),"realm":0,"code":"","portal":"", "maps":{},
		"xp":0,"hp":100,"path":[],"gear":{},"bag":{"madeira":6,"pedra":4,"pocao":2,"chave":1},"coins":0}

static func open(meta)->Dictionary:
	var s=read(meta.id+".world")
	if s.get("id")!=meta.id or s.get("version")!=VERSION or not s.get("maps") is Dictionary:return {}
	return s

static func save(meta,state)->bool:
	if meta.id!=state.id or state.version!=VERSION:return false
	return write(meta.id+".world",state)

