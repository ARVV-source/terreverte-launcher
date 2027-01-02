<h1 align="center">Terreverte Launcher</h1>

<p align="center">A light, full-screen app menu for KDE Plasma 6. Press Meta and type.</p>

<p align="center">
  <img alt="KDE Plasma 6" src="https://img.shields.io/badge/KDE_Plasma-6-8f9f5c?style=flat-square&logo=kde&logoColor=white">
  <a href="LICENSE"><img alt="License: GPL-3.0" src="https://img.shields.io/badge/license-GPL--3.0-8f9f5c?style=flat-square"></a>
</p>

<p align="center">
  <img src="screenshots/launcher.png" width="800" alt="The launcher: a search box, a grid of apps and the power buttons">
</p>

No fixed theme: it uses the system colors.

- **Meta** or a click on the button: opens full screen, over the blurred desktop. Click an empty space: leaves the folder, or closes.
- **Type** to search (accents are ignored). Arrows to move, Enter to open, Esc to close.
- **Folders:** games and emulators get together by themselves. Right click an app → Move to folder, for another folder or a new one. Esc goes back.
- **Same tiles** as the [Terreverte Dock](https://github.com/ARVV-source/terreverte-dock), and folders open in a glass panel.
- **Right click:** pin to or unpin from the [Terreverte Dock](https://github.com/ARVV-source/terreverte-dock).
- **Bottom:** sleep, restart, shut down and log out. The last three ask for confirmation.
- **Right click → Hide:** the app no longer shows in the grid, but search still finds it. "Always show" brings it back.

The window is created when it opens and destroyed when it closes. It only searches apps, not files or the internet.
The app list and the power actions come from KDE.

## Usage

    git clone https://github.com/ARVV-source/terreverte-launcher
    cd terreverte-launcher
    ./install.sh      # install, or update if you changed something
    ./uninstall.sh    # remove it and bring back the KDE menu

The interface is in English, with a Spanish translation. To add a language, copy `po/es.po` to `po/<code>.po` and translate it.

The button (nine dots) is drawn in `package/contents/ui/main.qml`.

## More from Terreverte

Small pieces for a calm KDE desktop. Each one works on its own.

| | |
|---|---|
| [Style](https://github.com/ARVV-source/terreverte-style) | rounded corners and transparency |
| [Top Bar](https://github.com/ARVV-source/terreverte-top-bar) | active app, clock and system monitor |
| [Dock](https://github.com/ARVV-source/terreverte-dock) | a short dock with a wave |
| [Clock](https://github.com/ARVV-source/terreverte-widget-clock) | big clock and date |
| [Music](https://github.com/ARVV-source/terreverte-widget-music) | what is playing |
| [Resources](https://github.com/ARVV-source/terreverte-widget-resources) | CPU, RAM, GPU and disk |
| [Battery](https://github.com/ARVV-source/terreverte-widget-battery) | charge, time and health |
| [Notes](https://github.com/ARVV-source/terreverte-widget-notes) | quick notes |
| [Comics](https://github.com/ARVV-source/terreverte-widget-comics) | a random comic panel |
| [World Loading](https://github.com/ARVV-source/terreverte-world-splash) | login splash with chunks |

License: GPL-3.0-or-later
