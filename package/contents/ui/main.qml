// SPDX-FileCopyrightText: 2026 ARVV-source
// SPDX-License-Identifier: GPL-3.0-or-later
// Launcher button. Opens full screen, with the background blurred.
// The content is created on open and destroyed on close.
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasma5support as Plasma5Support
import org.kde.plasma.plasmoid
import org.kde.plasma.private.kicker as Kicker

PlasmoidItem {
    id: root

    readonly property int columns: 7
    readonly property int iconSize: Kirigami.Units.gridUnit * 4.5
    readonly property int cellWidth: Kirigami.Units.gridUnit * 9
    readonly property int cellHeight: Kirigami.Units.gridUnit * 8
    readonly property real darkness: 0.72 // 0 = transparent, 1 = solid; the wallpaper shows blurred behind

    readonly property bool isOpen: dashboard.visible
    function toggleLauncher() { dashboard.toggle(); }
    function closeLauncher() { if (isOpen) dashboard.toggle(); }

    activationTogglesExpanded: false
    Plasmoid.onActivated: toggleLauncher()

    // Installed apps (kept up to date by KDE)
    Kicker.RootModel {
        id: rootModel
        autoPopulate: false
        appletInterface: root
        flat: true
        sorted: true
        showSeparators: false
        showAllApps: true
        showAllAppsCategorized: false
        showTopLevelItems: false
        showRecentApps: false
        showRecentDocs: false
        showPowerSession: false
        showFavoritesPlaceholder: false
        Component.onCompleted: refresh()
    }

    function appsModel() {
        for (let n = 0; n < rootModel.count; n++) {
            const m = rootModel.modelForRow(n);
            if (m && m.count > 0) return m; // "All apps" comes first
        }
        return null;
    }

    // Hidden: not shown in the grid, but search still finds them
    readonly property var hiddenApps: Array.from(Plasmoid.configuration.hiddenApps)
    function toggleHidden(id) {
        Plasmoid.configuration.hiddenApps = hiddenApps.includes(id) ? hiddenApps.filter(x => x !== id) : hiddenApps.concat(id);
    }

    // Folders. KDE says what each app is, so games and emulators get theirs alone.
    // An app moved by hand stays where it was put ("" = in no folder).
    property var kinds: ({}) // { app: its automatic folder, or "" }
    readonly property var movedApps: {
        try { return JSON.parse(Plasmoid.configuration.folders) || {}; } catch (e) { return {}; }
    }
    Plasma5Support.DataSource { id: appInfo; engine: "apps" }
    function readKinds(ids) {
        if (ids.every(id => id in kinds)) return; // only reads again when there is a new app
        const found = {};
        appInfo.connectedSources = appInfo.sources.filter(s => s.endsWith(".desktop"));
        for (const id of appInfo.connectedSources) {
            const info = appInfo.data[id];
            const categories = Array.from(info && info.categories || []);
            if (info) found[id] = !categories.includes("Game") ? "" : categories.includes("Emulator") ? "Emulators" : "Games";
        }
        appInfo.connectedSources = []; // read once: nothing stays listening
        kinds = found;
    }
    function automaticFolder(id) { return kinds[id] || ""; }
    function folderOf(id) { return movedApps[id] ?? automaticFolder(id); }
    function folderName(folder) { return folder === "Games" ? i18n("Games") : folder === "Emulators" ? i18n("Emulators") : folder; }
    function moveApp(id, folder) {
        const moved = Object.assign({}, movedApps);
        if (folder === automaticFolder(id)) delete moved[id];
        else moved[id] = folder;
        Plasmoid.configuration.folders = JSON.stringify(moved);
    }

    // The Terreverte dock in the same panel, if any
    function dock() {
        const list = Plasmoid.containment ? Plasmoid.containment.applets : [];
        for (const a of list) if (a.pluginName === "terreverte.dock") return a;
        return null;
    }
    function isPinned(id) {
        const d = dock();
        return d !== null && Array.from(d.configuration.launchers).includes("applications:" + id);
    }
    function togglePinned(id) {
        const d = dock();
        if (!d) return;
        const l = Array.from(d.configuration.launchers);
        const url = "applications:" + id;
        d.configuration.launchers = l.includes(url) ? l.filter(x => x !== url) : l.concat(url);
    }

    toolTipMainText: i18n("Apps")
    toolTipSubText: ""

    preferredRepresentation: fullRepresentation
    fullRepresentation: MouseArea {
        Layout.minimumWidth: Math.round(height * 0.86)
        Layout.preferredWidth: Layout.minimumWidth
        hoverEnabled: true
        Accessible.role: Accessible.Button
        Accessible.name: i18n("Open launcher")
        onClicked: root.toggleLauncher()

        Rectangle { // the same tile as the apps of Terreverte Dock
            id: tile
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height - height - Math.round(parent.height * 0.125)
            width: Math.round(parent.height * 0.8)
            height: width
            radius: width * 0.235
            border.width: 1
            border.color: Qt.alpha(Kirigami.Theme.textColor, 0.14)
            gradient: Gradient {
                GradientStop { position: 0; color: Kirigami.ColorUtils.linearInterpolation(Kirigami.Theme.backgroundColor, Kirigami.Theme.textColor, 0.24) }
                GradientStop { position: 1; color: Kirigami.ColorUtils.linearInterpolation(Kirigami.Theme.backgroundColor, Kirigami.Theme.textColor, 0.08) }
            }
            transformOrigin: Item.Bottom
            scale: parent.containsMouse ? 1.12 : 1
            Behavior on scale { NumberAnimation { duration: Kirigami.Units.shortDuration; easing.type: Easing.OutCubic } }
        }

        Grid { // nine dots; the one in the middle has the accent, and all of them while it is open
            id: dots
            anchors.centerIn: tile
            readonly property int dot: Math.max(3, Math.round(parent.height * 0.09))
            columns: 3
            spacing: Math.max(2, Math.round(dot * 0.85))
            Repeater {
                model: 9
                Rectangle {
                    required property int index
                    width: dots.dot; height: width; radius: width / 2
                    color: root.isOpen || index === 4 ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor
                }
            }
            scale: tile.scale
        }
    }

    Kicker.DashboardWindow {
        id: dashboard
        visualParent: root
        backgroundColor: Qt.alpha(Qt.darker(Kirigami.Theme.backgroundColor, 1.5), root.darkness)
        onKeyEscapePressed: content.item ? content.item.goBack() : root.closeLauncher()

        mainItem: MouseArea { // click on an empty space: leaves the folder, or closes
            anchors.fill: parent
            onClicked: content.item ? content.item.goBack() : root.closeLauncher()

            Loader {
                id: content
                anchors.fill: parent
                anchors.margins: Kirigami.Units.gridUnit * 3
                active: root.isOpen
                focus: true
                sourceComponent: LauncherView { base: root }
            }
        }
    }
}
