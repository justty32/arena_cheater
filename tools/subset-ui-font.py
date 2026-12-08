"""Build the bundled UI font from Noto Sans TC (fonttools required).

Usage: python tools/subset-ui-font.py SOURCE.ttf
The source font and Python dependencies need not be committed.
"""
import hashlib
import json
from pathlib import Path
import sys

from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

root = Path(__file__).resolve().parents[1]
source = Path(sys.argv[1])
chars = set(chr(i) for i in range(32, 127))
for directory in ("src/Core", "src/Classic", "src/Godot"):
    for file in (root / directory).rglob("*.gd"):
        chars.update(file.read_text(encoding="utf-8"))
data = json.loads((root / "src/arena/data/arena-balance.json").read_text(encoding="utf-8"))
chars.update(json.dumps(data, ensure_ascii=False))
font = TTFont(source)
if "fvar" in font:
    font = instantiateVariableFont(font, {"wght": 400}, inplace=True)
options = subset.Options()
options.name_IDs = [0, 1, 2, 3, 4, 5, 6, 13, 14]
options.name_legacy = True
options.name_languages = [0x409]
subsetter = subset.Subsetter(options=options)
subsetter.populate(unicodes={ord(c) for c in chars})
subsetter.subset(font)
for record in font["name"].names:
    if record.nameID in (1, 3, 4, 6):
        value = "ArenaSansTC-Regular" if record.nameID == 6 else "Arena Sans TC"
        record.string = value.encode(record.getEncoding())
target = root / "assets/fonts/arena-sans-tc.ttf"
target.parent.mkdir(parents=True, exist_ok=True)
font.save(target)
if target.stat().st_size > 1_000_000:
    raise SystemExit("Font exceeds repository file size limit")
print(json.dumps({"source_sha256": hashlib.sha256(source.read_bytes()).hexdigest(),
                  "output_bytes": target.stat().st_size,
                  "glyphs": len(font.getBestCmap())}))
