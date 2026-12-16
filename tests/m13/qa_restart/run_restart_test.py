"""QA M13: the vertical slice's restart test, two real Godot processes.

Runs tests/m13/qa_restart/restart_harness_m13.tscn (launched with --scene, so the harness is the started scene and
the title it instances never reads or writes the player's settings) four times: clean; save (a fresh process:
New Game from the title, play to the quay, rest at the bench and save slot 1, quit through the pause menu); load
(a fresh process: the title offers Continue, which restores the quay at the bench, the quest, flags, items, the
night and its clock; then the night is finished through one method, sneak + eliminate, and the dawn report and
the end card are checked); clean. Saves go to user://test_saves/m13_qa/restart only, settings to
user://test_settings/m13_qa/restart.cfg only; the player's own saves and settings file are never touched.

    python tests/m13/qa_restart/run_restart_test.py [--godot <console exe>] [--window]

The Godot console executable comes from --godot or the GODOT_BIN environment variable. --window runs the game in
a window instead of --headless. Prints RESTART_TEST_M13 PASS and exits 0 when the save and load phases both exit
0, else names the failure and exits 1 (2: no Godot).
"""
import argparse
import os
import pathlib
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parents[3]
SCENE = "res://tests/m13/qa_restart/restart_harness_m13.tscn"
TIMEOUT_SECONDS = 200
SHOWN = ("QA_M13_RESTART", "ERROR", "WARNING", "SCRIPT ERROR")


def run_phase(godot: str, phase: str, window: bool) -> int:
    command = [godot]
    if not window:
        command.append("--headless")
    command += ["--path", str(ROOT), "--scene", SCENE, "--", f"--phase={phase}"]
    print(f"--- phase {phase}: {' '.join(command)}", flush=True)
    try:
        done = subprocess.run(command, capture_output=True, text=True, encoding="utf-8", errors="replace",
                              timeout=TIMEOUT_SECONDS)
    except subprocess.TimeoutExpired:
        print(f"    phase {phase} did not exit within {TIMEOUT_SECONDS} s", flush=True)
        return -1
    for line in (done.stdout + done.stderr).splitlines():
        if line.strip().startswith(SHOWN):
            print(f"    {line.strip()}")
    print(f"    exit code {done.returncode}", flush=True)
    return done.returncode


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--godot", default=os.environ.get("GODOT_BIN", ""))
    parser.add_argument("--window", action="store_true")
    args = parser.parse_args()
    sys.stdout.reconfigure(errors="replace")
    if not args.godot or not pathlib.Path(args.godot).is_file():
        print("Set GODOT_BIN or pass --godot <path to the Godot console executable>.")
        return 2
    saved = loaded = None
    try:
        if run_phase(args.godot, "clean", args.window) != 0:
            print("RESTART_TEST_M13 FAIL: the clean phase failed")
            return 1
        saved = run_phase(args.godot, "save", args.window)
        loaded = run_phase(args.godot, "load", args.window) if saved == 0 else None
    finally:
        run_phase(args.godot, "clean", args.window)
    passed = saved == 0 and loaded == 0
    print(f"RESTART_TEST_M13 {'PASS' if passed else 'FAIL'}: save phase exit {saved}, load phase exit {loaded}")
    return 0 if passed else 1


if __name__ == "__main__":
    sys.exit(main())
