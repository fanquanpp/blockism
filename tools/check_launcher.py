"""Compare Android launcher layers to the Godot sources. Requires Pillow."""
import argparse
from io import BytesIO
from pathlib import Path
from zipfile import ZipFile

from PIL import Image, ImageChops, ImageStat
from prepare_android import launcher_manifest

ROOT = Path(__file__).resolve().parents[1]
DENSITIES = {"": 4, "-mdpi-v4": 1, "-hdpi-v4": 1.5, "-xhdpi-v4": 2,
             "-xxhdpi-v4": 3, "-xxxhdpi-v4": 4}
LAYERS = {"icon": ("192", 48), "icon_background": ("bg_432", 108),
          "icon_foreground": ("fg_432", 108), "icon_monochrome": ("mono_432", 108)}


def audit(path):
    with ZipFile(path) as apk:
        if len(apk.namelist()) != len(set(apk.namelist())):
            raise ValueError("Duplicate APK entries")
        manifest = apk.read("AndroidManifest.xml")
        if launcher_manifest(manifest) != manifest:
            raise ValueError("Missing launcher alias icon")
        base = "res/mipmap-anydpi-v26/"
        if apk.read(base + "icon.xml") != apk.read(base + "themed_icon.xml"):
            raise ValueError("Different themed icon definition")
        for layer, (name, units) in LAYERS.items():
            ref = Image.open(ROOT / f"assets/brand/icon_{name}.png").convert("RGBA").convert("RGBa")
            for suffix, factor in DENSITIES.items():
                entry = f"res/mipmap{suffix}/{layer}.webp"
                actual = Image.open(BytesIO(apk.read(entry))).convert("RGBA").convert("RGBa")
                if actual.size != (int(units * factor),) * 2:
                    raise ValueError("Unexpected size for " + entry)
                target = ref.resize(actual.size, Image.Resampling.LANCZOS)
                # Compare premultiplied channels. Invisible WebP texels may carry
                # arbitrary RGB values and should not affect the comparison.
                diff = ImageStat.Stat(ImageChops.difference(actual, target))
                if max(diff.mean) > 6:
                    raise ValueError("Stale icon layer " + entry)
        print(path.name, "24 launcher layers and aliases OK")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("apk", type=Path, nargs="+")
    for file in parser.parse_args().apk:
        audit(file)
