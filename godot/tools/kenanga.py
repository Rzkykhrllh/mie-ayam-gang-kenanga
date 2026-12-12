#!/usr/bin/env python3
"""Agent feedback loop for the Godot build: start the game, act on it, look at it.

Run from anywhere. Godot comes from $GODOT, or `godot` on PATH.

  kenanga.py start [--size WxH]   Open the game window with the agent bridge (detached).
  kenanga.py stop                 Close it.
  kenanga.py status               Show if the bridge answers.
  kenanga.py ui                   List visible buttons and labels: label, center, rect.
  kenanga.py state                Print the station, timers, tickets and bowls as JSON.
  kenanga.py tap TARGET           Tap a control. TARGET: label text, "x,y" or @bowl.
  kenanga.py drag FROM TO         Drag between two targets (same forms as tap).
  kenanga.py shot [PATH]          Save a PNG. Pixels match tap coordinates.
  kenanga.py advance SECONDS      Move the shift clock forward.
  kenanga.py clock live|frozen    Real-time clock, or agent-driven clock (default).
  kenanga.py eval EXPR            Run a Godot Expression on the kitchen node,
                                  e.g. "shift.station" or "take_order(0)".
  kenanga.py resize WxH           Resize the window and restart the shift.
  kenanga.py reset                Restart the shift.
  kenanga.py wait [FRAMES]        Let frames pass.
  kenanga.py log                  Print the Godot log of the running bridge.
  kenanga.py test                 Run the headless test scripts in tests/.
  kenanga.py capture [DIR]        Render every station to PNGs (tools/capture_stations.gd).

Files go to godot/.agent/ (ignored by git).
"""

import json
import os
import shutil
import signal
import socket
import subprocess
import sys
import time
from pathlib import Path

PROJECT = Path(__file__).resolve().parent.parent
WORK = PROJECT / ".agent"
PID_FILE = WORK / "bridge.pid"
LOG_FILE = WORK / "bridge.log"
PORT = int(os.environ.get("KENANGA_PORT", "6510"))
TESTS = ["tests/rebus_smoke.gd", "tests/kitchen_smoke.gd", "tests/layout_geometry.gd"]


def godot() -> str:
    found = os.environ.get("GODOT") or shutil.which("godot")
    if not found:
        sys.exit("Godot not found. Set $GODOT or put `godot` on PATH.")
    return found


def send(request: dict, timeout: float = 30.0) -> dict:
    try:
        with socket.create_connection(("127.0.0.1", PORT), timeout=timeout) as conn:
            conn.sendall((json.dumps(request) + "\n").encode())
            data = b""
            while not data.endswith(b"\n"):
                chunk = conn.recv(65536)
                if not chunk:
                    break
                data += chunk
    except OSError as error:
        sys.exit(f"Bridge not reachable on port {PORT} ({error}). Run `kenanga.py start`.")
    return json.loads(data)


def reachable() -> bool:
    try:
        with socket.create_connection(("127.0.0.1", PORT), timeout=0.5):
            return True
    except OSError:
        return False


def parse_size(text: str) -> tuple[int, int]:
    width, _, height = text.partition("x")
    if not (width.isdigit() and height.isdigit()):
        sys.exit(f"Size must be WxH, got {text!r}.")
    return int(width), int(height)


def start(args: list[str]) -> int:
    if reachable():
        print(f"Bridge already runs on port {PORT}.")
        return 0
    WORK.mkdir(exist_ok=True)
    command = [godot(), "--path", str(PROJECT)]
    if args[:1] == ["--size"] and len(args) > 1:
        width, height = parse_size(args[1])
        command += ["--resolution", f"{width}x{height}"]
    command += ["--script", "tools/agent_bridge.gd", "--", "--port", str(PORT)]
    with LOG_FILE.open("w") as log:
        process = subprocess.Popen(command, stdout=log, stderr=subprocess.STDOUT, start_new_session=True)
    PID_FILE.write_text(str(process.pid))
    for _ in range(120):
        if process.poll() is not None:
            print(LOG_FILE.read_text())
            sys.exit("Godot exited before the bridge was ready.")
        if reachable():
            print(f"Bridge ready on port {PORT} (pid {process.pid}). Log: {LOG_FILE}")
            return 0
        time.sleep(0.25)
    sys.exit(f"Bridge did not answer in 30 s. Log: {LOG_FILE}")


def stop() -> int:
    if reachable():
        send({"cmd": "quit"}, timeout=5)
    if PID_FILE.exists():
        pid = int(PID_FILE.read_text())
        for _ in range(20):
            try:
                os.kill(pid, 0)
            except ProcessLookupError:
                break
            time.sleep(0.25)
        else:
            os.kill(pid, signal.SIGTERM)
        PID_FILE.unlink()
    print("Bridge stopped.")
    return 0


def run_godot(script: str, extra: list[str], headless: bool) -> int:
    command = [godot()] + (["--headless"] if headless else []) + ["--path", str(PROJECT), "--script", script]
    return subprocess.run(command + extra).returncode


def test() -> int:
    failed = [script for script in TESTS if run_godot(script, [], headless=True) != 0]
    print("FAILED: " + ", ".join(failed) if failed else f"All {len(TESTS)} test scripts pass.")
    return 1 if failed else 0


def show(reply: dict) -> int:
    if not reply.get("ok"):
        print("error: " + reply.get("error", "unknown"), file=sys.stderr)
        return 1
    reply.pop("ok")
    if "controls" in reply:
        print(f"screen {reply['size']}")
        for item in reply["controls"]:
            flags = (" disabled" if item["disabled"] else "") + (" pressed" if item.get("pressed") else "")
            x, y = item["center"]
            print(f"{item['kind']:<14} {x:>4},{y:<4} {item['label']!r}{flags}")
    else:
        print(json.dumps(reply, indent=2, ensure_ascii=False))
    return 0


def main(argv: list[str]) -> int:
    if not argv or argv[0] in ("-h", "--help", "help"):
        print(__doc__)
        return 0
    cmd, args = argv[0], argv[1:]
    if cmd == "start":
        return start(args)
    if cmd == "stop":
        return stop()
    if cmd == "status":
        return show(send({"cmd": "ping"})) if reachable() else (print("Bridge is not running."), 1)[1]
    if cmd == "log":
        print(LOG_FILE.read_text() if LOG_FILE.exists() else "No log yet.")
        return 0
    if cmd == "test":
        return test()
    if cmd == "capture":
        out = Path(args[0]).resolve() if args else WORK / "captures"
        return run_godot("tools/capture_stations.gd", ["--", str(out)], headless=False)
    if cmd in ("ui", "state", "reset"):
        return show(send({"cmd": cmd}))
    if cmd == "tap" and len(args) == 1:
        return show(send({"cmd": "tap", "target": args[0]}))
    if cmd == "drag" and len(args) == 2:
        return show(send({"cmd": "drag", "from": args[0], "to": args[1]}))
    if cmd == "shot":
        path = Path(args[0]) if args else WORK / "shots" / time.strftime("%Y%m%d-%H%M%S.png")
        return show(send({"cmd": "shot", "path": str(path.resolve())}))
    if cmd == "advance" and len(args) == 1:
        return show(send({"cmd": "advance", "seconds": float(args[0])}))
    if cmd == "clock" and args in (["live"], ["frozen"]):
        return show(send({"cmd": "clock", "mode": args[0]}))
    if cmd == "eval" and len(args) == 1:
        return show(send({"cmd": "eval", "expr": args[0]}))
    if cmd == "resize" and len(args) == 1:
        width, height = parse_size(args[0])
        return show(send({"cmd": "resize", "width": width, "height": height}))
    if cmd == "wait":
        return show(send({"cmd": "wait", "frames": int(args[0]) if args else 1}))
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
