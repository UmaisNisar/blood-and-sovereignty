"""QA M14: the abilities' restart test (plan 4A), two real Godot processes.

Runs tests/m14/qa_restart/restart_harness_m14.tscn (launched with --scene, so the harness is the started scene and
the title it instances never reads or writes the player's settings) four times: clean; save (New Game, the quay,
Blood Veil used, rest and save at the quay bench (no `vitals` in the file), quit through the pause menu); load (a
fresh process: Continue from the title; Health full, no cooldown, the bar's three abilities, Blood Veil usable at
once); clean. (Plan 4C, G2 and G3 removed Blood, the Bolt and the Frenzy.) Saves go to user://test_saves/m14_qa/restart only, settings to user://test_settings/m14_qa/restart.cfg
only; the player's own saves and settings file are never touched.

    python tests/m14/qa_restart/run_restart_test.py [--godot <console exe>]

The Godot console executable comes from --godot or the GODOT_BIN environment variable. Always headless (M14: never
a visible window). Prints RESTART_TEST_M14 PASS and exits 0 when the save and load phases both exit
0, else names the failure and exits 1 (2: no Godot).
"""
import argparse
import os
import pathlib
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parents[3]
SCENE = "res://tests/m14/qa_restart/restart_harness_m14.tscn"
TIMEOUT_SECONDS = 200
SHOWN = ("QA_M14_RESTART", "ERROR", "WARNING", "SCRIPT ERROR")


def run_phase(godot: str, phase: str) -> int:
    command = [godot, "--headless"]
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
    args = parser.parse_args()
    sys.stdout.reconfigure(errors="replace")
    if not args.godot or not pathlib.Path(args.godot).is_file():
        print("Set GODOT_BIN or pass --godot <path to the Godot console executable>.")
        return 2
    saved = loaded = None
    try:
        if run_phase(args.godot, "clean") != 0:
            print("RESTART_TEST_M14 FAIL: the clean phase failed")
            return 1
        saved = run_phase(args.godot, "save")
        loaded = run_phase(args.godot, "load") if saved == 0 else None
    finally:
        run_phase(args.godot, "clean")
    passed = saved == 0 and loaded == 0
    print(f"RESTART_TEST_M14 {'PASS' if passed else 'FAIL'}: save phase exit {saved}, load phase exit {loaded}")
    return 0 if passed else 1


if __name__ == "__main__":
    sys.exit(main())
