#!/usr/bin/env python3
"""Drive an owned Godot window with native Windows input; preserve PNG evidence."""

import argparse
import ctypes as c
from ctypes import wintypes as w
from datetime import datetime, timezone
import json
import os
from pathlib import Path
import re
import struct
import subprocess
import sys
import time
import zlib

ROOT = Path(__file__).resolve().parents[4]
sys.path.insert(0, str(ROOT / "scripts"))
from godot import checked_engine


class Keyboard(c.Structure):
    _fields_ = [("vk", w.WORD), ("scan", w.WORD), ("flags", w.DWORD),
                ("time", w.DWORD), ("extra", c.c_size_t)]


class Mouse(c.Structure):
    _fields_ = [("dx", w.LONG), ("dy", w.LONG), ("data", w.DWORD),
                ("flags", w.DWORD), ("time", w.DWORD), ("extra", c.c_size_t)]


class InputUnion(c.Union):
    _fields_ = [("keyboard", Keyboard), ("mouse", Mouse)]


class Input(c.Structure):
    _anonymous_ = ("value",)
    _fields_ = [("type", w.DWORD), ("value", InputUnion)]


class BitmapInfo(c.Structure):
    _fields_ = [("size", w.DWORD), ("width", w.LONG), ("height", w.LONG),
                ("planes", w.WORD), ("bits", w.WORD), ("compression", w.DWORD),
                ("image_size", w.DWORD), ("xppm", w.LONG), ("yppm", w.LONG),
                ("colors", w.DWORD), ("important", w.DWORD)]


class Desktop:
    """Native input and screenshots, scoped to the subprocess window."""

    def __init__(self, process: subprocess.Popen):
        self.process = process
        self.user = c.WinDLL("user32", use_last_error=True)
        self.gdi = c.WinDLL("gdi32", use_last_error=True)
        self.user.SetProcessDPIAware()
        self.user.GetForegroundWindow.restype = w.HWND
        self.user.GetDC.argtypes = [w.HWND]
        self.user.GetDC.restype = w.HDC
        self.user.ReleaseDC.argtypes = [w.HWND, w.HDC]
        self.user.SetForegroundWindow.argtypes = [w.HWND]
        self.user.ShowWindow.argtypes = [w.HWND, c.c_int]
        self.user.BringWindowToTop.argtypes = [w.HWND]
        self.user.SetFocus.argtypes = [w.HWND]
        self.user.SetActiveWindow.argtypes = [w.HWND]
        self.user.AttachThreadInput.argtypes = [w.DWORD, w.DWORD, w.BOOL]
        self.user.IsWindowVisible.argtypes = [w.HWND]
        self.user.GetWindowThreadProcessId.argtypes = [w.HWND, c.POINTER(w.DWORD)]
        self.user.GetClientRect.argtypes = [w.HWND, c.POINTER(w.RECT)]
        self.user.ClientToScreen.argtypes = [w.HWND, c.POINTER(w.POINT)]
        self.user.SendInput.argtypes = [w.UINT, c.POINTER(Input), c.c_int]
        self.user.GetAsyncKeyState.argtypes = [c.c_int]
        self.user.GetAsyncKeyState.restype = w.SHORT
        self.gdi.CreateCompatibleDC.argtypes = [w.HDC]
        self.gdi.CreateCompatibleDC.restype = w.HDC
        self.gdi.CreateCompatibleBitmap.argtypes = [w.HDC, c.c_int, c.c_int]
        self.gdi.CreateCompatibleBitmap.restype = w.HBITMAP
        self.gdi.SelectObject.argtypes = [w.HDC, w.HGDIOBJ]
        self.gdi.SelectObject.restype = w.HGDIOBJ
        self.gdi.BitBlt.argtypes = [w.HDC, c.c_int, c.c_int, c.c_int, c.c_int,
                                    w.HDC, c.c_int, c.c_int, w.DWORD]
        self.gdi.GetDIBits.argtypes = [w.HDC, w.HBITMAP, w.UINT, w.UINT,
                                      c.c_void_p, c.POINTER(BitmapInfo), w.UINT]
        self.gdi.DeleteObject.argtypes = [w.HGDIOBJ]
        self.gdi.DeleteDC.argtypes = [w.HDC]
        self.hwnd = None
        callback_type = c.WINFUNCTYPE(w.BOOL, w.HWND, w.LPARAM)

        def candidate(hwnd, _):
            pid = w.DWORD()
            self.user.GetWindowThreadProcessId(hwnd, c.byref(pid))
            if pid.value == process.pid and self.user.IsWindowVisible(hwnd):
                self.hwnd = hwnd
            return True

        callback = callback_type(candidate)
        self.user.EnumWindows.argtypes = [callback_type, w.LPARAM]
        deadline = time.monotonic() + 15
        while self.hwnd is None and time.monotonic() < deadline:
            if process.poll() is not None:
                raise RuntimeError("Godot exited before exposing its game window")
            self.user.EnumWindows(callback, 0)
            time.sleep(0.1)
        if self.hwnd is None:
            raise RuntimeError("Owned game window did not appear within 15 seconds")
        # Windows can deny a background caller's focus request. Temporarily join
        # the foreground input queue to activate only the window we just created.
        foreground = self.user.GetForegroundWindow()
        foreground_thread = self.user.GetWindowThreadProcessId(foreground, None)
        own_thread = c.WinDLL("kernel32").GetCurrentThreadId()
        attached = self.user.AttachThreadInput(own_thread, foreground_thread, True)
        try:
            self.user.ShowWindow(self.hwnd, 9)
            self.user.BringWindowToTop(self.hwnd)
            self.user.SetActiveWindow(self.hwnd)
            self.user.SetForegroundWindow(self.hwnd)
            self.user.SetFocus(self.hwnd)
        finally:
            if attached:
                self.user.AttachThreadInput(own_thread, foreground_thread, False)
        time.sleep(0.4)
        self.doctor()

    def doctor(self) -> None:
        pid = w.DWORD()
        self.user.GetWindowThreadProcessId(self.hwnd, c.byref(pid))
        rect = w.RECT()
        self.user.GetClientRect(self.hwnd, c.byref(rect))
        if self.process.poll() is not None or pid.value != self.process.pid:
            raise RuntimeError("The verification process no longer owns the window")
        if (rect.right, rect.bottom) != (1152, 720):
            raise RuntimeError("Verification requires a 1152x720 client area")
        if self.user.GetForegroundWindow() != self.hwnd:
            raise RuntimeError("Game lost focus; stop rather than send input to another app")

    def _send(self, event: Input) -> None:
        self.doctor()
        if self.user.SendInput(1, c.byref(event), c.sizeof(Input)) != 1:
            raise c.WinError(c.get_last_error())

    def key(self, key: str, seconds: float = 0.1, pause: float = 0.2, control: bool = False) -> None:
        named_keys = {"ENTER": 0x0D, "ESC": 0x1B, "PERIOD": 0xBE}
        vk = named_keys[key.upper()] if key.upper() in named_keys else ord(key.upper())
        scan = self.user.MapVirtualKeyW(vk, 0)
        down = Input(type=1, keyboard=Keyboard(scan=scan, flags=8))
        up = Input(type=1, keyboard=Keyboard(scan=scan, flags=10))
        ctrl_scan = self.user.MapVirtualKeyW(0x11, 0)
        try:
            if control:
                self._send(Input(type=1, keyboard=Keyboard(scan=ctrl_scan, flags=8)))
            self._send(down)
            time.sleep(seconds)
        finally:
            # Release even if focus changes, so a failed run cannot strand a held key.
            released = self.user.SendInput(1, c.byref(up), c.sizeof(Input)) == 1
            if control:
                ctrl_up = Input(type=1, keyboard=Keyboard(scan=ctrl_scan, flags=10))
                released = (self.user.SendInput(1, c.byref(ctrl_up), c.sizeof(Input)) == 1) and released
            if not released:
                raise c.WinError(c.get_last_error())
        time.sleep(pause)
        if self.user.GetAsyncKeyState(vk) & 0x8000:
            raise RuntimeError(f"{key} is still held at the desktop after release; input was interrupted")

    def click(self, x: int, y: int, right: bool = False) -> None:
        self.doctor()
        point = w.POINT(x, y)
        self.user.ClientToScreen(self.hwnd, c.byref(point))
        if not self.user.SetCursorPos(point.x, point.y):
            raise c.WinError(c.get_last_error())
        down, up = (8, 16) if right else (2, 4)
        self._send(Input(type=0, mouse=Mouse(flags=down)))
        try:
            time.sleep(0.05)
        finally:
            self.user.SendInput(1, c.byref(Input(type=0, mouse=Mouse(flags=up))), c.sizeof(Input))
        time.sleep(0.15)

    def screenshot(self, path: Path) -> dict:
        self.doctor()
        width, height = 1152, 720
        origin = w.POINT(0, 0)
        self.user.ClientToScreen(self.hwnd, c.byref(origin))
        screen = self.user.GetDC(None)
        memory = self.gdi.CreateCompatibleDC(screen)
        bitmap = self.gdi.CreateCompatibleBitmap(screen, width, height)
        old = self.gdi.SelectObject(memory, bitmap)
        data = c.create_string_buffer(width * height * 4)
        info = BitmapInfo(size=c.sizeof(BitmapInfo), width=width, height=-height, planes=1, bits=32)
        try:
            if not self.gdi.BitBlt(memory, 0, 0, width, height, screen, origin.x, origin.y, 0x00CC0020):
                raise c.WinError(c.get_last_error())
            self.gdi.SelectObject(memory, old)
            if self.gdi.GetDIBits(memory, bitmap, 0, height, data, c.byref(info), 0) != height:
                raise RuntimeError("Could not capture the game client area")
        finally:
            self.gdi.DeleteObject(bitmap)
            self.gdi.DeleteDC(memory)
            self.user.ReleaseDC(None, screen)
        raw = data.raw
        rgb = bytearray(width * height * 3)
        rgb[0::3], rgb[1::3], rgb[2::3] = raw[2::4], raw[1::4], raw[0::4]

        def chunk(kind: bytes, value: bytes) -> bytes:
            return struct.pack(">I", len(value)) + kind + value + struct.pack(">I", zlib.crc32(kind + value))

        rows = b"".join(b"\0" + rgb[y * width * 3:(y + 1) * width * 3] for y in range(height))
        path.write_bytes(
            b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">2I5B", width, height, 8, 2, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress(rows)) + chunk(b"IEND", b"")
        )
        # Observe the cyan hero in the actual screenshot, without reading game state.
        points = []
        for y in range(135, 545):
            for x in range(200, 950):
                index = (y * width + x) * 4
                blue, green, red = raw[index:index + 3]
                if red < 100 and green > 180 and blue > 180:
                    points.append((x, y))
        if len(points) < 50:
            raise RuntimeError("Cyan hero not distinguishable in the captured scene")
        # Anchor to the lower body: a release flash can cover the head and shift
        # the centroid without the hero moving.
        hero = {"x": (min(p[0] for p in points) + max(p[0] for p in points)) / 2,
                "y": max(p[1] for p in points) - 12, "pixels": len(points)}

        def count(box, color):
            total = 0
            for y in range(box[1], box[3]):
                for x in range(box[0], box[2]):
                    index = (y * width + x) * 4
                    blue, green, red = raw[index:index + 3]
                    total += color(red, green, blue)
            return total

        gold = lambda r, g, b: r > 200 and g > 140 and b < 110
        green = lambda r, g, b: 70 < r < 200 and g > 200 and b < 150
        blue = lambda r, g, b: r < 100 and 70 < g < 170 and b > 200
        hero["release_pixels"] = count((int(hero["x"]) - 12, int(hero["y"]) - 28,
                                         int(hero["x"]) + 12, int(hero["y"]) - 8), gold)
        hero["enemies"] = {}
        for letter, x, foot_y in [("A", 496, 360), ("B", 656, 338), ("C", 576, 252)]:
            hero["enemies"][letter] = {
                "health_pixels": count((x - 32, foot_y - 80, x + 32, foot_y - 20), green),
                "selection_pixels": count((x - 25, foot_y - 14, x + 25, foot_y + 20), gold),
                "inspection_pixels": count((x - 30, foot_y - 16, x + 30, foot_y + 22), blue),
            }
        return hero


def require(condition: bool, message: str) -> None:
    if not condition:
        raise RuntimeError(message)


def journey(desktop: Desktop, evidence: Path, events: list[dict]) -> None:
    def record(action: str, name: str) -> dict:
        shot = evidence / (name + ".png")
        hero = desktop.screenshot(shot)
        events.append({"action": action, "screenshot": shot.name, "hero": hero,
                       "utc": datetime.now(timezone.utc).isoformat()})
        (evidence / "actions.json").write_text(json.dumps(events, indent=2), encoding="utf-8")
        return hero

    def same(left: dict, right: dict) -> bool:
        return abs(left["x"] - right["x"]) < 3 and abs(left["y"] - right["y"]) < 3

    start = record("Launch to READY with WASD selected", "01-ready")
    desktop.key("D", 0.25)
    require(same(start, record("D before Start", "02-before-start")), "Movement began before Start")
    desktop.key("ENTER")
    record("Enter starts WASD attempt", "03-start")
    previous = start
    for key, axis, sign in [("D", "x", 1), ("W", "y", -1), ("A", "x", -1), ("S", "y", 1)]:
        desktop.key(key, 0.45)
        current = record(f"Hold {key} for 0.45 seconds, then release", "04-wasd-" + key.lower())
        require(sign * (current[axis] - previous[axis]) > 20, key + " did not steer the visible hero")
        previous = current
    time.sleep(0.3)
    require(same(previous, record("All movement keys released", "05-release")), "Hero moved after release")
    desktop.click(850, 260, right=True)
    require(same(previous, record("Right-click in WASD mode", "06-wasd-ignore-click")), "WASD accepted a destination")
    desktop.click(260, 622)
    record("Select Right-click with its button before restart", "07-select-click")
    desktop.click(1040, 622)
    require(same(start, record("Click Restart button", "08-button-restart")), "Restart did not restore the starting position")
    desktop.key("D", 0.3)
    require(same(start, record("D in right-click mode", "09-ignore-key")), "Right-click mode accepted WASD input")
    desktop.click(850, 260, right=True)
    moved = record("Right-click visible ground", "10-ground-click")
    require(moved["x"] > start["x"] + 10, "Ground click did not move the hero")
    desktop.key("R")
    require(same(start, record("R during a pending destination", "11-key-restart")), "R did not reset the hero")
    time.sleep(3.0)
    require(same(start, record("Wait three seconds after restart", "12-no-stale-order")), "Old destination resumed after restart")
    desktop.click(390, 300, right=True)
    time.sleep(2.5)
    arrived = record("New ground click after restart; wait for arrival", "13-arrive")
    require(arrived["x"] < start["x"] - 100, "Chosen right-click mode did not survive restart")
    time.sleep(0.5)
    require(same(arrived, record("Wait at destination", "14-stopped")), "Hero did not stop at the destination")
    desktop.key("1")
    desktop.key("ENTER")
    require(same(start, record("1 selects WASD; Enter restarts", "15-key-select-wasd")), "Keyboard mode selection and start failed")
    desktop.key("D", 0.4)
    require(record("D after selecting WASD", "16-wasd-again")["x"] > start["x"] + 20, "WASD selection did not apply")
    desktop.click(100, 622)
    desktop.key("2")
    desktop.key("R")
    desktop.click(850, 260, right=True)
    require(record("WASD button, then 2 and R choose Right-click", "17-key-select-click")["x"] > start["x"] + 10,
            "Keyboard Right-click selection did not apply")
    combat_journey(desktop, record)
    tuning_journey(desktop, record)
    picking_journey(desktop, record)


def combat_journey(desktop: Desktop, record) -> None:
    def wait_for_release(prefix: str) -> dict:
        deadline = time.monotonic() + 2.5
        frame = 0
        while time.monotonic() < deadline:
            frame += 1
            observed = record("Wait for the rendered gold release flash", f"{prefix}-release-{frame:02d}")
            if observed["release_pixels"] > 15:
                return observed
            time.sleep(0.03)
        raise RuntimeError("No visible shot-release flash within 2.5 seconds")

    for mode_key, mode in [("1", "wasd"), ("2", "click")]:
        prefix = "18-combat-" + mode
        desktop.key(mode_key)
        desktop.key("R", 0.03, pause=0.03)
        initial = record(f"Restart in {mode}; show fresh health and no target", prefix + "-reset")
        require(initial["enemies"]["A"]["health_pixels"] > 30, "Fresh enemy health bar is not visible")
        time.sleep(1.3)
        idle = record("Wait with no attack command", prefix + "-idle")
        require(all(idle["enemies"][name]["health_pixels"] >= initial["enemies"][name]["health_pixels"] - 3
                    for name in ["A", "B", "C"]), "A stopped hero attacked without an explicit order")
        require(all(idle["enemies"][name]["selection_pixels"] < 10 for name in ["A", "B", "C"]),
                "An enemy received an automatic target marker")

        if mode == "wasd":
            desktop.click(576, 252)
            selected = record("Left-click out-of-range Enemy C to inspect and target", prefix + "-select-c")
            require(selected["enemies"]["C"]["selection_pixels"] > 30,
                    "WASD left-click did not mark the selected attack target")
            desktop.key("W", 0.5, pause=0.0)
            moving = record("Move into range while the selected target remains active", prefix + "-moving")
            require(moving["y"] < selected["y"] - 10, "WASD did not move toward the selected target")
            released = wait_for_release(prefix)
            require(released["enemies"]["C"]["selection_pixels"] > 30,
                    "The WASD attack target was lost during movement")
            time.sleep(0.2)
            damaged = record("Selected enemy loses health while WASD attack is active", prefix + "-damage")
            require(damaged["enemies"]["C"]["health_pixels"] < selected["enemies"]["C"]["health_pixels"] - 5,
                    "Selected out-of-range enemy did not take visible damage after entering range")
            desktop.click(800, 320)
            empty = record("Left-click empty ground clears inspection but keeps attack target", prefix + "-empty")
            require(empty["enemies"]["C"]["selection_pixels"] > 30,
                    "Empty-ground inspection click cleared the WASD attack target")
        else:
            desktop.click(656, 325)
            inspected = record("Left-click Enemy B for details only", prefix + "-inspect-b")
            require(inspected["enemies"]["B"]["inspection_pixels"] > 20,
                    "Right-click mode did not show the unit inspection ring")
            require(inspected["enemies"]["B"]["selection_pixels"] < 10,
                    "Ordinary left-click issued an attack order in right-click mode")
            desktop.click(576, 252, right=True)
            released = wait_for_release(prefix + "-direct")
            require(released["y"] < inspected["y"] - 15,
                    "Right-click enemy order did not move the hero toward the out-of-range target")
            require(released["enemies"]["C"]["selection_pixels"] > 30,
                    "Direct attack order did not show its enemy target")
            time.sleep(0.2)
            damaged = record("Direct attack order reaches range and damages Enemy C", prefix + "-direct-damage")
            require(damaged["enemies"]["C"]["health_pixels"] < initial["enemies"]["C"]["health_pixels"] - 5,
                    "Right-click direct order did not visibly damage its target")

            desktop.key("R", 0.03, pause=0.03)
            route_start = record("Restart before a plain ground move", prefix + "-plain-reset")
            desktop.click(410, 315, right=True)
            time.sleep(1.8)
            plain_move = record("Right-click ground route passes near an enemy without attacking", prefix + "-plain-move")
            require(plain_move["x"] < route_start["x"] - 80, "Right-click ground did not move toward its destination")
            require(plain_move["enemies"]["A"]["health_pixels"] >= route_start["enemies"]["A"]["health_pixels"] - 3,
                    "Plain right-click movement attacked an enemy along its route")

            desktop.key("R", 0.03, pause=0.03)
            desktop.key("A")
            armed = record("A arms one attack-move click", prefix + "-attack-move-armed")
            desktop.click(800, 205)
            order = record("A+left-click ground begins attack-move", prefix + "-attack-move")
            require(order["enemies"]["A"]["selection_pixels"] > 30,
                    "Attack-move did not engage the nearest enemy already in range")
            released = wait_for_release(prefix + "-attack-move")
            time.sleep(0.2)
            damage = record("Attack-move releases a shot at the first in-range enemy", prefix + "-attack-move-damage")
            require(damage["enemies"]["A"]["health_pixels"] < initial["enemies"]["A"]["health_pixels"] - 5,
                    "Attack-move did not visibly damage its first in-range enemy")

            desktop.key("R", 0.03, pause=0.03)
            desktop.key("A")
            desktop.click(656, 325)
            direct = record("A+left-click enemy issues a direct attack order", prefix + "-a-click-enemy")
            require(direct["enemies"]["B"]["selection_pixels"] > 30,
                    "A+left-click enemy did not mark that unit as the direct target")
            wait_for_release(prefix + "-a-click")

            desktop.key("A")
            armed_cancel = record("A arms another attack-move command", prefix + "-cancel-armed")
            desktop.key("ESC")
            cancelled = record("Escape cancels the armed attack-move command", prefix + "-cancelled")
            require(cancelled["enemies"]["B"]["selection_pixels"] > 30,
                    "Cancelling attack-move removed the active direct attack order")

            desktop.key("A")
            armed_right = record("A arms attack-move before a right-click override", prefix + "-right-override-armed")
            desktop.click(410, 315, right=True)
            override = record("Right-click cancels A and performs the ground move", prefix + "-right-override")
            require(override["x"] < armed_right["x"] - 10,
                    "Right-click did not replace the armed attack-move with a ground move")
            require(override["enemies"]["B"]["selection_pixels"] < 10,
                    "Right-click ground override did not clear the direct attack target")

        desktop.key("R", 0.03, pause=0.03)
        reset = record("Restart restores health, hero position, and empty target state", prefix + "-restart")
        require(all(reset["enemies"][name]["health_pixels"] >= initial["enemies"][name]["health_pixels"] - 3
                    for name in ["A", "B", "C"]), "Restart failed to restore enemy health")
        require(abs(reset["x"] - initial["x"]) < 3 and abs(reset["y"] - initial["y"]) < 3,
                "Combat restart failed to restore the hero")


def tuning_journey(desktop: Desktop, record) -> None:
    desktop.key("1")
    desktop.key("R")
    desktop.key("D", 0.3)
    moved = record("Default 0.15s wind-up; move before editing", "19-windup-default")
    desktop.click(1000, 300)
    desktop.key("A", control=True)
    for key in ["0", "PERIOD", "4", "ENTER"]:
        desktop.key(key, 0.03, pause=0.03)
    edited = record("Type 0.40 and confirm with Enter; attempt must not restart", "19-windup-edited")
    require(abs(edited["x"] - moved["x"]) < 3 and abs(edited["y"] - moved["y"]) < 3,
            "Editing the wind-up triggered steering or restarted the attempt")
    desktop.click(800, 320)
    desktop.key("R")
    record("Restart keeps 0.40s wind-up; inspect the field and header", "19-windup-restarted")
    desktop.key("2")
    desktop.key("R")
    record("Right-click mode keeps 0.40s wind-up", "19-windup-other-mode")
    desktop.click(990, 350)
    record("Reset wind-up restores the default 0.15s", "19-windup-reset")


def picking_journey(desktop: Desktop, record) -> None:
    desktop.key("1")
    desktop.key("R")
    desktop.click(517, 359)
    wasd = record("Click beside Enemy A's body, inside its ring footprint", "20-picking-wasd")
    require(wasd["enemies"]["A"]["selection_pixels"] > 30,
            "WASD click inside the enlarged footprint did not target A")
    desktop.key("2")
    desktop.key("R")
    desktop.click(517, 359)
    inspected = record("Left-click the same footprint for inspection only", "20-picking-inspect")
    require(inspected["enemies"]["A"]["inspection_pixels"] > 20
            and inspected["enemies"]["A"]["selection_pixels"] < 10,
            "Right-click mode footprint inspection did not remain separate from targeting")
    desktop.click(517, 359, right=True)
    direct = record("Right-click the footprint to attack Enemy A", "20-picking-direct")
    require(direct["enemies"]["A"]["selection_pixels"] > 30,
            "Right-click inside the footprint became a ground move")
    desktop.key("R")
    desktop.key("A")
    desktop.click(517, 359)
    armed = record("A-click the footprint to directly attack Enemy A", "20-picking-a-click")
    require(armed["enemies"]["A"]["selection_pixels"] > 30,
            "A-click inside the footprint failed to target the enemy")
    desktop.key("R")
    desktop.click(523, 359, right=True)
    ground = record("Right-click beyond the footprint remains a ground move", "20-picking-outside")
    require(ground["enemies"]["A"]["selection_pixels"] < 10,
            "Ground beyond the footprint incorrectly targeted the enemy")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--doctor", action="store_true", help="Check platform and pinned engine without launching")
    args = parser.parse_args()
    if os.name != "nt":
        print("FAIL: native rendered verification requires Windows and an unlocked desktop")
        return 1
    binary, version = checked_engine()
    if args.doctor:
        print(f"PASS: Windows; pinned standard Godot {version} at {binary}")
        print("The journey also checks its live PID, foreground window, and client size before every action.")
        return 0
    stamp = datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%S%fZ")
    evidence = ROOT / ".scratch/verify-game" / stamp
    evidence.mkdir(parents=True)
    print(f"Evidence: {evidence}", flush=True)
    lock = ROOT / ".scratch/verify-game/active.lock"
    process = None
    events: list[dict] = []
    result = {"version": version, "evidence": str(evidence), "passed": False,
              "human_playtest": "not performed", "performance": "not measured"}
    try:
        owned_lock = lock.open("x", encoding="utf-8")
    except FileExistsError:
        print(f"FAIL: another verification run owns {lock}. Inspect it before removing a stale lock.")
        return 1
    with owned_lock, (evidence / "engine.log").open("w", encoding="utf-8") as log:
        try:
            owned_lock.write(str(os.getpid()))
            owned_lock.flush()
            process = subprocess.Popen(
                [binary, "--path", str(ROOT / "game"), "--resolution", "1152x720", "--position", "80,80"],
                stdout=log, stderr=subprocess.STDOUT, creationflags=subprocess.CREATE_NO_WINDOW,
            )
            result["pid"] = process.pid
            (evidence / "result.json").write_text(json.dumps(result, indent=2), encoding="utf-8")
            desktop = Desktop(process)
            journey(desktop, evidence, events)
            result["passed"] = True
        except Exception as error:
            result["error"] = str(error)
            print("FAIL:", error)
        finally:
            if process is not None:
                if process.poll() is None:
                    process.terminate()
                try:
                    process.wait(timeout=5)
                except subprocess.TimeoutExpired:
                    process.kill()
                    process.wait(timeout=5)
                result["process_stopped"] = process.poll() is not None
    lock.unlink()
    if re.search(r"^\s*(SCRIPT ERROR:|ERROR:|Parse Error:)", (evidence / "engine.log").read_text(encoding="utf-8"), re.M):
        result["passed"] = False
        result["error"] = "Engine logged a script or runtime error"
    result["screenshots_preserved"] = len(list(evidence.glob("*.png")))
    (evidence / "result.json").write_text(json.dumps(result, indent=2), encoding="utf-8")
    print(json.dumps(result, indent=2))
    return 0 if result["passed"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
