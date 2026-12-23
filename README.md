# Terreverte Launcher

A light app menu for KDE Plasma 6. No fixed theme: it uses the system colors.

- **Meta** or a click on the button: opens full screen, with the background blurred. Click an empty space: closes.
- **Type** to search (accents are ignored). Arrows to move, Enter to open, Esc to close.
- **Right click:** pin to or unpin from the [Terreverte Dock](https://github.com/ARVV-source/terreverte-dock).
- **Bottom:** sleep, restart, shut down and log out. The last three ask for confirmation.
- **Right click → Hide:** the app no longer shows in the grid, but search still finds it. "Always show" brings it back.

The window is created when it opens and destroyed when it closes. It only searches apps, not files or the internet.
The app list and the power actions come from KDE.

## Usage

    ./install.sh      # install, or update if you changed something
    ./uninstall.sh    # remove it and bring back the KDE menu

The interface is in English, with a Spanish translation. To add a language, copy `po/es.po` to `po/<code>.po` and translate it.

Button icon: `package/contents/icons/launcher.svg`

License: GPL-3.0-or-later
