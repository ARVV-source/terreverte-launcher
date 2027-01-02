// SPDX-FileCopyrightText: 2026 ARVV-source
// SPDX-License-Identifier: GPL-3.0-or-later
// Search, app grid with folders, and power buttons.
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kitemmodels as KItemModels
import org.kde.plasma.components as PC
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.private.sessions as Sessions

FocusScope {
    id: view
    required property var base
    property var appModel: null
    property var allApps: []
    property string openFolder: "" // its name; "" = none
    property string namingFor: "" // app that waits for the name of its new folder, written in the search box
    readonly property var homeItems: group(allApps.filter(a => !base.hiddenApps.includes(a.id)))
    readonly property var folder: homeItems.find(x => x.apps && x.folder === openFolder) || null
    readonly property string searched: namingFor ? "" : normalize(searchField.text)
    readonly property var shownItems: searched ? filterApps(searched) : folder ? folder.apps : homeItems

    // Lowercase and no accents: "musica" finds "Música"
    function normalize(t) { return String(t || "").toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "").trim(); }

    function load() {
        appModel = base.appsModel();
        if (!appModel) return;
        const role = n => appModel.KItemModels.KRoleNames.role(n);
        const rDesc = role("description"), rId = role("favoriteId");
        const list = [];
        for (let r = 0; r < appModel.count; r++) {
            const i = appModel.index(r, 0);
            const name = appModel.data(i, Qt.DisplayRole);
            if (!name) continue;
            list.push({
                row: r, name: name, icon: appModel.data(i, Qt.DecorationRole),
                id: String(appModel.data(i, rId) || "").replace(/^applications:/, ""),
                key: normalize(name), extra: normalize(appModel.data(i, rDesc))
            });
        }
        base.readKinds(list.map(a => a.id));
        allApps = list;
    }

    // First apps that start with the text, then apps that contain it, then by description
    function filterApps(t) {
        const score = a => a.key.startsWith(t) ? 0 : a.key.includes(t) ? 1 : a.extra.includes(t) ? 2 : 3;
        return allApps.map(a => ({ a: a, p: score(a) })).filter(x => x.p < 3)
                      .sort((x, y) => x.p - y.p || x.a.row - y.a.row).map(x => x.a);
    }

    // Folders first, then the apps that are in none
    function group(apps) {
        const inside = new Map(), loose = [];
        for (const a of apps) {
            const f = base.folderOf(a.id);
            if (!f) loose.push(a);
            else if (inside.has(f)) inside.get(f).push(a);
            else inside.set(f, [a]);
        }
        const folders = [];
        inside.forEach((list, f) => {
            // One game alone needs no folder, unless it was put there by hand
            if (list.length === 1 && base.automaticFolder(list[0].id) === f) loose.push(list[0]);
            else folders.push({ folder: f, name: base.folderName(f), apps: list });
        });
        return folders.sort((a, b) => a.name.localeCompare(b.name)).concat(loose.sort((a, b) => a.row - b.row));
    }

    // The chosen app is only marked once the keyboard or the mouse chooses one
    property bool choosing: false
    function move(step) {
        if (choosing || searched) step();
        choosing = true;
    }

    property real openedAt: 0
    function activate(item) {
        if (!item) return;
        if (!item.apps) return openApp(item);
        openedAt = Date.now();
        openFolder = item.folder;
        grid.currentIndex = 0;
        grid.positionViewAtBeginning();
        appear.restart();
    }
    function leaveFolder() {
        const left = openFolder;
        openFolder = "";
        appear.restart();
        grid.currentIndex = Math.max(0, homeItems.findIndex(x => x.apps && x.folder === left));
    }
    // Esc: one step back each time
    function goBack() {
        if (namingFor) { namingFor = ""; searchField.clear(); }
        else if (folder && !searched) leaveFolder();
        else base.closeLauncher();
    }

    function moveTo(id, name) {
        base.moveApp(id, name);
        if (!folder) openFolder = ""; // it was the last app there
    }
    function nameFolder(id) {
        searchField.clear();
        namingFor = id;
        searchField.forceActiveFocus();
    }
    function finishNaming() {
        const name = searchField.text.trim(), id = namingFor;
        namingFor = "";
        searchField.clear();
        if (!name) return;
        // The name of a folder that exists: that one, not another with the same name
        moveTo(id, menu.allFolders().find(f => normalize(base.folderName(f)) === normalize(name)) || name);
    }

    // The mouse only selects if it really moved, not if the apps change under it
    property point mouse: Qt.point(-1, -1)
    function mouseMoved(p) {
        const before = mouse;
        mouse = p;
        return before.x !== -1 && (Math.abs(before.x - p.x) > 1 || Math.abs(before.y - p.y) > 1);
    }

    function openApp(app) {
        if (!app) return;
        if (!appModel) { // KDE replaced the app list while the launcher was open
            load();
            app = allApps.find(a => a.id === app.id && a.name === app.name);
            if (!appModel || !app) return;
        }
        appModel.trigger(app.row, "", null);
        base.closeLauncher();
    }

    NumberAnimation on opacity { from: 0; to: 1; duration: Kirigami.Units.shortDuration }

    Component.onCompleted: { load(); searchField.forceActiveFocus(); }

    Sessions.SessionManagement { id: session }

    PlasmaExtras.Menu {
        id: menu
        property var app: null
        property bool appPinned: false
        property bool appHidden: false
        property string appFolder: ""
        property var otherFolders: []
        function allFolders() {
            const names = new Set(["Games", "Emulators"]);
            view.allApps.forEach(a => names.add(view.base.folderOf(a.id)));
            names.delete("");
            return Array.from(names).sort((a, b) => view.base.folderName(a).localeCompare(view.base.folderName(b)));
        }
        PlasmaExtras.MenuItem {
            text: i18n("Open")
            icon: "system-run"
            onClicked: view.openApp(menu.app)
        }
        PlasmaExtras.MenuItem {
            text: menu.appPinned ? i18n("Unpin from dock") : i18n("Pin to dock")
            icon: menu.appPinned ? "window-unpin" : "window-pin"
            visible: view.base.dock() !== null
            onClicked: view.base.togglePinned(menu.app.id)
        }
        PlasmaExtras.MenuItem {
            id: moveItem
            text: i18n("Move to folder")
            icon: "folder"
            readonly property PlasmaExtras.Menu submenu: PlasmaExtras.Menu {
                id: folderMenu
                visualParent: moveItem.action
                PlasmaExtras.MenuItem {
                    id: newFolderItem
                    text: i18n("New folder…")
                    icon: "folder-new"
                    onClicked: view.nameFolder(menu.app.id)
                }
            }
        }
        PlasmaExtras.MenuItem {
            text: i18n("Take out of folder")
            icon: "edit-undo"
            visible: menu.appFolder !== ""
            onClicked: view.moveTo(menu.app.id, "")
        }
        PlasmaExtras.MenuItem {
            text: menu.appHidden ? i18n("Always show") : i18n("Hide")
            icon: menu.appHidden ? "view-visible" : "view-hidden"
            onClicked: view.base.toggleHidden(menu.app.id)
        }
    }

    Instantiator { // one line for each folder, above "New folder…"
        model: menu.otherFolders
        delegate: PlasmaExtras.MenuItem {
            required property string modelData
            text: view.base.folderName(modelData)
            onClicked: view.moveTo(menu.app.id, modelData)
        }
        onObjectAdded: (index, item) => folderMenu.addMenuItem(item, newFolderItem)
        onObjectRemoved: (index, item) => folderMenu.removeMenuItem(item)
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Kirigami.Units.gridUnit * 2

        PC.TextField {
            id: searchField
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: Kirigami.Units.gridUnit * 14
            focus: true
            maximumLength: view.namingFor ? 30 : 200
            Accessible.name: hint.text
            leftPadding: glass.x + glass.width + Kirigami.Units.smallSpacing * 1.5
            rightPadding: Kirigami.Units.largeSpacing
            topPadding: Kirigami.Units.smallSpacing * 1.5
            bottomPadding: topPadding
            Kirigami.Icon {
                id: glass
                x: Kirigami.Units.largeSpacing
                anchors.verticalCenter: parent.verticalCenter
                width: Kirigami.Units.iconSizes.small; height: width
                source: view.namingFor ? "folder-new-symbolic" : "search-symbolic"
                isMask: true
                color: Kirigami.Theme.textColor
                opacity: 0.6
            }
            PC.Label {
                id: hint
                x: searchField.leftPadding
                anchors.verticalCenter: parent.verticalCenter
                visible: searchField.text === "" && searchField.preeditText === ""
                text: view.namingFor ? i18n("Name of the new folder") : i18n("Search")
                opacity: 0.5
            }
            background: Rectangle {
                radius: 10
                color: Qt.alpha(Kirigami.Theme.textColor, 0.1)
                border.width: 1
                border.color: view.namingFor ? Kirigami.Theme.highlightColor : Qt.alpha(Kirigami.Theme.textColor, 0.12)
            }
            onTextChanged: grid.currentIndex = 0
            Keys.onPressed: e => {
                switch (e.key) {
                case Qt.Key_Down: view.move(() => grid.moveCurrentIndexDown()); break;
                case Qt.Key_Up: view.move(() => grid.moveCurrentIndexUp()); break;
                case Qt.Key_Right: view.move(() => grid.moveCurrentIndexRight()); break;
                case Qt.Key_Left: view.move(() => grid.moveCurrentIndexLeft()); break;
                case Qt.Key_Return:
                case Qt.Key_Enter: view.namingFor ? view.finishNaming() : view.choosing || view.searched ? view.activate(view.shownItems[grid.currentIndex]) : undefined; break;
                case Qt.Key_Escape: view.goBack(); break;
                default: return;
                }
                e.accepted = true;
            }
        }

        Item {
            id: area
            Layout.fillWidth: true
            Layout.fillHeight: true
            readonly property bool inFolder: view.folder !== null && !view.searched
            readonly property int columns: inFolder ? Math.max(3, Math.min(5, grid.count)) : view.base.columns
            readonly property int edge: inFolder ? Kirigami.Units.gridUnit * 1.5 : 0
            transformOrigin: Item.Center

            ParallelAnimation { // a folder opens and closes with a short zoom
                id: appear
                NumberAnimation { target: area; property: "scale"; from: area.inFolder ? 0.94 : 1.03; to: 1; duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic }
                NumberAnimation { target: area; property: "opacity"; from: 0; to: 1; duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic }
            }

            PC.Label { // name of the open folder
                id: title
                visible: area.inFolder
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: panel.top
                anchors.bottomMargin: Kirigami.Units.gridUnit
                text: view.folder ? view.folder.name : ""
                textFormat: Text.PlainText
                font.pointSize: Kirigami.Theme.defaultFont.pointSize * 2.2
                font.weight: Font.DemiBold
            }
            Rectangle {
                id: panel
                visible: area.inFolder
                anchors.fill: grid
                anchors.margins: -area.edge
                radius: 36
                color: Qt.alpha(Kirigami.Theme.textColor, 0.09)
                border.width: 1
                border.color: Qt.alpha(Kirigami.Theme.textColor, 0.12)
                MouseArea { anchors.fill: parent } // a click between the apps does not close the folder
            }

            GridView {
                id: grid
                anchors.horizontalCenter: parent.horizontalCenter
                y: area.inFolder ? Math.round((area.height - height + title.height) / 2) : 0
                width: cellWidth * area.columns
                height: area.inFolder ? Math.min(contentHeight, area.height - title.height - Kirigami.Units.gridUnit * 4) : area.height
                clip: true
                interactive: contentHeight > height // if everything fits, a click on empty space reaches the background
                model: view.shownItems
                cellWidth: Math.min(view.base.cellWidth, Math.floor(view.width / view.base.columns))
                cellHeight: view.base.cellHeight
                boundsBehavior: Flickable.StopAtBounds
                highlightMoveDuration: 0

                delegate: MouseArea {
                    id: app
                    required property var modelData
                    required property int index
                    readonly property bool chosen: index === grid.currentIndex && (view.choosing || view.searched !== "")
                    readonly property int size: view.base.iconSize
                    width: grid.cellWidth
                    height: grid.cellHeight
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    Accessible.role: Accessible.Button
                    Accessible.name: modelData.name
                    onPositionChanged: e => {
                        if (!view.mouseMoved(mapToGlobal(e.x, e.y))) return;
                        grid.currentIndex = index;
                        view.choosing = true;
                    }
                    onClicked: e => {
                        if (e.button === Qt.LeftButton) {
                            // The second click of a double click on a folder must not open the app that is now under the mouse
                            if (Date.now() - view.openedAt > Application.styleHints.mouseDoubleClickInterval) view.activate(modelData);
                            return;
                        }
                        if (modelData.apps) return;
                        menu.app = modelData;
                        menu.appPinned = view.base.isPinned(modelData.id);
                        menu.appHidden = view.base.hiddenApps.includes(modelData.id);
                        menu.appFolder = view.base.folderOf(modelData.id);
                        menu.otherFolders = menu.allFolders().filter(f => f !== menu.appFolder);
                        menu.visualParent = app;
                        menu.open(e.x, e.y);
                    }

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: Kirigami.Units.smallSpacing
                        radius: 24
                        color: Qt.alpha(Kirigami.Theme.textColor, 0.1)
                        visible: app.chosen
                    }
                    Column {
                        anchors.centerIn: parent
                        width: parent.width - Kirigami.Units.largeSpacing * 2
                        spacing: Kirigami.Units.largeSpacing
                        Rectangle { // the same tile as the apps of Terreverte Dock; a folder is clear glass with its first nine apps
                            id: tile
                            readonly property bool isFolder: app.modelData.apps !== undefined
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: app.size
                            height: width
                            radius: width * 0.235
                            opacity: app.pressed ? 0.6 : 1
                            border.width: 1
                            border.color: Qt.alpha(Kirigami.Theme.textColor, 0.14)
                            gradient: Gradient {
                                GradientStop { position: 0; color: tile.isFolder ? Qt.alpha(Kirigami.Theme.textColor, 0.16) : Kirigami.ColorUtils.linearInterpolation(Kirigami.Theme.backgroundColor, Kirigami.Theme.textColor, 0.24) }
                                GradientStop { position: 1; color: tile.isFolder ? Qt.alpha(Kirigami.Theme.textColor, 0.16) : Kirigami.ColorUtils.linearInterpolation(Kirigami.Theme.backgroundColor, Kirigami.Theme.textColor, 0.08) }
                            }
                            Kirigami.Icon {
                                anchors.centerIn: parent
                                visible: !tile.isFolder
                                width: Math.round(parent.width * 0.78)
                                height: width
                                roundToIconSize: false
                                source: app.modelData.icon ?? ""
                            }
                            Grid {
                                anchors.horizontalCenter: parent.horizontalCenter
                                y: Math.round(parent.width * 0.13)
                                width: Math.round(parent.width * 0.74)
                                columns: 3
                                spacing: Math.round(parent.width * 0.04)
                                Repeater {
                                    model: (app.modelData.apps || []).slice(0, 9)
                                    Kirigami.Icon {
                                        required property var modelData
                                        width: Math.floor(app.size * 0.22); height: width
                                        roundToIconSize: false
                                        source: modelData.icon
                                    }
                                }
                            }
                        }
                        PC.Label {
                            width: parent.width
                            text: app.modelData.name
                            textFormat: Text.PlainText
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            maximumLineCount: 1
                        }
                    }
                }

                PC.Label {
                    anchors.centerIn: parent
                    visible: grid.count === 0
                    text: i18n("No app found")
                    opacity: 0.6
                }
            }
        }

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: Kirigami.Units.largeSpacing
            component PowerButton: PC.ToolButton {
                id: power
                display: PC.AbstractButton.IconOnly
                implicitWidth: 40
                implicitHeight: 40
                opacity: hovered || activeFocus ? 1 : 0.7
                contentItem: Item { // painted here: some icon themes draw these almost black
                    Kirigami.Icon {
                        anchors.centerIn: parent
                        width: Kirigami.Units.iconSizes.smallMedium; height: width
                        source: power.icon.name
                        isMask: true
                        color: Kirigami.Theme.textColor
                    }
                }
                PC.ToolTip.text: text
                PC.ToolTip.visible: hovered
                PC.ToolTip.delay: Kirigami.Units.toolTipDelay
            }
            PowerButton {
                text: i18n("Sleep"); icon.name: "system-suspend-symbolic"; visible: session.canSuspend
                onClicked: { view.base.closeLauncher(); session.suspend(); }
            }
            PowerButton {
                text: i18n("Restart"); icon.name: "system-reboot-symbolic"; visible: session.canReboot
                onClicked: session.requestReboot(Sessions.SessionManagement.ForcePrompt)
            }
            PowerButton {
                text: i18n("Shut down"); icon.name: "system-shutdown-symbolic"; visible: session.canShutdown
                onClicked: session.requestShutdown(Sessions.SessionManagement.ForcePrompt)
            }
            PowerButton {
                text: i18n("Log out"); icon.name: "system-log-out-symbolic"; visible: session.canLogout
                onClicked: session.requestLogout(Sessions.SessionManagement.ForcePrompt)
            }
        }
    }
}
