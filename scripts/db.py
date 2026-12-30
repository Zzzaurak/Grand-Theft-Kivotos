#!/usr/bin/env python3
"""Manage this project's own PostgreSQL cluster without touching any other database.

Used by run.py and callable on its own.
"""
import os
import re
import secrets
import subprocess
import sys
import tempfile
import time
from pathlib import Path

from toolchain import BUNDLED, ROOT, WINDOWS, cli_path, paths, pg_tool as _tool


def data_dir():
    override = os.environ.get("KIVOTOS_DATA_DIR")
    if override:
        return Path(override).expanduser().resolve()
    if BUNDLED:
        return Path(os.environ.get("LOCALAPPDATA", Path.home())) / "KivotosArcade" / "Service"
    return ROOT / ".local"


LOCAL = data_dir()
DATA = LOCAL / 'postgres'
LOG = LOCAL / 'postgres.log'
PORT = os.environ.get('KIVOTOS_PGPORT', '55466' if BUNDLED else '55463')
USER = 'kivotos'
DATABASES = ('kivotos', 'kivotos_test')
MARKER = '# Managed by the project launcher (kivotos / kivotos_test).'


def password():
    secret = DATA / 'arcade.secret'
    return secret.read_text(encoding='ascii').strip() if secret.is_file() else ''


def _environ():
    # Finder and minimal launch environments can omit the locale. Keep the server
    # and its client tools on the same C locale chosen by initdb, with UTF-8 data.
    return dict(os.environ, LC_ALL='C', PGHOST='127.0.0.1', PGHOSTADDR='127.0.0.1', PGPORT=PORT,
                PGUSER=USER, PGPASSWORD=password(), PGCLIENTENCODING='UTF8')


def _run(command, env, log=None):
    if log is None:
        return subprocess.run(command, env=env, check=True)
    with log.open('w', encoding='utf-8') as handle:
        return subprocess.run(command, env=env, check=True, stdout=handle, stderr=subprocess.STDOUT)


def configure():
    """Pin the listen address and port, so no -o value has to survive shell quoting."""
    conf = DATA / 'postgresql.conf'
    managed_settings = 'port|listen_addresses' if WINDOWS else 'port|listen_addresses|unix_socket_directories'
    kept = [
        line
        for line in conf.read_text(encoding='utf-8').splitlines()
        if not re.match(rf'^#?\s*({managed_settings})\s*=', line) and not line.startswith(MARKER)
    ]
    kept += [MARKER, "listen_addresses = '127.0.0.1'", f'port = {PORT}']
    if not WINDOWS:
        # All clients connect over loopback TCP. Avoid path-length limits on Unix sockets.
        kept.append("unix_socket_directories = ''")
    with conf.open("w", encoding="utf-8", newline="\n") as handle:
        handle.write("\n".join(kept) + "\n")


def running(pg_ctl=None, env=None):
    pg_ctl = pg_ctl or _tool('pg_ctl')
    env = env or _environ()
    if not (DATA / 'PG_VERSION').is_file():
        return False
    return subprocess.run([pg_ctl, '-D', cli_path(DATA), 'status'], env=env, capture_output=True).returncode == 0


def ready(pg_isready=None, env=None):
    pg_isready = pg_isready or _tool('pg_isready')
    env = env or _environ()
    return subprocess.run(
        [pg_isready, '-h', '127.0.0.1', '-p', PORT, '-d', 'postgres'], env=env, capture_output=True
    ).returncode == 0


def _start(pg_ctl, pg_isready, env):
    command = [pg_ctl, '-D', cli_path(DATA), '-l', str(Path(cli_path(LOCAL)) / LOG.name), 'start']
    if WINDOWS:
        # Start outside this console: postgres must outlive the launcher's Ctrl-C.
        subprocess.run(
            command,
            env=env,
            check=True,
            creationflags=subprocess.CREATE_NO_WINDOW,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
    else:
        subprocess.run(command, env=env, check=True)
    for _ in range(60):
        if ready(pg_isready, env):
            return
        time.sleep(.5)
    raise SystemExit(f'PostgreSQL did not start; inspect {LOG}')


def _query(psql, query, env):
    # Ignore user psql startup files and never prompt for a password in the launcher.
    return subprocess.run(
        [psql, '-X', '-w', '-d', 'postgres', '-Atc', query], env=env,
        capture_output=True, text=True, encoding='utf-8', check=True,
    ).stdout.strip()


def _verify_running_port():
    # postmaster.pid records the live port; postgresql.conf may describe a future restart.
    try:
        actual = (DATA / 'postmaster.pid').read_text(encoding='utf-8').splitlines()[3]
        matches = int(actual) == int(PORT)
    except (OSError, IndexError, ValueError) as error:
        raise SystemExit('Cannot verify the project PostgreSQL port; refusing to connect.') from error
    if not matches:
        raise SystemExit(
            f'Project PostgreSQL is still running on port {actual}, not {PORT}. '
            'Stop it with scripts/db.py stop before changing KIVOTOS_PGPORT.'
        )


def ensure():
    """Create the project cluster if needed, start it, and make sure both databases exist."""
    if not re.fullmatch("[0-9]{1,5}", PORT) or not 1 <= int(PORT) <= 65535:
        raise SystemExit("KIVOTOS_PGPORT 必须设为 1 到 65535 之间的端口号。")
    env = _environ()
    initdb, pg_ctl = _tool('initdb'), _tool('pg_ctl')
    psql, createdb, pg_isready = _tool('psql'), _tool('createdb'), _tool('pg_isready')
    LOCAL.mkdir(parents=True, exist_ok=True)
    if not (DATA / 'PG_VERSION').is_file():
        # Publish only a fully initialized, private cluster. Leave any old cluster untouched.
        with tempfile.TemporaryDirectory(dir=LOCAL, prefix='Preparing-') as name:
            path = Path(name)
            key = path / 'access'
            key.write_text(secrets.token_hex(32) + '\n', encoding='ascii')
            key.chmod(0o600)
            prepared = path / 'postgres'
            command = [initdb, '-D', str(Path(cli_path(path)) / prepared.name), '-U', USER, '--auth=scram-sha-256',
                       '--pwfile=' + cli_path(key), '--encoding=UTF8', '--locale=C']
            _run(command, env, log=LOCAL / 'initdb.log')
            key.rename(prepared / 'arcade.secret')
            prepared.rename(DATA)
        env = _environ()
    if running(pg_ctl, env):
        _verify_running_port()
    else:
        if ready(pg_isready, env):
            raise SystemExit(f'Port {PORT} belongs to another PostgreSQL instance; refusing to reuse it.')
        configure()
        _start(pg_ctl, pg_isready, env)
    actual_data = _query(psql, 'SHOW data_directory', env)
    if Path(actual_data).resolve() != DATA.resolve():
        raise SystemExit(f'Port {PORT} belongs to another PostgreSQL data directory; refusing to reuse it.')
    for database in DATABASES:
        count = _query(psql, f"SELECT count(*) FROM pg_database WHERE datname='{database}'", env)
        if count == '0':
            _run([createdb, database], env)
    print(f'Project PostgreSQL ready on 127.0.0.1:{PORT} ({DATABASES[0]} / {DATABASES[1]})', flush=True)


def stop():
    env = _environ()
    if not running(env=env):
        print('Project PostgreSQL is not running.')
        return
    subprocess.run([_tool('pg_ctl'), '-D', cli_path(DATA), 'stop', '-m', 'fast'], env=env, check=True)


def main():
    paths()
    action = sys.argv[1] if len(sys.argv) > 1 else 'start'
    if action == 'start':
        ensure()
    elif action == 'stop':
        stop()
    elif action == 'status':
        print('running' if running() else 'not running')
    else:
        raise SystemExit(f'Unknown action: {action} (use start, stop or status)')


if __name__ == '__main__':
    main()
