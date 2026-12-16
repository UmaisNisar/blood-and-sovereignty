"""QA M12: the restart test of the audio settings (M12 plan G5), two real Godot processes.

Runs tests/m12/qa_restart/restart_harness_m12.tscn four times: clean; set (a fresh process: the harness sets a
test settings path, boots the game's Main under itself, changes the four volumes and Mute through the real audio
settings screen with injected keys, closes it, which writes the file, and quits through the pause menu); check (a
fresh process: Audio's path starts empty and a harness-instanced Main leaves it empty; the harness then loads the
test file and checks the volumes, Mute and the AudioServer buses); clean. Settings go to
user://test_settings/qa_m12_restart/ only, saves to user://test_saves/qa_m12_restart; the player's own settings
file and saves are never touched.

    python tests/m12/qa_restart/run_restart_test.py [--godot <console exe>] [--window]

The Godot console executable comes from --godot or the GODOT_BIN environment variable. --window runs the
game in a window instead of --headless. Prints RESTART_TEST_M12 PASS and exits 0 when the set and check phases
both exit 0, else names the failure and exits 1 (2: no Godot).
"""
import argparse
import os
import pathlib
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parents[3]
SCENE = "res://tests/m12/qa_restart/restart_harness_m12.tscn"
SETTINGS = "user://test_settings/qa_m12_restart/audio.cfg"
SAVE_DIR = "user://test_saves/qa_m12_restart"
TIMEOUT_SECONDS = 140
SHOWN = ("QA_M12_RESTART", "ERROR", "WARNING", "SCRIPT ERROR")


def run_phase(godot: str, phase: str, window: bool) -> int:
    command = [godot]
    if not window:
        command.append("--headless")
    command += ["--path", str(ROOT), "--scene", SCENE, "--", f"--phase={phase}", f"--settings={SETTINGS}",
                f"--save-dir={SAVE_DIR}"]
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
    wrote = checked = None
    try:
        if run_phase(args.godot, "clean", args.window) != 0:
            print("RESTART_TEST_M12 FAIL: the clean phase failed")
            return 1
        wrote = run_phase(args.godot, "set", args.window)
        checked = run_phase(args.godot, "check", args.window) if wrote == 0 else None
    finally:
        run_phase(args.godot, "clean", args.window)
    passed = wrote == 0 and checked == 0
    print(f"RESTART_TEST_M12 {'PASS' if passed else 'FAIL'}: set phase exit {wrote}, check phase exit {checked}")
    return 0 if passed else 1


if __name__ == "__main__":
    sys.exit(main())
