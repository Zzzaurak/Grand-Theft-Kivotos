"""Build the two bundled UI faces from the SC OTF release of Noto Sans CJK 2.004."""
import argparse
import json
from pathlib import Path

from fontTools import subset
from fontTools.ttLib import TTFont

ROOT = Path(__file__).resolve().parents[1]
DEST = ROOT / "game/assets/fonts"
WEIGHTS = ("Medium", "Black")


def charset():
    # Include server error messages and literals as well as decoded JSON escapes.
    chars = set(range(32, 127))
    for base in ("game/data", "game/src", "game/assets/world", "content", "backend/src/main/scala"):
        for path in (ROOT / base).rglob("*"):
            if path.suffix not in {".json", ".gd", ".gdshader", ".scala"}:
                continue
            text = path.read_text(encoding="utf-8")
            if path.suffix == ".json":
                text += json.dumps(json.loads(text), ensure_ascii=False)
            chars.update(ord(c) for c in text if c.isprintable() or c == "　")
    return chars


def build(source, dest, chars, weight):
    with TTFont(source, recalcTimestamp=False) as font:
        name = font["name"]
        if name.getDebugName(1) != "Noto Sans CJK SC " + weight or not name.getDebugName(5).startswith("Version 2.004"):
            raise ValueError(f"Expected Noto Sans CJK SC {weight} 2.004 in {source}")
        options = subset.Options()
        options.name_IDs = [0, 5, 7, 8, 9, 11, 13, 14]
        options.layout_features = ["kern", "liga", "mark", "mkmk"]
        options.notdef_outline = True
        options.recalc_timestamp = False
        builder = subset.Subsetter(options=options)
        builder.populate(unicodes=chars)
        builder.subset(font)
        full = "Kivotos UI " + weight
        ps = "KivotosUI-" + weight
        for key, value in {1: full, 2: "Regular", 3: ps + "-2.004", 4: full, 6: ps,
                           16: "Kivotos UI", 17: weight}.items():
            name.setName(value, key, 3, 1, 0x409)
        cff = font["CFF "].cff
        cff.fontNames = [ps]
        top = cff.topDictIndex[0]
        top.FullName = full
        top.FamilyName = "Kivotos UI"
        for fd in top.FDArray:
            fd.FontName = fd.FontName.replace("NotoSansCJKsc-" + weight, ps)
        font.save(dest)


def main():
    parser = argparse.ArgumentParser(description="检查内置字形，提供 --from-dir 时重建两个字重。")
    parser.add_argument("--from-dir", type=Path, help="NotoSansCJKsc-Medium.otf 和 NotoSansCJKsc-Black.otf 所在目录")
    args = parser.parse_args()
    chars = charset()
    for weight in WEIGHTS:
        path = DEST / f"KivotosUI-{weight}.otf"
        if args.from_dir:
            build(args.from_dir / f"NotoSansCJKsc-{weight}.otf", path, chars, weight)
        with TTFont(path) as face:
            missing = sorted(chars.difference(face.getBestCmap()))
            if missing:
                raise SystemExit(f"{path.name} 缺字 " + "".join(map(chr, missing)))
            print(f"{path.name}  ·  {len(chars)} 个字符全部覆盖  ·  {path.stat().st_size // 1024} KiB")


if __name__ == "__main__":
    main()
