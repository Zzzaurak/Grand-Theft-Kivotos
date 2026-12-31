#!/usr/bin/env python3
"""Source launcher and integration test runner. Uses only Python's standard library."""
import argparse
import contextlib
import json
import os
from pathlib import Path
import signal
import socket
import subprocess
import sys
import tempfile
import time
import urllib.request
import uuid

import db
import prepare
from toolchain import BUNDLED, PG_TOOLS, RUNTIME, SERVICE_DIR, WINDOWS, cli_path, executable, paths, pg_tool, renderer

ROOT = db.ROOT
LOCAL = db.LOCAL
GAME = ROOT / "game"
SERVER = SERVICE_DIR / "server" if BUNDLED else ROOT / "dist/server"
TEST_CASES = ("session", "account", "career", "recovery", "stage", "puzzle", "roam", "city", "bay", "waterfront", "limits", "expedition", "suspension", "motion", "fleet", "typography", "navigation", "gps", "dispatch", "hud",
              "combat", "heist", "street", "events", "spatial", "cinema", "lighting", "environment", "harbor", "tour",
              "ui", "resume", "garage", "bindings", "credits", "campaign", "remapped")


def validate_content():
    def read(file):
        return json.loads((ROOT / file).read_text(encoding="utf-8"))
    models=read("game/data/props.json")
    offers=read("content/decor.json")
    bounds=read("game/data/prop_bounds.json")
    names=read("game/data/decor_names.json")
    if len(set(models))!=len(names) or len(offers)!=len(models) or len(bounds)!=len(models):
        raise SystemExit("家具目录、价格与预览清单不一致。")
    for pos,(item,offer) in enumerate(zip(models,offers),1):
        icon=GAME / f"assets/items/{pos:03d}.png"
        if offer["item"]["value"]!=pos or not icon.is_file() or item not in bounds or not (GAME / f"assets/props/{item}.glb").is_file():
            raise SystemExit(f"家具 {pos} 的资源或价格缺失。")
    contract=read("content/contract.json")
    story=read("game/data/episodes.json")
    keys={e["id"] for e in contract["episodes"]+contract["heists"]}|{"m25","chaos","award","together"}
    if set(story)!=keys:
        raise SystemExit(f"剧情清单和规则版本不一致 {set(story)^keys}")
    tapes=read("game/data/tapes.json")
    if len(tapes)!=len(contract["tapes"]) or len(set(t["track"] for t in tapes))!=len(tapes):
        raise SystemExit("卡带编号或曲目清单不一致。")
    for pos,(card,tape) in enumerate(zip(contract["tapes"],tapes),1):
        actors=[line[0] for line in tape["lines"]]
        track=GAME/"assets/audio"/(tape["track"]+".ogg")
        if card["id"]["value"]!=pos or len(actors)!=3 or set(actors)-set(prepare.CAST) or not track.is_file():
            raise SystemExit(f"黄金卡带 {pos} 的角色或配乐缺失。")
    for node in story.values():
        cast=[node["guest"]]+[v[0] for v in node["open"]+node["close"]+list(node["radio"].values())]
        for actor in cast:
            if actor not in prepare.CAST or not (GAME / f"assets/portraits/{actor}.png").is_file():
                raise SystemExit("角色与头像不一致，"+actor)
    print(f"✓ {len(prepare.CAST)} 个角色模型，{len(offers)} 件家具，共享规则版本 {contract['version']['value']}。",flush=True)


def import_game(godot):
    changed=prepare.stage()
    validate_content()
    cache = GAME/".godot"
    stamp = cache/"kivotos.stamp"
    latest=stamp.stat().st_mtime_ns if stamp.is_file() else 0
    inputs=(p for d in [GAME/"src",GAME/"data",GAME/"assets",GAME/"scenes"] for p in d.rglob("*")
            if p.suffix in {".glb",".tscn",".gd",".gdshader",".gdshaderinc",".png",".jpg",".md",".ogg",".wav",".json",".svg",".import",".otf"})
    if not changed and (GAME/"project.godot").stat().st_mtime_ns<=latest and (cache/"global_script_class_cache.cfg").exists() and not any(p.stat().st_mtime_ns>latest for p in inputs):
        return
    print("正在检查游戏资源。第一次导入需要一点时间。", flush=True)
    LOCAL.mkdir(parents=True,exist_ok=True)
    out=LOCAL/"import-game.log"
    with out.open("w",encoding="utf-8") as log:
        proc=subprocess.run([godot,"--headless","--path",str(GAME),"--import"],stdout=log,stderr=subprocess.STDOUT)
    text=out.read_text(encoding="utf-8",errors="replace")
    if proc.returncode or "SCRIPT ERROR:" in text or "\nERROR:" in text:
        raise SystemExit(f"资源导入未通过，请查看 {out}")
    stamp.touch()


def export_pack(godot, preset, target):
    print("正在导出 Godot 游戏资源…",flush=True)
    log = LOCAL / (target.stem + "-export.log")
    with log.open("w",encoding="utf-8") as file:
        rc = subprocess.run([godot,"--path",str(GAME),"--headless","--export-pack",preset,str(target)],
                            stdout=file,stderr=subprocess.STDOUT).returncode
    result = log.read_text(encoding="utf-8",errors="replace")
    if rc!=0 or "ERROR:" in result or not target.is_file():
        raise SystemExit(f"Godot 导出失败，查看 {log}")


def backend_current():
    app=SERVER/"game.jar"
    backend=ROOT/"backend"
    source=[*backend.glob("src/main/**/*.scala"), backend/"build.sbt",backend/"project/build.properties",*(ROOT/"content").glob("*.json")]
    return (app.is_file() and len(list(SERVER.glob("*.jar")))>5 and
            all(p.stat().st_mtime<=app.stat().st_mtime for p in source))


def compile_backend(force=False, tests=False):
    if not force and not tests and backend_current():
        return
    app = SERVER / "game.jar"
    backend = ROOT / "backend"
    print("正在编译 Scala 3 游戏服务…",flush=True)
    sbt=executable("sbt","KIVOTOS_SBT")
    # The Windows sbt.bat runner accepts commands directly and exits afterwards.
    batch = [] if WINDOWS else ["-batch"]
    subprocess.run([sbt,*batch,*(["test"] if tests else []),"stageRuntime"],cwd=backend,check=True)
    app.touch()


def local_port(preferred):
    if preferred and (not str(preferred).isdecimal() or not 1 <= int(preferred) <= 65535):
        raise SystemExit("KIVOTOS_PORT 必须设为 1 到 65535 之间的端口号。")
    with socket.socket() as test:
        if preferred:
            try:
                test.bind(("127.0.0.1",int(preferred)))
                return int(preferred)
            except OSError:
                pass
        test.bind(("127.0.0.1",0))
        return test.getsockname()[1]


def reachable(port):
    try:
        # A local launch must work with a proxy-enabled development shell.
        opener=urllib.request.build_opener(urllib.request.ProxyHandler({}))
        with opener.open(f"http://127.0.0.1:{port}/health",timeout=1.5) as response:
            return response.status==200 and json.load(response).get("service")=="KivotosArcade"
    except (OSError,ValueError):
        return False


def shutdown(proc):
    if proc.poll() is not None:
        return
    proc.terminate()
    try:
        proc.wait(timeout=8)
    except subprocess.TimeoutExpired:
        proc.kill()
        proc.wait()


@contextlib.contextmanager
def serve(test=False):
    java=cli_path(executable("java","KIVOTOS_JAVA"))
    db.ensure()
    port=local_port(os.environ.get("KIVOTOS_PORT","18096" if test else "8096"))
    folder=LOCAL / f"scala-{port}.log"
    name=db.DATABASES[1 if test else 0]
    admin_file=LOCAL / ("test-zzzaurak.txt" if test else "zzzaurak.txt")
    server_env=dict(os.environ,KIVOTOS_ADMIN_FILE=str(admin_file),PORT=str(port),PGUSER=db.USER,PGPASSWORD=db.password(),
                    DATABASE_URL=f"jdbc:postgresql://127.0.0.1:{db.PORT}/{name}")
    environment=dict(os.environ,KIVOTOS_PORT=str(port))
    if test:
        environment["KIVOTOS_PROFILE"]="test_"+uuid.uuid4().hex
        environment["KIVOTOS_TEST_ADMIN_FILE"]=str(admin_file)
        environment["KIVOTOS_TEST_API"]=f"http://127.0.0.1:{port}"
    with folder.open("w",encoding="utf-8") as log:
        proc=subprocess.Popen([java,"-Xms24m","-Xmx512m","-cp",str(Path(cli_path(SERVER))/"*"),"services.system.Main"],
                              env=server_env,cwd=SERVER if BUNDLED else ROOT,stdout=log,stderr=subprocess.STDOUT)
        try:
            for _ in range(220):
                if proc.poll() is not None:
                    break
                if reachable(port):
                    print(f"✓ Scala 服务已启动，127.0.0.1:{port}，数据库 {name}",flush=True)
                    yield environment
                    return
                time.sleep(.15)
            raise SystemExit("无法启动游戏服务，请查看 "+str(folder))
        finally:
            shutdown(proc)

def godot_test(godot, test, env):
    env=dict(env,KIVOTOS_PROFILE="test_"+uuid.uuid4().hex)
    fast=test in ("limits_test","expedition_test","hud_test","bay_test","waterfront_test","suspension_test","gps_test","dispatch_test","stage_test","puzzle_test","roam_test","resume_test","motion_test","garage_test","events_test","campaign_test","remapped_test")
    cmd=[godot,"--path",str(GAME),"--headless","--script",f"res://tests/{test}.gd","--quit-after","220000" if fast else "14400"]
    if fast:
        cmd.extend(["--fixed-fps","30"])
    # Fixed FPS advances simulated time even while the local API is still
    # working. Yield a millisecond per frame during the two full campaigns.
    if test in ("campaign_test","remapped_test"):
        cmd.extend(["--frame-delay","1"])
    log=LOCAL / (test+".log")
    with tempfile.TemporaryDirectory(prefix="Kivotos-test-") as profiles, log.open("w",encoding="utf-8") as file:
        env["KIVOTOS_TEST_DATA"] = profiles
        rc=subprocess.run(cmd,cwd=ROOT,env=env,stdout=file,stderr=subprocess.STDOUT,timeout=420).returncode
    output=log.read_text(encoding="utf-8",errors="replace")
    if rc!=0 or "ERROR:" in output or "FAIL " in output or not ("PASS " in output and (test!="stage_test" or "FAILURES 0" in output)):
        raise SystemExit(f"{test} 未通过，请查看 {log}\n"+output[-1200:])
    print(f"✓ {test.removesuffix('_test')}  ·  {output.strip().splitlines()[-1]}", flush=True)


def check_dependencies():
    print("Python", sys.version.split()[0], sys.executable)
    checks = [("Godot", renderer), ("Java", lambda: executable("java", "KIVOTOS_JAVA"))]
    if not BUNDLED:
        checks.append(("sbt", lambda: executable("sbt", "KIVOTOS_SBT")))
    checks += [(name, lambda name=name: pg_tool(name)) for name in PG_TOOLS]
    missing = []
    for name, locate in checks:
        try:
            print(f"  {name:<13} {locate()}")
        except SystemExit as error:
            missing.append(str(error))
    required = [RUNTIME / "Game.pck", SERVER / "game.jar"] if BUNDLED else [
        GAME / "project.godot", ROOT / "backend/build.sbt", ROOT / "content/contract.json"]
    missing += [f"缺少项目文件 {item}" for item in required if not item.is_file()]
    if not BUNDLED:
        try:
            binary, _ = prepare.requirements()
            print("  Blender", binary or "已缓存载具，无需重新生成")
        except SystemExit as error:
            missing.append(str(error))
    if missing:
        raise SystemExit("\n".join(missing))
    print("已找到启动所需的工具和项目文件。")


def play(cmd, env):
    proc = subprocess.Popen(cmd, cwd=ROOT, env=env)
    try:
        raise SystemExit(proc.wait())
    finally:
        shutdown(proc)


def main():
    parser = argparse.ArgumentParser(description="启动《侠盗基沃托斯》")
    group = parser.add_mutually_exclusive_group()
    group.add_argument("--check", action="store_true", help="查找依赖，列出工具路径，不启动服务")
    group.add_argument("--stop-db", action="store_true", help="关闭本项目自己的 PostgreSQL 实例")
    group.add_argument("--smoke", action="store_true", help="用测试档验证启动和存档")
    if BUNDLED:
        group.add_argument("--window-check", action="store_true", help="在隔离目录运行带截图的窗口自检")
    else:
        group.add_argument("--test", choices=["all", "api", *TEST_CASES])
        group.add_argument("--city", action="store_true", help="飞越海湾，直接进入离线摄影模式")
        group.add_argument("--film", action="store_true", help="放映实时镜头《潮汐线》")
        group.add_argument("--build", action="store_true", help="重新编译并准备资源后退出")
        group.add_argument("--server-only", action="store_true", help="只运行后端，供 Godot 编辑器调试")
    args = parser.parse_args()
    paths()
    if args.check:
        check_dependencies()
        return
    if args.stop_db:
        db.stop()
        return
    if BUNDLED:
        from windows_player import launch
        launch(args.smoke or args.window_check, args.window_check)
        return
    LOCAL.mkdir(parents=True, exist_ok=True)
    godot = None if args.server_only or args.test=="api" else renderer()
    if godot:
        import_game(godot)
    if args.city or args.film:
        play([godot, "--path", str(GAME), "res://scenes/world/CityTour.tscn", "--",
              "--film" if args.film else "--city"], os.environ.copy())
        return
    compile_backend(args.build, args.test=="all")
    if args.build:
        return
    with serve(bool(args.test or args.smoke)) as env:
        if args.server_only:
            while True:
                time.sleep(120)
        if args.test or args.smoke:
            if args.test in ("all", "api"):
                subprocess.run([sys.executable, "-X", "utf8", str(ROOT/"scripts/check_api.py")], env=env, cwd=ROOT, check=True)
            cases = TEST_CASES if args.test=="all" else ["session" if args.smoke else args.test]
            for case in cases:
                if case!="api":
                    godot_test(godot, case+"_test", env)
            return
        play([godot, "--path", str(GAME)], env)


def cli():
    for stream in (sys.stdout, sys.stderr):
        if stream and hasattr(stream, "reconfigure"):
            stream.reconfigure(errors="backslashreplace")
    for sig in {signal.SIGTERM, getattr(signal, "SIGHUP", signal.SIGTERM)}:
        signal.signal(sig, lambda *_: sys.exit(1))
    try:
        main()
    except KeyboardInterrupt:
        print("游戏已关闭。")
    except subprocess.CalledProcessError as error:
        raise SystemExit(f"启动失败，{error.cmd[0]} 返回 {error.returncode}。请检查 {LOCAL} 中的日志。") from error
    except OSError as error:
        raise SystemExit(f"启动失败，{error}") from error


if __name__ == "__main__":
    cli()
