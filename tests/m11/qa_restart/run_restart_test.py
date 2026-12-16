"""QA M11: the restart test of the family simulation (save version 6), two real Godot processes.

Runs tests/m11/qa_restart/restart_harness_m11.tscn four times: clean; save (new game; night 1 the ambush with the
contacts: the loud kill, a vacancy, Civilian Harm; night 2 the Map room and the strike at Morvane's head with the
recruit: a succession, an unsolved attack; dusk of night 3 a frame queued through StoryBridge.apply, saved in slot 1
at the HQ; then that night played on unsaved and its dawn written to expected_dawn.json; quit through the pause
menu); load (a fresh process: checks slot 1's version 6 and factions section, loads it, checks every piece
survived, plays the same night and checks the dawn equals the unsaved run's); clean. Saves go to
user://test_saves/qa_m11_restart, never user://saves.

    python tests/m11/qa_restart/run_restart_test.py [--godot <console exe>] [--window]

The Godot console executable comes from --godot or the GODOT_BIN environment variable. --window runs the
game in a window instead of --headless. Prints RESTART_TEST_M11 PASS and exits 0 when the save and load phases
both exit 0, else names the failure and exits 1 (2: no Godot).
"""
import argparse
import os
import pathlib
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parents[3]
SCENE = "res://tests/m11/qa_restart/restart_harness_m11.tscn"
SAVE_DIR = "user://test_saves/qa_m11_restart"
TIMEOUT_SECONDS = 220
SHOWN = ("QA_M11_RESTART", "[save]", "[night]", "[roster]", "[factions]", "ERROR", "WARNING", "SCRIPT ERROR")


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
            print("RESTART_TEST_M11 FAIL: the clean phase failed")
            return 1
        saved = run_phase(args.godot, "save", args.window)
        loaded = run_phase(args.godot, "load", args.window) if saved == 0 else None
    finally:
        run_phase(args.godot, "clean", args.window)
    passed = saved == 0 and loaded == 0
    print(f"RESTART_TEST_M11 {'PASS' if passed else 'FAIL'}: save phase exit {saved}, load phase exit {loaded}")
    return 0 if passed else 1


if __name__ == "__main__":
    sys.exit(main())
