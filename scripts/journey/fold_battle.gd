extends RefCounted

const Arena=preload("res://scripts/journey/fold_arena.gd")
const View=preload("res://scripts/ui/fold_battle_view.gd")
const SECTION="fold_battle_27"
const COLORS=["红","黄","蓝","紫","白","橙"]
const SIGN=["疾步 · 移速提升","高跳 · 跳得更高","静水 · 弹幕减速","藏影 · 受伤保护延长","补白 · 每房一次护封","牵线 · 踩踏判定加宽"]
const ZONES=["裁纸港","蓝晒塔","夜印所"]
const BOSS=["环锯","倒悬钟","终稿人"]
const SKILLS=[
["正步","踩踏得分提高"],["宽沿","踩踏宽度增加"],["接力","连续踩踏得分提高"],["重印","连续第三踩多破一层"],
["弹性","踩踏回弹加高"],["借势","高跳回弹加强"],["稳足","踩踏保护延长"],["踏雪","连续三踩回复一点"],
["轻步","移动速度提升"],["借风","跳跃高度提升"],["叠翼","多一次空中跳跃"],["乘风","长按跳跃减缓下落"],
["急停","松开方向更快停步"],["折返","空中反向控制加强"],["顺风","侧风影响减半"],["轻盈","踩踏后额外一次空中跳"],
["凝霜","敌弹速度降低"],["停摆","拾金印时冻结两秒"],["碎冰","踩踏冻结目标多破一层"],["寒潮","每房开局冻结两秒"],
["缓流","守卫移动减慢"],["淡墨","敌人发射间隔延长"],["静室","开局护身两秒"],["避雨","弹幕碰撞范围缩小"],
["留影","受击保护延长"],["夜行","二段跳短暂护身"],["喘息","受伤时短暂冻结"],["回魂","每局一次免于倒下"],
["软垫","落地前跳跃预输入加长"],["迟步","离台跳跃宽限延长"],["潜行","下穿平台短暂护身"],["残像","连踩时护身延长"],
["厚纸","生命上限 +2"],["药签","休整额外回复两点"],["补缀","每次过关回复一点"],["护封","每房抵消一次受伤"],
["余料","每房多获两张纸币"],["折扣","补给价格降低两张"],["储备","开局携带八张纸币"],["复利","每房按存款获得利息"],
["导线","收信范围扩大"],["引潮","金印拾取范围扩大"],["余响","收信获得短暂保护"],["共振","收信回复两点生命"],
["校准","落点辅助线"],["拉索","急落速度提高"],["过载","急落踩首领多破一层"],["破版","每房第一踩多破一层"]]
const GIFTS=["宽底","厚纸","疾风","长跃","柔边","弹簧","冰印","留影","连步","壁纸","吸收","金箔"]
const EFFECT=["踩踏宽度增加","生命上限与当前值 +2","移速提升","离台宽限延长","缩小弹幕碰撞范围","踩踏回弹加高","开场冻结一秒","受伤保护延长","连踩得分增加","开场无敌延长","过关回复一点","过关多得三张纸币"]
var arena:=Arena.new()
var view:=View.new()
var meta:Dictionary
var run:Dictionary
var page:="camp"
var branch:=0
var node:=0
var turn:=0.0
var hero:=0
var album:=0
var leaf:=0
const BADGES=["软靴","衬纸","风车","钟摆","笔尖","铜靴","冰灯","回环","连珠","纸盾","水滴","金边","引线","路费","余生","助跑","双翼","击鼓"]
const GIFT_IDS=[0,4,8,2,5,3,6,9,7,8,3,4,1,10,9,11,7,0]
var difficulty:=0
var note:=""
var dirty:=false
var cfg:ConfigFile
var held:={}
var keys:={}
var debt:=0.0

func open(slot:ConfigFile) -> void:
	cfg=slot
	turn=0
	meta={points=4,letters=[],stamps=[],equipped=-1,skills=[],xp=[0,0,0,0,0,0],wins=0,best=0,rooms=0,ceiling=0,day="",kills=0}
	var old=cfg.get_value(SECTION,"career",{})
	if old is Dictionary:
		for k in ["points","wins","best","rooms","ceiling","kills"]:
			if old.get(k) is int:meta[k]=clampi(old[k],0,99999999)
		meta.ceiling=mini(meta.ceiling,8)
		if old.get("day") is String:meta.day=old.day
		if old.get("xp") is Array and old.xp.size()==6:
			for i in 6:
				if old.xp[i] is int:meta.xp[i]=clampi(old.xp[i],0,999999)
		if old.get("letters") is Array:
			for id in old.letters:
				if id is int and id>=0 and id<18 and not id in meta.letters:meta.letters.append(id)
		if old.get("stamps") is Array:
			for id in old.stamps:
				if id is int and id>=0 and id<18 and not id in meta.stamps:meta.stamps.append(id)
		if old.get("equipped") in meta.stamps:meta.equipped=old.equipped
		if old.get("skills") is Array:
			for i in old.skills:
				if i is int and i>=0 and i<48 and not has(i) and (i%4==0 or has(i-1)):meta.skills.append(i)
	album=meta.equipped if meta.equipped>=0 else 0
	var s=cfg.get_value(SECTION,"route",{})
	run=s.duplicate(true) if valid(s) else {}
	page="camp"
	hero=0 if not run else run.hero
	difficulty=0 if not run else run.rank
	note=""
	clear_input()

func valid(s) -> bool:
	if not s is Dictionary or not s.get("phase") in ["fork","fight","reward","shop"]:return false
	for k in ["rerolls","hero","seed","rank","hp","room","coins","risk","score","revive","master"]:
		if not s.get(k) is int or s[k]<0 or s[k]>999999999:return false
	if s.rerolls>2 or s.hero>5 or s.room>=18 or s.rank>8 or s.risk>1 or s.hp<1 or s.hp>60 or s.master>10:return false
	if not s.get("gifts") is Array or s.gifts.size()!=12:return false
	for v in s.gifts:
		if not v is int or v<0 or v>36:return false
	return true

func save() -> void:
	cfg.set_value(SECTION,"career",meta.duplicate(true))
	cfg.set_value(SECTION,"route",run.duplicate(true))
	dirty=true

func has(i:int) -> bool:return i in meta.skills

func mastery(i:int) -> int:return mini(10,int(meta.xp[i]/12.0))

func cap() -> int:return 8+2*int(has(32))+2*run.gifts[1]+int(run.master>=3)+int(run.master>=8)

func roll(salt:int,n:int) -> int:
	return posmod(hash("%d/%d/%d"%[run.seed,run.room,salt]),n)

func start(code:int) -> void:
	run={rerolls=0,hero=hero,rank=difficulty,room=0,hp=8,coins=8*int(has(38)),gifts=[],revive=int(has(27)),score=0,seed=code,risk=0,phase="fork",master=mastery(hero)}
	for i in 12:run.gifts.append(0)
	if meta.equipped>=0:
		var id:int=meta.equipped
		grant(GIFT_IDS[id])
		if id%3>=1:run.coins+=4
		if id%3==2:grant(GIFT_IDS[id-id%3])
	run.hp=cap()
	page="fork"
	save()

func clear_input() -> void:
	held.clear()
	keys.clear()
	debt=0

func back() -> bool:
	clear_input()
	match page:
		"camp":return false
		"fight":page="pause"
		"abandon":page="pause" if run.phase=="fight" else "camp"
		"refund":page="tree"
		_:page="camp"
	return true

func labels() -> Array:
	match page:
		"camp":return ["纸境","继续远征" if run else "开始远征","换角色","难度 +","技能树","历练","放弃本局" if run else "操作说明","印章册"]
		"album":return ["营地","上一枚","下一枚","佩戴","卸下"]
		"career":return ["营地","纸边来信","返回营地"]
		"letters":return ["营地","上一封","下一封","历练"]
		"tree":return ["营地","上一色","下一色","学会","重配"]+SKILLS.slice(branch*8,branch*8+8).map(func(v):return v[0])
		"refund":return ["取消","退回全部技能点","保留现状"]
		"abandon":return ["取消","确认放弃","保留进度"]
		"fight":return ["暂停"]
		"pause":return ["营地","继续战斗","从本房重来","放弃本局"]
		"fork":return ["营地","进入试炼"] if run.room%6==5 else ["营地","沿岸","险路"]
		"reward":return ["营地","取一","取二","取三","休整","换一批 −1 点"]
		"shop":return ["营地","修补","买回响","离开"]
	return ["营地","返回营地"]

func gift(i:int) -> int:return (roll(33,12)+run.rerolls*3+i*5)%12

func enter() -> void:
	view.controls.reset()
	clear_input()
	page="fight"
	run.phase=page
	arena.begin(self)
	save()

func choose(i:int) -> void:
	note=""
	if i==0:
		back()
		return
	match page:
		"camp":
			if i==4:
				page="tree"
				branch=hero
				node=branch*8
			elif i==7:
				album=hero*3
				page="album"
			elif i==5:page="career"
			elif i==6:page="abandon" if run else "help"
			elif i==1:
				if not run:start(randi_range(1,99999999))
				elif run.phase=="fight":enter()
				else:page=run.phase
			elif run:note="本局已固定角色与难度，结束后可调整。"
			elif i==2:hero=(hero+1)%6
			elif meta.ceiling==0:note="首次完成十八房后开放更高难度。"
			else:difficulty=(difficulty+1)%(meta.ceiling+1)
		"career":
			leaf=meta.letters.back() if meta.letters else 0
			page="letters" if i==1 else "camp"
		"letters":
			if i==3:page="career"
			else:leaf=posmod(leaf+(-1 if i==1 else 1),18)
		"album":
			if i<=2:album=posmod(album+(-1 if i==1 else 1),18)
			elif run:note="本局结束后可更换印章。"
			elif i==3 and not album in meta.stamps:note="先用对应角色击败这位首领。"
			else:
				meta.equipped=album if i==3 else -1
				save()
		"tree":
			if i<=2:
				branch=posmod(branch+(-1 if i==1 else 1),6)
				node=branch*8
			elif i>=5:node=branch*8+i-5
			elif run:note="本局技能已固定，结束后可调整。"
			elif i==4:page="refund"
			elif has(node):note="已学会"
			elif node%4!=0 and not has(node-1):note="请先学会左侧技能"
			elif meta.points<node%4+1:note="技能点不足"
			else:
				meta.points-=node%4+1
				meta.skills.append(node)
				save()
		"refund":
			if i==1 and not run:
				for k in meta.skills:meta.points+=k%4+1
				meta.skills.clear()
				save()
			page="tree"
		"abandon":
			if i==1:
				run={}
				save()
			page="camp"
		"pause":
			if i==1:page="fight"
			elif i==2:enter()
			else:page="abandon"
		"fork":
			run.risk=i-1
			enter()
		"reward":
			if i==5:
				if run.rerolls>=2:note="本房已更换两次。"
				elif meta.points<1:note="技能点不足。"
				else:
					run.rerolls+=1
					meta.points-=1
					save()
				return
			if i==4:run.hp=mini(cap(),run.hp+4+2*int(has(33)))
			else:grant(gift(i-1))
			run.phase="shop" if run.room%3==0 else "fork"
			page=run.phase
			save()
		"shop":
			var price:=(5 if i==1 else 9)-2*int(has(37))
			if i==3:run.phase="fork"
			elif run.coins<price:note="纸币不足"
			elif i==1 and run.hp>=cap():note="生命已满"
			else:
				run.coins-=price
				if i==1:run.hp=mini(cap(),run.hp+4+2*int(has(33)))
				else:
					grant(gift(3))
					run.phase="fork"
			page=run.phase
			save()
		_:page="camp"
	clear_input()

func grant(k:int) -> void:
	run.gifts[k]+=1
	if k==1:run.hp+=2

func settle(win:bool) -> void:
	if not run or run.phase!="fight":return
	clear_input()
	if not win:
		page="loss"
		note=Ui.Lang.text("止步第 %d 房    /    得分 %d    /    已获技能点和熟练度保留")%[run.room+1,run.score]
		run={}
		save()
		return
	var first:bool=arena.found and not run.room in meta.letters
	if first:
		meta.letters.append(run.room)
		meta.points+=1
	if arena.found:run.score+=50*(run.rank+1)
	run.room+=1
	run.rerolls=0
	meta.rooms+=1
	meta.kills+=arena.kills
	var boss:bool=run.room%6==0
	if boss:
		var id:=hero*3+int(run.room/6.0)-1
		if not id in meta.stamps:meta.stamps.append(id)
	var day:=Time.get_date_string_from_system()
	var bonus:=2 if meta.day!=day else 0
	meta.day=day
	meta.points+=int(meta.rooms%3==0)+int(boss)+bonus
	meta.xp[hero]+=1+run.risk+2*int(boss)
	run.hp=mini(cap(),arena.hp+int(has(34))+run.gifts[10])
	run.revive=arena.revive
	run.coins+=3+4*run.risk+2*int(has(36))+3*run.gifts[11]+(mini(5,int(run.coins/10.0)) if has(39) else 0)
	run.score+=(100+arena.style+run.risk*75+int(boss)*200+arena.hp*4)*(run.rank+1)
	meta.best=maxi(run.score,meta.best)
	if run.room==18:
		meta.wins+=1
		meta.ceiling=mini(8,maxi(meta.ceiling,run.rank+1))
		meta.points+=3
		page="win"
		note=Ui.Lang.text("全册 18 房    /    得分 %d    /    最高开放难度 %d")%[run.score,meta.ceiling]
		run={}
	else:
		run.phase="reward"
		page="reward"
		note="今日首房  +2 技能点" if bonus else ("首领印章已收录" if boss else "")
	if first:note+="    新信 +1 点"
	save()

func tick(dt:float) -> void:
	if page!="fight":return
	debt+=minf(dt,0.12)
	while debt>=1.0/120.0:
		debt-=1.0/120.0
		var actions:=held.values()
		arena.step(1.0/120.0,actions,keys)
		keys.clear()
		if arena.hp<=0 or arena.finished:
			settle(arena.hp>0)
			return
