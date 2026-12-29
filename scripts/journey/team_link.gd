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
	if kind in [3,4]:
		sent_seq = (sent_seq+1)&0xffffffff
		b.encode_u32(52,sent_seq)
	return b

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
		if b.decode_u32(0)!=MAGIC:
			error = "两台设备需要使用相同的游戏版本"
			return
		if ready:
			var seq := b.decode_u32(52)
			if seen_seq>=0 and not Protocol.newer(seq,seen_seq,0xffffffff): continue
			seen_seq = seq
		if not ready:
			if host:
				if b[4]!=1 or b.decode_u16(6)!=pin:
					peer.disconnect_from_host()
					peer = null
					sent = false
					return
				submit(frame(2))
				server.stop()
			elif b[4]!=2:
				error = "连接未成功，请确认地址和房间码"
				return
			ready = true
			g.duet.start(g)
		elif host and b[4]==3:
			receive_input(g,b)
		elif not host and b[4]==4:
			receive_state(g,b)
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

func receive_input(g: Main,b: PackedByteArray) -> void:
	var c := g.helpers.second
	if b.size()!=SIZE or b[4]!=3 or b.decode_u16(50)!=epoch: return
	if b[8]>7 or b[9]>7 or b[10]>1: return
	g.duet.away = b[10]!=0
	if g.duet.away or g.overlay.screen!="play" or b[5]!=g.duet.index:
		c.clear()
		return
	c.axis = clampf(b.decode_s16(6)/1000.0,-1,1)
	for i in 3:
		var key: String = ["jump","skill","sprint"][i]
		var pressed := (b[8] & (1<<i))!=0
		if i==2 and g.settings.option("pad_run") and absf(c.axis)>=0.76: pressed = not pressed
		if pressed: c.press("remote."+key,key)
		else: c.release("remote."+key)
		if b[9] & (1<<i): c.taps[["jump","skill","flip"][i]] = true

func send_state(g: Main) -> void:
	var b := frame(4)
	b[5] = g.duet.index
	b.encode_u16(50,epoch)
	b[6] = int(g.section.opened("A"))+2*int(g.section.opened("B"))+4*int(g.duet.finished)+8*int(g.overlay.screen!="play")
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
	for part in g.section.pieces:
		if part.kind=="trace": b[32] = int(part.enabled)
	submit(b)

func receive_state(g: Main,b: PackedByteArray) -> void:
	if b.size()!=SIZE or b[5]>=g.duet.TEAMS.size(): return
	var incoming := b.decode_u16(50)
	if previous>=0:
		if incoming==epoch and b[5]!=previous: return
		if incoming!=epoch and not Protocol.newer(incoming,epoch,0xffff): return
	var points := Protocol.positions(b)
	if points.is_empty(): return
	targets.assign(points)
	if b.decode_u16(50)!=epoch or b[5]!=g.duet.index or (g.section.opened("A") and not b[6]&1) or (g.section.opened("B") and not b[6]&2):
		epoch = b.decode_u16(50)
		g.duet.enter(g,b[5])
		taps = 0
	previous = b[5]
	g.duet.charge = b[7]/255.0
	g.duet.away = bool(b[6]&8)
	if g.duet.away: g.controls.clear()
	if b[6]&4 and not g.duet.finished: g.duet.complete(g)
	g.duet.finished = bool(b[6]&4)
	if b[6]&1: g.section.seal("A")
	if b[6]&2: g.section.seal("B")
	for i in 2:
		var p := g.players[i]
		var bits := b[16+i*12]
		p.gravity_dir = -1 if bits&1 else 1
		p.up_direction = Vector3.UP*p.gravity_dir
		var movement := b[18+i*12]
		p.facing = 1 if movement&1 else -1
		p.rush_direction = 1 if movement&8 else -1
		p.sprinting = bool(movement&4)
		p.velocity = Vector3(b.decode_s16(34+4*i),b.decode_s16(36+4*i),0)*0.01
		p.motion_phase = b[44+i]/255.0
		p.remote_status = b[46+i]
		p.dash_ready = bool(p.remote_status&1)
		p.silence = b[48+i]*3.0/255
		p.rush_time = b[42+i]*0.17/255.0
		p.dash = 0.06 if movement&2 else 0.0
		p.charging = b[19+i*12]/255.0
		p.phase = bool(bits&2)
		p.armed = bool(bits&4)
		p.visible = not bits&8
		g.chapter.pads[i].occupants = b[17+i*12]
	for part in g.section.pieces:
		if part.kind=="trace" and part.enabled!=(b[32]!=0): part.set_solid(b[32]!=0)
