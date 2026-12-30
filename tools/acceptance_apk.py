"""Build disposable Android migration probes. Never deploy or sign a release."""
import argparse
import os
from pathlib import Path
import shutil
import subprocess

from blockism import ROOT, engine
from prepare_android import prepare

PACKAGE = "com.example.speedrouge.acceptance25"


def build(stage, out, sdk):
    old = stage == "legacy"
    source = ROOT / "build/0.99.20/src20" if old else ROOT
    dest = out / stage
    dest.mkdir(parents=True, exist_ok=True)
    for folder in ("assets", "art_source", "data", "scenes", "scripts", "shaders"):
        shutil.copytree(source / folder, dest / folder, dirs_exist_ok=True)
    for name in ("default_bus_layout.tres", "icon.png", "icon.png.import"):
        shutil.copy2(source / name, dest / name)
    project = (source / "project.godot").read_text("utf8")
    project = project.replace('config/name="几何构成"', 'config/name="Blockism Acceptance 25"')
    if stage == "unlocked":
        from local_unlock import stage_unlocked
        stage_unlocked(dest)
    elif stage != "preview":
        project += '\n[autoload]\nAcceptance="*res://probe.gd"\n'
    (dest / "project.godot").write_text(project, encoding="utf8")
    if stage not in ("preview", "unlocked"):
        shutil.copy2(ROOT / f"tests/android_{stage}.gd", dest / "probe.gd")
    preset = (source / "export_presets.cfg").read_text("utf8")
    preset = preset.replace('package/unique_name="com.example.speedrouge"', f'package/unique_name="{PACKAGE}"')
    preset = preset.replace('package/name="方块主义"', 'package/name="Blockism QA"')
    preset = preset.replace("package/signed=true", "package/signed=false")
    if f'package/unique_name="{PACKAGE}"' not in preset:
        raise RuntimeError("Unexpected Android application ID")
    (dest / "export_presets.cfg").write_text(preset, encoding="utf8")
    raw, aligned, apk = (out / f"{stage}{s}.apk" for s in ("-raw", "-aligned", ""))
    with (out / f"{stage}.log").open("w", encoding="utf8") as log:
        for args in (["--import"], ["--export-release", "Android", str(raw)]):
            subprocess.run([engine(), "--headless", "--path", str(dest), *args],
                           check=True, stdout=log, stderr=subprocess.STDOUT, timeout=360)
    key = Path.home() / ".android/debug.keystore"
    icons = out / f"{stage}-icons.apk"
    prepare(raw, icons)
    subprocess.run([sdk / "zipalign.exe", "-f", "-P", "16", "4", icons, aligned], check=True)
    java = Path(os.environ["JAVA_HOME"]) / "bin/java.exe"
    signer = [java, "-jar", sdk / "lib/apksigner.jar"]
    subprocess.run([*signer, "sign", "--ks", key, "--ks-pass", "pass:android",
                    "--ks-key-alias", "androiddebugkey", "--out", apk, aligned], check=True)
    subprocess.run([*signer, "verify", apk], check=True)
    manifest = subprocess.check_output([sdk / "aapt2.exe", "dump", "xmltree", apk, "--file", "AndroidManifest.xml"])
    line = next(row for row in manifest.splitlines() if b"A: package=" in row)
    if f'package="{PACKAGE}"'.encode() not in line:
        raise RuntimeError(line)
    print(line.decode(), apk)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    stages = ["legacy", "candidate", "touch", "preview"]
    if (ROOT / "tools/local_unlock.py").is_file() and (ROOT / "tests/unlocked_profile.gd").is_file():
        stages.append("unlocked")
    parser.add_argument("stage", choices=stages)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--build-tools", type=Path, required=True)
    args = parser.parse_args()
    out = args.out.resolve()
    if not out.is_relative_to(ROOT / "build") or out == ROOT / "build":
        parser.error("Provide a dedicated directory inside build/")
    build(args.stage, out, args.build_tools.resolve())
