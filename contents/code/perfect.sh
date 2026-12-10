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
#   perfect.sh symicons NAME... -> NAME<TAB>file for each monochrome icon found: from the
#                               current icon theme if it has one, else from Breeze
#   perfect.sh open TARGET  -> open a file, folder, URL or .desktop file
#   perfect.sh games        -> every game from every launcher as JSON (games.py), or the
#                               steamgames list when Python isn't there
#   perfect.sh gamedesktop KEY NAME URL ICON -> write a .desktop file that opens URL; prints its id
#   perfect.sh lock         -> lock the screen
#   perfect.sh exists PATH  -> prints 1 when PATH exists, else 0
#   perfect.sh picture DIR NAME... -> the first DIR/NAME.{jpg,jpeg,png,webp} that exists
#   perfect.sh wallpaper    -> the desktop wallpaper picture of the first screen (a file path)
#   perfect.sh gamepads     -> how many game controllers are connected
#   perfect.sh gamepad ARGS -> wait for one game controller action (gamepad.py)
#   perfect.sh inputmethod  -> the on-screen keyboard KWin uses, if any
#   perfect.sh opengames    -> open the menu on its Games page (for a keyboard shortcut)
#   perfect.sh takegamesflag -> prints 1 once after opengames, else 0
#   perfect.sh gameslauncher -> add "Game Library" to the apps, to give it a shortcut
#   perfect.sh disks        -> drives and partitions as lsblk JSON
#   perfect.sh mount DEV / unmount DEV / eject DEV -> through UDisks, as the user
#   perfect.sh photos [DIR] -> pictures in DIR (default: Steam screenshots, else ~/Pictures),
#                               newest first, one path per line, at most 300
#   perfect.sh oldconfig ID -> settings saved before the menu became a containment, as JSON
#   perfect.sh menuconfig   -> the settings of an installed Perfect Menu, for Perfect Start (menuconfig.py)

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
        printf 'library\t%s\n' "$lib"
        printf 'free\t%s\n' "$(df -B1 --output=avail "$lib" 2>/dev/null | tail -n1 | tr -d ' ')"
        printf 'state\t%s\n' "$(kv StateFlags "$m")"
        printf 'todownload\t%s\n' "$(kv BytesToDownload "$m")"
        printf 'downloaded\t%s\n' "$(kv BytesDownloaded "$m")"
        # the Proton build that last ran it
        [[ -f $lib/steamapps/compatdata/$id/version ]] && printf 'protonversion\t%s\n' "$(head -n1 "$lib/steamapps/compatdata/$id/version")"
        break
    done
    # the compatibility tool chosen for it (or for all games: app "0")
    if [[ -f $root/config/config.vdf ]]; then
        awk -v id="$id" '
            /"CompatToolMapping"/ { inmap = 1; depth = 0; next }
            inmap && /{/ { depth++; next }
            inmap && /}/ { if (--depth <= 0) inmap = 0; next }
            inmap && depth == 1 && /^[[:space:]]*"[0-9]+"[[:space:]]*$/ { gsub(/[^0-9]/, ""); app = $0; next }
            inmap && depth == 2 && /"name"/ { split($0, f, "\""); if (app == id) want = f[4]; if (app == "0") def = f[4] }
            END { if (want != "") print "compat\t" want; else if (def != "") print "compat\t" def " (default)" }
        ' "$root/config/config.vdf"
    fi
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
symicons)
    # COLOR NAME...: monochrome icons, from the current icon theme when it has them, else from
    # the themes it inherits (Oxygen inherits Breeze), else Breeze. Each is copied, drawn in
    # COLOR, to a cache file with its own name: Plasma looks icons up by file name, so a file
    # called arrow-down-symbolic.svg would be swapped for the theme's coloured arrow-down.
    color=$1; shift
    [[ $color =~ ^#[0-9a-fA-F]{6}$ ]] || exit 2
    theme=$(kreadconfig6 --group Icons --key Theme 2>/dev/null); theme=${theme:-breeze}
    bases=("${XDG_DATA_HOME:-$HOME/.local/share}/icons" "$HOME/.icons" /usr/share/icons)
    themedir() { local b; for b in "${bases[@]}"; do [[ -d $b/$1 ]] && { printf '%s' "$b/$1"; return; }; done; }
    chain=() t=$theme
    while [[ -n $t && ${#chain[@]} -lt 6 ]]; do
        d=$(themedir "$t"); [[ -n $d ]] || break
        chain+=("$d")
        t=$(sed -n 's/^Inherits=\([^,]*\).*/\1/p' "$d/index.theme" 2>/dev/null | head -n1)
        [[ $t == hicolor ]] && break
    done
    [[ " ${chain[*]} " == *" /usr/share/icons/breeze "* ]] || chain+=(/usr/share/icons/breeze)
    out=${XDG_CACHE_HOME:-$HOME/.cache}/perfect-menu/icons/$theme-${color#\#}
    mkdir -p "$out"
    for name in "$@"; do
        [[ $name =~ ^[a-z0-9-]+$ ]] || continue
        [[ -s $out/pm-$name.svg ]] && { printf '%s\t%s\n' "$name" "$out/pm-$name.svg"; continue; }
        for d in "${chain[@]}"; do
            # prefer the 22 px drawing, then any size
            f=$(find -L "$d" -name "$name.svg" -path '*22*' 2>/dev/null | head -n1)
            [[ -n $f ]] || f=$(find -L "$d" -name "$name.svg" 2>/dev/null | head -n1)
            [[ -n $f ]] || continue
            dest=$out/pm-$name.svg
            [[ -f $dest ]] || sed "s/color:#232629/color:$color/g; s/fill:#232629/fill:$color/g" "$f" > "$dest"
            printf '%s\t%s\n' "$name" "$dest"
            break
        done
    done
    ;;
exists)
    [[ -e $1 ]] && echo 1 || echo 0
    ;;
picture)
    dir=${1/#\~/$HOME}; shift
    [[ -d $dir ]] || exit 0
    for n in "$@"; do
        for e in jpg jpeg png webp JPG JPEG PNG WEBP; do
            [[ -f $dir/$n.$e ]] && { printf '%s\n' "$dir/$n.$e"; exit 0; }
        done
    done
    ;;
games)
    here=$(dirname "$(readlink -f "$0")")
    if command -v python3 >/dev/null && python3 "$here/games.py"; then :; else "$0" steamgames; fi
    ;;
gamedesktop)
    key=$1 name=$2 url=$3 icon=$4
    id="perfectmenu-game-$(printf '%s' "$key" | tr -c 'A-Za-z0-9' '-').desktop"
    dir=${XDG_DATA_HOME:-$HOME/.local/share}/applications
    mkdir -p "$dir"
    {
        printf '[Desktop Entry]\nType=Application\nName=%s\nComment=Play\nIcon=%s\n' "${name//$'\n'/ }" "$icon"
        # Exec: quote the URL; a literal % is written %%
        q=${url//%/%%}; q=${q//\\/\\\\}; q=${q//\"/\\\"}
        printf 'Exec=xdg-open "%s"\nCategories=Game;\n' "$q"
        printf 'X-PerfectMenu-Game=%s\n' "$key"
    } > "$dir/$id"
    command -v kbuildsycoca6 >/dev/null && kbuildsycoca6 >/dev/null 2>&1
    printf '%s\n' "$id"
    ;;
wallpaper)
    rc=${XDG_CONFIG_HOME:-$HOME/.config}/plasma-org.kde.plasma.desktop-appletsrc
    [[ -f $rc ]] || exit 0
    # Image= of the desktop on screen 0, else the first one set
    img=$(awk '
        /^\[Containments\]\[[0-9]+\]$/ { id = $0; gsub(/[^0-9]/, "", id); next }
        /^\[Containments\]\[[0-9]+\]\[Wallpaper\]\[org.kde.image\]\[General\]$/ { cur = $0; gsub(/^\[Containments\]\[|\].*$/, "", cur); inwp = 1; next }
        /^\[/ { inwp = 0; next }
        id != "" && /^lastScreen=/ { screen[id] = substr($0, 12) }
        inwp && /^Image=/ { img[cur] = substr($0, 7); order[++n] = cur }
        END {
            for (i = 1; i <= n; i++) if (screen[order[i]] == "0") { print img[order[i]]; exit }
            if (n) print img[order[1]]
        }' "$rc")
    img=${img#file://}
    [[ -n $img ]] || img=/usr/share/wallpapers/Next
    if [[ -d $img ]]; then
        # a wallpaper package: its biggest picture
        img=$(ls -S "$img"/contents/images/* 2>/dev/null | head -n1)
    fi
    [[ -f $img ]] && printf '%s\n' "$img"
    ;;
gamepads)
    n=0
    for j in /dev/input/js*; do [[ -e $j ]] && n=$((n + 1)); done
    echo "$n"
    ;;
gamepad)
    here=$(dirname "$(readlink -f "$0")")
    command -v python3 >/dev/null && exec python3 "$here/gamepad.py" "$@"
    echo nodevice
    ;;
inputmethod)
    kreadconfig6 --file kwinrc --group Wayland --key InputMethod 2>/dev/null
    ;;
opengames)
    flag=${XDG_RUNTIME_DIR:-/tmp}/perfectmenu-open-games
    touch "$flag"
    qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.activateLauncherMenu >/dev/null 2>&1 ||
        qdbus org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.activateLauncherMenu >/dev/null 2>&1
    ;;
takegamesflag)
    flag=${XDG_RUNTIME_DIR:-/tmp}/perfectmenu-open-games
    # only a fresh one counts (the shortcut was used just now)
    if [[ -f $flag ]] && (( $(date +%s) - $(stat -c %Y "$flag") < 5 )); then echo 1; else echo 0; fi
    rm -f "$flag"
    ;;
gameslauncher)
    dir=${XDG_DATA_HOME:-$HOME/.local/share}/applications
    mkdir -p "$dir"
    self=$(readlink -f "$0")
    {
        printf '[Desktop Entry]\nType=Application\nName=Game Library\nComment=Open Perfect Menu on its Games page\n'
        printf 'Icon=input-gaming\nExec=bash "%s" opengames\nCategories=Game;\nNoDisplay=false\n' "${self//\"/\\\"}"
    } > "$dir/perfectmenu-game-library.desktop"
    command -v kbuildsycoca6 >/dev/null && kbuildsycoca6 >/dev/null 2>&1
    echo perfectmenu-game-library.desktop
    ;;
disks)
    lsblk -J -b -o NAME,PATH,LABEL,FSTYPE,MOUNTPOINTS,SIZE,FSAVAIL,FSUSED,RM,HOTPLUG,TYPE,TRAN,MODEL,VENDOR 2>/dev/null
    ;;
mount)
    udisksctl mount --no-user-interaction -b "$1" 2>&1 | sed -n 's/^Mounted .* at \(.*\)$/\1/p'
    ;;
unmount)
    udisksctl unmount --no-user-interaction -b "$1" >/dev/null 2>&1 && echo ok
    ;;
eject)
    # unmount every partition of the drive, then switch it off so it can be pulled out
    drive=/dev/$(lsblk -no PKNAME "$1" 2>/dev/null | head -n1); [[ $drive == /dev/ ]] && drive=$1
    ok=1
    while read -r part mnt; do
        [[ -n $mnt ]] && { udisksctl unmount --no-user-interaction -b "$part" >/dev/null 2>&1 || ok=0; }
    done < <(lsblk -nrpo PATH,MOUNTPOINT "$drive")
    [[ $ok == 1 ]] && udisksctl power-off --no-user-interaction -b "$drive" >/dev/null 2>&1
    [[ $ok == 1 ]] && echo ok
    ;;
photos)
    dir=${1:-}; dir=${dir/#\~/$HOME}
    if [[ -z $dir ]]; then
        root=$(steam_root)
        if [[ -n $root ]] && compgen -G "$root/userdata/*/760/remote/*/screenshots/*.jpg" >/dev/null; then
            find "$root"/userdata/*/760/remote/*/screenshots -maxdepth 1 -type f \( -iname '*.jpg' -o -iname '*.png' \) -printf '%T@\t%p\n' 2>/dev/null |
                sort -rn | head -n 300 | cut -f2-
            exit 0
        fi
        dir=$(xdg-user-dir PICTURES 2>/dev/null); [[ -d $dir ]] || dir=$HOME/Pictures
    fi
    [[ -d $dir ]] || exit 0
    find -L "$dir" -maxdepth 3 -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) \
        -not -path '*/.*' -printf '%T@\t%p\n' 2>/dev/null | sort -rn | head -n 300 | cut -f2-
    ;;
oldconfig)
    python3 "$(dirname "$0")/oldconfig.py" "${1:-}" 2>/dev/null || echo '{}'
    ;;
menuconfig)
    # Perfect Start: the settings of the Perfect Menu you have (menuconfig.py)
    python3 "$(dirname "$0")/menuconfig.py" 2>/dev/null || echo '{}'
    ;;
lock)
    loginctl lock-session 2>/dev/null || qdbus6 org.freedesktop.ScreenSaver /ScreenSaver Lock >/dev/null 2>&1
    ;;
open)
    setsid -f kioclient exec "$1" >/dev/null 2>&1
    ;;
*)
    echo "unknown command: $cmd" >&2; exit 2
    ;;
esac
