#!/bin/sh
# Install or update Perfect Menu, Perfect Start and the Game Library widget for the current user.
#   ./install.sh               build and install (or update) all three
#   ./install.sh --build DIR   only build them, into DIR/perfectmenu, DIR/perfectstart, DIR/perfectgames
set -e
cd "$(dirname "$0")"

if [ "$1" = "--build" ] && [ -n "$2" ]; then
    BUILD=$2
    ONLY_BUILD=1
else
    BUILD=$(mktemp -d)
    trap 'rm -rf "$BUILD"' EXIT
fi

# The menu: just its own files. (Not the whole folder: Plasma would also find the other
# packages' metadata.json inside it and take those for installed copies.)
MENU=$BUILD/perfectmenu
rm -rf "$MENU"
mkdir -p "$MENU"
cp -r metadata.json contents LICENSE "$MENU/"

# The other two are built from the menu's parts, kept in one place (the menu's contents/).
# share PACKAGE FILE...: copy the menu's contents/FILE into PACKAGE/contents/FILE
share() {
    pkg=$1; shift
    for f in "$@"; do
        mkdir -p "$pkg/contents/$(dirname "$f")"
        cp "contents/$f" "$pkg/contents/$f"
    done
}

# Perfect Start: start/, the menu's live tiles and what they need, and the menu's page for
# their settings
START=$BUILD/perfectstart
rm -rf "$START"
mkdir -p "$START"
cp -r start/. LICENSE "$START/"
for f in contents/ui/tiles/*.qml contents/ui/tiles/*.js; do
    case $f in */PlasmaTile.qml|*/TimerTile.qml) continue ;; esac     # these need the menu itself
    share "$START" "${f#contents/}"
done
share "$START" ui/Toggles.qml ui/SymIcons.qml ui/GameData.qml ui/config/ConfigWidgets.qml \
    code/perfect.sh code/games.py code/oldconfig.py code/menuconfig.py

# The Game Library widget: games/ plus the menu's game sections
GAMES=$BUILD/perfectgames
rm -rf "$GAMES"
mkdir -p "$GAMES"
cp -r games/. LICENSE "$GAMES/"
for f in GameLibrarySection GamesSection GameDetails GameMenu Section Chip Appear AutoHide GameData SymIcons; do
    share "$GAMES" "ui/$f.qml"
done
share "$GAMES" code/perfect.sh code/games.py

[ -n "$ONLY_BUILD" ] && exit 0

# install or update one package: install_package ID DIR
NEW=
install_package() {
    if kpackagetool6 -t Plasma/Applet -l 2>/dev/null | grep -qx "$1"; then
        kpackagetool6 -t Plasma/Applet -u "$2"
        echo "Updated $1."
    else
        kpackagetool6 -t Plasma/Applet -i "$2"
        echo "Installed $1."
        NEW=1
    fi
}
install_package io.github.bloxmine.perfectmenu "$MENU"
install_package io.github.bloxmine.perfectstart "$START"
install_package io.github.bloxmine.perfectgames "$GAMES"

echo "Restart Plasma to load the new version:"
echo "    systemctl --user restart plasma-plasmashell"
if [ -n "$NEW" ]; then
    echo "Right-click your panel → Add or Manage Widgets…, and drag one in:"
    echo "    Perfect Menu or Perfect Start (to swap one for Kickoff: right-click Kickoff → Show Alternatives…)"
    echo "    Game Library, onto the desktop or a panel"
fi
