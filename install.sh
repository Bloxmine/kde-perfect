#!/bin/sh
# Install or update the Perfect Menu for the current user.
set -e
cd "$(dirname "$0")"
ID=io.github.bloxmine.perfectmenu
if kpackagetool6 -t Plasma/Applet -l 2>/dev/null | grep -qx "$ID"; then
    kpackagetool6 -t Plasma/Applet -u .
    echo "Updated. Restart Plasma to load the new version:"
    echo "    systemctl --user restart plasma-plasmashell"
else
    kpackagetool6 -t Plasma/Applet -i .
    echo "Installed. Right-click your panel → Add or Manage Widgets… → Perfect Menu. To swap it for Kickoff, right-click Kickoff → Show Alternatives…"
fi
