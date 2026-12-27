"""Pack the project's supplied masters and generated ambience without overwriting sources."""
from pathlib import Path
import subprocess

root = Path(__file__).resolve().parents[1]
out = root / "assets/audio"
masters = root / "art_source/sound_masters"

for directory, quality in (("music", "5"), ("paper", "2")):
    for file in sorted((masters / directory).glob("*.wav")):
        if directory == "paper" and not file.name.startswith("air"):
            continue
        dest = out / directory / (file.stem + ".ogg")
        subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", str(file),
                        "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", quality, str(dest)], check=True)
        print(dest.relative_to(root), dest.stat().st_size)
