extends RefCounted
const Records = preload("res://scripts/journey/workshop_records.gd")
const TABS := ["prev","volume","dates","pins","next"]
const INTRO := ["cut","reverse","thread"]
var page := 0
var mode := 0
var offset := 0
var entries := {}
var last_key := ""
var labels := {}
var pages := 7
var pins := []
var today := 0

func navigate(action:String) -> void:
	var delta:=1 if action=="next" else -1
	match action:
		"volume":
			mode=0
			page=[1,3,3,5,5,0,0][page]
		"dates":
			mode=2 if mode==1 else 1
			offset=0
		"pins":
			mode=0 if mode==3 else 3
			offset=0
		_:
			if mode==0: page=posmod(page+delta,7)
			else: offset=posmod(offset+delta,pages)

func options() -> Array:
	return entries.keys()+(["volume_0","volume_1","volume_2"] if mode==0 and page==0 else [])+TABS

func period(day:int,weekly:bool) -> int:
	return floori((day+3)/7.0) if weekly else day

func pick(day:int,weekly:bool) -> int:
	var t:=period(day,weekly)
	return 24+posmod(t*7,12) if weekly else posmod(t*13,36)

func refresh(cfg:ConfigFile,rows:Array) -> void:
	entries.clear()
	labels.clear()
	today=floori(Time.get_unix_time_from_system()/86400.0)
	if mode==0:
		pages=7
		if page==0:
			for key in INTRO: entries[key]=key
		else:
			for i in 6:
				var key:String=rows[(page-1)*6+i].id
				entries[key]=key
	elif mode==3:
		pins.clear()
		for key in INTRO:
			if cfg.get_value("workshop",key+".pin",0)==1: pins.append(key)
		for row in rows:
			if cfg.get_value("workshop",row.id+".pin",0)==1: pins.append(row.id)
		pages=maxi(1,ceili(pins.size()/6.0))
		offset=mini(offset,pages-1)
		for key in pins.slice(offset*6,offset*6+6): entries[key]=key
	else:
		var weekly:=mode==2
		pages=4 if weekly else 5
		for i in 6:
			var ago:=offset*6+i
			var day:=today-ago*(7 if weekly else 1)
			var code:=period(day,weekly)
			var key:=("week" if weekly else "day")+str(code)
			entries[key]=rows[pick(day,weekly)].id
			var stamp:=Time.get_date_string_from_unix_time((code*7-3 if weekly else day)*86400)
			labels[key]=stamp.substr(5)+"  /  "+("W" if weekly else "D")

func score_key(row:Dictionary,period_key:String) -> String:
	return "fold_"+period_key+"_"+Records.prefix(row)+"best"

func record(cfg:ConfigFile,row:Dictionary,steps:int,gold:bool) -> void:
	if mode not in [1,2] or entries.get(last_key)!=row.id: return
	# Only the previous 30 days and 24 weeks are offered. Keep page bests and pins.
	var day := floori(Time.get_unix_time_from_system()/86400.0)
	if cfg.has_section("workshop"):
		for k in cfg.get_section_keys("workshop"):
			if not (k.begins_with("fold_day") or k.begins_with("fold_week")): continue
			var weekly := k.begins_with("fold_week")
			var stamp := k.substr(9 if weekly else 8).get_slice("_",0)
			if not stamp.is_valid_int() or stamp.to_int()<=period(day,weekly)-(24 if weekly else 30):
				cfg.erase_section_key("workshop",k)
	var key:=score_key(row,last_key)
	var prior:=Records.value(cfg,key)
	if not prior is int or prior<=0 or steps<prior: cfg.set_value("workshop",key,steps)
	if gold: cfg.set_value("workshop",key+"_gold",1)
