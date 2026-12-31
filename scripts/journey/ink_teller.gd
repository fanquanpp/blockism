extends RefCounted
## Data-only text updates. Never mount remote packs or resolve paths from the response.
const BOOK=preload("res://data/ink_voice.json")
const URL="https://raw.githubusercontent.com/fanquanpp/blockism/main/data/ink_voice.json"
const CACHE="user://ink_voice_v1.json"
const LIMIT=32768
var lines:Dictionary=BOOK.data
var status:="检查更新"
var busy:=false

func _init() -> void:
	if FileAccess.file_exists(CACHE):
		var file:=FileAccess.open(CACHE,FileAccess.READ)
		if file and file.get_length()<=LIMIT:
			var update:=decode(file.get_buffer(file.get_length()))
			if update and update.revision>lines.revision:lines=update

func decode(body:PackedByteArray) -> Dictionary:
	if body.size()>LIMIT:return {}
	var parser:=JSON.new()
	if parser.parse(body.get_string_from_utf8())!=OK:return {}
	var obj=parser.data
	if not obj is Dictionary or obj.size()!=BOOK.data.size() or obj.get("schema")!=1:return {}
	var rev=obj.get("revision")
	if not rev is float or not is_finite(rev) or rev!=floor(rev) or rev<1 or rev>999999:return {}
	for key in ["trail","rooms","letters","role","react","return"]:
		var pages=obj.get(key)
		if not pages is Array or pages.size()!=BOOK.data[key].size():return {}
		for text in pages:
			if not text is String or text.strip_edges().is_empty() or text.length()>36:return {}
			for c in text:
				var cp:int=c.unicode_at(0)
				if not preload("res://data/ui/body.tres").has_char(cp):return {}
				if not (cp>=0x4e00 and cp<=0x9fff or c in "，。？！、……《》“”· "):return {}
	return obj

func check(ui) -> void:
	if busy:return
	var req:=HTTPRequest.new()
	req.timeout=9
	req.body_size_limit=LIMIT
	req.max_redirects=0
	ui.add_child(req)
	busy=true
	status="正在检查"
	req.request_completed.connect(done.bind(ui,req),CONNECT_ONE_SHOT)
	if req.request(URL)!=OK:
		busy=false
		status="连接失败"
		req.queue_free()
	ui.queue_redraw()

func done(result:int,code:int,_headers:PackedStringArray,body:PackedByteArray,ui,req) -> void:
	req.queue_free()
	busy=false
	status="连接失败"
	if result==HTTPRequest.RESULT_SUCCESS and code==200:
		var update:=decode(body)
		status="文本不兼容"
		if update:
			status="已是最新"
			if update.revision>lines.revision:
				var file:=FileAccess.open(CACHE+".tmp",FileAccess.WRITE)
				status="保存失败"
				if file and file.store_buffer(body):
					file.close()
					if DirAccess.rename_absolute(ProjectSettings.globalize_path(CACHE+".tmp"),ProjectSettings.globalize_path(CACHE))==OK:
						lines=update
						status="旁白已更新"
	ui.queue_redraw()