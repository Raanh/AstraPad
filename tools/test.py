"""Rebuild, then run each regression suite against a fresh installation."""

import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
from zipfile import BadZipFile, ZipFile

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import package


def lua_command(env):
    for name in ("lua5.1", "lua51", "lua"):
        executable = shutil.which(name)
        if executable:
            result = subprocess.run([executable, "-e", "print(_VERSION)"], capture_output=True, env=env)
            if result.stdout.strip() == b"Lua 5.1" and result.returncode == 0:
                return [str(Path(executable).absolute())]
    try:
        import lupa.lua51  # Ensure the Python package includes this interpreter.
    except ImportError:
        raise SystemExit("Install Lua 5.1 or the Python package lupa with its lua51 module.")
    return [sys.executable, "-c",
            "import sys; from lupa.lua51 import LuaRuntime; LuaRuntime().eval('dofile')(sys.argv[1])"]


def run():
    env = os.environ.copy()
    env.pop("LUA_INIT", None)
    command = lua_command(env)
    release, tests = package.build()
    checks, failures = 0, []
    with ZipFile(release) as bundle:
        for test in tests:
            print(f"\n{test.name}", flush=True)
            with tempfile.TemporaryDirectory(prefix="astrapad-") as install:
                bundle.extractall(install)
                result = subprocess.run(command + [str(test)], cwd=install, env=env,
                                        capture_output=True, text=True, encoding="utf-8")
            print(result.stdout, end="")
            if result.stderr:
                print(result.stderr, file=sys.stderr, end="")
            checks += sum(line.startswith("PASS:") for line in result.stdout.splitlines())
            if result.returncode:
                failures.append(test.name)
    print(f"\n{checks} checks passed, {len(tests) - len(failures)}/{len(tests)} suites passed")
    if failures:
        raise SystemExit("Failed: " + ", ".join(failures))


if __name__ == "__main__":
    try:
        run()
    except (OSError, ValueError, BadZipFile) as error:
        raise SystemExit(f"Test setup failed: {error}")
