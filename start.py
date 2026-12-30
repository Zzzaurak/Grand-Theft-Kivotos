#!/usr/bin/env python3
"""Shared entry point for source checkouts and the Windows classroom build."""
import os
from pathlib import Path
import shutil
import sys
import tempfile

# The embedded Windows interpreter starts with an isolated module path.
sys.path.insert(0, str(Path(__file__).resolve().parent / "scripts"))
from toolchain import BUNDLED, service_paths


def main():
    if BUNDLED and set(sys.argv[1:]).intersection({"--smoke", "--window-check"}):
        # Pick the diagnostic directory before importing the database configuration.
        folder = tempfile.mkdtemp(prefix="Kivotos-test-")
        os.environ["KIVOTOS_DATA_DIR"] = folder
        os.environ["KIVOTOS_PGPORT"] = "55476"
        print("自检隔离目录", folder, flush=True)
        import run
        run.cli()
        if "--window-check" not in sys.argv:
            shutil.rmtree(folder)
    else:
        import run
        run.cli()


if __name__ == "__main__":
    with service_paths():
        main()
