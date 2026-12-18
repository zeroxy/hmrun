#!/usr/bin/env python3
"""Subset Noto Sans CJK KR Bold to the glyphs used by the game scripts."""
from pathlib import Path
from fontTools.ttLib import TTCollection
from fontTools import subset
import string

ROOT = Path(__file__).resolve().parents[1]
SRC = Path("/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc")
DST = ROOT / "godot" / "assets" / "font_kr.ttf"

chars = set(string.printable)
chars.update("♥★☆▶←Ⅱ·—–…!?.,:;()[]0123456789")
for path in (ROOT / "godot" / "scripts").glob("*.gd"):
    chars.update(path.read_text(encoding="utf-8"))
chars.update((ROOT / "godot" / "project.godot").read_text(encoding="utf-8"))

collection = TTCollection(str(SRC))
font = collection.fonts[1]  # Noto Sans CJK KR Bold
options = subset.Options()
options.flavor = None
options.with_zopfli = False
options.name_IDs = ["*"]
options.name_languages = ["*"]
options.layout_features = ["kern", "liga"]
subsetter = subset.Subsetter(options=options)
subsetter.populate(text="".join(sorted(chars)))
subsetter.subset(font)
font.save(str(DST))
print(DST, DST.stat().st_size, "glyphs", len(chars))
