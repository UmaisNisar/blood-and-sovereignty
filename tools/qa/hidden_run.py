"""Run Godot on a hidden Win32 desktop, silent, never in the owner's way (M14 plan, agent H).

Every non-headless game run in this project goes through this tool. A run here:
- starts on a separate desktop, "BasHidden" (CreateDesktopW), that is never switched to: no window ever shows on
  the owner's screen (Godot pulls off-screen --position windows back on screen, so positioning is not enough);
- always has `--audio-driver Dummy` (added if missing; any other driver is refused): no sound;
- gets input only as WM_KEYDOWN/WM_KEYUP posted to the game's own window (PostMessageW, real scan codes) and
  pictures only through PrintWindow: nothing touches the owner's keyboard, mouse or screen;
- lives in a kill-on-close job object: a hard timeout, the end of the run, an exception or even this script dying
  kills the game and every process it started;
- is watched: if any window of the run becomes the foreground window, or the hidden desktop becomes the input
  desktop, the run is killed and fails loudly;
- never sees the real user folder: the child's APPDATA is always a sandbox, by default a fresh temporary folder
  made for the run and deleted when it ends, so `user://` (saves, settings, logs) lives in the sandbox even when a
  harness forgets to redirect SaveManager. `run.user_dir` is the project's user folder in it: read harness output
  from there before the run ends. An explicit `--env APPDATA=<dir>` is kept afterwards.

Refused (exit 2, nothing launched): an exe under the production export folder (builds, then windows); the editor or
the project manager; an APPDATA equal to (or above) the real one; a scene or resource as a bare argument (Godot would
start it); more than one `--scene`/`-s`/`--script`; a run that starts neither a `--scene`/`-s` under res://tests/ or
res://tools/ nor an exported build (an exe with its `<name>.pck` beside it), so the title is never started from the
project.

CLI (PowerShell, project root; Godot args go after `--`):
    python tools/qa/hidden_run.py --self-test
    python tools/qa/hidden_run.py [--exe <exe>] [--timeout 120] [--env APPDATA=<dir>] [--keep-sandbox]
        [--wait-line <regex>] [--key <action|VK>[:<hold ms>]]... [--capture <png>] [--stop]
        -- --path . --scene res://tests/<harness>.tscn [-- <harness args>]
  The steps run in order: wait for the line, post the keys, capture, then wait for the game to exit (or kill it
  with --stop). The child's output is echoed, and the sandbox's user folder is printed first. Exit 0 = child exited
  0 (or --stop after all steps), 1 = failure, 2 = refused. --exe defaults to $env:GODOT_BIN (the console exe).
  Harnesses should write their PNGs to an absolute or res:// folder (reports/m14/...), which the sandbox keeps.

API:
    from hidden_run import HiddenRun
    with HiddenRun(["--path", ".", "--scene", "res://tests/x.tscn"], timeout=120) as run:
        run.wait_for_line(r"READY", 30)   # regex over the child's output; returns the match
        run.key("interact", 80)            # an input action from project.godot, or a VK code
        run.capture("reports/m14/x.png")   # PrintWindow -> PNG; returns (width, height, distinct colours)
        code = run.wait(30)                # exit code; raises on timeout or a foreground violation
        data = (run.user_dir / "test_saves").exists()  # user:// in the sandbox; gone after the `with`
    HiddenRun(..., env={"APPDATA": dir}) uses (and keeps) your sandbox; keep_sandbox=True keeps the temporary one.
    run.appdata is the sandbox APPDATA folder.
Limits: Windows only; keys carry no modifier state (GetKeyState is not faked); no mouse input.
"""
import argparse, atexit, ctypes, msvcrt, os, re, shutil, struct, subprocess, sys, tempfile, threading, time, zlib
from ctypes import wintypes as W
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DESKTOP = "BasHidden"
FIXTURE = "res://tests/m14/fixtures/hidden_run_fixture.tscn"
u32, k32, g32 = ctypes.WinDLL("user32", use_last_error=True), ctypes.WinDLL("kernel32", use_last_error=True), ctypes.WinDLL("gdi32")
for dll, name, res, args in [
        (u32, "CreateDesktopW", W.HANDLE, [W.LPCWSTR, W.LPCWSTR, ctypes.c_void_p, W.DWORD, W.DWORD, ctypes.c_void_p]),
        (u32, "OpenInputDesktop", W.HANDLE, [W.DWORD, W.BOOL, W.DWORD]),
        (u32, "GetUserObjectInformationW", W.BOOL, [W.HANDLE, ctypes.c_int, ctypes.c_void_p, W.DWORD, ctypes.c_void_p]),
        (u32, "CloseDesktop", W.BOOL, [W.HANDLE]), (u32, "GetForegroundWindow", W.HWND, []),
        (u32, "GetWindowThreadProcessId", W.DWORD, [W.HWND, ctypes.POINTER(W.DWORD)]),
        (u32, "PostMessageW", W.BOOL, [W.HWND, W.UINT, W.WPARAM, W.LPARAM]),
        (u32, "MapVirtualKeyW", W.UINT, [W.UINT, W.UINT]), (u32, "IsWindowVisible", W.BOOL, [W.HWND]),
        (u32, "GetClassNameW", ctypes.c_int, [W.HWND, W.LPWSTR, ctypes.c_int]),
        (u32, "GetClientRect", W.BOOL, [W.HWND, ctypes.POINTER(W.RECT)]),
        (u32, "PrintWindow", W.BOOL, [W.HWND, W.HDC, W.UINT]),
        (g32, "CreateCompatibleDC", W.HDC, [W.HDC]), (g32, "DeleteDC", W.BOOL, [W.HDC]),
        (g32, "CreateDIBSection", W.HANDLE, [W.HDC, ctypes.c_void_p, W.UINT, ctypes.c_void_p, W.HANDLE, W.DWORD]),
        (g32, "SelectObject", W.HANDLE, [W.HDC, W.HANDLE]), (g32, "DeleteObject", W.BOOL, [W.HANDLE]),
        (k32, "CreateProcessW", W.BOOL, [W.LPCWSTR, W.LPWSTR, ctypes.c_void_p, ctypes.c_void_p, W.BOOL, W.DWORD,
                                         ctypes.c_void_p, W.LPCWSTR, ctypes.c_void_p, ctypes.c_void_p]),
        (k32, "CreateJobObjectW", W.HANDLE, [ctypes.c_void_p, W.LPCWSTR]),
        (k32, "SetInformationJobObject", W.BOOL, [W.HANDLE, ctypes.c_int, ctypes.c_void_p, W.DWORD]),
        (k32, "QueryInformationJobObject", W.BOOL, [W.HANDLE, ctypes.c_int, ctypes.c_void_p, W.DWORD, ctypes.c_void_p]),
        (k32, "AssignProcessToJobObject", W.BOOL, [W.HANDLE, W.HANDLE]),
        (k32, "TerminateJobObject", W.BOOL, [W.HANDLE, W.UINT]), (k32, "ResumeThread", W.DWORD, [W.HANDLE]),
        (k32, "WaitForSingleObject", W.DWORD, [W.HANDLE, W.DWORD]),
        (k32, "GetExitCodeProcess", W.BOOL, [W.HANDLE, ctypes.POINTER(W.DWORD)]),
        (k32, "TerminateProcess", W.BOOL, [W.HANDLE, W.UINT]), (k32, "CloseHandle", W.BOOL, [W.HANDLE])]:
    getattr(dll, name).restype, getattr(dll, name).argtypes = res, args
ENUMPROC = ctypes.WINFUNCTYPE(W.BOOL, W.HWND, W.LPARAM)
u32.EnumDesktopWindows.argtypes = [W.HANDLE, ENUMPROC, W.LPARAM]
try:
    u32.SetProcessDpiAwarenessContext(ctypes.c_void_p(-4))  # real pixel sizes for GetClientRect/PrintWindow
except AttributeError:
    pass


class STARTUPINFO(ctypes.Structure):
    _fields_ = [("cb", W.DWORD), ("lpReserved", W.LPWSTR), ("lpDesktop", W.LPWSTR), ("lpTitle", W.LPWSTR)] + \
        [(n, W.DWORD) for n in ("x", "y", "xs", "ys", "xc", "yc", "fill", "dwFlags")] + \
        [("wShowWindow", W.WORD), ("cbReserved2", W.WORD), ("lpReserved2", ctypes.c_void_p),
         ("hStdInput", W.HANDLE), ("hStdOutput", W.HANDLE), ("hStdError", W.HANDLE)]


class PROCINFO(ctypes.Structure):
    _fields_ = [("hProcess", W.HANDLE), ("hThread", W.HANDLE), ("pid", W.DWORD), ("tid", W.DWORD)]


class Refused(Exception):
    """The run would break a safety rule; nothing was launched."""


class RunFailed(Exception):
    """The run broke a rule while running (foreground, timeout) or a step failed; the game was killed."""


# Godot keycodes (project.godot physical_keycode) to Windows virtual keys; letters, digits and space are equal.
_SPECIAL = {1: 0x1B, 2: 0x09, 4: 0x08, 5: 0x0D, 6: 0x0D, 7: 0x2D, 8: 0x2E, 13: 0x24, 14: 0x23, 15: 0x25, 16: 0x26,
            17: 0x27, 18: 0x28, 19: 0x21, 20: 0x22, 21: 0x10, 22: 0x11, 24: 0x12}
_SPECIAL.update({28 + i: 0x70 + i for i in range(12)})  # F1..F12


def action_vk(action, project=ROOT):
    """The VK of the first key bound to `action` in the project's input map."""
    text = (Path(project) / "project.godot").read_text(encoding="utf-8")
    found = re.search(r"^%s=\{(.*?)^\}" % re.escape(action), text, re.M | re.S)
    code = re.search(r'"physical_keycode":(\d+)', found.group(1)) if found else None
    if not code:
        raise ValueError("no key bound to action %r" % action)
    value = int(code.group(1))
    return _SPECIAL[value - 0x400000] if value >= 0x400000 else value


def check_launch(exe, args, env):
    """Validate (and complete) a launch; returns the final args. Raises Refused."""
    parts = [p.lower() for p in Path(exe).resolve().parts]
    if any(parts[i:i + 2] == ["builds", "windows"] for i in range(len(parts))):
        raise Refused("never launch the production export: " + str(exe))
    if not Path(exe).is_file():
        raise Refused("no such executable: " + str(exe))
    engine = list(args[:args.index("--")]) if "--" in args else list(args)
    tail = args[len(engine):]
    if any(a.startswith("--audio-driver") for a in engine):
        at = engine.index("--audio-driver") if "--audio-driver" in engine else -1
        if at < 0 or at + 1 >= len(engine) or engine[at + 1] != "Dummy":
            raise Refused("only --audio-driver Dummy is allowed: " + " ".join(engine))
    else:
        engine += ["--audio-driver", "Dummy"]
    if any(a in ("-e", "--editor", "-p", "--project-manager") for a in engine):
        raise Refused("never the editor or the project manager")
    if not os.environ.get("APPDATA") or not env.get("APPDATA"):
        raise Refused("every run needs a sandbox APPDATA (HiddenRun makes one) and the real one must be known")
    real, sandbox = Path(os.environ["APPDATA"]).resolve(), Path(env["APPDATA"]).resolve()
    if sandbox == real or real.is_relative_to(sandbox):
        raise Refused("APPDATA must be a sandbox, not the real one or above it: " + str(sandbox))
    flags = [i for i, a in enumerate(engine) if a in ("--scene", "-s", "--script") or a.startswith("--scene=")]
    if len(flags) > 1:
        raise Refused("only one --scene/-s/--script per run: " + " ".join(engine))
    values = {i + 1 for i in flags}
    for i, a in enumerate(engine):  # Godot starts any scene or resource given as a bare argument
        if i not in values and a.lower().endswith((".tscn", ".scn", ".escn", ".res", ".tres")):
            raise Refused("a scene or resource as a bare argument: " + a)
    started = engine[flags[0] + 1] if flags and flags[0] + 1 < len(engine) and "=" not in engine[flags[0]] else ""
    harness = started.startswith(("res://tests/", "res://tools/")) and ".." not in started
    if not harness and not Path(exe).with_suffix(".pck").is_file():
        raise Refused("needs one `--scene`/-s under res://tests/ or res://tools/, or an exported build (<exe>.pck)")
    final = engine + tail
    assert final[final.index("--audio-driver") + 1] == "Dummy"
    return final


class HiddenRun:
    def __init__(self, args, exe=None, timeout=120.0, env=None, cwd=ROOT, echo=False, project=ROOT,
                 keep_sandbox=False):
        self.exe = str(exe or os.environ.get("GODOT_BIN") or "")
        if not self.exe:
            raise Refused("no executable: pass exe or set GODOT_BIN")
        self.env = {k.upper(): str(v) for k, v in (env or {}).items()}  # Windows env names are case-insensitive
        self.project, self.echo = Path(project), echo
        self._own_sandbox = None
        if "APPDATA" not in self.env:  # the default: a fresh sandbox for this run only
            self._own_sandbox = tempfile.mkdtemp(prefix="bas_hidden_appdata_")
            self.env["APPDATA"] = self._own_sandbox
        self.keep_sandbox, self.appdata = keep_sandbox, Path(self.env["APPDATA"]).resolve()
        try:
            self.args = check_launch(self.exe, list(args), self.env)
        except Refused:
            self._remove_sandbox()
            raise
        self.lines, self._cursor, self._cond = [], 0, threading.Condition()
        self.failure, self.timed_out, self.hwnd, self._closed = None, False, None, False
        self._proc = self._job = self._desk = self._timer = None
        atexit.register(self.close)
        self.foreground_before = u32.GetForegroundWindow()
        self._desk = u32.CreateDesktopW(DESKTOP, None, None, 0, 0xF00FF, None)  # every right except SWITCHDESKTOP
        if not self._desk:
            raise OSError(ctypes.get_last_error(), "CreateDesktopW failed")
        self._job = k32.CreateJobObjectW(None, None)
        info = (ctypes.c_byte * 144)()  # JOBOBJECT_EXTENDED_LIMIT_INFORMATION (x64); LimitFlags at offset 16
        struct.pack_into("<I", info, 16, 0x2000)  # JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE
        if not k32.SetInformationJobObject(self._job, 9, info, 144):
            raise OSError(ctypes.get_last_error(), "SetInformationJobObject failed")
        self._start(cwd)
        threading.Thread(target=self._read, daemon=True).start()
        threading.Thread(target=self._watch, daemon=True).start()
        self._timer = threading.Timer(timeout, self._kill, ("hard timeout after %ss" % timeout, True))
        self._timer.daemon = True
        self._timer.start()

    def _start(self, cwd):
        read_fd, write_fd = os.pipe()
        out = msvcrt.get_osfhandle(write_fd)
        os.set_handle_inheritable(out, True)
        si = STARTUPINFO(cb=ctypes.sizeof(STARTUPINFO), lpDesktop="WinSta0\\" + DESKTOP, dwFlags=0x100)
        si.hStdInput, si.hStdOutput, si.hStdError = None, out, out
        env = dict(os.environ, **self.env)
        block = ctypes.create_unicode_buffer("".join("%s=%s\0" % kv for kv in sorted(env.items())) + "\0")
        cmd = ctypes.create_unicode_buffer(subprocess.list2cmdline([self.exe] + self.args))
        pi = PROCINFO()
        flags = 0x4 | 0x400 | 0x08000000  # SUSPENDED | UNICODE_ENVIRONMENT | NO_WINDOW
        ok = k32.CreateProcessW(None, cmd, None, None, True, flags, block, str(cwd), ctypes.byref(si), ctypes.byref(pi))
        os.close(write_fd)
        if not ok:
            os.close(read_fd)
            raise OSError(ctypes.get_last_error(), "CreateProcessW failed")
        if not k32.AssignProcessToJobObject(self._job, pi.hProcess):
            k32.TerminateProcess(pi.hProcess, 1)
            raise OSError(ctypes.get_last_error(), "AssignProcessToJobObject failed")
        k32.ResumeThread(pi.hThread)
        k32.CloseHandle(pi.hThread)
        self._proc, self.pid, self._out = pi.hProcess, pi.pid, os.fdopen(read_fd, "rb")

    def _read(self):
        for raw in self._out:
            line = raw.decode("utf-8", "replace").rstrip("\r\n")
            if self.echo:
                print("  | " + line, flush=True)
            with self._cond:
                self.lines.append(line)
                self._cond.notify_all()

    def pids(self):
        buf = (ctypes.c_uint64 * 66)()
        if not k32.QueryInformationJobObject(self._job, 3, buf, ctypes.sizeof(buf), None):
            return set()
        return {buf[1 + i] for i in range(buf[0] >> 32)}

    def _pid_of(self, hwnd):
        pid = W.DWORD()
        u32.GetWindowThreadProcessId(hwnd, ctypes.byref(pid))
        return pid.value

    def _watch(self):
        name = ctypes.create_unicode_buffer(64)
        while not self._closed and self.running():
            fg = u32.GetForegroundWindow()
            if fg and (fg == self.hwnd or self._pid_of(fg) in self.pids()):
                self._kill("FOREGROUND VIOLATION: window %#x of the run became the foreground window" % fg, True)
            desk = u32.OpenInputDesktop(0, False, 0x1)
            if desk:
                got = u32.GetUserObjectInformationW(desk, 2, name, ctypes.sizeof(name), None)
                u32.CloseDesktop(desk)
                if got and name.value == DESKTOP:
                    self._kill("FOREGROUND VIOLATION: the hidden desktop became the input desktop", True)
            time.sleep(0.02)

    def _kill(self, reason=None, loud=False):
        if reason and not self.failure:
            self.failure = reason
            self.timed_out = reason.startswith("hard timeout")
            if loud:
                print("hidden_run: KILLED: " + reason, file=sys.stderr, flush=True)
        k32.TerminateJobObject(self._job, 1)

    def running(self):
        return k32.WaitForSingleObject(self._proc, 0) == 0x102

    def _check(self):
        if self.failure:
            raise RunFailed(self.failure)

    def wait_for_line(self, pattern, timeout=30.0):
        """Wait for an output line (after the last matched one) matching the regex; returns the match."""
        regex, end = re.compile(pattern), time.monotonic() + timeout
        with self._cond:
            while True:
                for i in range(self._cursor, len(self.lines)):
                    found = regex.search(self.lines[i])
                    if found:
                        self._cursor = i + 1
                        return found
                self._cursor = len(self.lines)
                self._check()
                left = end - time.monotonic()
                if left <= 0 or (not self.running() and not self._cond.wait(0.5)):
                    raise RunFailed("no line matching %r within %ss" % (pattern, timeout))
                self._cond.wait(min(left, 0.2))

    def window(self, timeout=30.0):
        """The game's top-level window on the hidden desktop (class Engine preferred)."""
        end = time.monotonic() + timeout
        while time.monotonic() < end:
            self._check()
            found, pids, cls = [], self.pids(), ctypes.create_unicode_buffer(64)

            def visit(hwnd, _):
                if u32.IsWindowVisible(hwnd) and self._pid_of(hwnd) in pids:
                    u32.GetClassNameW(hwnd, cls, 64)
                    found.append((cls.value != "Engine", hwnd))
                return True
            u32.EnumDesktopWindows(self._desk, ENUMPROC(visit), 0)
            if found:
                self.hwnd = sorted(found)[0][1]
                return self.hwnd
            time.sleep(0.1)
        raise RunFailed("no game window on the hidden desktop within %ss" % timeout)

    def key(self, action_or_vk, hold_ms=80):
        """Press and release a key in the game's window: an input action name or a VK code."""
        vk = action_or_vk if isinstance(action_or_vk, int) else action_vk(action_or_vk, self.project)
        sc = u32.MapVirtualKeyW(vk, 4)  # MAPVK_VK_TO_VSC_EX: E0/E1 prefix in the high byte = extended key
        lp = 1 | ((sc & 0xFF) << 16) | ((1 << 24) if sc >> 8 in (0xE0, 0xE1) else 0)
        hwnd = self.hwnd or self.window()
        if not u32.PostMessageW(hwnd, 0x100, vk, lp):
            raise RunFailed("PostMessageW(WM_KEYDOWN) failed: %d" % ctypes.get_last_error())
        time.sleep(hold_ms / 1000.0)  # the hold itself, not a wait for a condition
        u32.PostMessageW(hwnd, 0x101, vk, lp | (1 << 30) | (1 << 31))
        self._check()

    def capture(self, path):
        """PrintWindow the client area to a PNG; returns (width, height, distinct colours)."""
        hwnd = self.hwnd or self.window()
        rect = W.RECT()
        u32.GetClientRect(hwnd, ctypes.byref(rect))
        w, h = rect.right, rect.bottom
        if w <= 0 or h <= 0:
            raise RunFailed("the game window has no client area")
        bmi = struct.pack("<IiiHHIIiiII", 40, w, -h, 1, 32, 0, 0, 0, 0, 0, 0)
        bits, dc = ctypes.c_void_p(), g32.CreateCompatibleDC(None)
        dib = g32.CreateDIBSection(dc, bmi, 0, ctypes.byref(bits), None, 0)
        old = g32.SelectObject(dc, dib)
        try:
            if not u32.PrintWindow(hwnd, dc, 3):  # PW_CLIENTONLY | PW_RENDERFULLCONTENT
                raise RunFailed("PrintWindow failed")
            bgra = ctypes.string_at(bits, w * h * 4)
        finally:
            g32.SelectObject(dc, old)
            g32.DeleteObject(dib)
            g32.DeleteDC(dc)
        rgb = bytearray(w * h * 3)
        rgb[0::3], rgb[1::3], rgb[2::3] = bgra[2::4], bgra[1::4], bgra[0::4]
        rows = b"".join(b"\0" + rgb[y * w * 3:(y + 1) * w * 3] for y in range(h))
        chunk = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
        Path(path).parent.mkdir(parents=True, exist_ok=True)
        Path(path).write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
                               + chunk(b"IDAT", zlib.compress(rows, 6)) + chunk(b"IEND", b""))
        return w, h, len(set(memoryview(bgra).cast("I")[::7]))

    def wait(self, timeout=60.0):
        """The child's exit code; kills it and raises RunFailed if it outlives `timeout` or broke a rule."""
        if k32.WaitForSingleObject(self._proc, int(timeout * 1000)) == 0x102:
            self._kill("did not exit within %ss" % timeout)
        self._check()
        code = W.DWORD()
        k32.GetExitCodeProcess(self._proc, ctypes.byref(code))
        return code.value

    def close(self):
        """Kill the game and everything it started; idempotent."""
        if self._closed:
            return
        self._closed = True
        if self._timer:
            self._timer.cancel()
        if self._job:
            k32.TerminateJobObject(self._job, 1)
        if self._proc:
            k32.WaitForSingleObject(self._proc, 5000)
        end = time.monotonic() + 5
        while self._job and self.pids() and time.monotonic() < end:
            time.sleep(0.05)  # every process of the run gone before the sandbox is deleted (bounded)
        for handle in (self._proc, self._job):
            if handle:
                k32.CloseHandle(handle)
        if self._desk:
            u32.CloseDesktop(self._desk)
        self._remove_sandbox()

    @property
    def user_dir(self):
        """The game's user:// folder inside the sandbox: the project's custom user folder if the build made one
        (the owner-review build), else Godot/app_userdata/<config/name>."""
        text = (self.project / "project.godot").read_text(encoding="utf-8")
        name = re.search(r'^config/name="(.*)"', text, re.M)
        default = self.appdata / "Godot" / "app_userdata" / re.sub(r'[:/\\?*"|%<>]', "_", name.group(1) if name else "")
        customs = [self.appdata / c for c in re.findall(r'^config/custom_user_dir_name[.\w]*="(.*)"', text, re.M)]
        return next((d for d in [default] + customs if d.is_dir()), default)

    def _remove_sandbox(self):
        """Delete the temporary sandbox this run made (never one the caller passed), unless keep_sandbox."""
        if self._own_sandbox and not self.keep_sandbox:
            end = time.monotonic() + 5
            while os.path.exists(self._own_sandbox) and time.monotonic() < end:
                shutil.rmtree(self._own_sandbox, ignore_errors=True)  # a killed game's files can stay locked briefly
                if os.path.exists(self._own_sandbox):
                    time.sleep(0.1)
            if os.path.exists(self._own_sandbox):
                print("hidden_run: WARNING: could not delete the sandbox " + self._own_sandbox, file=sys.stderr)
            self._own_sandbox = None

    def __enter__(self):
        return self

    def __exit__(self, *exc):
        self.close()



def self_test():
    out = ROOT / "reports" / "m14" / "hidden_run"
    with HiddenRun(["--path", str(ROOT), "--scene", FIXTURE, "--", "--write-marker"], timeout=90, echo=True) as run:
        godot_user = Path(run.wait_for_line(r"HIDDEN_RUN_USER_DIR (.+)$", 60).group(1).strip()).resolve()
        audio = run.wait_for_line(r"HIDDEN_RUN_AUDIO (\S+)", 60).group(1)
        run.wait_for_line(r"HIDDEN_RUN_READY", 60)
        hwnd = run.window(30)
        first = run.capture(out / "self_test_before.png")
        run.key("interact")
        run.wait_for_line(r"HIDDEN_RUN_ACTION interact", 10)
        run.wait_for_line(r"HIDDEN_RUN_REDRAWN", 10)
        before, end = (out / "self_test_before.png").read_bytes(), time.monotonic() + 5
        while run.capture(out / "self_test_after.png") and (out / "self_test_after.png").read_bytes() == before \
                and time.monotonic() < end:
            time.sleep(0.05)  # poll (bounded) until the presented frame shows the change
        run.key("cancel")
        code = run.wait(20)
        user_dir, marker = run.user_dir.resolve(), (run.user_dir / "hidden_run_marker.txt").is_file()
    real = Path(os.environ["APPDATA"]).resolve()
    checks = [("user:// is the sandbox's (%s)" % godot_user, godot_user == user_dir
               and godot_user.is_relative_to(run.appdata) and not godot_user.is_relative_to(real)),
              ("the harness's file is readable at run.user_dir before cleanup", marker),
              ("the temporary sandbox is deleted afterwards", not run.appdata.exists()),
              ("audio driver is Dummy (%s)" % audio, audio == "Dummy"),
              ("window %#x found on the hidden desktop" % hwnd, bool(hwnd)),
              ("capture is a real image: %dx%d, %d colours sampled" % first, first[2] >= 4),
              ("capture changed after the key", before != (out / "self_test_after.png").read_bytes()),
              ("never the foreground (owner's foreground before %#x, after %#x)"
               % (run.foreground_before or 0, u32.GetForegroundWindow() or 0), run.failure is None),
              ("game exited 0 on cancel (%d)" % code, code == 0)]
    for text, ok in checks:
        print(("PASS " if ok else "FAIL ") + text)
    print("HIDDEN_RUN_SELF_TEST " + ("PASS" if all(ok for _, ok in checks) else "FAIL") + ": " + str(out))
    return 0 if all(ok for _, ok in checks) else 1


def main(argv):
    rest = argv[argv.index("--") + 1:] if "--" in argv else []
    p = argparse.ArgumentParser(description="Run Godot hidden and silent (see the top of this file).")
    p.add_argument("--self-test", action="store_true")
    p.add_argument("--exe")
    p.add_argument("--timeout", type=float, default=120.0)
    p.add_argument("--env", action="append", default=[], help="KEY=VALUE for the child only")
    p.add_argument("--wait-line")
    p.add_argument("--key", action="append", default=[], help="action or VK, optionally :hold_ms")
    p.add_argument("--capture")
    p.add_argument("--stop", action="store_true", help="kill the game after the steps")
    p.add_argument("--keep-sandbox", action="store_true", help="keep the temporary sandbox APPDATA afterwards")
    opts = p.parse_args(argv[:argv.index("--")] if "--" in argv else argv)
    try:
        if opts.self_test:
            return self_test()
        env = dict(kv.split("=", 1) for kv in opts.env)
        with HiddenRun(rest, exe=opts.exe, timeout=opts.timeout, env=env, echo=True,
                       keep_sandbox=opts.keep_sandbox) as run:
            print("hidden_run: sandbox APPDATA %s (%s afterwards); user:// is %s" % (
                run.appdata, "kept" if opts.keep_sandbox or not run._own_sandbox else "deleted", run.user_dir), flush=True)
            if opts.wait_line:
                run.wait_for_line(opts.wait_line, opts.timeout)
            for spec in opts.key:
                name, _, hold = spec.partition(":")
                run.key(int(name, 0) if name[:1].isdigit() else name, int(hold or 80))
            if opts.capture:
                print("hidden_run: captured %dx%d (%d colours sampled) to %s" % (run.capture(opts.capture) + (opts.capture,)))
            if opts.stop:
                run.close()
                return 1 if run.failure else 0
            code = run.wait(opts.timeout)
        print("hidden_run: exit %d" % code)
        return 0 if code == 0 else 1
    except Refused as error:
        print("hidden_run: REFUSED: %s" % error, file=sys.stderr)
        return 2
    except RunFailed as error:
        print("hidden_run: FAILED: %s" % error, file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
