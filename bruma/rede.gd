extends Node
## Quatro jogadores confiáveis na mesma LAN. Sem serviço externo, DNS ou UPnP.
## A máquina que abre a partida é a única que escreve no disco.
const UI=preload("ui.gd")
const PORT=39437
const BEACON=39438
# Mensagens de ação, posição, artes e guarda têm contrato próprio da VSP2.
const SIGN="VSP2"
const Mat=preload("materiais.gd")
var server=false
var peer:ENetMultiplayerPeer
var radio:PacketPeerUDP
var title=""
var rows
var found={}
var interval=0.
var joining=0.
var welcomed=false
var online=false
var update=0.
var known={}
var changed=true
var next_send={}
var own_id=1

func scan(box):
	rows=box
	radio=PacketPeerUDP.new()
	if radio.bind(BEACON,"0.0.0.0")!=OK:
		radio=null
	show_results()

func host(meta)->bool:
	peer=ENetMultiplayerPeer.new()
	if peer.create_server(PORT,3)!=OK:return false
	peer.peer_disconnected.connect(lost)
	radio=PacketPeerUDP.new()
	if radio.bind(0,"0.0.0.0")==OK:
		radio.set_broadcast_enabled(true)
		radio.set_dest_address("255.255.255.255",BEACON)
	else:radio=null
	title=meta.title
	online=true
	server=true
	return true

func join_world(ip):
	if not ip.is_valid_ip_address() or not (ip.is_valid_ip_address() and (ip=="127.0.0.1" or ip.begins_with("192.168.") or ip.begins_with("10.") or (ip.begins_with("172.") and int(ip.get_slice(".",1)) in range(16,32)))):
		get_parent().announce("Use o IP privado do anfitrião no Wi-Fi.")
		return
	if peer:peer.close()
	peer=ENetMultiplayerPeer.new()
	if peer.create_client(ip,PORT)!=OK:
		get_parent().announce("Não foi possível iniciar a conexão.")
		peer=null
		return
	joining=7.
	welcomed=false
	get_parent().announce("Entrando na partida…")

func local_ip():
	for address in IP.get_local_addresses():
		if address.contains(":") or address.begins_with("127."):continue
		if address.begins_with("192.168.") or address.begins_with("10.") or address.begins_with("172."):return address
	return "Wi-Fi"

func show_results():
	if not is_instance_valid(rows):return
	UI.clear(rows)
	if found.is_empty():
		UI.label(rows,"Procurando amigos no Wi-Fi…" if radio else "Busca indisponível. Use o IP local.",0,54,632,70,22,UI.FAINT,1)
	var i=0
	for ip in found:
		if i>=4:break
		UI.button(rows,found[ip][0]+"   ·   "+ip,0,60*i,647,55,join_world.bind(ip),false,18)
		i+=1

func discovery(dt):
	if not radio:return
	interval-=dt
	if server:
		if interval<=0:
			interval=.8
			radio.put_packet((SIGN+title).to_utf8_buffer())
		return
	if online:return
	var dirty=false
	for n in mini(12,radio.get_available_packet_count()):
		var b=radio.get_packet()
		var ip=radio.get_packet_ip()
		if b.size()<5 or b.size()>150:continue
		var line=b.get_string_from_utf8()
		if not line.begins_with(SIGN):continue
		if not found.has(ip) and found.size()>=16:continue
		if not found.has(ip):dirty=true
		found[ip]=[line.substr(4,32).strip_edges(),Time.get_ticks_msec()]
	if interval<=0:
		interval=1.
		for ip in found.keys():
			if Time.get_ticks_msec()-found[ip][1]>3500:
				found.erase(ip)
				dirty=true
	if dirty:show_results()

func send_packet(id:int,payload:Array,fast=false):
	if not peer or peer.get_connection_status()!=MultiplayerPeer.CONNECTION_CONNECTED:return
	peer.set_target_peer(id)
	peer.transfer_mode=MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED if fast else MultiplayerPeer.TRANSFER_MODE_RELIABLE
	peer.put_packet(var_to_bytes(payload))

func lost(id:int):
	known.erase(id)
	next_send.erase(id)
	var game=get_parent().game
	if game:game.unlink(id)

func stop():
	set_process(false)
	if radio:radio.close()
	radio=null
	if peer:peer.close()
	peer=null
	online=false

func failed():
	if online:
		get_parent().exit_world("O anfitrião encerrou a conexão.")
		return
	if peer:peer.close()
	peer=null
	joining=0
	get_parent().announce("Sem resposta. Confira o Wi-Fi e o endereço.")

func _process(dt):
	discovery(dt)
	if not peer:return
	if peer.get_connection_status()==MultiplayerPeer.CONNECTION_DISCONNECTED:
		failed()
		return
	peer.poll()
	if not server and not online:
		joining-=dt
		if joining<=0:
			failed()
			return
		if peer.get_connection_status()==MultiplayerPeer.CONNECTION_CONNECTED and not welcomed:
			own_id=peer.get_unique_id()
			welcomed=true
			send_packet(1,[SIGN,get_parent().look])
	for j in mini(peer.get_available_packet_count(),80):
		var id=peer.get_packet_peer()
		var data=peer.get_packet()
		if data.size()>(1024 if server else 8388608):continue
		var msg=bytes_to_var(data)
		if not msg is Array or msg.size()<2:continue
		if server:host_packet(id,msg)
		elif id==1:client_packet(msg)
		if not peer:return
	if not online or not get_parent().game:return
	update-=dt
	if update<=0:
		update=.066
		var g=get_parent().game
		if server and not known.is_empty():
			var snap=g.serialize_party()
			var delta_state=g.shared_data() if changed else {}
			for id in known:
				if changed:send_packet(id,["sync",delta_state])
				send_packet(id,["tick",snap],true)
			g.edit_log.clear()
			g.send_map=false
			changed=false
		elif not server:
			send_packet(1,["walk",g.input_dir(),g.guard_held,g.map_key],true)

func host_packet(id:int,m):
	var g=get_parent().game
	if not g or id<=1:return
	if m[0]==SIGN and not known.has(id) and m[1] is Dictionary:
		var style={}
		for k in g.look:
			if m[1].get(k) is int:style[k]=clampi(m[1][k],0,140)
		known[id]=true
		g.link_player(id,style)
		var current=g.state.duplicate(false)
		current.maps={g.map_key:g.data}
		current.pos=g.heroes[1].position
		send_packet(id,["welcome",g.meta,current,SIGN])
		for p in known:
			send_packet(p,["people",g.appearances()])
		changed=true
		return
	if not known.has(id):return
	# A guarda é renovada com o movimento. Soltar o botão não depende de
	# um pacote específico e um comando anterior à viagem não edita o destino.
	if m[0]=="walk" and m.size()==4 and m[3]==g.map_key:
		if not m[1] is Vector2 or not m[1].is_finite() or not m[2] is bool:return
		g.remote_move(id,m[1].limit_length(1.))
		g.set_guard(id,m[2])
	elif m[0]=="act" and m.size() in [5,6] and m[4]==g.map_key:
		if m[1]=="magic":
			if m.size()!=6 or m[5]!=g.state.spell:return
		elif m.size()!=5:return
		if not m[1] in ["use","collect","build","remove","fight","magic","dig"]:return
		if not m[2] is Vector2i or not m[3] is String:return
		if m[1]=="build":
			if Mat.shape(m[3])=="" or m[3]!=Mat.piece(Mat.shape(m[3]),Mat.material(m[3])):return
		elif not m[3].is_empty():return
		if Time.get_ticks_msec()<next_send.get(id,0):return
		next_send[id]=Time.get_ticks_msec()+220
		g.perform(m[1],m[2],id,m[3])

func client_packet(m):
	if not online:
		if m[0]!="welcome" or m.size()!=4 or m[3]!=SIGN or not m[1] is Dictionary or not m[2] is Dictionary:return
		if m[1].get("version")!=1 or m[1].get("id")!=m[2].get("id"):return
		online=true
		joining=0
		get_parent().begin(m[1],m[2])
		return
	var g=get_parent().game
	if not g:return
	match m[0]:
		"people":g.sync_people(m[1])
		"sync":g.sync_data(m[1])
		"tick":g.sync_party(m[1])
		"note":g.notify(m[1])
		"gesture":
			if m.size()==6 and m[1]==g.map_key and g.heroes.has(m[2]):
				g.heroes[m[2]].strike(m[3],m[4],m[5])
		"cast":
			if m.size()==6 and m[1]==g.map_key:
				g.flash(m[2],m[3],m[4],m[5])
