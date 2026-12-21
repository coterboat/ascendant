#!/usr/bin/env python3
"""Exports the Windows build: build/windows/Ascendant.exe with Ascendant.pck beside it (keep the two together).

    python tools/export_windows.py [path to Godot 4.5.1]     (default: $GODOT, then "godot" on the PATH)

Needs Godot 4.5.1's export templates (in the editor: Editor > Manage Export Templates). Writes build_info.json first, so the build knows
its commit (Playtest Notes put it in every note), imports the project, then exports the "Windows" preset. Standard library only.
"""
import json
import os
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def git(*args):
    done = subprocess.run(["git", *args], cwd=ROOT, capture_output=True, text=True)
    return done.stdout.strip() if done.returncode == 0 else ""


def main():
    godot = sys.argv[1] if len(sys.argv) > 1 else os.environ.get("GODOT", "godot")
    out = ROOT / "build" / "windows"
    out.mkdir(parents=True, exist_ok=True)
    exe, pck = out / "Ascendant.exe", out / "Ascendant.pck"
    for old in (exe, pck):
        old.unlink(missing_ok=True)
    commit = git("rev-parse", "HEAD") or "unknown"
    if git("status", "--porcelain", "--untracked-files=no"):
        commit += " with local changes"
    info = ROOT / "build_info.json"
    info.write_text(json.dumps({"commit": commit}), encoding="utf-8")
    try:
        base = [godot, "--headless", "--path", str(ROOT)]
        subprocess.run([*base, "--import"], check=True)
        done = subprocess.run([*base, "--export-release", "Windows", str(exe)], capture_output=True, text=True, errors="replace")
    finally:
        info.unlink(missing_ok=True)
    problems = [line for line in (done.stdout + done.stderr).splitlines() if "ERROR" in line]
    if done.returncode != 0 or problems or not exe.exists() or not pck.exists():
        sys.exit("The export failed:\n" + ("\n".join(problems) or done.stdout + done.stderr))
    print(f"{exe}\n{pck}\ncommit {commit}")


if __name__ == "__main__":
    main()
