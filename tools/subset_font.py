"""Rebuild the bundled OFL font from a local Noto Sans SC or JP variable font."""
import json
from argparse import ArgumentParser
from pathlib import Path

from fontTools import subset
from fontTools.ttLib import TTFont

from font_coverage_check import FONT, KNOWN_MISSING, corpus_chars


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("--jp", action="store_true", help="Rebuild the Japanese subset")
    args = parser.parse_args()
    font = TTFont(args.source)
    family = "Noto Sans JP" if args.jp else "Noto Sans SC"
    if family not in font["name"].getDebugName(1) or "fvar" not in font:
        raise SystemExit(f"Expected {family} variable font")
    path = Path(FONT)
    if args.jp:
        path = path.with_name("NotoSansJP-VF.ttf")
        table = path.parents[2] / "data/ui/locales.json"
        strings = json.loads(table.read_text(encoding="utf-8"))
        required = set("日本語English" + "".join(a + b for a, b in strings.values()))
        required -= {"\n", "\r", "\t"}
    else:
        required = corpus_chars(include_locales=False)
    missing = sorted(c for c in required - KNOWN_MISSING if ord(c) not in font.getBestCmap())
    if missing:
        raise SystemExit("Missing characters in source " + "".join(missing))
    options = subset.Options()
    options.name_IDs += [13, 14]
    options.layout_features = ["*"]
    job = subset.Subsetter(options=options)
    job.populate(text="".join(sorted(required)))
    job.subset(font)
    temp = path.with_suffix(".tmp")
    font.save(temp)
    with TTFont(temp) as result:
        cmap = result.getBestCmap()
        assert all(ord(c) in cmap for c in required - KNOWN_MISSING)
    temp.replace(path)
    print(f"{len(cmap)} code points, {path.stat().st_size:,} bytes")


if __name__ == "__main__":
    main()
