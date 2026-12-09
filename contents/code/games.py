#!/usr/bin/env python3
"""Every game Perfect Menu can find, as one JSON list on stdout.

Sources: Steam (installed, plus owned games that aren't installed), non-Steam shortcuts added
to Steam, Heroic (Epic, GOG, Amazon), Lutris, Bottles and itch. Only local files are read.
Each game: {key, source, name, installed, lastPlayed (unix), playtime (minutes, -1 = unknown),
cover, hero, logo (paths or URLs), launch (URL), appid (Steam), update, downloading, progress}.
"""
import glob
import json
import os
import re
import sqlite3
import struct
import sys

HOME = os.path.expanduser("~")
XDG_DATA = os.environ.get("XDG_DATA_HOME", os.path.join(HOME, ".local/share"))
XDG_CONFIG = os.environ.get("XDG_CONFIG_HOME", os.path.join(HOME, ".config"))
XDG_CACHE = os.environ.get("XDG_CACHE_HOME", os.path.join(HOME, ".cache"))


def first(*paths):
    for p in paths:
        if p and os.path.exists(p):
            return p
    return ""


def game(source, key, name, **kw):
    g = {"key": source + ":" + str(key), "source": source, "name": str(name).strip(), "installed": True,
         "lastPlayed": 0, "playtime": -1, "cover": "", "hero": "", "logo": "", "launch": "",
         "appid": "", "update": False, "downloading": False, "progress": -1}
    g.update(kw)
    return g


# ---- Valve KeyValues -----------------------------------------------------------------------

def text_vdf(path):
    """A text .vdf/.acf file as nested dicts (keys as written)."""
    try:
        data = open(path, encoding="utf-8", errors="replace").read()
    except OSError:
        return {}
    tokens = re.findall(r'"((?:[^"\\]|\\.)*)"|([{}])', data)
    root, stack, key = {}, [], None
    cur = root
    for s, brace in tokens:
        if brace == "{":
            new = {}
            cur[key] = new
            stack.append(cur)
            cur, key = new, None
        elif brace == "}":
            cur = stack.pop() if stack else root
        elif key is None:
            key = s
        else:
            cur[key] = s
            key = None
    return root


def lower_get(d, *keys):
    """d[k1][k2]… matching keys case-insensitively."""
    for k in keys:
        if not isinstance(d, dict):
            return None
        kl = k.lower()
        d = next((v for kk, v in d.items() if kk.lower() == kl), None)
    return d


def binary_vdf(buf, pos=0, strings=None):
    """Binary KeyValues (shortcuts.vdf, appinfo.vdf entries). Returns (dict, end position)."""
    out = {}
    n = len(buf)
    while pos < n:
        t = buf[pos]
        pos += 1
        if t == 0x08:
            return out, pos
        if strings is not None:
            key = strings[struct.unpack_from("<i", buf, pos)[0]]
            pos += 4
        else:
            end = buf.index(b"\0", pos)
            key = buf[pos:end].decode("utf-8", "replace")
            pos = end + 1
        if t == 0x00:
            out[key], pos = binary_vdf(buf, pos, strings)
        elif t == 0x01:
            end = buf.index(b"\0", pos)
            out[key] = buf[pos:end].decode("utf-8", "replace")
            pos = end + 1
        elif t in (0x02, 0x03, 0x04, 0x06):
            out[key] = struct.unpack_from("<i" if t != 0x03 else "<f", buf, pos)[0]
            pos += 4
        elif t in (0x07, 0x0A):
            out[key] = struct.unpack_from("<Q", buf, pos)[0]
            pos += 8
        else:
            raise ValueError("unknown KeyValues type %d" % t)
    return out, pos


def appinfo_names(path):
    """{appid: (name, type)} from Steam's appinfo.vdf (versions 27–29), cached by mtime."""
    cache = os.path.join(XDG_CACHE, "perfectmenu", "appinfo.json")
    try:
        mtime = os.path.getmtime(path)
    except OSError:
        return {}
    try:
        c = json.load(open(cache))
        if c.get("mtime") == mtime:
            return {int(k): tuple(v) for k, v in c["apps"].items()}
    except (OSError, ValueError, KeyError):
        pass
    apps = {}
    try:
        buf = open(path, "rb").read()
        magic, _universe = struct.unpack_from("<II", buf, 0)
        pos = 8
        strings = None
        if magic == 0x07564429:
            table = struct.unpack_from("<q", buf, pos)[0]
            pos += 8
            count = struct.unpack_from("<I", buf, table)[0]
            strings, p = [], table + 4
            for _ in range(count):
                end = buf.index(b"\0", p)
                strings.append(buf[p:end].decode("utf-8", "replace"))
                p = end + 1
        head = 40 if magic == 0x07564427 else 60
        while pos < len(buf):
            appid = struct.unpack_from("<I", buf, pos)[0]
            if appid == 0:
                break
            size = struct.unpack_from("<I", buf, pos + 4)[0]
            start = pos + 8
            try:
                kv, _ = binary_vdf(buf, start + head, strings)
                common = lower_get(kv, "appinfo", "common") or {}
                name, kind = common.get("name"), str(common.get("type", "")).lower()
                if name:
                    apps[appid] = (name, kind)
            except (ValueError, IndexError, struct.error):
                pass
            pos = start + size
    except (OSError, ValueError, struct.error):
        return apps
    try:
        os.makedirs(os.path.dirname(cache), exist_ok=True)
        json.dump({"mtime": mtime, "apps": apps}, open(cache, "w"))
    except OSError:
        pass
    return apps


# ---- Steam -------------------------------------------------------------------------------

def steam_root():
    for d in (os.path.join(XDG_DATA, "Steam"), os.path.join(HOME, ".steam/steam"),
              os.path.join(HOME, ".var/app/com.valvesoftware.Steam/.local/share/Steam")):
        if os.path.isfile(os.path.join(d, "steamapps/libraryfolders.vdf")):
            return d
    return ""


def steam_user(root):
    configs = glob.glob(os.path.join(root, "userdata/*/config/localconfig.vdf"))
    if not configs:
        return ""
    return os.path.dirname(os.path.dirname(max(configs, key=os.path.getmtime)))


def steam_art(root, grid, appid):
    cache = os.path.join(root, "appcache/librarycache")

    def art(*names):
        for n in names:
            for p in (os.path.join(cache, str(appid), n), os.path.join(cache, "%s_%s" % (appid, n))):
                if os.path.isfile(p):
                    return p
            hit = glob.glob(os.path.join(cache, str(appid), "*", n))
            if hit:
                return hit[0]
        return ""

    def custom(suffix):
        if not grid:
            return ""
        for e in ("png", "jpg", "jpeg", "webp"):
            p = os.path.join(grid, "%s%s.%s" % (appid, suffix, e))
            if os.path.isfile(p):
                return p
        return ""

    return {"cover": custom("p") or art("library_600x900.jpg", "header.jpg", "library_hero.jpg"),
            "hero": custom("_hero") or art("library_hero.jpg", "header.jpg"),
            "logo": custom("_logo") or art("logo.png")}


NOT_GAMES = re.compile(r"^(Proton|Steam Linux Runtime|Steamworks Common|SteamVR|Steam Audio)")


def steam_games():
    root = steam_root()
    if not root:
        return []
    user = steam_user(root)
    grid = os.path.join(user, "config/grid") if user else ""
    played = {}
    if user:
        apps = lower_get(text_vdf(os.path.join(user, "config/localconfig.vdf")),
                         "UserLocalConfigStore", "Software", "Valve", "Steam", "apps") or {}
        for k, v in apps.items():
            if isinstance(v, dict):
                played[k] = v
    out, installed = [], set()
    libs = text_vdf(os.path.join(root, "steamapps/libraryfolders.vdf"))
    for lib in (lower_get(libs, "libraryfolders") or {}).values():
        if not isinstance(lib, dict) or "path" not in lib:
            continue
        for m in glob.glob(os.path.join(lib["path"], "steamapps/appmanifest_*.acf")):
            st = lower_get(text_vdf(m), "AppState") or {}
            appid, name = st.get("appid"), st.get("name")
            if not appid or not name or NOT_GAMES.match(name):
                continue
            installed.add(int(appid))
            flags = int(st.get("StateFlags", "4") or 4)
            todo, done = int(st.get("BytesToDownload", "0") or 0), int(st.get("BytesDownloaded", "0") or 0)
            p = played.get(appid, {})
            out.append(game("steam", appid, name, appid=appid,
                            lastPlayed=int(st.get("LastPlayed", "0") or 0),
                            playtime=int(p.get("Playtime", "0") or 0),
                            launch="steam://rungameid/" + appid,
                            # StateFlags 2: an update is waiting, 1024: it is downloading now
                            update=bool(flags & 2), downloading=bool(flags & 1024),
                            progress=round(done / todo, 3) if 0 < done < todo else -1,
                            **steam_art(root, grid, appid)))
    # owned but not installed: Steam keeps library art for those too
    names = appinfo_names(os.path.join(root, "appcache/appinfo.vdf"))
    cache = os.path.join(root, "appcache/librarycache")
    for d in (os.listdir(cache) if os.path.isdir(cache) else []):
        if not d.isdigit() or int(d) in installed:
            continue
        name, kind = names.get(int(d), (None, ""))
        if not name or kind != "game" or NOT_GAMES.match(name):
            continue
        p = played.get(d, {})
        out.append(game("steam", d, name, appid=d, installed=False,
                        lastPlayed=int(p.get("LastPlayed", "0") or 0), playtime=int(p.get("Playtime", "0") or 0),
                        launch="steam://install/" + d, **steam_art(root, grid, d)))
    return out


def steam_shortcuts():
    """Non-Steam games you added to Steam, with the art you gave them."""
    root = steam_root()
    user = steam_user(root) if root else ""
    path = os.path.join(user, "config/shortcuts.vdf") if user else ""
    if not path or not os.path.isfile(path):
        return []
    try:
        kv, _ = binary_vdf(open(path, "rb").read())
    except (OSError, ValueError, IndexError, struct.error):
        return []
    grid = os.path.join(user, "config/grid")
    out = []
    for s in (lower_get(kv, "shortcuts") or {}).values():
        if not isinstance(s, dict) or lower_get(s, "IsHidden"):
            continue
        name = lower_get(s, "AppName") or ""
        appid = (lower_get(s, "appid") or 0) & 0xFFFFFFFF
        if not name or not appid:
            continue
        gameid = (appid << 32) | 0x02000000

        def custom(suffix):
            for e in ("png", "jpg", "jpeg", "webp"):
                p = os.path.join(grid, "%d%s.%s" % (appid, suffix, e))
                if os.path.isfile(p):
                    return p
            return ""
        icon = (lower_get(s, "icon") or "").strip('"')
        out.append(game("shortcut", appid, name, appid=str(gameid),
                        lastPlayed=lower_get(s, "LastPlayTime") or 0, launch="steam://rungameid/%d" % gameid,
                        cover=custom("p") or custom("") or (icon if os.path.isfile(icon) else ""),
                        hero=custom("_hero") or custom(""), logo=custom("_logo")))
    return out


# ---- Heroic (Epic, GOG, Amazon) -------------------------------------------------------------

def load_json(path, default=None):
    try:
        return json.load(open(path, encoding="utf-8"))
    except (OSError, ValueError):
        return default


def heroic_games():
    out = []
    for cfg in (os.path.join(XDG_CONFIG, "heroic"), os.path.join(HOME, ".var/app/com.heroicgameslauncher.hgl/config/heroic")):
        if not os.path.isdir(cfg):
            continue
        times = load_json(os.path.join(cfg, "store/timestamp.json"), {}) or {}
        stores = [
            ("epic", "legendary", "store_cache/legendary_library.json", "library",
             set((load_json(os.path.join(cfg, "legendaryConfig/legendary/installed.json"), {}) or {}).keys())),
            ("gog", "gog", "store_cache/gog_library.json", "games",
             set(g.get("appName") for g in (load_json(os.path.join(cfg, "gog_store/installed.json"), {}) or {}).get("installed", []))),
            ("amazon", "nile", "store_cache/nile_library.json", "library",
             set(g.get("id") for g in (load_json(os.path.join(cfg, "nile_config/nile/installed.json"), []) or []))),
        ]
        for source, runner, lib, field, installed in stores:
            data = load_json(os.path.join(cfg, lib), {}) or {}
            for g in data.get(field, []) if isinstance(data, dict) else []:
                app = g.get("app_name")
                if not app or g.get("is_dlc") or not g.get("title"):
                    continue
                t = times.get(app, {}) if isinstance(times, dict) else {}
                last = 0
                if t.get("lastPlayed"):
                    try:
                        from datetime import datetime
                        last = int(datetime.fromisoformat(t["lastPlayed"].replace("Z", "+00:00")).timestamp())
                    except ValueError:
                        pass
                out.append(game(source, app, g["title"], installed=app in installed or bool(g.get("is_installed")),
                                lastPlayed=last, playtime=int(t.get("totalPlayed", -1) or -1),
                                cover=g.get("art_square") or g.get("art_cover") or "",
                                hero=g.get("art_background") or g.get("art_cover") or "",
                                logo=g.get("art_logo") or "",
                                launch="heroic://launch?appName=%s&runner=%s" % (app, runner)))
    return out


# ---- Lutris ----------------------------------------------------------------------------------

def lutris_games():
    out = []
    for data, cache in ((os.path.join(XDG_DATA, "lutris"), os.path.join(XDG_CACHE, "lutris")),
                        (os.path.join(HOME, ".var/app/net.lutris.Lutris/data/lutris"),
                         os.path.join(HOME, ".var/app/net.lutris.Lutris/cache/lutris"))):
        db = os.path.join(data, "pga.db")
        if not os.path.isfile(db):
            continue
        try:
            con = sqlite3.connect("file:%s?mode=ro" % db, uri=True)
            cols = [r[1] for r in con.execute("PRAGMA table_info(games)")]
            hidden = "AND (hidden IS NULL OR hidden = 0)" if "hidden" in cols else ""
            rows = con.execute("SELECT id, name, slug, lastplayed, playtime FROM games WHERE installed = 1 " + hidden).fetchall()
            con.close()
        except sqlite3.Error:
            continue
        for gid, name, slug, last, hours in rows:
            out.append(game("lutris", gid, name, lastPlayed=int(last or 0),
                            playtime=int(round(float(hours) * 60)) if hours else -1,
                            cover=first(os.path.join(data, "coverart", slug + ".jpg"), os.path.join(cache, "coverart", slug + ".jpg")),
                            hero=first(os.path.join(data, "banners", slug + ".jpg"), os.path.join(cache, "banners", slug + ".jpg")),
                            launch="lutris:rungameid/%s" % gid))
    return out


# ---- Bottles -------------------------------------------------------------------------------

def bottles_games():
    out = []
    for base in (os.path.join(XDG_DATA, "bottles/bottles"), os.path.join(HOME, ".var/app/com.usebottles.bottles/data/bottles/bottles")):
        for yml in glob.glob(os.path.join(base, "*/bottle.yml")):
            bottle = os.path.basename(os.path.dirname(yml))
            try:
                text = open(yml, encoding="utf-8", errors="replace").read()
            except OSError:
                continue
            # External_Programs:\n  <id>:\n    name: …  (no YAML library needed for this much)
            m = re.search(r"^External_Programs:\s*\n((?:[ \t]+.*\n?)*)", text, re.M)
            if not m:
                continue
            for block in re.split(r"\n  (?=\S)", "\n" + m.group(1)):
                name = re.search(r"^\s+name:\s*['\"]?(.*?)['\"]?\s*$", block, re.M)
                removed = re.search(r"^\s+removed:\s*true", block, re.M)
                if name and not removed:
                    out.append(game("bottles", bottle + "/" + name.group(1), name.group(1),
                                    launch="bottles:run/%s/%s" % (bottle, name.group(1))))
    return out


# ---- itch ------------------------------------------------------------------------------------

def itch_games():
    out = []
    for db in (os.path.join(XDG_CONFIG, "itch/db/butler.db"), os.path.join(HOME, ".var/app/io.itch.itch/config/itch/db/butler.db")):
        if not os.path.isfile(db):
            continue
        try:
            con = sqlite3.connect("file:%s?mode=ro" % db, uri=True)
            rows = con.execute("SELECT caves.id, games.title, games.cover_url, games.still_cover_url, caves.last_touched_at, caves.seconds_run "
                               "FROM caves JOIN games ON games.id = caves.game_id").fetchall()
            con.close()
        except sqlite3.Error:
            continue
        for cave, title, cover, still, touched, seconds in rows:
            last = 0
            if touched:
                try:
                    from datetime import datetime
                    last = int(datetime.fromisoformat(str(touched).replace("Z", "+00:00")).timestamp())
                except ValueError:
                    pass
            out.append(game("itch", cave, title, lastPlayed=last, playtime=int((seconds or 0) / 60) if seconds else -1,
                            cover=still or cover or "", hero=still or cover or "",
                            launch="itch://caves/%s/launch" % cave))
    return out


def main():
    games = []
    for source in (steam_games, steam_shortcuts, heroic_games, lutris_games, bottles_games, itch_games):
        try:
            games += source()
        except Exception as e:  # one broken source shouldn't hide the others
            print("perfectmenu: %s: %s" % (source.__name__, e), file=sys.stderr)
    games.sort(key=lambda g: (not g["installed"], -int(g["lastPlayed"] or 0), g["name"].lower()))
    json.dump(games, sys.stdout, ensure_ascii=False)


if __name__ == "__main__":
    main()
