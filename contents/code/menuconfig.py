#!/usr/bin/env python3
"""The settings of the Perfect Menu you already have, for Perfect Start to start out with.

Usage: menuconfig.py

Perfect Start shares the menu's live tiles (weather, news, photos…). Rather than asking for the
weather place, feeds and so on again, it takes the menu's on its first start. This prints the
groups of the first Perfect Menu found as JSON: {"General": {"key": "value", ...}, ...}, in the
same form as oldconfig.py. Prints {} when there is no menu.
"""
import glob
import json
import os
import sys

sys.dont_write_bytecode = True       # no __pycache__ in the installed widget
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from oldconfig import PLUGIN, groups_of  # noqa: E402


def main():
    config = os.environ.get("XDG_CONFIG_HOME") or os.path.expanduser("~/.config")
    for path in sorted(glob.glob(os.path.join(config, "plasma-*-appletsrc"))):
        try:
            groups = groups_of(path)
        except OSError:
            continue
        for name, entries in groups.items():
            if len(name) < 2 or name[-2] != "Applets" or entries.get("plugin") != PLUGIN:
                continue
            result = {}
            for sub, values in groups.items():
                if len(sub) != len(name) + 1 or sub[:len(name)] != name or not values:
                    continue
                # a containment's own groups: [..][ID][General]; not [Configuration] (pre-0.6, see
                # oldconfig.py), [ConfigDialog] (window sizes) or [Shortcuts]
                if sub[-1] in ("Configuration", "ConfigDialog", "Shortcuts", "Applets"):
                    continue
                result.setdefault(sub[-1], {}).update(values)
            if result:
                print(json.dumps(result))
                return
    print("{}")


if __name__ == "__main__":
    main()
