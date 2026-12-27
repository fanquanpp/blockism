"""Rebuild the bundled OFL font from a local Noto Sans SC variable font."""
from argparse import ArgumentParser
from pathlib import Path

from fontTools import subset
from fontTools.ttLib import TTFont

from font_coverage_check import FONT, KNOWN_MISSING, corpus_chars


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    source = parser.parse_args().source
    font = TTFont(source)
    if "Noto Sans SC" not in font["name"].getDebugName(1) or "fvar" not in font:
        raise SystemExit("Expected Noto Sans SC variable font")
    required = corpus_chars()
    missing = sorted(c for c in required - KNOWN_MISSING if ord(c) not in font.getBestCmap())
    if missing:
        raise SystemExit("Missing characters in source " + "".join(missing))
    options = subset.Options()
    options.name_IDs += [13, 14]
    options.layout_features = ["*"]
    job = subset.Subsetter(options=options)
    job.populate(text="".join(sorted(required)))
    job.subset(font)
    path = Path(FONT)
    temp = path.with_suffix(".tmp")
    font.save(temp)
    with TTFont(temp) as result:
        cmap = result.getBestCmap()
        assert all(ord(c) in cmap for c in required - KNOWN_MISSING)
    temp.replace(path)
    print(f"{len(cmap)} code points, {path.stat().st_size:,} bytes")


if __name__ == "__main__":
    main()
