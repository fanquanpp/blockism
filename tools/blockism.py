"""Local Godot workbench and regression runner. Run from any directory."""
import argparse
import html
import production
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import time
import tempfile
import zipfile

from device_templates import ROOT, sync

if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8")

CHECKS = {
    "template_check": "TEMPLATES roles=6 devices=33 errors=0",
    "production_check": "PRODUCTION errors=0",
    "architecture_check": "ARCHITECTURE failures=0",
    "library_storage_check": "LIBRARY bytes ",
    "save_fault_check": "SAVE FAULTS PASS",
    "workbench": "WORKBENCH smoke=true",
    "rehearsal_check": "REHEARSAL keys=true",
    "seat_check": "SEATS errors=0",
    "wheel_check": "WHEEL errors=0",
    "print_memory_check": "PRINT MEMORY failures=0",
    "folio_controls_check": "FOLIO CONTROLS failures=0",
    "touch_check": "TOUCH errors=0",
    "duet_check": "DUET pairs=15 errors=0",
    "crease_check": "CREASES 36 errors=0",
    "return_check": "RETURNS errors=0",
    "team_check": "TEAM errors=0",
    "swing_check": "release=true landed=true",
    "transition_check": "latest checkpoint on disk: true",
    "folds_check": "FOLDS 0 failures",
    "geometry_check": "checks 0 failed",
    "interaction_check": "assertions, 0 failed",
    "actor_state_check": "checks, 0 failures",
    "checkpoint_check": "CHECKPOINT 0 failures",
    "wells_check": "WELLS 0 failures",
    "city_check": "assertions, 0 failed",
    "session_check": "SESSION 1000 transitions, 6 pooled actors",
    "session_mix": "MIX 1000 PASS",
    "chapter_check": "CHAPTER errors=0",
    "echo_links_check": "ECHO LINKS errors=0",
    "resonance_check": "RESONANCE errors=0",
    "workshop_check": "WORKSHOP errors 0",
    "chapter_traverse": "CHAPTER TRAVERSE errors=0",
    "backtrack_check": "BACKTRACK 107 seams, 0 failures",
    "relay_check": "RELAY 0 failed",
    "traverse": "ROUTE 108 strips, 0 failed, 0 forced restarts",
}
UI = {"print_gallery_check":"PRINT GALLERY 489","workshop_layout_check":"WORKSHOP LAYOUT 57","page_light_check":"594 frames, 0 failures","archive_check":"ARCHIVE pages=","dialogue_layout":"DIALOGUE errors=0","scan_check":"SCAN 0 failures","page_audit":"AUDIT 2 ", "gamepad_check":"GAMEPAD errors=0",
      "layout_check":"LAYOUT errors=0","locale_check":"LOCALE 0 failures",
      "sky_clock_check":"SKY 14 states errors=0","guide_check":"assertions, 0 failures"}
LOGS = ROOT/"build"/"workbench"/f"{time.strftime('%Y%m%d-%H%M%S')}-{os.getpid()}"
BAD = re.compile(r"^(?:SCRIPT ERROR:|ERROR:|FAIL |CLIP |MIX (?!1000 PASS))",re.M)
ROLES = re.findall(r"characters/([a-z]+)\.tres",(ROOT/"scripts/data/geometries.gd").read_text("utf8"))
ROOMS = {r["id"]:r for r in json.loads((ROOT/"data/room_index.json").read_text("utf8")).values()}


def engine():
    exe = os.getenv("GODOT") or shutil.which("godot4") or shutil.which("godot")
    if not exe:
        exe = r"C:\Atian\STEAM\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe"
    if not Path(exe).is_file():
        raise ValueError("Set GODOT to the Godot 4.8 executable")
    return exe


def run(name, target, marker, args=(), graphical=False, interactive=False, realtime=False):
    LOGS.mkdir(parents=True,exist_ok=True)
    log = LOGS/(name+".log")
    cmd = [engine(),"--path",str(ROOT),"--log-file",str(log)]
    if not graphical:
        cmd.append("--headless")
    if not realtime and (target.startswith("tests/") or (name in ("rehearse","storyboard") and not interactive)):
        cmd.extend(["--fixed-fps","60"])
    if graphical and not interactive:
        cmd.extend(["--resolution","1280x720"])
    cmd.extend(["--script","res://"+target,"--",*args])
    started = time.monotonic()
    result = subprocess.run(cmd,cwd=ROOT,timeout=None if interactive else 1200,
                            stdout=None if interactive else subprocess.DEVNULL,
                            creationflags=0 if interactive else getattr(subprocess,"CREATE_NO_WINDOW",0))
    output = log.read_text("utf8",errors="replace") if log.exists() else ""
    passed = not result.returncode and output.startswith("Godot Engine v4.8.") and marker in output and not BAD.search(output)
    with (LOGS/"results.jsonl").open("a",encoding="utf8") as stream:
        print(json.dumps(dict(check=name,passed=passed,exit=result.returncode,log=log.name,seconds=round(time.monotonic()-started,3))),file=stream)
    if not passed:
        raise ValueError(f"{name} failed or did not finish. See {log}")
    print(f"PASS {name}",flush=True)
    return output


def network():
    LOGS.mkdir(parents=True,exist_ok=True)
    for mode, marker in (("team","TEAM errors=0"),("duet_lan","ALBUM errors=0"),("lan","failures 0")):
        host_log = LOGS/f"{mode}-host.log"
        script = f"res://tests/{mode}_check.gd"
        flags = getattr(subprocess,"CREATE_NO_WINDOW",0)
        host = subprocess.Popen([engine(),"--path",str(ROOT),"--log-file",str(host_log),
                                 "--headless","--script",script,"--","host"],cwd=ROOT,
                                stdout=subprocess.DEVNULL,creationflags=flags)
        try:
            time.sleep(0.85)
            if host.poll() is not None:
                raise ValueError(f"Host failed. See {host_log}")
            run(mode+"-guest",script[6:],marker,["guest"],realtime=True)
            status = host.wait(timeout=45)
            output = host_log.read_text("utf8",errors="replace")
            if status or BAD.search(output) or marker not in output:
                raise ValueError(f"Host failed. See {host_log}")
            print(f"PASS {mode}-host")
        finally:
            if host.poll() is None:
                host.terminate()
                host.wait(timeout=10)


def validate():
    subprocess.run([sys.executable,"tools/check_architecture.py"],cwd=ROOT,check=True)
    if not (ROOT/".godot/global_script_class_cache.cfg").exists():
        subprocess.run([engine(),"--path",str(ROOT),"--headless","--import"],check=True,timeout=300)
    subprocess.run([sys.executable,"tests/test_device_templates.py"],cwd=ROOT,check=True)
    subprocess.run([sys.executable,"tests/test_production.py"],cwd=ROOT,check=True)
    subprocess.run([sys.executable,"tests/test_rule_id.py"],cwd=ROOT,check=True)
    run("template_check","tests/template_check.gd",CHECKS["template_check"])


def storyboard(cues, every_line):
    validate()
    shots = []
    cards = []
    for cue in cues:
        for line in range(cue["start"]+1,cue["end"]+1):
            title = html.escape(f'{cue["page"]} / {cue["trigger"]} · {line}   {cue["plate"]}   ×{cue["pace"]}')
            cards.append(f"<section><h2>{title}</h2>")
            for language,lang in enumerate(("中文","English","日本語")):
                name = f"{len(shots):03d}.jpg"
                shots.append(dict(street=cue["street"],language=language,line=line))
                cards.append(f'<a href="{name}"><img loading="lazy" src="{name}" alt="{lang}">{lang}</a>')
            cards.append("</section>")
            if not every_line: break
    (LOGS/"shots.json").write_text(json.dumps(shots),"utf8")
    run("storyboard","tools/workbench.gd",f"STORYBOARD {len(shots)}",
        [shots[0]["street"],"-","--storyboard",LOGS.name],graphical=True)
    report = LOGS/"index.html"
    report.write_text("""<!doctype html><html lang="zh"><meta charset="utf-8"><title>纸城 · 排练</title>
<style>body{background:#1e222c;color:#f6edda;font:16px system-ui;margin:3vw}
section{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,340px),1fr));gap:1rem;margin-bottom:3rem}
img{width:100%;display:block;margin-bottom:8px}a{color:#8ee1ce}h2{grid-column:1/-1;font:18px monospace}
h1{border-left:8px solid #ce3927;padding-left:1rem}</style><h1>纸城 · 三语排练</h1>"""+"".join(cards)+"</html>","utf8")
    print(report)


def check_packs():
    """Inspect real exported archives without signing or installing a build."""
    validate()
    required = {"data/ink_voice.json","data/paper_evidence.json","data/paper_trail.json","data/paper_tales.json","data/environment.json","data/side_tasks.json","data/story_events.json",
                "data/story_rooms.json","data/rule_id.json","scripts/journey/chapter_one.json"}
    print(LOGS,flush=True)
    for preset in ("Windows Desktop","Android"):
        log = LOGS/(preset.split()[0]+"-pack.log")
        with tempfile.TemporaryDirectory(dir=LOGS) as tmp:
            archive = Path(tmp)/"game.zip"
            result = subprocess.run([engine(),"--headless","--path",str(ROOT),"--log-file",str(log),
                                     "--export-pack",preset,str(archive)],cwd=ROOT,timeout=300,
                                    stdout=subprocess.DEVNULL,creationflags=getattr(subprocess,"CREATE_NO_WINDOW",0))
            output = log.read_text("utf8",errors="replace") if log.exists() else ""
            if result.returncode or BAD.search(output) or not archive.is_file():
                raise ValueError(f"{preset} export failed. See {log}")
            with zipfile.ZipFile(archive) as pack:
                files = set(pack.namelist())
                leaked = [n for n in files if n.startswith(("tools/","tests/","docs/","build/"))]
                missing = required-files
                if leaked or missing:
                    raise ValueError(f"{preset} unexpected {leaked[:6]}, missing {sorted(missing)}")
                for name in required:
                    if json.loads(pack.read(name))!=production.read(ROOT/name):
                        raise ValueError(f"{preset} stale {name}")
                print(f"PASS {preset} {len(files)} entries, {len(required)} content files verified",flush=True)
                (LOGS/(preset.split()[0]+"-files.json")).write_text(json.dumps(sorted(files),indent=2),"utf8")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command",required=True)
    commands.add_parser("pack-check",help="Audit Windows and Android exported data and tool exclusions")
    commands.add_parser("validate",help="Verify graph, dependencies, fingerprint and resources")
    commands.add_parser("network",help="Test real-time loopback co-op and race in paired processes")
    commands.add_parser("sync",help="Compile device traits and refresh LAN fingerprint")
    tests = commands.add_parser("test")
    tests.add_argument("--all",action="store_true",help="Run the full listed suite including graphics")
    tests.add_argument("checks",choices=None,nargs="*",help="Available: "+", ".join([*CHECKS,*UI]))
    for action in ("gm","profile","find","preview"):
        sub = commands.add_parser(action)
        sub.add_argument("--character",choices=ROLES)
        sub.add_argument("--device")
        if action!="find":
            sub.add_argument("--street")
    commands.add_parser("studio",help="Open the desktop task, cue and environment inspector")
    catalog = commands.add_parser("catalog",help="Export validated objectives, cue sheet and behaviour parameters")
    catalog.add_argument("--page")
    edit = commands.add_parser("edit",help="Validate and atomically edit page/trigger, page/quest, goal/id or env/kind")
    edit.add_argument("target")
    edit.add_argument("fields",nargs="+",help="field=value or field=JSON")
    board = commands.add_parser("storyboard",help="Capture three languages in one engine run and build an offline review sheet")
    board.add_argument("--page")
    board.add_argument("--every-line",action="store_true")
    play = commands.add_parser("rehearse",help="Rehearse a page starting at a one-based line number")
    play.add_argument("page")
    play.add_argument("--line",type=int,default=1)
    play.add_argument("--language",choices=["zh","en","ja"],default="zh")
    play.add_argument("--capture",action="store_true")
    pipeline = commands.add_parser("production",help="Run story, save, gameplay and visual checks and export a report")
    pipeline.add_argument("--headless",action="store_true",help="Omit desktop forms and rendering checks on CI")
    opts = parser.parse_args()
    if opts.command=="pack-check":
        check_packs()
        return
    if opts.command=="studio":
        import studio
        studio.main()
        return
    if opts.command=="edit":
        changes = {}
        for field in opts.fields:
            key,sep,value = field.partition("=")
            if not sep or key in changes: parser.error("Expected unique field=value")
            try: changes[key] = json.loads(value)
            except json.JSONDecodeError: changes[key] = value
        production.edit(opts.target,changes)
        opts.command = "sync"
    if opts.command in ("catalog","rehearse","production","storyboard"):
        cues,env = production.load()
        if getattr(opts,"page",None):
            cues = [c for c in cues if c["page"]==opts.page]
            if not cues: parser.error("Unknown page")
        if opts.command=="storyboard":
            storyboard(cues,opts.every_line)
            return
        if opts.command=="catalog":
            print(json.dumps(dict(cues=cues,environment=env,goals=production.read(production.SIDE)),ensure_ascii=False,indent=2))
            return
        if opts.command=="production":
            if not opts.headless:
                subprocess.run([sys.executable,"tests/studio_check.py"],cwd=ROOT,check=True,timeout=45)
            opts.command = "test"
            opts.all = False
            opts.checks = ["production_check","rehearsal_check","chapter_check","chapter_traverse","interaction_check",
                           "save_fault_check","checkpoint_check"]
            if not opts.headless:
                opts.checks.extend(["dialogue_layout","scan_check","archive_check","locale_check"])
            LOGS.mkdir(parents=True,exist_ok=True)
            (LOGS/"catalog.json").write_text(json.dumps(dict(cues=cues,environment=env,goals=production.read(production.SIDE)),ensure_ascii=False,indent=2),"utf8")
        else:
            if not 1<=opts.line<=cues[-1]["end"]: parser.error("Line outside page")
            validate()
            args = [cues[0]["street"],"-","--rehearse",str(opts.line),str(["zh","en","ja"].index(opts.language))]
            if opts.capture: args.append("--capture")
            output = run("rehearse","tools/workbench.gd","CAPTURE " if opts.capture else "CUE ",args,True,not opts.capture)
            if opts.capture: print(ROOT/output.split("CAPTURE res://")[-1].splitlines()[0])
            return
    if opts.command=="network":
        validate()
        network()
        return
    if opts.command=="sync":
        sync(write=True)
        subprocess.run([sys.executable,"tools/rule_id.py"],cwd=ROOT,check=True)
    if opts.command in ("sync","validate","test"):
        if opts.command=="test" and opts.all and opts.checks: parser.error("Use --all or individual checks")
        validate()
        if opts.command!="test": return
        names = [*CHECKS,*UI] if opts.all else (opts.checks or list(CHECKS)[:10])
        manifest = dict(checks=names,network=opts.all,rule=production.read(ROOT/"data/rule_id.json"),
                        engine=(LOGS/"template_check.log").read_text("utf8").splitlines()[0])
        (LOGS/"run.json").write_text(json.dumps(manifest,indent=2),"utf8")
        if any(n in UI for n in names):
            (ROOT/".shots").mkdir(exist_ok=True)
        print(LOGS,flush=True)
        for name in names:
            if name=="template_check": continue
            if name not in CHECKS and name not in UI: parser.error("Unknown test "+name)
            if name=="rehearsal_check":
                finale = next(p for p in production.read(ROOT/"data/story_rooms.json") if p["event"]=="connection")
                run(name,"tools/workbench.gd",CHECKS[name],[finale["entry"],"-","--rehearse","1","0","--check-keys"])
            elif name=="workbench":
                run(name,"tools/workbench.gd",CHECKS[name],["ch01.s01","dash","--smoke"])
            else:
                run(name,"tests/"+name+".gd",(CHECKS|UI)[name],graphical=name in UI)
        if opts.all: network()
        return
    if opts.command!="find" and not (ROOT/".godot/global_script_class_cache.cfg").exists():
        validate()
    role = ROLES.index(opts.character) if opts.character else None
    matches = [r for r in ROOMS.values() if (role is None or role in r["cast"]) and
               (not opts.device or opts.device in r["kinds"])]
    matches.sort(key=lambda r:r["x"])
    if opts.command=="find":
        if not matches: parser.error("No matching street")
        for r in matches:
            print(r["id"],r["landmark"],",".join(ROLES[i] for i in r["cast"]),",".join(r["kinds"]))
        return
    if opts.street: matches = [r for r in matches if r["id"]==opts.street]
    if not matches: parser.error("No such street or character/device unavailable")
    args = [matches[0]["id"],opts.character or "-"]
    if opts.command=="preview":
        run("preview","tools/workbench.gd","CAPTURE res://",[*args,"--capture"],True)
        print(LOGS.parent/(args[0]+".png"))
        return
    profile = opts.command=="profile"
    if profile: args.extend(["--profile","--frame-stats"])
    log = run(opts.command,"tools/workbench.gd","WORKBENCH {",args,True,not profile)
    if profile:
        samples = [json.loads(line[9:]) for line in log.splitlines() if line.startswith("BLOCKISM {")]
        if len(samples)<3: raise ValueError("Need three full 300-frame windows")
        print(json.dumps(samples,indent=2))


if __name__=="__main__":
    try:
        main()
    except (ValueError,OSError,subprocess.SubprocessError) as error:
        sys.exit(str(error))
