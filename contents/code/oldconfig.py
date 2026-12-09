#!/usr/bin/env python3
"""Settings Perfect Menu saved before it became a containment (version 0.5 and older).

Usage: oldconfig.py APPLET_ID

An applet keeps its settings in [..][Applets][ID][Configuration][Group]; a containment keeps
them in [..][Applets][ID][Group]. This prints the old groups of applet ID as JSON:
{"General": {"key": "value", ...}, ...}, with KConfig's escapes undone. Values stay strings:
lists keep their "a,b\\,c" form, for the menu to split by the entry's type. Prints {} when
there is nothing to bring over.
"""
import glob
import json
import os
import re
import sys

PLUGIN = "io.github.bloxmine.perfectmenu"


def unescape(v):
    out, i = [], 0
    while i < len(v):
        c = v[i]
        if c == "\\" and i + 1 < len(v):
            n = v[i + 1]
            if n in "nrts\\":
                out.append({"n": "\n", "r": "\r", "t": "\t", "s": " ", "\\": "\\"}[n])
                i += 2
                continue
            if n == "x" and re.match(r"[0-9a-fA-F]{2}", v[i + 2:i + 4]):
                out.append(chr(int(v[i + 2:i + 4], 16)))
                i += 4
                continue
            # "\," and "\;" belong to list values: keep them for the menu
            out.append(c + n)
            i += 2
            continue
        out.append(c)
        i += 1
    return "".join(out)


def groups_of(path):
    """{('Containments','108','Applets','161'): {key: value}} for one KConfig file."""
    groups, current = {}, None
    with open(path, encoding="utf-8", errors="replace") as f:
        for line in f:
            line = line.rstrip("\n")
            if line.startswith("["):
                current = tuple(re.findall(r"\[([^\]]*)\]", line))
                groups.setdefault(current, {})
            elif current is not None and "=" in line and not line.startswith("#"):
                k, v = line.split("=", 1)
                k = re.sub(r"\[\$[a-z]+\]$", "", k.strip())
                groups[current][k] = unescape(v)
    return groups


def main():
    if len(sys.argv) < 2 or not sys.argv[1].isdigit():
        print("{}")
        return
    applet = sys.argv[1]
    config = os.environ.get("XDG_CONFIG_HOME") or os.path.expanduser("~/.config")
    result = {}
    for path in sorted(glob.glob(os.path.join(config, "plasma-*-appletsrc"))):
        try:
            groups = groups_of(path)
        except OSError:
            continue
        for name, entries in groups.items():
            if len(name) < 2 or name[-2:] != ("Applets", applet) or entries.get("plugin") != PLUGIN:
                continue
            for sub, values in groups.items():
                # [..][ID][Configuration][Group], not deeper ([ConfigDialog] has window sizes)
                if len(sub) == len(name) + 2 and sub[:len(name)] == name and sub[len(name)] == "Configuration" \
                        and sub[-1] != "ConfigDialog" and values:
                    result.setdefault(sub[-1], {}).update(values)
    print(json.dumps(result))


if __name__ == "__main__":
    main()
