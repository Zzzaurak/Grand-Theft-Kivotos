"""Run the staged Windows edition from a writable per-user service directory."""
from contextlib import contextmanager
import os
import subprocess
import uuid

import db
import run
from toolchain import RUNTIME, renderer


@contextmanager
def single_instance():
    import msvcrt

    db.LOCAL.mkdir(parents=True, exist_ok=True)
    with (db.LOCAL / "game.lock").open("a+b") as handle:
        handle.seek(0)
        try:
            msvcrt.locking(handle.fileno(), msvcrt.LK_NBLCK, 1)
        except OSError as exc:
            raise SystemExit("游戏已经在运行，请先关闭另一个窗口。") from exc
        yield


def play_once(diagnostic, profile, attempt, window):
    game = [renderer()]
    with run.serve(test=diagnostic) as env:
        env["KIVOTOS_PROFILE"] = profile
        env.pop("KIVOTOS_TEST_DATA", None)
        if not diagnostic:
            print("正在打开游戏。退出游戏后，本窗口会自动关闭。", flush=True)
            run.play(game, env)
            return
        env["KIVOTOS_TEST_DATA"] = db.LOCAL.as_posix()
        env["KIVOTOS_SHOTS"] = db.LOCAL.as_posix()
        trace = db.LOCAL / f"game-{attempt}.log"
        # HTTP timeouts must advance in real time even when running without a display.
        if not window:
            game.append("--headless")
        game += ["--log-file", str(trace),
                 "--max-fps", "60", "--quit-after", "4800", "--", "--check-package"]
        with trace.with_suffix(".out").open("w", encoding="utf-8") as output:
            result = subprocess.run(game, env=env, cwd=RUNTIME, stdout=output, stderr=subprocess.STDOUT, timeout=240)
        logs = [trace, trace.with_suffix(".out")]
        text = "\n".join(path.read_text(encoding="utf-8", errors="replace") for path in logs if path.is_file())
        expected = "PACK PASS native" if attempt==1 else "PACK PASS persist"
        if result.returncode or expected not in text or "SCRIPT ERROR:" in text or "\nERROR:" in text:
            raise SystemExit(f"Windows 自检第 {attempt} 次未通过。{trace}\n{text[-1200:]}")
        print(next(line for line in text.splitlines() if expected in line), flush=True)


def launch(diagnostic, window):
    with single_instance():
        profile = "test_bundle_" + uuid.uuid4().hex if diagnostic else "desktop"
        for attempt in range(1, 3 if diagnostic else 2):
            print("正在启动本机服务…", flush=True)
            try:
                play_once(diagnostic, profile, attempt, window)
            finally:
                if (db.DATA / "PG_VERSION").is_file() and db.running():
                    db.stop()
        if diagnostic:
            print("PASS Windows 启动、换人、改键、结算与重启读档", flush=True)
