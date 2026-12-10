# Perfect Menu

A start menu for KDE Plasma 6, with search, all your apps, pinned apps, your Steam games, recent files and widgets: its own, and any Plasma widget.

![Perfect Menu with widgets, pinned apps and the Game Library](docs/screenshot.png)

## Features

- **Search everything:** type anywhere in the menu to search apps, files, settings, the calculator, unit conversion, web shortcuts and more. It uses Plasma's own search plugins, and you choose which ones in the settings.
  - Sums and unit conversions (`2+2*3`, `10 km in mi`) show their answer on a card at the top. Press Enter to copy it.
  - Actions and toggles come straight up: type `lock`, `restart` or `game mode`, or `wifi`, `bluetooth` or `night light` to switch them from the results.
  - Your games show up as covers, by name or initials (`rdr`).
  - Misspelt app names still find the app: `dolpin` offers Dolphin.
  - Chips above the results narrow them to one kind (Applications, Files, System Settings…). Use ← and → to switch between them.
  - Recent searches wait under the empty search field. You can turn that off or clear them.
- **All apps:** every app on the left, A–Z or by category.
  - Click a letter heading to jump to another letter.
  - A dot marks apps installed in the last few days.
  - Drag an app to Pinned, the desktop, a panel or a file manager.
- **Pinned:** your favourite apps in a grid. These are your Plasma favourites, so they start out the same as Kickoff's. Right-click any app to pin or unpin it, or drag it in from All apps.
  - Drag a pinned app between others, or press Ctrl+arrow keys, to move it.
  - Drop it on the middle of another app to make a folder, like on a phone. Right-click an app for *Add to folder*, and a folder to rename or ungroup it.
- **Most used:** the apps you open most, learned by Plasma.
- **Widgets:** weather, clocks, calendar and agenda, media, volume and brightness, quick toggles, a timer, your phone, clipboard, disks, photos, news, network speed, Steam downloads and more, laid out on a tile grid.
  - Rows are half a tile tall, so a widget can be as small as 1 tile wide and ½ tall.
  - Widgets fill the first gap they fit, so small ones tuck in beside big ones.
  - Click **+** to add a widget. Right-click a widget to resize, move or remove it.
  - **Any Plasma widget** fits in the grid too: click **+** → **Plasma Widget…** and pick one, such as the analog clock, sticky notes or a system monitor. Right-click it → *Configure Widget…* for its own settings. Some widgets show a small view until their tile is big enough, as they do on the desktop.
- **Game Library:** your games as large cards with full banner art and logos, most recently played first.
  - From Steam, non-Steam games you added to Steam, Heroic (Epic, GOG, Amazon), Lutris, Bottles and itch.
  - Chips filter it: installed, recently played, favourites, all, or one store. Steam games you own but haven't installed show greyed out, with *Install*.
  - Cards show when an update is waiting or downloading.
  - Scroll the row sideways with the mouse wheel, a swipe, the arrow buttons or the arrow keys.
  - Click a game to open its details: title, developer, description, play time, last played, achievements, size on disk, its art and your own screenshots. For Steam games it also shows which drive it's on and the space left there, the Proton version, and update progress, with a *Verify Game Files* button.
  - Right-click a game to add it to your favourites, pin it to the menu, or add it as a widget.
  - Play it from there, or double-click a card (or click its Play badge) to start it straight away.
  - Custom artwork you set in Steam is used when there is some.
- **Games:** a compact grid of Steam covers, if you prefer that instead of, or as well as, the Game Library.
- **Recent:** recently opened files.
- **Perfect Start:** a second launcher, full screen, after the start screens of old: a row of big lower-case headings (*start · recent · all*) over your wallpaper, blurred, with groups of tiles beside each other that scroll sideways. It is a separate launcher: use it instead of Perfect Menu, or as well. It takes its colours from your Plasma style and colour scheme (light on dark), like the rest of Plasma.
  - **start:** your tiles. At first an *Essentials* group, with *Now playing*, the date, your feeds, a photo, the weather (with its forecast), the desktop and a clock around your favourite apps, and a *Libraries* group with your folders. The live tiles are Perfect Menu's widgets, so any of them can be a tile.
  - Right-click a tile to resize it (small, wide, large or extra large), give it a colour (glass, your highlight, or one of the Breeze colours), turn a live tile off (it then shows just its icon and name), move it or unpin it. An app's tile menu also has the app's own actions: its jump list, *Edit Application…*, *Uninstall or Manage Add-Ons…*. Drag a tile to move it, to another group too.
  - Right-click a group's name to rename it (or double-click it), add a live tile, add a group, move the group left or right, or remove it. Right-click the background to add a tile or a group, zoom out or open the settings.
  - **Zoom out** (Ctrl and the mouse wheel, Ctrl+−, or the magnifier at the bottom right) to see every group small, side by side. Click a group to zoom back in on it.
  - App tiles show how many unread notifications the app has.
  - The arrow keys move between tiles. Ctrl+Tab goes to the next page.
  - The round arrow at the bottom left goes to all apps (and back). Next to it: how many apps were installed lately and not started yet.
  - Right-click any app on the other pages for its actions and *Pin to Start*; files on the recent page and in search results can be pinned too.
  - **recent:** the apps and files you used last, as tiles.
  - **all:** every app in columns, by category, A to Z, or most used first. New apps say so.
  - Start typing to search, with Plasma's search (KRunner): the results come in groups (apps, settings, files…). Enter opens the first result.
  - Top right: search, power (lock, log out, restart, shut down…) and your account (lock, sign out, switch user, change your picture, account settings).
  - **Charms:** point at the top or bottom right corner and the charms come in: search, share (KDE Connect), start (back to the desktop), devices (displays) and settings, with a big clock at the bottom left. They are drawn in your Plasma style, like its popups.
  - Escape closes what is open (a menu, the charms, the zoomed-out view, the search) and then the screen, as does a click on the background. The mouse wheel, a swipe, dragging the background or the arrows at the edges scroll sideways.
  - On its first start it takes the weather place, feeds, photo folder and colours from your Perfect Menu, if you have one. Its settings: the page it opens on, the number of rows, the tile size, the background, the colour over the wallpaper, the highlight and text colour, animations, the charms, the badges on app tiles, and *Start Over* for the first tiles again. The live tiles' own settings are on its *Tiles* page.
- **Game Library widget:** the Game Library and the game covers also come as a widget of their own, for people who want their games outside the menu. Put it on the desktop, or in a panel, where it is a button that folds them out. It has the same chips, cards, details and right-click menu (without *Pin to Menu* and *Add as Widget*), and scrolls the same way. Click a game to open its details, or click a cover to start it. Its settings choose which of the two it shows, their size, the popup size and the colours.
- **Places and power:** a narrow strip on the left with your folders, notifications, your account, System Settings, and a power menu.
  - The power menu has lock, log out, sleep, restart and shut down. The battery's charge sits under it, with the time left in its tooltip.
  - On a Steam Deck or SteamOS-style system a gamepad button beside it switches to *Game Mode*.
  - The bell shows how many notifications came in since you last looked. Click it for the latest ones, Do Not Disturb and Clear All.
  - Click your picture to switch to another user's session or start a new one, or to open your account settings.
- **Your icon theme:** icons come from your icon theme. The buttons around the menu use your theme's monochrome (symbolic) icons. Where the theme has none, they use those of the theme it builds on (Oxygen, for example, falls back to Breeze), drawn in your Plasma text colour.
- **Home and Games pages (optional):** give your games and game widgets a page of their own. Switch with the tabs at the top, by swiping sideways on a touch screen, or with Ctrl+Page Up/Down. The menu can open on the page you used last, always on one of them, or on Games when a game controller is connected. Turn them on and choose which sections go where under **Configure → General → Pages**.
- **Your layout:** reorder, hide or collapse sections. Set the menu size, how many items show before *More*, the panel icon, a tint colour and the tile background.
  - **Compact:** only the sections, with search at the top and your account, power and settings along the bottom.
  - **Full screen:** the menu fills the screen, always or on small screens such as the Steam Deck's.
  - **Highlight colour:** your colour scheme's, white, or taken from your desktop wallpaper (which tints the menu too).
  - **Text colour:** your colour scheme's, or plain white.
  - **Frosted or flat** widget tiles, and animations: the menu slides in and tiles fade in one after another. They follow Plasma's animation speed and can be turned off.
- **Every input:** works with the mouse, touch (long-press for menus), the keyboard and a game controller. See [Keyboard](#keyboard) and [Game controllers](#game-controllers).
  - An on-screen keyboard for the search: press Y on a controller, or tap the search field on a touch screen (unless Plasma's own on-screen keyboard is on).
  - Long-press or middle-click the panel button to open the menu on the Games page. For a keyboard shortcut, click *Add “Game Library” Launcher* in the settings and give it a shortcut such as Meta+G. (Meta on its own opens the menu as usual; Plasma only reports Meta when it is let go, so holding it can't be told apart.)

### Widgets

| Widget | Sizes (wide × tall, in tiles) | Notes |
|---|---|---|
| Weather | 1×½, 2×½, 1×1, 2×1, 4×1, 4×1½, 4×2 | Plasma's weather providers, on an animated sky. 4 wide adds the forecast; 4×1½ and up add feels-like, wind, humidity, sunrise and sunset. |
| Clock | 1×½, 2×½, 2×1 | Right-click for *Show Seconds*. |
| Calendar | 2×1½, 2×2, 4×2, 4×2½ | Plasma's month view. Click the title for years. |
| Media | 2×½, 2×1, 4×½, 4×1 | Any MPRIS player (Spotify, browsers, Elisa…). Click the art to raise the player. |
| Quick toggles | 1×½ up to 4×1 | Wi-Fi, Bluetooth, Do Not Disturb, Night Light, power profile, airplane mode. Each toggle takes 1×½. |
| Battery | 1×½, 2×½, 1×1, 2×1 | Charge, charging, time left, health. |
| System monitor | 2×½ up to 4×1 | CPU, memory, temperature, GPU, disk and download speed, from Plasma's system sensors. |
| Note | 2×1 up to 4×2 | A sticky note, saved as you type. |
| Continue playing | 2×½, 2×1, 4×1, 4×1½ | The game you played last, with time played lately and Play. Right-click any game → *Add as Widget* for a tile of that game. |
| Agenda | 2×1 up to 4×2 | The next two weeks from your calendars (Merkuro/KOrganizer accounts), holidays and, if you like, moon phases. |
| World clock | 2×½ up to 4×1 | The time in other places, with the day and UTC offset. Choose places under **Configure → Widgets → World clock**. |
| Timer | 1×½ up to 4×1½ | Countdown with presets, Pomodoro (25 min focus, 5 min break, 15 after every fourth round) and a stopwatch. It keeps running and notifies you with the menu closed. |
| Volume and brightness | 2×½ up to 4×1½ | Volume of the output in use, a menu to switch outputs, and a brightness slider per screen. |
| Phone | 2×½ up to 4×1 | KDE Connect: battery, ring your phone, send files. |
| Clipboard | 2×½ up to 4×1½ | The last things you copied. Click one to copy it again. |
| Disks | 2×½ up to 4×1 | Free space on each drive; mount and safely remove SD cards and USB drives. |
| Photo frame | 1×1 up to 4×2 | A slideshow from a folder, or your Steam screenshots when no folder is set. |
| News | 2×1 up to 4×2 | Headlines from RSS or Atom feeds you add in **Configure → Widgets → News**. |
| Network speed | 2×½ up to 4×1 | Download and upload speed with a graph of the last minute. |
| Steam downloads | 2×½ up to 4×1 | Games downloading or waiting for an update, with progress. |

Set the weather location under **Configure → Widgets → Find a place**, or right-click the weather widget and choose *Set Location…*.

#### Weather background

Behind the weather is one of these, chosen under **Configure → Widgets → Background** (or with *Animated Sky* and *Pictures from Folder* in the widget's right-click menu):

- **Animated sky** (default): sun, moon and stars, drifting clouds, rain, snow, fog and lightning, for day, dawn, dusk and night. It only moves while the menu is open, and stays still when Plasma's animations are turned off.
- **Pictures from a folder:** your own pictures, named after the weather: `clear`, `partly-cloudy`, `cloudy`, `rain`, `storm`, `snow`, `sleet` or `fog`, optionally followed by `-day`, `-night`, `-dawn` or `-dusk`. For example `rain-night.jpg` or `clear-dusk.png`. The widget uses the closest match, then `night`, `day` and `default`. With no match it shows the animated sky. JPEG, PNG and WebP work.
- **A hint of colour**, as before.

Sunrise, sunset and feels-like are worked out on your computer from the provider's data.

#### Hourly forecast (optional)

Plasma's weather providers give days, not hours. Tick **Configure → Widgets → Hourly forecast** to get the next hours from [Open-Meteo](https://open-meteo.com). You also get a note when rain or snow is coming within the hour, such as *Rain in about 20 min*. This sends the place's position, rounded to about 1 km, to open-meteo.com about every 30 minutes while the menu is open. It is off by default.

## Requirements

- KDE Plasma 6.0 or newer
- `bash` and `kioclient`. A normal Plasma desktop already has these.
- Steam is optional. Without it the game sections stay empty and you can hide them.
- Python 3 finds games from other launchers and Steam games you haven't installed. Without it, only installed Steam games show.

## Install

```sh
git clone https://github.com/Bloxmine/kde-perfect.git
cd kde-perfect
./install.sh
```

Then right-click your panel and choose **Add or Manage Widgets…**, and drag **Perfect Menu** onto the panel. To use it in place of Kickoff, right-click Kickoff and choose **Show Alternatives…**.

`install.sh` also installs **Perfect Start** and the **Game Library** widget. Find them under the same *Add or Manage Widgets…*: drag Perfect Start onto a panel (or swap your launcher for it with *Show Alternatives…*), and the Game Library onto the desktop or a panel.

To update, pull the latest version, run `./install.sh` again, and restart Plasma:

```sh
git pull
./install.sh
systemctl --user restart plasma-plasmashell
```

To uninstall:

```sh
kpackagetool6 -t Plasma/Applet -r io.github.bloxmine.perfectmenu
kpackagetool6 -t Plasma/Applet -r io.github.bloxmine.perfectstart
kpackagetool6 -t Plasma/Applet -r io.github.bloxmine.perfectgames
```

## Keyboard

| Key | Does |
|---|---|
| Meta (Super) | Opens the menu once it has a shortcut: right-click it → *Configure Perfect Menu…* → *Keyboard Shortcuts*, and give it Alt+F1 (take it off Kickoff first) |
| Typing | Searches |
| Enter | Opens the first result, or the selected item |
| ↑ ↓ ← → | Move around lists and grids. From the search field, ↓ enters the results |
| Tab | Moves between sections |
| Menu key | Opens the right-click menu of the selected item |
| Ctrl + Page Up / Page Down | Switches between the Home and Games pages |
| Ctrl + arrows | Moves a pinned app or widget |
| Delete | Removes the selected widget |
| Enter / Space on a game card | Opens the game's details (Play is selected). Ctrl+Enter plays right away |
| Esc | Closes game details, clears the search, then closes the menu |

On a Steam Deck in desktop mode, Steam Input's default desktop layout maps the sticks and buttons to the mouse and keys above. See also [Game controllers](#game-controllers).

## Game controllers

Turn on **Configure → General → Game controllers** and the menu reads controllers itself while it is open (through `/dev/input/js*`, no extra software). It understands Xbox-style and PlayStation-style controllers and the Steam Deck's own.

| Button | Does |
|---|---|
| D-pad / left stick | Moves (hold to repeat) |
| A | Opens, plays, presses |
| B | Back: closes details, clears the search, closes the menu |
| X | Options (the right-click menu) |
| Y | On-screen keyboard |
| LB / RB | Home and Games pages |
| View / Select | Next area (like Tab) |
| Menu / Start | Closes the menu |

On a Steam Deck in desktop mode, Steam's desktop layout already turns the controls into mouse and keys. If both are on, a press can count twice, so use one or the other.

## How it works

The menu is a QML Plasma widget (plasmoid). It uses the same app, favourites, search and session models as Kickoff, so it behaves like a built-in launcher. It is a *containment*, a widget that can hold other widgets, like the system tray: that is how Plasma widgets can live in its grid. Version 0.6 made it one; settings saved by 0.5 and older are moved over the first time it starts.

The widgets use the same back ends as Plasma's own applets:

- the weather engine for weather, and Open-Meteo for the hourly forecast if you turn it on
- MPRIS for media
- NetworkManager and BlueZ for Wi-Fi, Bluetooth and airplane mode
- Plasma's notification, Night Light and power profile services for the other toggles
- PulseAudio/PipeWire and PowerDevil for volume and brightness, KDE Connect for your phone, Klipper for the clipboard, UDisks for drives, and Plasma's calendar plugins for the agenda

The Game Library widget (`games/`) is a plain widget built from the menu's own game sections: `install.sh` copies them in, with `GameData.qml` (the game list) and the helper, so the two stay the same. Perfect Start (`start/`) is built the same way from the menu's live tiles (`contents/ui/tiles/`). Its screen is the full-screen window Plasma's Application Dashboard uses.

A small shell helper (`contents/code/perfect.sh`) reads what QML can't read on its own; `games.py` lists games from every launcher and `gamepad.py` reads controllers. It finds Steam's library folders, app manifests, cached art, play time from `localconfig.vdf` and Steam's cached store data (description, developers, achievements). It also finds weather pictures. Nothing is sent anywhere, apart from the optional hourly forecast and the news feeds you add. Achievement icons are loaded from Steam's servers, like in the Steam client.

## Plans

- Drag-and-drop to reorder widgets

## License

GPL-2.0-or-later. See [LICENSE](LICENSE).
