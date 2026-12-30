extends RefCounted
## Opt-in two-player LAN transport. Only fixed-size, bounded numeric samples.
## No SceneMultiplayer authority, user files, remote procedure calls or object decoding.
const PORT := 36429
const Protocol = preload("res://scripts/journey/lan_protocol.gd")
const MAGIC := Protocol.RACE
const HELLO := 1
const START := 2
const STATE := 3
const DONE := 4
const SPLIT := 5
const AID := 6
# A gift can be earned once per leg. A matching second gift produces
# a relay discount on both clients, independent of network latency.
var sent_aid := 0
var incoming_aid := 0

var standard := false

func offer(leg: int) -> bool:
	if standard: return false
	if leg<0 or leg>7 or sent_aid & (1<<leg) or sent_finish or not connected:
		return false
	send(AID,Vector2.ZERO,0,leg,1)
	return bool(sent_aid & (1<<leg))

var splits: Array[int] = []
var peer: ENetMultiplayerPeer
var host := false
var pending := false
var connected := false
var remote := -1
var course := 0
var pin := 0
var rival := Vector2.ZERO
var target := Vector2.ZERO
var actor_id := 0
var part := -1
var remote_ms := 0
var started := false
var error := ""
var interval := 0.0
var age := 0.0
var sample_gap := 0.05
var seq := 0
var last_seq := 0
var end_remote := 0
var sent_finish := false

static func local(ip: String) -> bool:
	return Protocol.local(ip)

static func addresses() -> String:
	return Protocol.addresses()

func close(reason := "") -> void:
	if peer:
		peer.close()
	peer = null
	pending = false
	connected = false
	started = false
	error = reason
	remote = -1
	interval = 0.0

func open(server: bool, ip: String, code: int, route: int, port := PORT) -> void:
	close()
	if port<1 or port>65535:
		error = "无法打开房间，请检查网络和端口"
		return
	if not server and not local(ip):
		error = "请填写同一局域网的 IPv4 地址"
		return
	host = server
	course = route
	pin = code
	splits.clear()
	sent_aid = 0
	incoming_aid = 0
	part = -1
	rival = Vector2.ZERO
	target = Vector2.ZERO
	actor_id = 0
	sent_finish = false
	sample_gap = 0.05
	seq = 0
	last_seq = 0
	end_remote = 0
	remote_ms = 0
	age = 0
	remote = -1
	peer = ENetMultiplayerPeer.new()
	if server and ip=="127.0.0.1":
		peer.set_bind_ip(ip)
	peer.peer_connected.connect(on_peer)
	peer.peer_disconnected.connect(on_leave)
	var status := peer.create_server(port,1,2) if server else peer.create_client(ip,port,2)
	if status!=OK:
		close("无法打开房间，请检查网络和端口")
	else:
		pending = true

func on_peer(id: int) -> void:
	# A live race belongs to the peer that negotiated it. New attempts wait
	# for a fresh room. IPv4-mapped addresses can occur on dual-stack hosts.
	if host:
		var endpoint := peer.get_peer(id)
		var ip := endpoint.get_remote_address().trim_prefix("::ffff:") if endpoint else ""
		if connected or not local(ip):
			peer.disconnect_peer(id)
			return
	remote = id
	age = 0
	if not host:
		send(HELLO,Vector2.ZERO,0,0,pin)

func on_leave(id: int) -> void:
	if remote==id:
		remote = -1

func send(kind: int, pos: Vector2, actor: int, strip: int, value: int) -> void:
	if sent_finish or not peer or remote<=0 or peer.get_connection_status()!=MultiplayerPeer.CONNECTION_CONNECTED:
		return
	seq+=1
	var b := PackedByteArray()
	b.resize(Protocol.RACE_BYTES)
	b.encode_u32(0,MAGIC)
	b[4] = kind
	b[5] = int(standard) if kind in [HELLO,START] else actor
	b[6] = strip
	b[7] = Main.Chapters.data.size() & 255
	b.encode_u32(8,seq)
	b.encode_u32(12,value)
	b.encode_float(16,pos.x)
	b.encode_float(20,pos.y)
	b.encode_u32(24,int(Protocol.RULES.data.id))
	peer.set_target_peer(remote)
	peer.transfer_mode = MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED if kind==STATE else MultiplayerPeer.TRANSFER_MODE_RELIABLE
	if peer.put_packet(b)==OK and kind in [HELLO,START,DONE,AID]:
		if kind==AID:
			sent_aid |= 1 << strip
		# Flush before showing the result screen. A player can exit on the
		# next input frame, before a second poll sends queued reliable data.
		peer.host.flush()
		if kind==DONE:
			sent_finish = true

func poll(dt: float) -> void:
	if not peer:
		return
	age+=dt
	peer.poll()
	if (connected and remote<0) or (not host and peer.get_connection_status()==MultiplayerPeer.CONNECTION_DISCONNECTED):
		if connected:
			close("" if end_remote>0 else "对方已离开，仍可独自跑完")
		else:
			close("请确认地址、房间码和竞速规则一致")
		return
	if connected and not end_remote and age>12:
		close("对方已离开，仍可独自跑完")
		return
	if not connected and age>12:
		if not host:
			close("连接超时，请重新建房或加入")
			return
		if remote>0:
			# An unfinished join must not destroy the host's waiting room.
			peer.disconnect_peer(remote)
			remote = -1
			age = 0
	for i in mini(32,peer.get_available_packet_count()):
		var who := peer.get_packet_peer()
		var b := peer.get_packet()
		if who!=remote or b.size()!=Protocol.RACE_BYTES:
			continue
		if b.decode_u32(0)!=MAGIC or b.decode_u32(24)!=int(Protocol.RULES.data.id) or b[7]!=(Main.Chapters.data.size() & 255):
			if not connected:
				if host:
					remote = -1
					peer.disconnect_peer(who)
					continue
				close("两台设备需要使用相同的游戏版本")
				return
			continue
		var value := b.decode_u32(12)
		var kind := b[4]
		if not connected:
			if kind==HELLO and host:
				if value!=pin or b[5]!=int(standard):
					remote = -1
					age = 0
					peer.disconnect_peer(who)
					continue
				send(START,Vector2.ZERO,0,0,course)
			elif kind==START and not host and value>0 and value<2147483647:
				if b[5]!=int(standard):
					close("请确认双方选择同一种竞速规则")
					return
				course = value
			else:
				continue
			age = 0
			connected = true
			if host:
				peer.refuse_new_connections = true
			started = true
			pending = false
			continue
		# Reliable handoffs are ordered independently of disposable motion samples.
		if kind==AID:
			if not standard and end_remote==0 and b[6]<8 and value==1 and not (incoming_aid & (1<<b[6])):
				incoming_aid |= 1<<b[6]
				age = 0
			continue
		if kind==SPLIT:
			if end_remote==0 and b[6]==splits.size() and b[6]<8 and value>0 and value<=86400000:
				splits.append(value)
			continue
		if kind not in [STATE,DONE] or end_remote>0 or b.decode_u32(8)<=last_seq or b[5]>5 or b[6]>7 or value>86400000:
			continue
		var point := Vector2(b.decode_float(16),b.decode_float(20))
		if not point.is_finite() or point.x< -4 or point.x>160 or absf(point.y)>12:
			continue
		if kind==DONE:
			if b[6]!=7 or value==0:
				continue
			# A reliable finish carries the clock, not a motion sample.
			end_remote = value
			remote_ms = value
			last_seq = b.decode_u32(8)
			age = 0
			continue
		if last_seq>0 and age>0.001:
			sample_gap = lerpf(sample_gap,clampf(age,0.024,0.22),0.18)
		age = 0
		last_seq = b.decode_u32(8)
		if b[6]!=part or b[5]!=actor_id or point.distance_to(target)>3:
			rival = point
		part = b[6]
		actor_id = b[5]
		remote_ms = value
		target = point
	rival = rival.lerp(target,1.0-exp(-dt/clampf(sample_gap,0.04,0.12)))
