"""Restore the themed launcher icon alias in a LOCAL UNSIGNED Android export.

Godot's APK template places the themed XML under icon.xml while leaving a
second alias in resources.arsc. Run before zipalign and apksigner. The export
is opened read-only. No manifest, DEX or executable is changed.
"""
import argparse
import shutil
from pathlib import Path
import zipfile

def prepare(source: Path, output: Path):
    if output.resolve() == source.resolve():
        raise ValueError("Choose a separate unsigned output")
    base = "res/mipmap-anydpi-v26/"
    icon = base + "icon.xml"
    alias = base + "themed_icon.xml"
    with zipfile.ZipFile(source) as z:
        names = z.namelist()
        if any(n.startswith("META-INF/") and n.upper().endswith((".RSA", ".DSA", ".EC", ".SF")) for n in names):
            raise ValueError("Export an unsigned package first")
        if icon not in names or "AndroidManifest.xml" not in names:
            raise ValueError("Unexpected Android template layout")
        shutil.copyfile(source, output)
        if alias not in names:
            with zipfile.ZipFile(output, "a") as out:
                out.writestr(alias, z.read(icon))

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("apk", type=Path)
    parser.add_argument("unsigned", type=Path)
    args = parser.parse_args()
    prepare(args.apk, args.unsigned)
