// SPDX-FileCopyrightText: 2026 ARVV-source
// SPDX-License-Identifier: GPL-3.0-or-later
// Search, app grid and power buttons.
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
    readonly property var shownApps: filterApps(normalize(searchField.text))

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
        allApps = list;
    }

    // First apps that start with the text, then apps that contain it, then by description
    function filterApps(t) {
        if (!t) return allApps.filter(a => !base.hiddenApps.includes(a.id));
        const score = a => a.key.startsWith(t) ? 0 : a.key.includes(t) ? 1 : a.extra.includes(t) ? 2 : 3;
        return allApps.map(a => ({ a: a, p: score(a) })).filter(x => x.p < 3)
                      .sort((x, y) => x.p - y.p || x.a.row - y.a.row).map(x => x.a);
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
            text: menu.appHidden ? i18n("Always show") : i18n("Hide")
            icon: menu.appHidden ? "view-visible" : "view-hidden"
            onClicked: view.base.toggleHidden(menu.app.id)
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Kirigami.Units.gridUnit * 2

        PC.TextField {
            id: searchField
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: Kirigami.Units.gridUnit * 20
            focus: true
            Accessible.name: i18n("Search")
            // Qt hides centered placeholder text on focus, so it is a separate label
            PC.Label {
                anchors.centerIn: parent
                visible: searchField.text === "" && searchField.preeditText === ""
                text: i18n("Search")
                font: searchField.font
                opacity: 0.35
            }
            background: Rectangle {
                radius: height / 2
                color: Qt.alpha(Kirigami.Theme.textColor, 0.08)
            }
            topPadding: Kirigami.Units.largeSpacing
            bottomPadding: topPadding
            horizontalAlignment: TextInput.AlignHCenter
            font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.3
            onTextChanged: grid.currentIndex = 0
            Keys.onPressed: e => {
                switch (e.key) {
                case Qt.Key_Down: grid.moveCurrentIndexDown(); break;
                case Qt.Key_Up: grid.moveCurrentIndexUp(); break;
                case Qt.Key_Right: grid.moveCurrentIndexRight(); break;
                case Qt.Key_Left: grid.moveCurrentIndexLeft(); break;
                case Qt.Key_Return:
                case Qt.Key_Enter: view.openApp(view.shownApps[grid.currentIndex]); break;
                case Qt.Key_Escape: view.base.closeLauncher(); break;
                default: return;
                }
                e.accepted = true;
            }
        }

        GridView {
            id: grid
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: cellWidth * view.base.columns
            Layout.fillHeight: true
            clip: true
            interactive: contentHeight > height // if everything fits, a click on empty space reaches the background
            model: view.shownApps
            cellWidth: Math.min(view.base.cellWidth, Math.floor(view.width / view.base.columns))
            cellHeight: view.base.cellHeight
            boundsBehavior: Flickable.StopAtBounds
            highlightMoveDuration: 0

            delegate: MouseArea {
                id: app
                required property var modelData
                required property int index
                width: grid.cellWidth
                height: grid.cellHeight
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                Accessible.role: Accessible.Button
                Accessible.name: modelData.name
                onPositionChanged: e => { if (view.mouseMoved(mapToGlobal(e.x, e.y))) grid.currentIndex = index; }
                onClicked: e => {
                    if (e.button === Qt.LeftButton) return view.openApp(modelData);
                    menu.app = modelData;
                    menu.appPinned = view.base.isPinned(modelData.id);
                    menu.appHidden = view.base.hiddenApps.includes(modelData.id);
                    menu.visualParent = app;
                    menu.open(e.x, e.y);
                }

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: Kirigami.Units.smallSpacing
                    radius: 18
                    color: Kirigami.Theme.highlightColor
                    visible: app.index === grid.currentIndex
                }
                Column {
                    anchors.centerIn: parent
                    width: parent.width - Kirigami.Units.largeSpacing
                    spacing: Kirigami.Units.largeSpacing
                    Kirigami.Icon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: Kirigami.Units.iconSizes.huge
                        height: width
                        source: app.modelData.icon
                    }
                    PC.Label {
                        width: parent.width
                        text: app.modelData.name
                        color: app.index === grid.currentIndex ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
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
