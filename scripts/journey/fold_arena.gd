extends RefCounted
## Positions are feet in a 1060 x 400 paper theatre. All ledges are one-way.
var p:Vector2
var v:Vector2
var face:int
var platforms:Array
var enemies:Array
var shots:Array
var fx:Array
var skills:Array
var gifts:Array
var zone:int
var hero:int
var hurt_half:Vector2
var diamond:bool

# Distance from the projectile centre or the nearest corner of an enemy box
# to the front projection. The inset keeps the original grazing allowance.
func hurt_distance_squared(offset:Vector2,extent:float=0.0) -> float:
	var q:=(offset.abs()-Vector2.ONE*extent).max(Vector2.ZERO)
	if diamond:
		if q.x+q.y<=hurt_half.y:return 0.0
		var x:=clampf((q.x-q.y+hurt_half.y)*0.5,0,hurt_half.y)
		return q.distance_squared_to(Vector2(x,hurt_half.y-x))
	return (q-hurt_half).max(Vector2.ZERO).length_squared()

var room:int
var rank:int
var master:int
var max_hp:int
var hp:int
var revive:int
var kills:int
var letter:Vector2
var found:bool
var voice:="rooms"
var phrase:=0
var until:=0.0
var idle:=0.0
var spoke:=false
var stamp:Vector2
var collected:bool
var door:=0.0
var finished:bool
var ground:bool
var jumps:int
var grace:float
var buffer:float
var style:int
var bounces:int
var drop:bool
var spring:float
var shields:int
var inv:float
var frost:float
var time:float
var combo:int
var boss:bool
var hazard:float
var layout:int
var cue:String
var moving:int
var anchor:float
var unsafe:bool
var sealed:bool
var wind:float
var peak_id:int
var recently_hit:float

func has(i:int) -> bool:return i in skills

func say(group:String,index:int) -> void:
	voice=group
	phrase=index
	until=time+4.6

func begin(b) -> void:
	var r:Dictionary=b.run
	cue=""
	hero=r.hero
	var profile:=Geometries.get_def(hero)
	diamond=profile.pointed()
	hurt_half=Vector2(14.0*profile.size.x/profile.size.y,14)
	room=r.room
	zone=floori(room/6.0)
	boss=room%6==5
	sealed=false
	unsafe=false
	wind=0
	rank=r.rank
	master=r.master
	hp=r.hp
	max_hp=b.cap()
	revive=r.revive
	skills=b.meta.skills.duplicate()
	gifts=r.gifts.duplicate()
	p=Vector2(65,356)
	v=Vector2.ZERO
	face=1
	time=0
	idle=0
	found=false
	spoke=false
	say("rooms",room)
	kills=0
	combo=0
	style=0
	bounces=0
	spring=0
	drop=false
	recently_hit=0
	ground=true
	grace=0.1
	buffer=0
	jumps=1+int(has(10))
	shields=int(has(35))+int(hero==4)
	frost=2*int(has(19))+gifts[6]
	inv=0.55+2*int(has(22))+gifts[9]
	collected=boss
	finished=false
	door=0
	shots=[]
	fx=[]
	enemies=[]
	layout=(room+b.roll(15,3)+r.risk*2)%6
	var maps=[
		[[155,269,210],[430,185,195],[713,257,206]],
		[[65,264,182],[280,177,174],[541,106,192],[788,239,200]],
		[[218,265,148],[464,192,216],[760,110,178],[803,279,182]],
		[[108,176,195],[295,271,166],[509,133,134],[688,218,205]],
		[[150,268,192],[318,173,161],[543,263,152],[747,170,210]],
		[[76,269,174],[343,203,158],[556,279,124],[712,151,188]]]
	platforms=[Rect2(0,356,1060,44)]
	var peak:=356.0
	for data in maps[layout]:
		var ledge:=Rect2(data[0],data[1],data[2],14)
		if r.risk:ledge.position.x=1060-ledge.end.x
		ledge.position.y+=b.roll(81+platforms.size(),17)-8
		if ledge.end.x>951:ledge.size.x=951-ledge.position.x
		platforms.append(ledge)
		if ledge.position.y<peak:
			peak=ledge.position.y
			peak_id=platforms.size()-1
			stamp=Vector2(ledge.get_center().x-32,peak-31)
	letter=Vector2(38,141) if room==0 or room==15 else Vector2(1000 if stamp.x<530 else 57,131+b.roll(121,94))
	moving=0
	if room>=3:
		moving=1 if peak_id!=1 else 2
		anchor=platforms[moving].position.x
	hazard=-200 if room<2 else 260+b.roll(29,520)
	if boss:
		spawn(4+zone,0,680 if zone==2 else 752,3+zone+floori(rank/3.0))
	else:
		spawn(0,0,500,1)
		var ids:=[1,2,3]
		for i in 1+mini(2,int(room>=2)+r.risk+int(zone==2)):
			var idx:int=ids[(i+b.roll(39,3))%3]
			var kind:int=(room+i+r.risk)%4
			spawn(kind,idx,platforms[idx].get_center().x+(49 if idx==peak_id else 0),1+int(r.rank>=4 and r.risk and i==0))
		if r.risk:spawn(2,0,936,1)

func spawn(kind:int,floor_id:int,x:float,life:int) -> void:
	var floor_rect:Rect2=platforms[floor_id]
	var at:=Vector2(x,floor_rect.position.y-21)
	enemies.append({kind=kind,pos=at,origin=at,track=floor_rect,dir=-1,hp=life,maxhp=life,cd=1.6+enemies.size()*0.34,blink=0.0,turn=0,target=at,previous=at})

func spark(at:Vector2,radius:float,color:int) -> void:
	fx.append({at=at,size=radius,color=color,t=0.26})

func hurt(n:int) -> void:
	if inv>0 or hp<=0:return
	inv=1.28+0.46*int(has(24))+0.46*int(hero==3)+minf(1.0,0.24*gifts[7])
	if shields>0:shields-=1
	else:hp-=n
	recently_hit=0.24
	cue="leaf"
	if hp<=0 and revive>0:
		hp=4
		revive=0
		inv=2.5
	if has(26):frost=maxf(frost,0.85)

func shoot(at:Vector2,vel:Vector2) -> void:
	shots.append({pos=at,vel=vel})

func stomp(e:Dictionary,high:bool) -> void:
	bounces+=1
	combo+=1
	style+=5+5*int(has(0))+(combo-1)*(4+4*int(has(2))+gifts[8]*3)
	var layers:=1
	if has(3) and combo%3==0:layers+=1
	if has(18) and frost>0:layers+=1
	if has(46) and drop and e.kind>=4:layers+=1
	if has(47) and bounces==1:layers+=1
	if master>=10 and combo%2==0:layers+=1
	e.hp-=layers
	e.blink=0.22
	if e.hp<=0:kills+=1
	if has(7) and combo%3==0:hp=mini(max_hp,hp+1)
	spark(e.pos,46,1)
	cue="latch"
	spring=0.21
	ground=false
	grace=0
	buffer=0
	jumps=1+int(has(10))+int(has(15))
	p.y=e.pos.y-(35 if e.kind>=4 else 19)
	v.y=-435-34*int(has(4))-minf(88,gifts[5]*22)
	if high:v.y-=135+38*int(has(5))
	inv=maxf(inv,0.42+0.2*int(has(6))+0.18*int(combo>1 and has(31)))
	if not spoke and time>until:
		say("role",hero)
		spoke=true

func step(dt:float,held:Array,pressed:Dictionary) -> void:
	time+=dt
	# Carry grounded players and guards with the same ledge displacement.
	if moving:
		var ledge:Rect2=platforms[moving]
		var dx:=anchor+sin(time*1.7)*42-ledge.position.x
		if ground and absf(p.y-ledge.position.y)<0.1 and p.x>=ledge.position.x-10 and p.x<=ledge.end.x+10:p.x+=dx
		for enemy in enemies:
			if enemy.track==ledge:
				enemy.track.position.x+=dx
				enemy.origin.x+=dx
				if enemy.kind<2:enemy.pos.x+=dx
		platforms[moving].position.x+=dx
	wind=sin(time*1.5)*77 if zone==1 and not boss else 0
	unsafe=zone!=2 or fmod(time,3.0)<1.9
	sealed=zone==2 and not unsafe and fmod(time,3.0)>2.5
	for f in fx:f.t-=dt
	while fx and fx[0].t<=0:fx.pop_front()
	inv=maxf(0,inv-dt)
	spring=maxf(0,spring-dt)
	frost=maxf(0,frost-dt)
	recently_hit=maxf(0,recently_hit-dt)
	var axis:=int(1 in held or pressed.has(1))-int(0 in held or pressed.has(0))
	if axis:face=axis
	drop=3 in held or pressed.has(3)
	if pressed.has(2):buffer=0.13+0.06*int(has(28))
	else:buffer=maxf(0,buffer-dt)
	if ground:grace=0.105+0.065*int(has(29))+minf(0.09,gifts[3]*0.025)
	else:grace=maxf(0,grace-dt)
	if buffer>0 and (grace>0 or jumps>0):
		if grace<=0:
			jumps-=1
			if has(25):inv=maxf(inv,0.18)
		buffer=0
		grace=0
		ground=false
		v.y=-578-36*int(has(9))-34*int(hero==1)
		cue="flutter"
	elif drop and ground and p.y<356:
		p.y+=2
		ground=false
		grace=0
		if has(30):inv=maxf(inv,0.22)
	var accel:=3400+1700*int(axis==0 and has(12))+2000*int(not ground and axis*v.x<0 and has(13))
	v.x=move_toward(v.x,axis*(286+38*int(has(8))+30*int(hero==0)+minf(92,23*gifts[2])),dt*accel)
	v.y=minf(v.y+dt*1370,750)
	if drop and not ground and spring<=0:v.y=maxf(v.y,516+138*int(has(45)))
	elif 2 in held and has(11):v.y=minf(v.y,205)
	var prev:=p.y
	p+=v*dt
	if not ground:p.x+=wind*dt*(0.5 if has(14) else 1.0)
	p.x=clampf(p.x,18,1042)
	if p.y<32:
		p.y=32
		v.y=maxf(v.y,0)
	# Sweep the soles against moving crowns before resolving one-way floors.
	var landing:=INF
	var target:Dictionary={}
	var radius:int=8+int(hero==5)*7+int(has(1))*6+mini(12,3*gifts[0])+int(master>=5)*3
	for e in enemies:
		e.blink=maxf(0,e.blink-dt)
		e.previous=e.pos
		if frost<=0:think(dt,e,p-Vector2(0,22))
		e.pos.y=clampf(e.pos.y,93,335)
		var half:=35 if e.kind>=4 else 19
		var crown:float=e.pos.y-half
		if v.y>0 and not ground and prev<=e.previous.y-half+6 and p.y>=crown and absf(p.x-e.pos.x)<half+radius and crown<landing and e.blink<=0:
			target=e
			landing=crown
	for ledge in platforms:
		if v.y<0 or (drop and ledge.position.y<356):continue
		if prev<=ledge.position.y and p.y>=ledge.position.y and p.x>ledge.position.x-10 and p.x<ledge.end.x+10 and ledge.position.y<landing:
			landing=ledge.position.y
			target={}
	if target:stomp(target,2 in held)
	elif landing<INF:
		ground=true
		combo=0
		p.y=landing
		v.y=0
		jumps=1+int(has(10))
	else:ground=false
	var center:=p-Vector2(0,22)
	if not found and center.distance_to(letter)<40+25*int(has(40)):
		found=true
		if has(42):inv=maxf(inv,1.2)
		if has(43):hp=mini(max_hp,hp+2)
		say("letters",room)
		cue="lamp"
		spark(letter,46,0)
	if not found and not finished and v.length_squared()<1 and not boss:
		idle+=dt
		if idle>6 and voice=="rooms":say("react",3)
	else:idle=0
	if not boss and not collected and p.x>973 and p.y>300 and until<time and voice!="react":say("react",0)
	if not collected and center.distance_to(stamp)<47+20*int(has(41)):
		if enemies and until<time:say("react",1)
		collected=true
		if has(17):frost=maxf(frost,2)
		cue="lamp"
		spark(stamp,55,0)
	if unsafe and absf(p.x-hazard)<40 and p.y>346:hurt(1)
	for e in enemies:
		if e.hp<=0 or frost>0:continue
		var body:=35 if e.kind>=4 else 19
		if hurt_distance_squared(e.pos-center,body)==0.0:hurt(1)
	var had_enemies:=not enemies.is_empty()
	for j in range(enemies.size()-1,-1,-1):
		if enemies[j].hp<=0:enemies.remove_at(j)
	if had_enemies and collected and enemies.is_empty() and until<time:say("react",2)
	for j in range(shots.size()-1,-1,-1):
		var s:Dictionary=shots[j]
		if frost<=0:s.pos+=s.vel*dt*(1.0-0.17*int(has(16))-0.12*int(hero==2))
		var remove:=not Rect2(-24,-24,1108,448).has_point(s.pos)
		var shot_radius:=8-3*int(has(23))-mini(5,gifts[4]*2)
		if hurt_distance_squared(s.pos-center)<=shot_radius*shot_radius:
			hurt(1)
			remove=true
		if remove:shots.remove_at(j)
	if enemies.is_empty() and collected:
		if door==0:cue="lamp"
		door=minf(1.0,door+dt*3.5)
		if door>=0.65 and p.x>975 and p.y>300:finished=true

func think(dt:float,e:Dictionary,center:Vector2) -> void:
	var frenzy:bool=e.kind>=4 and e.hp*2<=e.maxhp
	var speed:float=(1+0.055*rank)*(0.78 if has(20) else 1.0)
	e.cd-=dt*(1.25 if frenzy else 1.0)*(1.0+0.045*rank)
	if e.cd>0.52:e.target=center
	match e.kind:
		0:
			e.pos.x+=e.dir*dt*111*speed
			if e.pos.x<e.track.position.x+18:e.dir=1
			if e.pos.x>e.track.end.x-18:e.dir=-1
		1:pass
		2:e.pos=e.pos.move_toward(center,dt*81*speed)
		3:
			if e.cd<0.5:e.pos=e.pos.move_toward(e.target,dt*370*speed)
			else:e.pos=e.pos.move_toward(e.origin,dt*132*speed)
		4:e.pos.x=530+282*cos(time*0.75*speed)
		5:e.pos=Vector2(530+238*cos(time*0.84*speed),225+74*sin(time*1.35))
		6:e.pos.y=245+72*cos(time*1.45)
	if e.cd>0:return
	e.turn+=1
	e.cd=(2.55 if e.kind<4 else (2.62 if e.kind==6 else 1.95))+0.45*int(has(21))
	var aim:Vector2=e.pos.direction_to(e.target)
	if aim==Vector2.ZERO:aim=Vector2.LEFT
	if e.kind==1:
		for i in range(-1,2):shoot(e.pos,aim.rotated(i*0.30)*183)
	if e.kind==4:
		for i in range(-1,2):shoot(e.pos,aim.rotated(i*0.34)*246)
	if e.kind==5 or (e.kind==6 and e.turn%2==0):
		for i in 12:shoot(e.pos,Vector2.from_angle(i*TAU/12+e.turn*0.31)*142)
	if e.kind==6:
		for i in range(-2,3):shoot(Vector2(clampf(e.target.x+i*85,20,1040),0),Vector2(0,250))
		e.pos.x=1060-e.pos.x
		e.blink=0.18
		inv=maxf(inv,0.20)
