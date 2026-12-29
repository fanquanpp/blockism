"""Validated production data. No scene geometry is written by these commands."""
from pathlib import Path
import json
import os
import tempfile

ROOT = Path(__file__).resolve().parents[1]
EVENTS = ROOT / "data/story_events.json"
ENV = ROOT / "data/environment.json"
SIDE = ROOT / "data/side_tasks.json"
PLATES = "auto roof letter seed shoot bloom sea mill fold ticket trace fibres city ring layers".split()
LIMITS = {
    "eye": {"lock": (.1,10), "decay": (.1,20), "slow_gain": (.05,1), "beats": (1,12)},
    "veil": {"exit_margin": (0,1), "fade": (.05,2)},
    "timed": {"on": (.05,.99), "slow_on": (.05,.99), "stagger": (0,10)},
    "bellows": {"recharge": (0,20), "height": (.5,20)},
    "catch": {"first": (0,20), "next": (0,20), "fall": (.1,20), "rest": (0,20)}
}


def require(condition, path):
    if not condition:
        raise ValueError("Invalid production data at " + path)


def unique(pairs):
    result = {}
    for k,v in pairs:
        require(k not in result, "duplicate key "+k)
        result[k] = v
    return result


def read(path):
    return json.loads(path.read_text("utf8"),object_pairs_hook=unique)


def triggers(handler):
    middle = {"fold":["fold"], "layers":["step1","step2","step3"],
              "connection":["step1","step2","step3"]}
    return ["enter",*middle.get(handler,[]),"clear"]


def localized(value):
    return isinstance(value,list) and len(value)==3 and all(
        isinstance(v,str) and 0<len(v.strip())<=36 and v.isprintable() for v in value)


def validate(events,env,side=None):
    require(isinstance(events,dict) and isinstance(env,dict),"events and environment objects")
    pages = read(ROOT/"data/story_rooms.json")
    if side is None: side = read(SIDE)
    goals = {"marks":sum("mark" in r["kinds"] for r in read(ROOT/"data/room_index.json").values()),
             "folds":6,"pages":len(pages)}
    require(isinstance(side,dict) and side,"journey tasks")
    for key,task in side.items():
        require(isinstance(task,dict) and set(task)=={"source","goal","title","plate"} and localized(task["title"]),key+"/fields")
        require(isinstance(task["source"],str) and task["source"] in goals and type(task["goal"]) is int
                and 1<=task["goal"]<=goals[task["source"]],key+"/goal")
        require(task["plate"] in PLATES[1:],key+"/plate")
    script = read(ROOT/"scripts/journey/chapter_one.json")
    locales = read(ROOT/"data/ui/locales.json")
    require(set(events)=={p["id"] for p in pages},"pages")
    catalog = []
    for page in pages:
        key = page["id"]
        rule = events[key]
        handler = page["event"]
        require(isinstance(rule,dict) and handler==rule.get("handler"),key)
        require(isinstance(rule.get("quest"),dict) and isinstance(rule.get("cues"),dict),key+"/definitions")
        require(type(rule.get("exit_x")) in (int,float) and 0<rule["exit_x"]<=20,key+"/exit")
        if handler=="connection":
            seat = rule.get("seat")
            require(isinstance(seat,list) and len(seat)==3 and all(type(x) in (float,int) for x in seat)
                    and 0<=seat[0]<seat[1]<rule["exit_x"] and 0<=seat[2]<=10,key+"/seat")
        if handler=="fold":
            require(type(rule.get("fold_x")) in (float,int) and 0<rule["fold_x"]<rule["exit_x"],key+"/fold")
        order = triggers(handler)
        task = rule["quest"]
        steps = order[1:-1] if "step1" in order else order[1:]
        require(task.get("steps")==steps and localized(task.get("title")),key+"/quest")
        optional = task.get("optional",{})
        require(isinstance(optional,dict) and set(optional)==({"seat"} if handler=="connection" else set())
                and all(localized(v) for v in optional.values()),key+"/optional")
        lines = script[page["dialogue"]]["lines"]
        require(isinstance(lines,list) and bool(lines) and all(isinstance(x,str) and len(x)>2 and x[0] in "红黄蓝紫白橙灰"
                    and x[1]=="：" for x in lines),key+"/speaker")
        for text in [page["hint"],*(line[2:].removeprefix("“").removesuffix("”") for line in lines)]:
            translated = locales.get(text)
            require(isinstance(translated,list) and len(translated)==2 and
                    all(isinstance(t,str) and t.strip() for t in translated),key+"/translations/"+text)
        require(set(rule["cues"])==set(order),key+"/triggers")
        previous = 0
        for name in order:
            cue = rule["cues"][name]
            path = key+"/"+name
            require(isinstance(cue,dict) and set(cue)=={"end","plate","pace","motion"},path)
            end = cue["end"]
            require(type(end) is int and previous<=end<=len(lines),path+"/end")
            require(cue["plate"] in PLATES and cue["motion"] in ("lift","unfold","still"),path+"/art")
            require(type(cue["pace"]) in (int,float) and .7<=cue["pace"]<=2,path+"/pace")
            catalog.append(dict(page=key,street=page["entry"],trigger=name,task=task,
                                start=previous,lines=lines[previous:end],**cue))
            previous = end
        require(previous==len(lines),key+"/missing lines")
    require(env.keys()==LIMITS.keys(),"environment")
    for kind,params in LIMITS.items():
        require(isinstance(env[kind],dict) and env[kind].keys()==params.keys(),kind)
        for k,(lo,hi) in params.items():
            v = env[kind][k]
            require(type(v) in (float,int) and lo<=v<=hi,kind+"/"+k)
    require(env["eye"]["beats"]==int(env["eye"]["beats"]),"eye/beats")
    require(env["timed"]["slow_on"]>=env["timed"]["on"],"timed/slow_on")
    return catalog


def load():
    events,env = read(EVENTS),read(ENV)
    return validate(events,env),env


def edit(target,changes):
    events,env,side = read(EVENTS),read(ENV),read(SIDE)
    validate(events,env,side)
    parts = target.split("/")
    require(len(parts)==2,target)
    key,name = parts
    if key=="goal" and name in side:
        path,data,record = SIDE,side,side[name]
    elif key=="env" and name in env:
        path,data,record = ENV,env,env[name]
    else:
        require(key in events,target)
        path,data = EVENTS,events
        if name=="quest":
            record = events[key]["quest"]
            require(set(changes)<={"title","optional"},target)
        else:
            require(name in events[key]["cues"],target)
            record = events[key]["cues"][name]
    require(bool(changes) and set(changes)<=record.keys(),target)
    record.update(changes)
    validate(events,env,side)
    with tempfile.NamedTemporaryFile(dir=path.parent,delete=False) as tmp:
        tmp.write((json.dumps(data,ensure_ascii=False,indent=2)+"\n").encode())
    try:
        os.replace(tmp.name,path)
    finally:
        Path(tmp.name).unlink(missing_ok=True)
