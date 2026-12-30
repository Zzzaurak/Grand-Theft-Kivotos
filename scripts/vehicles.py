"""Build the local fleet before importing the Godot project."""

import hashlib
import json
import os
import subprocess
import tempfile
from pathlib import Path

from toolchain import ROOT, WINDOWS, executable, newest

ART = ROOT / "art"
CACHE = ROOT / ".local"
WORLD = ROOT / "game/assets/world"
FLEET = ("bike", "car", "convoy", "enforcer", "heavy", "heli", "light", "patrol", "sweeper", "taxi", "van")
OUTPUTS = [name + ".glb" for name in FLEET]
STAMP = CACHE / "vehicles.json"


def digest(path):
    checksum = hashlib.sha256()
    with path.open("rb") as source:
        for part in iter(lambda: source.read(1024 * 1024), b""):
            checksum.update(part)
    return checksum.hexdigest()


def blender():
    if WINDOWS:
        base = Path(os.environ.get("ProgramFiles", "C:/Program Files")) / "Blender Foundation"
        fallback = newest(base.glob("Blender */blender.exe"))
    else:
        fallback = [
            root / "Blender.app/Contents/MacOS/Blender"
            for root in (Path("/Applications"), Path.home() / "Applications")
        ]
    return executable("blender", "KIVOTOS_BLENDER", fallback)


def source_key():
    inputs = [ART / n for n in ("build.py", "cycle.py", "geometry.py", "transport.py", "vehicle_parts.py")]
    inputs.append(ROOT / "scripts/models.json")
    return {path.name: digest(path) for path in inputs}


def current():
    try:
        stamp = json.loads(STAMP.read_text(encoding="utf-8"))
        return (
            isinstance(stamp, dict)
            and stamp.get("sources") == source_key()
            and stamp.get("files") == {name: digest(WORLD / name) for name in OUTPUTS}
        )
    except (OSError, ValueError):
        return False


def ensure(binary):
    if binary is None:
        print("✓ 11 套载具已校验，复用本地缓存。", flush=True)
        return 0
    CACHE.mkdir(exist_ok=True)
    log = CACHE / "vehicles.log"
    print("首次启动或载具缓存已失效，正在用 Blender 生成 11 套载具…", flush=True)
    # Never export into the live game directory. A failed Blender process
    # must not leave a mixture of old meshes and half-written new meshes.
    with tempfile.TemporaryDirectory(dir=CACHE, prefix="fleet-") as temp:
        stage = Path(temp)
        command = [
            binary,
            "--background",
            "--factory-startup",
            "--python-exit-code",
            "1",
            "--python",
            str(ART / "build.py"),
            "--",
            "extract_transport",
            "bike",
            "--vehicle-output",
            temp,
        ]
        with log.open("w", encoding="utf-8") as output:
            result = subprocess.run(command, cwd=ROOT, stdout=output, stderr=subprocess.STDOUT, check=False)
        if result.returncode:
            raise SystemExit(f"Blender 生成失败（退出码 {result.returncode}），请检查 {log}。")
        for name in OUTPUTS:
            model = stage / name
            if not model.is_file() or model.stat().st_size < 20:
                raise SystemExit(f"Blender 未生成 {name}，请检查 {log}。")
            with model.open("rb") as source:
                header = source.read(12)
            if (
                header[:8] != b"glTF\x02\x00\x00\x00"
                or int.from_bytes(header[8:], "little") != model.stat().st_size
            ):
                raise SystemExit(f"生成的 {name} 不完整，请检查 {log}。")
        stamp = {"sources": source_key(), "files": {name: digest(stage / name) for name in OUTPUTS}}
        metadata = stage / "vehicles.json"
        metadata.write_text(json.dumps(stamp, indent=2) + "\n", encoding="utf-8")
        for name in OUTPUTS:
            (stage / name).replace(WORLD / name)
        metadata.replace(STAMP)
    print("✓ 11 套载具已生成。", flush=True)
    return len(OUTPUTS)
