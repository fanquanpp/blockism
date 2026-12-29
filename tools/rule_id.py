"""Regenerate the LAN compatibility stamp from canonical gameplay files."""
from pathlib import Path
from hashlib import sha256
import json
import sys

root = Path(__file__).resolve().parents[1]
digest = sha256()
for pattern in ("scenes/world/**/*.tscn","scripts/entities/**/*.gd","scripts/world/*.gd",
                "scripts/core/physics_pipeline.gd","scripts/data/*.gd","scripts/journey/duet.gd",
                "scripts/journey/expedition.gd","scripts/journey/run_effects.gd",
                "data/**/*.tres","data/devices.json","data/room_index.json","data/story_rooms.json","data/story_events.json","data/environment.json","scripts/journey/quest_log.gd","scripts/journey/first_chapter.gd","data/duet_rooms.json","scripts/journey/lan_protocol.gd","scripts/journey/team_link.gd","scripts/journey/race_link.gd"):
    for p in sorted(root.glob(pattern)):
        digest.update(p.relative_to(root).as_posix().encode()+b"\\0")
        digest.update(p.read_text("utf-8").encode()+b"\\0")
stamp = json.dumps({"id": int(digest.hexdigest()[:8],16)})+"\n"
target = root/"data/rule_id.json"
if "--check" in sys.argv:
    if target.read_text()!=stamp:
        sys.exit("Stale LAN fingerprint. Run python tools/rule_id.py")
else:
    target.write_text(stamp)
