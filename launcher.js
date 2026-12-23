// SPDX-License-Identifier: GPL-3.0-or-later
// Puts the launcher at the start of the Terreverte Dock, replacing the temporary KDE menu.
// Does not touch other panels.
var p = panels().find(p => p.widgets("terreverte.dock").length > 0);
if (!p) {
    print("no Terreverte Dock found: add 'Terreverte Launcher' to your panel by hand");
} else if (p.widgets("terreverte.launcher").length > 0) {
    print("already there");
} else {
    var w = p.addWidget("terreverte.launcher");
    p.widgets("org.kde.plasma.kickoff").forEach(k => k.remove());
    w.index = 0;
    print("added to the dock");
}
