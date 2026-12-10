#!/bin/sh
# Install or update the Perfect Menu and the Game Library widget for the current user.
set -e
cd "$(dirname "$0")"

# install or update one package: install_package ID DIR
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

BUILD=$(mktemp -d)
trap 'rm -rf "$BUILD"' EXIT

# The menu: just its own files. (Not the whole folder: Plasma would also find the Game Library
# widget's metadata.json inside it and take that for an installed copy.)
MENU=$BUILD/perfectmenu
mkdir -p "$MENU"
cp -r metadata.json contents LICENSE "$MENU/"

# The Game Library widget: games/ plus the menu's game sections and helper, which it shares
# with the menu (they are kept in one place, the menu's contents/).
GAMES=$BUILD/perfectgames
mkdir -p "$GAMES"
cp -r games/. "$GAMES/"
for f in GameLibrarySection GamesSection GameDetails GameMenu Section Chip Appear AutoHide GameData SymIcons; do
    cp "contents/ui/$f.qml" "$GAMES/contents/ui/"
done
mkdir -p "$GAMES/contents/code"
cp contents/code/perfect.sh contents/code/games.py "$GAMES/contents/code/"
cp LICENSE "$GAMES/"

NEW=
install_package io.github.bloxmine.perfectmenu "$MENU"
install_package io.github.bloxmine.perfectgames "$GAMES"

echo "Restart Plasma to load the new version:"
echo "    systemctl --user restart plasma-plasmashell"
if [ -n "$NEW" ]; then
    echo "Perfect Menu: right-click your panel → Add or Manage Widgets… → Perfect Menu. To swap it for Kickoff, right-click Kickoff → Show Alternatives…"
    echo "Game Library: Add or Manage Widgets… → Game Library, onto the desktop or a panel."
fi
