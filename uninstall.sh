#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Removes the launcher and puts the KDE menu back on the Terreverte Dock, so you still have a menu.
set -euo pipefail
qdbus-qt6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript '
panels().forEach(p => {
    var l = p.widgets("terreverte.launcher");
    if (!l.length) return;
    l.forEach(w => w.remove());
    p.addWidget("org.kde.plasma.kickoff").index = 0;
});'
kpackagetool6 -t Plasma/Applet -r terreverte.launcher
