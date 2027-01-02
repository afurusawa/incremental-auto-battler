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
        # Anchor to the lower body: a release flash can cover the head and shift
        # the centroid without the hero moving.
        hero = {"x": (min(p[0] for p in points) + max(p[0] for p in points)) / 2 if points else -1,
                "y": max(p[1] for p in points) - 12 if points else -1, "pixels": len(points)}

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
                                         int(hero["x"]) + 12, int(hero["y"]) - 8), gold) if points else 0
        hero["base"] = {
            "health_pixels": count((545, 155, 607, 180), green),
            "selection_pixels": count((545, 190, 566, 235), gold),
            "inspection_pixels": count((545, 190, 566, 235), blue),
        }
        # Locate moving troop bodies in the battle region, rather than assuming fixed enemies.
        for team, predicate in [
            ("red_troops", lambda r, g, b: r > 200 and g < 130 and b < 130),
            ("blue_troops", lambda r, g, b: 100 < r < 190 and 150 < g < 230 and b > 230),
        ]:
            pixels = set()
            for y in range(270, 405):
                for x in range(440, 710):
                    offset = (y * width + x) * 4
                    b, g, r = raw[offset:offset + 3]
                    if predicate(r, g, b):
                        pixels.add((x, y))
            bodies = []
            while pixels:
                group = [pixels.pop()]
                for x, y in group:
                    for neighbor in [(x-1, y), (x+1, y), (x, y-1), (x, y+1)]:
                        if neighbor in pixels:
                            pixels.remove(neighbor)
                            group.append(neighbor)
                if len(group) > 30:
                    bodies.append({"x": round(sum(p[0] for p in group) / len(group)),
                                   "y": round(sum(p[1] for p in group) / len(group)), "pixels": len(group)})
            hero[team] = sorted(bodies, key=lambda body: body["x"])
        return hero


def require(condition: bool, message: str) -> None:
    if not condition:
        raise RuntimeError(message)


def journey(desktop: Desktop, evidence: Path, events: list[dict]) -> None:
    for frame in range(30):
        boot = desktop.screenshot(evidence / f"00-launch-{frame:02d}.png")
        if boot["pixels"] >= 50:
            break
        time.sleep(0.25)
    else:
        raise RuntimeError("Game did not reach its visible READY state")

    def record(action: str, name: str, allow_absent: bool = False) -> dict:
        shot = evidence / (name + ".png")
        hero = desktop.screenshot(shot)
        # Damage briefly replaces the hero's cyan color with a white flash.
        for retry in range(1, 4):
            if allow_absent or hero["pixels"] >= 50:
                break
            time.sleep(0.08)
            shot = evidence / f"{name}-retry-{retry}.png"
            hero = desktop.screenshot(shot)
        require(allow_absent or hero["pixels"] >= 50, "Cyan hero not distinguishable in the captured scene")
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
    desktop.key("D", 0.9)
    previous = record("Move to open ground beside the troop route", "03-open-ground")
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
    time.sleep(4.3)
    require(same(start, record("Wait until first wave has passed the starting ring", "12-no-stale-order")), "Old destination resumed after restart")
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
    for mode_key, mode in [("1", "wasd"), ("2", "click")]:
        prefix = "18-combat-" + mode
        desktop.key(mode_key)
        desktop.key("R", 0.03, pause=0.03)
        initial = record("Fresh lane: two full bases, hero, Wave 0 and no target", prefix + "-reset")
        time.sleep(1.0)
        idle = record("Wait without a hero attack order", prefix + "-idle")
        require(idle["base"]["selection_pixels"] < 10, "Idle hero selected the enemy base")
        desktop.click(576, 192)
        selected = record("Left-click enemy base: target in WASD, inspect only in Right-click", prefix + "-inspect")
        if mode == "wasd":
            require(selected["base"]["selection_pixels"] > 10, "WASD failed to target enemy base")
            desktop.key("W", 0.9, pause=0.05)
        else:
            require(selected["base"]["selection_pixels"] < 10, "Inspection issued an attack order")
            desktop.click(576, 192, right=True)
            time.sleep(1.0)
        active = record("Move into range of selected base; inspect attack feedback", prefix + "-active")
        require(active["y"] < initial["y"] - 35, "Hero did not move toward the out-of-range base")
        require(active["base"]["selection_pixels"] > 10, "Enemy base target was lost")
        desktop.click(576, 490)
        record("Inspect Home base while preserving the active enemy-base attack order", prefix + "-ally-inspection")
        time.sleep(0.8)
        record("Observe projectile, base health loss and retained attack target", prefix + "-damage")
        if mode == "click":
            desktop.click(410, 315, right=True)
            plain = record("Ground order clears the target and moves without attacking", prefix + "-plain")
            require(plain["base"]["selection_pixels"] < 10, "Ground move retained direct base attack")
            desktop.key("R")
            desktop.key("A")
            record("A arms attack-move", prefix + "-armed")
            desktop.click(800, 205)
            time.sleep(1.1)
            record("A plus ground follows route and can engage an enemy in range", prefix + "-attack-move")
            desktop.key("A")
            desktop.key("ESC")
            record("Escape cancels armed A while preserving the current order", prefix + "-cancel")
            desktop.key("A")
            desktop.click(410, 315, right=True)
            record("Right-click replaces armed A with a ground order", prefix + "-override")
            desktop.key("R")
            desktop.key("A")
            desktop.click(576, 192)
            direct = record("A plus enemy-base click gives a direct order", prefix + "-a-enemy")
            require(direct["base"]["selection_pixels"] > 10, "A-click failed to target enemy base")
        desktop.key("R")
        record("Restart clears the entire battle and attack order", prefix + "-restart")

    desktop.key("1")
    desktop.key("R")
    time.sleep(6.5)
    troops = record("First wave advances and fights without a hero attack command", "18-lane-first-wave")
    require(len(troops["red_troops"]) >= 2 and len(troops["blue_troops"]) >= 2,
            "Could not distinguish both troop teams in the first fight")
    enemy = troops["red_troops"][0]
    desktop.click(enemy["x"], enemy["y"])
    record("Target and inspect a moving enemy troop", "18-lane-enemy-troop")
    ally = troops["blue_troops"][-1]
    desktop.click(ally["x"], ally["y"])
    record("Inspect an allied troop without replacing the enemy target", "18-lane-ally-troop")
    time.sleep(4.0)
    record("Observe a later scheduled wave joining the battle", "18-lane-later-wave")

    desktop.key("R")
    desktop.key("W", 2.0)
    time.sleep(7.0)
    defeated = record("Stand at the enemy wave entry until hero defeat; inspect countdown and zero health",
                      "18-lane-hero-defeated", allow_absent=True)
    require(defeated["pixels"] < 50, "Hero remained visible in the intended defeat fixture")
    time.sleep(1.0)
    record("Respawn countdown while army and clock continue", "18-lane-respawn-wait", allow_absent=True)
    time.sleep(3.2)
    restored = record("Hero respawns at home while battle continues", "18-lane-respawned")
    require(abs(restored["x"] - 576) < 4 and restored["y"] > 410, "Hero failed to respawn at home")
    desktop.key("R")
    record("Restart after respawn clears troops, wave time, and damage", "18-lane-reset")


def tuning_journey(desktop: Desktop, record) -> None:
    desktop.key("1")
    desktop.key("R")
    desktop.key("D", 0.3)
    moved = record("Default wind-up; move before editing", "19-windup-default")
    desktop.click(1000, 312)
    desktop.key("A", control=True)
    for key in ["0", "PERIOD", "4", "ENTER"]:
        desktop.key(key, 0.03, pause=0.03)
    edited = record("Enter 0.40s without steering or restarting", "19-windup-edited")
    require(abs(edited["x"] - moved["x"]) < 3 and abs(edited["y"] - moved["y"]) < 3,
            "Wind-up editing steered or restarted the hero")
    desktop.click(800, 320)
    desktop.key("R")
    record("Restart preserves 0.40s in field and header", "19-windup-restarted")
    desktop.key("2")
    desktop.key("R")
    record("Changing modes preserves 0.40s", "19-windup-other-mode")
    desktop.click(990, 362)
    record("Reset restores 0.15s", "19-windup-reset")


def picking_journey(desktop: Desktop, record) -> None:
    desktop.key("1")
    desktop.key("R")
    desktop.click(597, 208)
    selected = record("Pick the visible enemy base at the edge of its body/footprint", "20-picking-wasd")
    require(selected["base"]["selection_pixels"] > 10, "Base edge click did not target it")
    desktop.key("2")
    desktop.key("R")
    desktop.click(597, 208)
    record("Same base edge only inspects in Right-click mode", "20-picking-inspect")
    desktop.click(597, 208, right=True)
    direct = record("Right-click base edge gives a direct order", "20-picking-direct")
    require(direct["base"]["selection_pixels"] > 10, "Base edge right-click missed")
    desktop.key("R")
    desktop.key("A")
    desktop.click(597, 208)
    record("A-click base edge gives a direct order", "20-picking-a-click")
    desktop.key("R")
    desktop.click(610, 208, right=True)
    outside = record("Ground outside the base remains a ground order", "20-picking-outside")
    require(outside["base"]["selection_pixels"] < 10, "Ground outside base targeted it")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--doctor", action="store_true", help="Check platform and pinned engine without launching")
    parser.add_argument("--scene-fixtures", action="store_true", help="Render controlled lane fixtures with engine-injected input")
    args = parser.parse_args()
    if os.name != "nt":
        print("FAIL: native rendered verification requires Windows and an unlocked desktop")
        return 1
    binary, version = checked_engine()
    if args.scene_fixtures:
        stamp = datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%S%fZ")
        evidence = ROOT / ".scratch/verify-game" / (stamp + "-scene-fixtures")
        evidence.mkdir(parents=True)
        print(f"Evidence: {evidence}", flush=True)
        with (evidence / "engine.log").open("w", encoding="utf-8") as log:
            completed = subprocess.run(
                [binary, "--path", str(ROOT / "game"), "--script", "res://tests/test_lane_scene.gd", "--", "--capture"],
                stdout=log, stderr=subprocess.STDOUT, timeout=45, creationflags=subprocess.CREATE_NO_WINDOW,
            )
        output = (evidence / "engine.log").read_text(encoding="utf-8")
        passed = (completed.returncode == 0 and re.search(r"^Lane scene: [1-9][0-9]* passed, 0 failed$", output, re.M)
                  and not re.search(r"^\s*(SCRIPT ERROR:|ERROR:|Parse Error:)", output, re.M))
        (evidence / "result.json").write_text(json.dumps({"passed": bool(passed), "input": "engine-injected", "fixture_states": True}, indent=2))
        print(output)
        return 0 if passed else 1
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
