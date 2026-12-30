"""Stage the cast, props and CC0 environment maps used by the game. Inputs in material/ are read-only."""

import json
import shutil
from pathlib import Path

import vehicles

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "game/assets"
MODELS = ROOT / "material/models"
TEXTURES = ROOT / "material/textures"
SKIES = ("morning", "afternoon", "sunset", "night")
SURFACES = ("asphalt", "sidewalk", "plaster", "brick", "corrugated", "metal", "sand", "cobble", "deck")


def environment_files():
    yield Path("LICENSE_CC0.md")
    for period in SKIES:
        yield Path("skies") / f"sky_{period}.jpg"
    for surface in SURFACES:
        for layer in ("albedo", "normal", "roughness"):
            yield Path("surfaces") / surface / f"{layer}.jpg"


CAST = (
    """
Momoi|Midori|Yuzu|Arisu|Kei|Kei (Prototype)
Momoi (Maid)|Midori (Maid)|Yuzu (Maid)|Arisu (Maid)
Yuuka|Noa|Rio|Koyuki|Neru|Asuna|Karin|Akane|Toki (Battle)
Kirino|Fubuki|Kanna|JTF Mob|Trinity Mob|Miyako|Saki|Miyu|Moe|Tsurugi|Hasumi|Ichika
Shiroko|Shiroko (Riding)|Serika|Hifumi|Aru|Mutsuki|Kayoko|Haruka|Chihiro|Hare|Kotama|Maki
Utaha|Hibiki|Kotori|Himari|Eimi|Kisaki|Mina|Rumi|Haruna|Kasumi|Megu|Wakamo|Serina|Sena
Malkuth (Raid)|Shiroko Terror (Boss)
""".strip()
    .replace("\n", "|")
    .split("|")
)


def requirements():
    """Check all inputs at once, without copying or starting Blender."""
    manifest = json.loads((ROOT / "scripts/models.json").read_text(encoding="utf-8"))
    expected = manifest["sha256"]
    missing, wrong = [], []
    for name, wanted in expected.items():
        path = MODELS / name
        if not path.is_file():
            missing.append(name)
        elif vehicles.digest(path) != wanted:
            wrong.append(name)

    problems = []
    if len(missing) == len(expected):
        problems.append(f"未找到所需的 {len(expected)} 个模型。")
        if (MODELS / "models/Momoi.glb").is_file():
            problems.append("检测到 material/models/models/，请将内层 models 目录移到 material/ 下。")
    for description, entries in [("缺少", missing), ("版本不符或损坏", wrong)]:
        if entries and len(missing) != len(expected):
            problems.append(f"{description} {len(entries)} 个文件，位于 material/models/：")
            problems.extend("  " + entry for entry in entries)
    if missing or wrong:
        problems.append(
            f"请按照 README 的模型链接，使用 {manifest['revision'][:7]} 版本的 models/ 目录。"
            "检查 material/models/Momoi.glb 和 material/models/furniture/ 所在层级。"
        )
    binary = None
    if not vehicles.current():
        try:
            binary = vehicles.blender()
        except SystemExit as error:
            problems.append(
                f"本地载具需要生成。{error} 请安装 Blender 或设置 KIVOTOS_BLENDER 为可执行文件路径。"
            )
    if problems:
        raise SystemExit("\n".join(problems))
    print(f"✓ {len(expected)} 个模型通过 SHA-256 校验（{manifest['revision'][:7]}）。", flush=True)
    return binary, [MODELS / name for name in expected if name.startswith("furniture/")]


def copy(source, dest):
    if not source.is_file():
        raise FileNotFoundError(source)
    if (
        dest.exists()
        and dest.stat().st_size == source.stat().st_size
        and dest.stat().st_mtime_ns == source.stat().st_mtime_ns
    ):
        return False
    dest.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(source, dest)
    return True


def stage_environment():
    updated = 0
    for rel in environment_files():
        target = ASSETS / "textures" / rel
        updated += copy(TEXTURES / rel, target)
        if target.suffix != ".jpg":
            continue
        # Dynamic shader loads are invisible to the editor's 3D auto-detection.
        # Supply the import hints even on the first headless source build.
        hints = target.with_suffix(".jpg.import")
        current = hints.read_text() if hints.exists() else ""
        if "mipmaps/generate=true" not in current:
            hints.write_text(
                '[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n'
                "[params]\n\nmipmaps/generate=true\ndetect_3d/compress_to=0\n"
            )
            updated += 1
    return updated


def stage():
    binary, props = requirements()
    updated = sum(copy(MODELS / f"{name}.glb", ASSETS / "actors" / f"{name}.glb") for name in CAST)
    updated += sum(copy(path, ASSETS / "props" / path.name) for path in props)
    updated += vehicles.ensure(binary)
    updated += stage_environment()
    contract = ROOT / "content/contract.json"
    if contract.is_file():
        updated += copy(contract, ROOT / "game/data/contract.json")
    print(
        f"已准备 {len(CAST)} 个角色、{len(props)} 件家具和 {len(SKIES) + 3 * len(SURFACES)} 张 CC0 贴图，本次更新 {updated} 个文件。"
    )
    return updated


if __name__ == "__main__":
    stage()
