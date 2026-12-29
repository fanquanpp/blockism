"""Local Godot workbench and regression runner. Run from any directory."""
import argparse
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import time

from device_templates import ROOT, sync

if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8")

CHECKS = {
    "template_check": "TEMPLATES roles=6 devices=33 errors=0",
    "architecture_check": "ARCHITECTURE failures=0",
    "save_fault_check": "SAVE FAULTS PASS",
    "workbench": "WORKBENCH smoke=true",
    "seat_check": "SEATS errors=0",
    "wheel_check": "WHEEL errors=0",
    "team_check": "TEAM errors=0",
    "swing_check": "release=true landed=true",
    "geometry_check": "checks 0 failed",
    "interaction_check": "assertions, 0 failed",
    "actor_state_check": "checks, 0 failures",
    "checkpoint_check": "CHECKPOINT 0 failures",
    "wells_check": "WELLS 0 failures",
    "city_check": "assertions, 0 failed",
    "session_check": "SESSION 1000 transitions, 6 pooled actors",
    "session_mix": "MIX 1000 PASS",
    "chapter_check": "CHAPTER errors=0",
    "chapter_traverse": "CHAPTER TRAVERSE errors=0",
    "backtrack_check": "BACKTRACK 107 seams, 0 failures",
    "relay_check": "RELAY 0 failed",
    "traverse": "ROUTE 108 strips, 0 failed, 0 forced restarts",
}
UI = {"page_audit":"AUDIT 2 ", "gamepad_check":"GAMEPAD errors=0",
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
    if not realtime and target.startswith("tests/"):
        cmd.extend(["--fixed-fps","60"])
    if graphical and not interactive:
        cmd.extend(["--resolution","1280x720"])
    cmd.extend(["--script","res://"+target,"--",*args])
    result = subprocess.run(cmd,cwd=ROOT,timeout=None if interactive else 1200,
                            stdout=None if interactive else subprocess.DEVNULL,
                            creationflags=0 if interactive else getattr(subprocess,"CREATE_NO_WINDOW",0))
    output = log.read_text("utf8",errors="replace") if log.exists() else ""
    if result.returncode or not output.startswith("Godot Engine v4.8.") or marker not in output or BAD.search(output):
        raise ValueError(f"{name} failed or did not finish. See {log}")
    print(f"PASS {name}",flush=True)
    return output


def network():
    LOGS.mkdir(parents=True,exist_ok=True)
    for mode, marker in (("team","TEAM errors=0"),("lan","failures 0")):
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
    run("template_check","tests/template_check.gd",CHECKS["template_check"])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command",required=True)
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
    opts = parser.parse_args()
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
        names = [*CHECKS,*UI] if opts.all else (opts.checks or list(CHECKS)[:8])
        if any(n in UI for n in names):
            (ROOT/".shots").mkdir(exist_ok=True)
        print(LOGS,flush=True)
        for name in names:
            if name=="template_check": continue
            if name not in CHECKS and name not in UI: parser.error("Unknown test "+name)
            if name=="workbench":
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
