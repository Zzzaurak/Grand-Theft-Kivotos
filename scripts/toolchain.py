"""Locate source dependencies without changing the user's system PATH."""
from contextlib import contextmanager
from itertools import chain
import os
from pathlib import Path
import re
import shutil
import sys
import tempfile


ROOT = Path(__file__).resolve().parents[1]
WINDOWS = os.name == "nt"
RUNTIME = ROOT / "Runtime"
BUNDLED = (RUNTIME / "windows-x64.txt").is_file()
SERVICE_DIR = RUNTIME
PG_TOOLS = ("initdb", "pg_ctl", "pg_isready", "psql", "createdb")


def executable(name, env_var, fallbacks=()):
    candidate = os.environ.get(env_var)
    if candidate:
        path = Path(candidate.strip('"')).expanduser()
        if path.is_file():
            return str(path.resolve())
        raise SystemExit(f"{env_var} 设置的文件不存在，{path}")
    for path in chain([shutil.which(name)], fallbacks):
        if path and Path(path).is_file():
            return str(path)
    raise SystemExit(f"找不到 {name}，请安装后设置 {env_var}。")


def newest(paths):
    return sorted(paths, key=lambda p: [int(i) for i in re.findall(r"\d+", str(p))], reverse=True)


def windows_bins(home, program_files, tools):
    """Local tools take priority over general installation directories."""
    folders = [tools / "pgsql/bin", tools / "java/bin", tools / "sbt/bin",
               home / "AppData/Local/Coursier/data/bin", home / "scoop/shims"]
    for prefix in program_files:
        folders.extend([prefix / "sbt/bin", prefix / "sbt"])
        folders.extend(newest((prefix / "PostgreSQL").glob("*/bin")))
        for vendor in ("Eclipse Adoptium", "Java", "Microsoft", "Amazon Corretto"):
            folders.extend(newest((prefix / vendor).glob("jdk*/bin")))
    return folders


def windows_godot(folders):
    for folder in folders:
        yield folder / "godot.exe"
        yield folder / "godot4.exe"
        for binary in newest(folder.glob("Godot_v4*.exe")):
            if "_console" not in binary.name.lower() and "mono" not in binary.name.lower():
                yield binary


def fixed_drive_godot_folders():
    """Also look for portable installs such as D:\\Godot, skipping network and removable drives."""
    import ctypes
    kernel = ctypes.WinDLL("kernel32")
    drives = kernel.GetLogicalDrives()
    DRIVE_FIXED = 3
    for index, letter in enumerate("ABCDEFGHIJKLMNOPQRSTUVWXYZ"):
        root = f"{letter}:\\"
        if drives & (1 << index) and kernel.GetDriveTypeW(root) == DRIVE_FIXED:
            yield Path(root) / "Godot"


def paths():
    if BUNDLED:
        os.environ["KIVOTOS_JAVA"] = str(SERVICE_DIR / "java/bin/java.exe")
        os.environ["KIVOTOS_GODOT"] = str(RUNTIME / "Game.exe")
        os.environ["KIVOTOS_PG_BIN"] = str(SERVICE_DIR / "pgsql/bin")
    additions = []
    if WINDOWS:
        programs = [Path(os.environ.get("ProgramFiles", "C:/Program Files")),
                    Path(os.environ.get("ProgramFiles(x86)", "C:/Program Files (x86)"))]
        additions = windows_bins(Path.home(), programs, ROOT / "tools")
    elif sys.platform == "darwin":
        additions.append(Path.home() / "Library/Application Support/Coursier/bin")
        for prefix in (Path("/opt/homebrew"), Path("/usr/local")):
            additions.extend([prefix / "bin", prefix / "opt/openjdk/libexec/openjdk.jdk/Contents/Home/bin"])
            additions.extend(newest(prefix.glob("opt/postgresql@*/bin")))
            additions.extend(newest(prefix.glob("opt/openjdk@*/libexec/openjdk.jdk/Contents/Home/bin")))
    if os.environ.get("KIVOTOS_JAVA"):
        java = Path(executable("java", "KIVOTOS_JAVA"))
        os.environ["JAVA_HOME"] = cli_path(java.parent.parent)
    elif not os.environ.get("JAVA_HOME") and (WINDOWS or sys.platform == "darwin"):
        java = shutil.which("java")
        if not java or java == "/usr/bin/java":
            name = "java.exe" if WINDOWS else "java"
            home = next((p.parent for p in additions if (p / name).is_file()), None)
            if home:
                os.environ["JAVA_HOME"] = str(home)
    if os.environ.get("JAVA_HOME"):
        additions.insert(0, Path(os.environ["JAVA_HOME"]) / "bin")
    if os.environ.get("KIVOTOS_PG_BIN"):
        additions.insert(0, Path(os.environ["KIVOTOS_PG_BIN"].strip('"')).expanduser().resolve())
    extra = [str(d) for d in additions if d.is_dir()]
    os.environ["PATH"] = os.pathsep.join(dict.fromkeys([*extra, *os.get_exec_path()]))


def renderer():
    if WINDOWS:
        folders = [ROOT / "tools/godot", ROOT / "tools",
                   Path(os.environ.get("ProgramFiles", "C:/Program Files")) / "Godot",
                   Path.home() / "AppData/Local/Programs/Godot", Path.home() / "scoop/apps/godot/current"]
        fallback = chain([shutil.which("godot4")], windows_godot(folders),
                         windows_godot(fixed_drive_godot_folders()))
    else:
        fallback = [shutil.which("godot4"), "/Applications/Godot.app/Contents/MacOS/Godot",
                    Path.home() / "Applications/Godot.app/Contents/MacOS/Godot"]
    return executable("godot", "KIVOTOS_GODOT", fallback)


def system_text(text):
    return not WINDOWS or text.encode("mbcs", errors="replace").decode("mbcs") == text


@contextmanager
def service_paths():
    """Some Windows Java launchers expand even short paths back to lossy ANSI paths."""
    global SERVICE_DIR
    if not BUNDLED or system_text(str(RUNTIME)) or "--check" in sys.argv:
        yield
        return
    print("正在准备兼容当前系统编码的临时服务目录…", flush=True)
    with tempfile.TemporaryDirectory(prefix="Kivotos-runtime-") as folder:
        if not system_text(folder):
            raise SystemExit("系统编码无法表示临时目录，请将游戏解压到英文目录。")
        for name in ("java", "server", "pgsql"):
            shutil.copytree(RUNTIME / name, Path(folder) / name)
        SERVICE_DIR = Path(folder)
        try:
            yield
        finally:
            SERVICE_DIR = RUNTIME


def cli_path(path):
    """Windows PostgreSQL and Java launchers may use the system ANSI code page."""
    text = str(path)
    if not WINDOWS or text.isascii():
        return text
    import ctypes
    from ctypes import wintypes
    # Windows may disable short names. Use them only if available and equivalent.
    short_path = ctypes.WinDLL("kernel32", use_last_error=True).GetShortPathNameW
    short_path.argtypes = (wintypes.LPCWSTR, wintypes.LPWSTR, wintypes.DWORD)
    short_path.restype = wintypes.DWORD
    buffer = ctypes.create_unicode_buffer(32768)
    size = short_path(text, buffer, len(buffer))
    if 0 < size < len(buffer) and buffer.value.isascii() and Path(buffer.value).samefile(path):
        return buffer.value
    if system_text(text):
        return text
    raise SystemExit(f"系统编码无法表示 {text}。请将游戏或 KIVOTOS_DATA_DIR 放到可用英文路径。")


def pg_tool(name):
    if os.environ.get("KIVOTOS_PG_BIN"):
        folder = Path(os.environ["KIVOTOS_PG_BIN"].strip('"')).expanduser().resolve()
        path = folder / (name + ".exe" if WINDOWS else name)
        if path.is_file():
            return cli_path(path)
    else:
        path = shutil.which(name)
        if path:
            return cli_path(path)
    raise SystemExit(f"缺少 PostgreSQL 工具 {name}，请设置 KIVOTOS_PG_BIN 为 PostgreSQL 的 bin 目录。")
