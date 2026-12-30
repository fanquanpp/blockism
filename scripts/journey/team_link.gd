extends RefCounted
## Fixed-size directional frames. Only the host evaluates contacts and progress.
const Protocol = preload("res://scripts/journey/lan_protocol.gd")
const PORT := 36430
const MAGIC := Protocol.TEAM
const SIZE := Protocol.TEAM_BYTES
var server: TCPServer
var peer: StreamPeerTCP
var host := false
var pin := 0
var error := ""
var ready := false
var age := 0.0
var sent := false
var elapsed := 0.0
var targets := [Vector2.ZERO,Vector2.ZERO]
var taps := 0
var previous := -1
var epoch := 0
var sent_seq := 0
var seen_seq := -1
var pending := PackedByteArray()

func close() -> void:
	if peer: peer.disconnect_from_host()
	if server: server.stop()
	peer = null
	server = null
	ready = false
	sent = false
	age = 0
	elapsed = 0
	taps = 0
	previous = -1
	sent_seq = 0
	seen_seq = -1
	epoch = 0
	pending.clear()
	error = ""

func open(as_host: bool, ip: String, code: int) -> void:
	close()
	host = as_host
	pin = code
	if host:
		server = TCPServer.new()
		if server.listen(PORT,"127.0.0.1" if ip=="127.0.0.1" else "0.0.0.0")!=OK:
			close()
			error = "无法打开房间，请检查网络和端口"
	elif Protocol.local(ip):
		peer = StreamPeerTCP.new()
		if peer.connect_to_host(ip,PORT)!=OK:
			close()
			error = "连接未成功，请确认地址和房间码"
	else:
		error = "请填写同一局域网的 IPv4 地址"

func frame(kind: int) -> PackedByteArray:
	var b := PackedByteArray()
	b.resize(SIZE)
	b.encode_u32(0,MAGIC)
	b[4] = kind
	b.encode_u32(56,int(Protocol.RULES.data.id))
	if kind in [3,4,5]:
		sent_seq = (sent_seq+1)&0xffffffff
		b.encode_u32(52,sent_seq)
	return b

func receipt(n: int,ms: int,falls: int) -> void:
	var b := frame(5)
	b[5] = n
	b.encode_u32(8,ms)
	b.encode_u16(12,falls)
	b.encode_u16(50,epoch)
	submit(b)

func submit(b: PackedByteArray) -> void:
	if pending.size()>=SIZE*8:
		error = "连接已断开"
		return
	pending.append_array(b)
	flush_pending()

func flush_pending() -> void:
	if pending.is_empty(): return
	var result := peer.put_partial_data(pending)
	if result[0]!=OK:
		error = "连接已断开"
	elif result[1]>0:
		pending = pending.slice(result[1])

func poll(g: Main, dt: float) -> void:
	if error: return
	if not peer:
		if not server or not server.is_connection_available(): return
		peer = server.take_connection()
		pending.clear()
		if not peer or not Protocol.local(peer.get_connected_host().trim_prefix("::ffff:")):
			peer = null
			return
		age = 0
	peer.poll()
	age += dt
	if peer.get_status() in [StreamPeerTCP.STATUS_ERROR,StreamPeerTCP.STATUS_NONE] or age>6:
		if host and not ready:
			sent = false
			peer = null
			return
		error = "连接已断开" if ready else "连接未成功，请确认地址和房间码"
		return
	if peer.get_status()!=StreamPeerTCP.STATUS_CONNECTED: return
	flush_pending()
	if not sent:
		peer.set_no_delay(true)
		sent = true
		if not host:
			var hello := frame(1)
			hello.encode_u16(6,pin)
			submit(hello)
	for i in 12:
		if peer.get_available_bytes()<SIZE: break
		var result := peer.get_data(SIZE)
		if result[0]!=OK:
			error = "连接已断开"
			return
		var b: PackedByteArray = result[1]
		if b.decode_u32(0)!=MAGIC or b.decode_u32(56)!=int(Protocol.RULES.data.id):
			error = "两台设备需要使用相同的游戏版本"
			return
		if ready:
			var seq := b.decode_u32(52)
			if seen_seq>=0 and not Protocol.newer(seq,seen_seq,0xffffffff): continue
		if not ready:
			if host:
				if b[4]!=1 or b.decode_u16(6)!=pin:
					peer.disconnect_from_host()
					peer = null
					sent = false
					return
				server.stop()
			elif b[4]!=2 or b[5] not in [0,6,12]:
				error = "连接未成功，请确认地址和房间码"
				return
			# Acknowledge the generation actually created by start(). Otherwise the
			# first authoritative frame looks like a reset and drops early input.
			ready = true
			g.duet.start(g,false,g.expedition.workshop.volume*6 if host else int(b[5]))
			if host:
				var accepted := frame(2)
				accepted[5] = g.duet.first
				accepted.encode_u16(50,epoch)
				submit(accepted)
			else:
				epoch = b.decode_u16(50)
		elif host and b[4]==3:
			if not receive_input(g,b): continue
			seen_seq = b.decode_u32(52)
		elif not host and b[4]==5:
			if epoch!=b.decode_u16(50) or not g.duet.record_room(g,b[5],b.decode_u32(8),b.decode_u16(12)):
				error = "合作记录不完整，请重新连接"
				return
			seen_seq = b.decode_u32(52)
		elif not host and b[4]==4:
			if not receive_state(g,b): continue
			seen_seq = b.decode_u32(52)
		else:
			error = "连接已断开"
			return
		age = 0
	if not ready: return
	if host and age>0.28 and not g.duet.away:
		g.helpers.second.clear()
		g.duet.away = true
	if not host and (g.overlay.screen!="play" or g.duet.away): taps = 0
	if not host and g.overlay.screen=="play" and not g.duet.away:
		var c := g.controls
		if c.take("jump"): taps |= 1
		if c.take("skill"): taps |= 2
		if c.take("flip"): taps |= 4
	elapsed += dt
	if elapsed>=0.033:
		elapsed = fmod(elapsed,0.033)
		if host: send_state(g)
		else: send_input(g)
	if not host and previous==g.duet.index:
		for i in 2:
			var p := g.players[i]
			var dest := Vector3(targets[i].x,targets[i].y,p.position.z)
			p.position = p.position.lerp(dest,1-exp(-dt*36)) if p.position.distance_to(dest)<2.0 else dest

func send_input(g: Main) -> void:
	var b := frame(3)
	var c := g.controls
	b[5] = g.duet.index
	b.encode_u16(50,epoch)
	if g.overlay.screen=="play" and not g.duet.away:
		b.encode_s16(6,roundi(c.move_axis()*1000))
		b[8] = int(c.held("jump"))+2*int(c.held("skill"))+4*int(c.running(g.settings))
		b[9] = taps
	else:
		b[10] = int(g.overlay.screen!="play")
		g.controls.clear()
	taps = 0
	submit(b)

func receive_input(g: Main,b: PackedByteArray) -> bool:
	var c := g.helpers.second
	if b.size()!=SIZE or b[4]!=3 or b.decode_u16(50)!=epoch: return false
	if b[8]>7 or b[9]>7 or b[10]>1: return false
	if b[5]!=g.duet.index or absi(b.decode_s16(6))>1000: return false
	g.duet.away = b[10]!=0
	if g.duet.away or g.overlay.screen!="play":
		c.clear()
		return true
	c.axis = clampf(b.decode_s16(6)/1000.0,-1,1)
	for i in 3:
		var key: String = ["jump","skill","sprint"][i]
		var pressed := (b[8] & (1<<i))!=0
		if i==2 and g.settings.option("pad_run") and absf(c.axis)>=0.76: pressed = not pressed
		if pressed: c.press("remote."+key,key)
		else: c.release("remote."+key)
		if b[9] & (1<<i): c.taps[["jump","skill","flip"][i]] = true
	return true

func send_state(g: Main) -> void:
	var b := frame(4)
	b[5] = g.duet.index
	b.encode_u16(50,epoch)
	b[6] = int(g.section.opened("A"))+2*int(g.section.opened("B"))+4*int(g.duet.finished)+8*int(g.overlay.screen!="play")+16*int(g.section.opened("pull"))
	b[7] = roundi(g.duet.charge*255)
	for i in 2:
		var p := g.players[i]
		var off := 8+i*12
		b.encode_float(off,p.position.x)
		b.encode_float(off+4,p.position.y)
		b[off+8] = int(p.gravity_dir<0)+2*int(p.phase)+4*int(p.armed)+8*int(p.dying)
		b[off+9] = g.chapter.pads[i].occupants
		b[off+10] = int(p.facing>0)+2*int(p.dash>0)+4*int(p.sprinting)+8*int(p.rush_direction>0)
		b.encode_s16(34+4*i,roundi(clampf(p.velocity.x,-30,30)*100))
		b.encode_s16(36+4*i,roundi(clampf(p.velocity.y,-30,30)*100))
		b[42+i] = roundi(clampf(p.rush_time/0.17,0,1)*255)
		b[44+i] = roundi(fposmod(p.motion_phase,1.0)*255)
		b[46+i] = int(p.dash_ready)+2*int(p.has_leap())+4*int(p.is_on_floor())+8*clampi(p.leaps_left(),0,3)
		b[48+i] = roundi(clampf(p.silence/3.0,0,1)*255)
		b[off+11] = roundi(clampf(p.charging,0,1)*255)
	for i in g.duet.ACTIONS.size():
		if g.duet.marks.has(g.duet.ACTIONS[i]): b[33] |= 1<<i
	var a := g.abilities
	if a.anchor:
		b[60] = 2 if a.anchor.kind=="swing" and a.anchor.position.x>11 else 1
		b.encode_u16(61,clampi(roundi((a.owner.position.x-g.section.position.x)*100),0,2200))
	elif "fix" in g.duet.rules:
		for part in a.trails:
			if part.trail_color==5 and part.enabled:
				b[60] = 1
				b.encode_u16(61,clampi(roundi((part.global_position.x-g.section.position.x)*100),0,2200))
	for part in g.section.pieces:
		if part.kind=="trace": b[32] = int(part.enabled)
	submit(b)

func receive_state(g: Main,b: PackedByteArray) -> bool:
	if g.session.changing: return false
	var data := Protocol.decode_team(b)
	if data==null or data.stage!=mini(g.duet.first+g.duet.receipts.size(),g.duet.last): return false
	if previous>=0:
		if data.epoch==epoch and data.stage!=previous: return false
		if data.epoch!=epoch and not Protocol.newer(data.epoch,epoch,0xffff): return false
	var rebuild := data.epoch!=epoch or data.stage!=g.duet.index or (g.section.opened("A") and not data.flags&1) or (g.section.opened("B") and not data.flags&2)
	if rebuild:
		epoch = data.epoch
		taps = 0
	previous = data.stage
	targets.assign(data.points)
	g.duet.apply_authority(g,data,rebuild)
	return true
