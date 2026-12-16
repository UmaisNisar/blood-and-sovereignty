"""QA M10: the restart test of recruitment (save version 5), two real Godot processes.

Runs tests/m10/qa_restart/restart_harness_m10.tscn four times: clean; save (new game, sleeps through the opening
night, meets the recruit at dusk of night 1 with the kept_word answer, recruits them at the roster station, plans
the restock with the recruit as "Who goes", records their consent and saves slot 1, turns them and saves slot 2,
quits through the pause menu); load (a fresh process: checks both files' version 5, roster entries and plans,
loads slot 2 and checks the transitioning recruit, then slot 1 and checks the recruited, consenting assignee and
that the flow asks again, then plays on to a dawn and checks the recruit's result); clean. Saves go to
user://test_saves/qa_m10_restart, never user://saves.

    python tests/m10/qa_restart/run_restart_test.py [--godot <console exe>] [--window]

The Godot console executable comes from --godot or the GODOT_BIN environment variable. --window runs the
game in a window instead of --headless. Prints RESTART_TEST_M10 PASS and exits 0 when the save and load phases
both exit 0, else names the failure and exits 1 (2: no Godot).
"""
import argparse
import os
import pathlib
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parents[3]
SCENE = "res://tests/m10/qa_restart/restart_harness_m10.tscn"
SAVE_DIR = "user://test_saves/qa_m10_restart"
TIMEOUT_SECONDS = 200
SHOWN = ("QA_M10_RESTART", "[save]", "[night]", "[roster]", "ERROR", "WARNING", "SCRIPT ERROR")


def run_phase(godot: str, phase: str, window: bool) -> int:
    command = [godot]
    if not window:
        command.append("--headless")
    command += ["--path", str(ROOT), "--scene", SCENE, "--", f"--phase={phase}", f"--save-dir={SAVE_DIR}"]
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
    # The roster's log lines use arrows; a cp1252 console can't print them.
    sys.stdout.reconfigure(errors="replace")
    if not args.godot or not pathlib.Path(args.godot).is_file():
        print("Set GODOT_BIN or pass --godot <path to the Godot console executable>.")
        return 2
    saved = loaded = None
    try:
        if run_phase(args.godot, "clean", args.window) != 0:
            print("RESTART_TEST_M10 FAIL: the clean phase failed")
            return 1
        saved = run_phase(args.godot, "save", args.window)
        loaded = run_phase(args.godot, "load", args.window) if saved == 0 else None
    finally:
        run_phase(args.godot, "clean", args.window)
    passed = saved == 0 and loaded == 0
    print(f"RESTART_TEST_M10 {'PASS' if passed else 'FAIL'}: save phase exit {saved}, load phase exit {loaded}")
    return 0 if passed else 1


if __name__ == "__main__":
    sys.exit(main())
