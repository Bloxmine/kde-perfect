#!/bin/bash
# Helper for Perfect Menu. Reads things QML cannot read on its own.
#
#   perfect.sh steamgames   -> one TAB-separated line per installed Steam game:
#                               appid name lastPlayed(unix) cover hero logo
#                               (cover: portrait art, else wide; hero: wide banner; logo: transparent title)
#   perfect.sh steamdetails APPID -> TAB-separated key/value lines about one game:
#                               playtime, playtime2wks (minutes), size (bytes), lastupdated,
#                               installdir, cover, header, hero, logo, shot (repeated, newest
#                               first) and json (Steam's cached store/achievement data, one line)
#   perfect.sh open TARGET  -> open a file, folder, URL or .desktop file
#   perfect.sh exists PATH  -> prints 1 when PATH exists, else 0

set -u
cmd=${1:-}; shift || true

steam_root() {
    local d
    for d in "${XDG_DATA_HOME:-$HOME/.local/share}/Steam" "$HOME/.steam/steam" "$HOME/.var/app/com.valvesoftware.Steam/.local/share/Steam"; do
        [[ -f $d/steamapps/libraryfolders.vdf ]] && { printf '%s' "$d"; return; }
    done
}

# the Steam user whose data to read: the one that used Steam last
steam_user() {
    local f
    f=$(ls -t "$1"/userdata/*/config/localconfig.vdf 2>/dev/null | head -n1)
    [[ -n $f ]] && dirname "$(dirname "$f")"
}

# first existing art file of a kind for an app: flat, per-app folder or hashed subfolder
art() {
    local id=$1 f c; shift
    for f in "$@"; do
        for c in "$cache/$id/$f" "$cache/$id"/*/"$f" "$cache/${id}_$f"; do
            [[ -f $c ]] && { printf '%s' "$c"; return; }
        done
    done
}

# art the user picked in Steam (Library → Manage → Set custom artwork), if any
custom() {
    local id=$1 f; shift
    [[ -n $grid ]] || return
    for f in "$@"; do
        for e in png jpg jpeg webp; do
            [[ -f $grid/$id$f.$e ]] && { printf '%s' "$grid/$id$f.$e"; return; }
        done
    done
}

# value of "key" in a Valve KeyValues (.acf/.vdf) file, first occurrence
kv() { sed -n "s/^[[:space:]]*\"$1\"[[:space:]]*\"\(.*\)\"[[:space:]]*$/\1/p" "$2" | head -n1; }

case $cmd in
steamgames)
    root=$(steam_root)
    [[ -n $root ]] || exit 0
    cache=$root/appcache/librarycache
    user=$(steam_user "$root"); grid=${user:+$user/config/grid}
    sed -n 's/^[[:space:]]*"path"[[:space:]]*"\(.*\)"[[:space:]]*$/\1/p' "$root/steamapps/libraryfolders.vdf" |
    while IFS= read -r lib; do
        for m in "$lib"/steamapps/appmanifest_*.acf; do
            [[ -f $m ]] || continue
            id=$(kv appid "$m"); name=$(kv name "$m"); played=$(kv LastPlayed "$m")
            [[ -n $id && -n $name ]] || continue
            # runtimes and tools are not games
            case $name in
                Proton*|"Steam Linux Runtime"*|"Steamworks Common"*|SteamVR*|"Steam Audio"*) continue ;;
            esac
            # portrait cover first; wide art is cropped by the menu
            cover=$(custom "$id" p); [[ -n $cover ]] || cover=$(art "$id" library_600x900.jpg header.jpg library_hero.jpg)
            hero=$(custom "$id" _hero); [[ -n $hero ]] || hero=$(art "$id" library_hero.jpg header.jpg)
            logo=$(custom "$id" _logo); [[ -n $logo ]] || logo=$(art "$id" logo.png)
            printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$id" "${name//$'\t'/ }" "${played:-0}" "$cover" "$hero" "$logo"
        done
    done
    ;;
steamdetails)
    id=${1:-}; [[ $id =~ ^[0-9]+$ ]] || exit 2
    root=$(steam_root); [[ -n $root ]] || exit 0
    cache=$root/appcache/librarycache
    user=$(steam_user "$root"); grid=${user:+$user/config/grid}
    # install info from the app manifest, in whichever library holds it
    sed -n 's/^[[:space:]]*"path"[[:space:]]*"\(.*\)"[[:space:]]*$/\1/p' "$root/steamapps/libraryfolders.vdf" |
    while IFS= read -r lib; do
        m=$lib/steamapps/appmanifest_$id.acf
        [[ -f $m ]] || continue
        printf 'size\t%s\n' "$(kv SizeOnDisk "$m")"
        printf 'lastupdated\t%s\n' "$(kv LastUpdated "$m")"
        printf 'installdir\t%s\n' "$lib/steamapps/common/$(kv installdir "$m")"
        break
    done
    # play time: the app's block in localconfig.vdf
    if [[ -n $user && -f $user/config/localconfig.vdf ]]; then
        awk -v id="\"$id\"" '
            !inapp && $1 == id && NF == 1 { inapp = 1; depth = 0; next }
            inapp && $1 == "{" { depth++; next }
            inapp && $1 == "}" { if (--depth <= 0) { if (found) exit; inapp = 0 } next }
            inapp && depth == 1 && $1 == "\"Playtime\""     { gsub(/"/, "", $2); print "playtime\t" $2; found = 1 }
            inapp && depth == 1 && $1 == "\"Playtime2wks\"" { gsub(/"/, "", $2); print "playtime2wks\t" $2 }
        ' "$user/config/localconfig.vdf"
    fi
    c=$(custom "$id" p);     [[ -n $c ]] || c=$(art "$id" library_600x900.jpg); printf 'cover\t%s\n' "$c"
    c=$(custom "$id" "");    [[ -n $c ]] || c=$(art "$id" header.jpg);          printf 'header\t%s\n' "$c"
    c=$(custom "$id" _hero); [[ -n $c ]] || c=$(art "$id" library_hero.jpg);    printf 'hero\t%s\n' "$c"
    c=$(custom "$id" _logo); [[ -n $c ]] || c=$(art "$id" logo.png);            printf 'logo\t%s\n' "$c"
    # your own screenshots of the game, newest first
    if [[ -n $user && -d $user/760/remote/$id/screenshots ]]; then
        ls -t "$user/760/remote/$id/screenshots"/*.jpg 2>/dev/null | head -n 12 | sed 's/^/shot\t/'
    fi
    # Steam's cached store data: description, developers, achievements (JSON has no raw newlines)
    if [[ -n $user && -f $user/config/librarycache/$id.json ]]; then
        printf 'json\t'; tr -d '\n' < "$user/config/librarycache/$id.json"; printf '\n'
    fi
    ;;
exists)
    [[ -e $1 ]] && echo 1 || echo 0
    ;;
open)
    setsid -f kioclient exec "$1" >/dev/null 2>&1
    ;;
*)
    echo "unknown command: $cmd" >&2; exit 2
    ;;
esac
