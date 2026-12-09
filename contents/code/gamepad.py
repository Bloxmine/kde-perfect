#!/usr/bin/env python3
"""Wait for one game controller action and print it, for Perfect Menu.

    gamepad.py WAIT_MS [HELD DELAY_MS]

Reads every /dev/input/js* (the kernel's joystick interface; no extra packages).
Prints one of: up down left right a b x y lb rb start select
and exits, or prints nothing after WAIT_MS. Prints "nodevice" when there is no controller.

The menu runs this again after each action while it is open. Opening a joystick device
reports what is held right now, so when HELD (the last action, from a stick or the d-pad) is
still held, it waits DELAY_MS and prints it again: that is how holding a direction repeats.
"""
import array
import fcntl
import glob
import os
import select
import struct
import sys
import time

EVENT = struct.Struct("IhBB")       # time (ms), value, type, number
BUTTON, AXIS, INIT = 0x01, 0x02, 0x80
THRESHOLD = 16000                    # how far a stick goes before it counts
DIRECTIONS = {"up", "down", "left", "right"}

# the kernel tells which key and axis each joystick button and axis number stands for
JSIOCGAXMAP = 0x80406A32             # _IOR('j', 0x32, __u8[64])
JSIOCGBTNMAP = 0x84006A34            # _IOR('j', 0x34, __u16[512])
KEYS = {0x130: "a", 0x131: "b", 0x133: "x", 0x134: "y", 0x136: "lb", 0x137: "rb",
        0x13A: "select", 0x13B: "start",
        0x220: "up", 0x221: "down", 0x222: "left", 0x223: "right"}      # BTN_DPAD_*
STICK_X, STICK_Y, HAT_X, HAT_Y = 0x00, 0x01, 0x10, 0x11
# when the kernel won't say: the usual Xbox-style numbering
FALLBACK_BUTTONS = ["a", "b", "x", "y", "lb", "rb", "select", "start"]
FALLBACK_AXES = {0: STICK_X, 1: STICK_Y, 6: HAT_X, 7: HAT_Y}


def maps(fd):
    """(button number → action, axis number → ABS code) for one device."""
    try:
        btn = array.array("H", [0] * 512)
        fcntl.ioctl(fd, JSIOCGBTNMAP, btn, True)
        ax = array.array("B", [0] * 64)
        fcntl.ioctl(fd, JSIOCGAXMAP, ax, True)
        buttons = {i: KEYS[code] for i, code in enumerate(btn) if code in KEYS}
        axes = {i: code for i, code in enumerate(ax) if code in (STICK_X, STICK_Y, HAT_X, HAT_Y)}
        if buttons:
            return buttons, axes
    except OSError:
        pass
    return dict(enumerate(FALLBACK_BUTTONS)), FALLBACK_AXES


def direction(code, value):
    """Left stick and d-pad hat → a direction, or None in the middle."""
    if code in (STICK_X, HAT_X):
        return "left" if value < -THRESHOLD else "right" if value > THRESHOLD else None
    if code in (STICK_Y, HAT_Y):
        return "up" if value < -THRESHOLD else "down" if value > THRESHOLD else None
    return None


def main():
    wait = int(sys.argv[1]) / 1000 if len(sys.argv) > 1 else 2.0
    held = sys.argv[2] if len(sys.argv) > 2 else ""
    delay = int(sys.argv[3]) / 1000 if len(sys.argv) > 3 else 0.35

    pads = {}
    for path in sorted(glob.glob(os.environ.get("PERFECTMENU_JOYSTICKS", "/dev/input/js*"))):
        try:
            fd = os.open(path, os.O_RDONLY | os.O_NONBLOCK)
        except OSError:
            continue
        buttons, axes = maps(fd)
        pads[fd] = {"buttons": buttons, "axes": axes, "axis": {}, "down": set()}
    if not pads:
        print("nodevice")
        return

    def still_held():
        for p in pads.values():
            if held in p["down"]:
                return True
            if any(direction(p["axes"].get(a), v) == held for a, v in p["axis"].items()):
                return True
        return False

    start = time.monotonic()
    repeat_at = None
    first = True
    while True:
        now = time.monotonic()
        if repeat_at is not None and now >= repeat_at:
            if still_held():
                print(held)
                return
            repeat_at = None
        left = start + wait - now
        if left <= 0:
            return
        timeout = left if repeat_at is None else min(left, repeat_at - now)
        ready, _, _ = select.select(list(pads), [], [], timeout)
        for fd in ready:
            pad = pads[fd]
            while True:
                try:
                    data = os.read(fd, EVENT.size * 64)
                except BlockingIOError:
                    break
                except OSError:
                    data = b""
                if not data:
                    break
                for i in range(0, len(data) - EVENT.size + 1, EVENT.size):
                    _, value, kind, number = EVENT.unpack_from(data, i)
                    init = bool(kind & INIT)
                    kind &= ~INIT
                    if kind == AXIS:
                        code = pad["axes"].get(number)
                        before = direction(code, pad["axis"].get(number, 0))
                        pad["axis"][number] = value
                        after = direction(code, value)
                        if not init and after and after != before:
                            print(after)
                            return
                    elif kind == BUTTON:
                        action = pad["buttons"].get(number)
                        if not action:
                            continue
                        if value:
                            pad["down"].add(action)
                        else:
                            pad["down"].discard(action)
                        if value and not init:
                            print(action)
                            return
        # what is held right now arrives first: a direction held since last time repeats
        if first:
            first = False
            if held in DIRECTIONS and still_held():
                repeat_at = start + delay


if __name__ == "__main__":
    main()
