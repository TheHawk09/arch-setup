import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts

PanelWindow {
    id: win
    required property var sys

    visible: sys.activePopup === "start"
    anchors {
        bottom: true
    }
    margins.bottom: sys.s(48) + 8
    implicitWidth: sys.s(520)
    implicitHeight: sys.s(500)
    focusable: true
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    color: "transparent"

    property string query: ""
    property string viewMode: "category" // "category" or "grid"
    property string selectedCategory: ""
    property bool powerMenuOpen: false

    onVisibleChanged: {
        if (visible) {
            query = ""
            selectedCategory = ""
            powerMenuOpen = false
            searchInput.forceActiveFocus()
            openAnim.restart()
        }
    }

    readonly property var pinnedList: [
        { name: "File Explorer",  icon: Qt.resolvedUrl("assets/explorer.png"), cmd: "thunar" },
        { name: "Terminal",       icon: Quickshell.iconPath("kitty", "utilities-terminal"), cmd: "kitty" },
        { name: "LibreWolf",      icon: Quickshell.iconPath("librewolf", "web-browser"), cmd: "librewolf" },
        { name: "VS Code",        icon: Quickshell.iconPath("vscode-insiders", Quickshell.iconPath("vscode", "text-editor")), cmd: "code-insiders" },
        { name: "Vesktop",        icon: Qt.resolvedUrl("file:///usr/share/icons/hicolor/scalable/apps/vesktop.svg"), cmd: "vesktop" },
        { name: "Antigravity",    icon: Qt.resolvedUrl("file:///usr/share/icons/Papirus/48x48/apps/antigravity.svg"), cmd: "antigravity" },
        { name: "Volume Mixer",   icon: Quickshell.iconPath("org.pulseaudio.pavucontrol", "audio-card"), cmd: "pavucontrol" },
        { name: "Bluetooth",      icon: Quickshell.iconPath("blueman", "bluetooth"), cmd: "blueman-manager" },
        { name: "System Monitor", icon: Quickshell.iconPath("btop", "utilities-system-monitor"), cmd: "kitty -e btop" },
        { name: "Image Viewer",   icon: Qt.resolvedUrl("file:///usr/share/icons/Papirus/48x48/apps/multimedia-photo-viewer.svg"), cmd: "imv" }
    ]

    function resolveAppIcon(iconName) {
        if (!iconName || iconName === "") return Quickshell.iconPath("application-x-executable")
        var lc = iconName.toLowerCase()
        if (lc.indexOf("vesktop") !== -1) return Qt.resolvedUrl("file:///usr/share/icons/hicolor/scalable/apps/vesktop.svg")
        if (lc.indexOf("antigravity") !== -1) return Qt.resolvedUrl("file:///usr/share/icons/Papirus/48x48/apps/antigravity.svg")
        if (lc === "multimedia-photo-viewer") return Qt.resolvedUrl("file:///usr/share/icons/Papirus/48x48/apps/multimedia-photo-viewer.svg")
        return Quickshell.iconPath(iconName, "application-x-executable")
    }

    function categorizeEntry(e) {
        var cats = (e.categories || []).join(" ").toLowerCase()
        var name = (e.name || "").toLowerCase()
        if (cats.indexOf("development") !== -1 || cats.indexOf("ide") !== -1 || name.indexOf("code") !== -1 || name.indexOf("antigravity") !== -1 || name.indexOf("neovim") !== -1 || name.indexOf("kitty") !== -1)
            return "Developer Tools"
        if (cats.indexOf("network") !== -1 || cats.indexOf("webbrowser") !== -1 || name.indexOf("librewolf") !== -1 || name.indexOf("vesktop") !== -1 || name.indexOf("discord") !== -1)
            return "Internet"
        if (cats.indexOf("audiovideo") !== -1 || cats.indexOf("audio") !== -1 || cats.indexOf("video") !== -1 || cats.indexOf("graphics") !== -1 || name.indexOf("volume") !== -1 || name.indexOf("imv") !== -1)
            return "Media"
        if (cats.indexOf("system") !== -1 || cats.indexOf("settings") !== -1 || name.indexOf("bluetooth") !== -1 || name.indexOf("btop") !== -1 || name.indexOf("thunar") !== -1)
            return "System"
        return "Utilities"
    }

    readonly property var filteredApps: {
        var q = query.trim().toLowerCase()
        var catFilter = selectedCategory
        var entries = DesktopEntries.applications.values
        var arr = []
        for (var i = 0; i < entries.length; i++) {
            var e = entries[i]
            if (!e || e.noDisplay) continue
            var name = e.name || ""
            if (catFilter !== "" && categorizeEntry(e) !== catFilter) continue
            if (q === "" || name.toLowerCase().indexOf(q) !== -1) {
                arr.push(e)
            }
        }
        arr.sort(function(a, b) {
            return (a.name || "").localeCompare(b.name || "")
        })
        return arr
    }

    readonly property var categoryCards: {
        var order = ["Developer Tools", "Internet", "Media", "System", "Utilities"]
        var map = {}
        for (var k = 0; k < order.length; k++) map[order[k]] = []
        var entries = DesktopEntries.applications.values
        for (var i = 0; i < entries.length; i++) {
            var e = entries[i]
            if (!e || e.noDisplay) continue
            var cat = categorizeEntry(e)
            if (map[cat]) map[cat].push(e)
        }
        var cards = []
        for (var j = 0; j < order.length; j++) {
            var cName = order[j]
            if (map[cName].length > 0) {
                map[cName].sort(function(a, b) { return (a.name || "").localeCompare(b.name || "") })
                cards.push({ title: cName, apps: map[cName] })
            }
        }
        return cards
    }

    // Fluent 2 Glass Acrylic Card
    Rectangle {
        id: card
        anchors.fill: parent
        radius: 10
        color: "#6610141e"
        border.width: 1
        border.color: "#26ffffff"
        clip: true
        transform: Translate { id: slideY; y: 0 }
        Keys.onEscapePressed: sys.closePopup()

        ParallelAnimation {
            id: openAnim
            NumberAnimation { target: card; property: "opacity"; from: 0.0; to: 1.0; duration: 180; easing.type: Easing.OutCubic }
            NumberAnimation { target: slideY; property: "y"; from: 14; to: 0; duration: 180; easing.type: Easing.OutCubic }
        }

        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            // Top Search Bar (blue magnifying glass per Build 26340 Start Menu)
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 72

                Rectangle {
                    anchors.fill: parent
                    anchors.leftMargin: 28
                    anchors.rightMargin: 28
                    anchors.topMargin: 20
                    anchors.bottomMargin: 14
                    radius: 19
                    color: "#18ffffff"
                    border.width: 1
                    border.color: searchInput.activeFocus ? "#60cdff" : "#26ffffff"

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 16
                        anchors.rightMargin: 16
                        spacing: 10

                        Text {
                            text: "\uE721"
                            color: "#60cdff"
                            font.family: "Segoe Fluent Icons"
                            font.pixelSize: 15
                            renderType: Text.NativeRendering
                        }

                        TextInput {
                            id: searchInput
                            Layout.fillWidth: true
                            color: "#ffffff"
                            font.family: "Segoe UI"
                            font.pixelSize: 14
                            renderType: TextInput.NativeRendering
                            text: win.query
                            onTextChanged: win.query = text
                            Keys.onEscapePressed: sys.closePopup()
                            Keys.onReturnPressed: {
                                if (win.filteredApps.length > 0) {
                                    win.filteredApps[0].execute()
                                    sys.closePopup()
                                }
                            }

                            Text {
                                visible: searchInput.text === ""
                                text: "Search for apps, settings, and documents"
                                color: "#99ffffff"
                                font.family: "Segoe UI"
                                font.pixelSize: 14
                                renderType: Text.NativeRendering
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }
                    }
                }
            }

            // Unified 26H2 Single-Scroll Body (Pinned + All Categories/Grid)
            Flickable {
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentWidth: width
                contentHeight: bodyCol.implicitHeight + 24
                clip: true

                Column {
                    id: bodyCol
                    width: parent.width - 56
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 18

                    // Pinned section (hidden during search or category drill-down)
                    Column {
                        visible: win.query.trim() === "" && win.selectedCategory === ""
                        width: parent.width
                        spacing: 10

                        Text {
                            text: "Pinned"
                            color: "#ffffff"
                            font.family: "Segoe UI"
                            font.pixelSize: 14
                            font.weight: Font.DemiBold
                            renderType: Text.NativeRendering
                        }

                        Grid {
                            width: parent.width
                            columns: 6
                            columnSpacing: 6
                            rowSpacing: 8

                            Repeater {
                                model: win.pinnedList

                                    Rectangle {
                                        id: pinTile
                                        required property var modelData
                                        width: Math.floor((bodyCol.width - 30) / 6)
                                        height: 80
                                        radius: 6
                                        color: pinMouse.containsMouse ? "#1affffff" : "transparent"
                                        scale: pinMouse.pressed ? 0.94 : 1.0

                                        Behavior on color { ColorAnimation { duration: 140; easing.type: Easing.OutCubic } }
                                        Behavior on scale { NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }

                                        Column {
                                            anchors.centerIn: parent
                                            spacing: 6

                                            IconImage {
                                                anchors.horizontalCenter: parent.horizontalCenter
                                                width: 34
                                                height: 34
                                                source: modelData.icon
                                                mipmap: true
                                            }

                                            Text {
                                                width: 96
                                                horizontalAlignment: Text.AlignHCenter
                                                elide: Text.ElideRight
                                                text: modelData.name
                                                color: "#f0f0f0"
                                                font.family: "Segoe UI"
                                                font.pixelSize: 12
                                                renderType: Text.NativeRendering
                                            }
                                        }

                                        MouseArea {
                                            id: pinMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                                            onClicked: function(mouse) {
                                                if (mouse.button === Qt.RightButton) {
                                                    var gx = Math.round((Screen.width - win.width) / 2 + pinTile.mapToItem(card, pinTile.width / 2, 0).x)
                                                    sys.openContextMenu(gx, [
                                                        { label: "Open " + modelData.name, icon: "\uE8A7", action: function() { sys.launch(modelData.cmd) } }
                                                    ])
                                                } else {
                                                    sys.launch(modelData.cmd)
                                                }
                                            }
                                        }
                                    }
                            }
                        }
                    }

                    // All section header + "View: Category v" toggle
                    Column {
                        width: parent.width
                        spacing: 10

                        RowLayout {
                            width: parent.width

                            Row {
                                spacing: 8

                                Rectangle {
                                    visible: win.selectedCategory !== ""
                                    width: 24
                                    height: 24
                                    radius: 4
                                    color: backHover.containsMouse ? "#1affffff" : "transparent"

                                    Behavior on color { ColorAnimation { duration: 140; easing.type: Easing.OutCubic } }

                                    Text {
                                        anchors.centerIn: parent
                                        text: "\uE72B"
                                        color: "#ffffff"
                                        font.family: "Segoe Fluent Icons"
                                        font.pixelSize: 12
                                        renderType: Text.NativeRendering
                                    }

                                    MouseArea {
                                        id: backHover
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        onClicked: win.selectedCategory = ""
                                    }
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: win.query.trim() !== ""
                                          ? ("Results (" + win.filteredApps.length + ")")
                                          : (win.selectedCategory !== "" ? win.selectedCategory : "All")
                                    color: "#ffffff"
                                    font.family: "Segoe UI"
                                    font.pixelSize: 14
                                    font.weight: Font.DemiBold
                                    renderType: Text.NativeRendering
                                }
                            }

                            Item { Layout.fillWidth: true }

                            // View: Category / Grid toggle pill
                            Rectangle {
                                visible: win.query.trim() === "" && win.selectedCategory === ""
                                width: viewRow.implicitWidth + 16
                                height: 26
                                radius: 5
                                color: viewHover.containsMouse ? "#20ffffff" : "#10ffffff"
                                border.width: 1
                                border.color: "#18ffffff"

                                Behavior on color { ColorAnimation { duration: 140; easing.type: Easing.OutCubic } }

                                Row {
                                    id: viewRow
                                    anchors.centerIn: parent
                                    spacing: 6

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: win.viewMode === "category" ? "View: Category" : "View: Grid"
                                        color: "#e6ffffff"
                                        font.family: "Segoe UI"
                                        font.pixelSize: 12
                                        renderType: Text.NativeRendering
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: "\uE70D"
                                        color: "#ccffffff"
                                        font.family: "Segoe Fluent Icons"
                                        font.pixelSize: 10
                                        renderType: Text.NativeRendering
                                    }
                                }

                                MouseArea {
                                    id: viewHover
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: win.viewMode = (win.viewMode === "category" ? "grid" : "category")
                                }
                            }
                        }

                        // Build 26340 Category Cards View (3 columns, 2x2 app icons inside each card)
                        Grid {
                            visible: win.query.trim() === "" && win.selectedCategory === "" && win.viewMode === "category"
                            width: parent.width
                            columns: 3
                            columnSpacing: 12
                            rowSpacing: 12

                            Repeater {
                                model: win.categoryCards

                                Column {
                                    required property var modelData
                                    width: Math.floor((bodyCol.width - 24) / 3)
                                    spacing: 6

                                    Rectangle {
                                        width: parent.width
                                        height: 128
                                        radius: 10
                                        color: catHover.containsMouse ? "#1effffff" : "#12ffffff"
                                        border.width: 1
                                        border.color: "#16ffffff"
                                        scale: catHover.pressed ? 0.97 : 1.0

                                        Behavior on color { ColorAnimation { duration: 140; easing.type: Easing.OutCubic } }
                                        Behavior on scale { NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }

                                        MouseArea {
                                            id: catHover
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            onClicked: win.selectedCategory = modelData.title
                                        }

                                        Grid {
                                            anchors.centerIn: parent
                                            columns: 2
                                            columnSpacing: 14
                                            rowSpacing: 14

                                            Repeater {
                                                model: modelData.apps.slice(0, 4)

                                                Rectangle {
                                                    required property var modelData
                                                    width: 44
                                                    height: 44
                                                    radius: 8
                                                    color: subAppHover.containsMouse ? "#24ffffff" : "transparent"

                                                    Behavior on color { ColorAnimation { duration: 140; easing.type: Easing.OutCubic } }

                                                    IconImage {
                                                        anchors.centerIn: parent
                                                        width: 30
                                                        height: 30
                                                        source: win.resolveAppIcon(modelData.icon)
                                                        mipmap: true
                                                    }

                                                    MouseArea {
                                                        id: subAppHover
                                                        anchors.fill: parent
                                                        hoverEnabled: true
                                                        onClicked: {
                                                            modelData.execute()
                                                            sys.closePopup()
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    Text {
                                        width: parent.width
                                        horizontalAlignment: Text.AlignHCenter
                                        text: modelData.title
                                        color: "#e6ffffff"
                                        font.family: "Segoe UI"
                                        font.pixelSize: 12
                                        renderType: Text.NativeRendering
                                    }
                                }
                            }
                        }

                        // Grid View (also used for search results or category drill-down)
                        Grid {
                            visible: win.query.trim() !== "" || win.selectedCategory !== "" || win.viewMode === "grid"
                            width: parent.width
                            columns: 3
                            columnSpacing: 8
                            rowSpacing: 4

                            Repeater {
                                model: win.filteredApps

                                    Rectangle {
                                        id: appRowItem
                                        required property var modelData
                                        width: Math.floor((bodyCol.width - 16) / 3)
                                        height: 42
                                        radius: 6
                                        color: appRowMouse.containsMouse ? "#1affffff" : "transparent"

                                        Behavior on color { ColorAnimation { duration: 140; easing.type: Easing.OutCubic } }

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.leftMargin: 10
                                            anchors.rightMargin: 10
                                            spacing: 10

                                            IconImage {
                                                Layout.preferredWidth: 24
                                                Layout.preferredHeight: 24
                                                source: win.resolveAppIcon(modelData.icon)
                                                mipmap: true
                                            }

                                            Text {
                                                Layout.fillWidth: true
                                                text: modelData.name
                                                color: "#ffffff"
                                                font.family: "Segoe UI"
                                                font.pixelSize: 12
                                                renderType: Text.NativeRendering
                                                elide: Text.ElideRight
                                            }
                                        }

                                        MouseArea {
                                            id: appRowMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                                            onClicked: function(mouse) {
                                                if (mouse.button === Qt.RightButton) {
                                                    var entryRef = modelData
                                                    var gx = Math.round((Screen.width - win.width) / 2 + appRowItem.mapToItem(card, appRowItem.width / 2, 0).x)
                                                    sys.openContextMenu(gx, [
                                                        { label: "Open " + entryRef.name, icon: "\uE8A7", action: function() { entryRef.execute(); sys.closePopup() } }
                                                    ])
                                                } else {
                                                    modelData.execute()
                                                    sys.closePopup()
                                                }
                                            }
                                        }
                                    }
                            }
                        }
                    }
                }
            }

            // Bottom Footer (Dynamic User + Power)
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 58
                color: "#18000000"

                Rectangle {
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 1
                    color: "#1affffff"
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 28
                    anchors.rightMargin: 28

                    // Dynamic User Pill
                    Row {
                        spacing: 10

                        Rectangle {
                            width: 32
                            height: 32
                            radius: 16
                            color: "#60cdff"

                            Text {
                                anchors.centerIn: parent
                                text: sys.userInitial
                                color: "#1e1e1e"
                                font.family: "Segoe UI"
                                font.pixelSize: 14
                                font.bold: true
                                renderType: Text.NativeRendering
                            }
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: sys.userName
                            color: "#ffffff"
                            font.family: "Segoe UI"
                            font.pixelSize: 14
                            renderType: Text.NativeRendering
                        }
                    }

                    Item { Layout.fillWidth: true }

                    // Power Button
                    Rectangle {
                        width: 38
                        height: 38
                        radius: 6
                        color: pwrMouse.containsMouse || win.powerMenuOpen ? "#1affffff" : "transparent"

                        Behavior on color { ColorAnimation { duration: 140; easing.type: Easing.OutCubic } }

                        Text {
                            anchors.centerIn: parent
                            text: "\uE7E8"
                            color: "#ffffff"
                            font.family: "Segoe Fluent Icons"
                            font.pixelSize: 16
                            renderType: Text.NativeRendering
                        }

                        MouseArea {
                            id: pwrMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: win.powerMenuOpen = !win.powerMenuOpen
                        }
                    }
                }
            }
        }

        // Inline Power Flyout
        Rectangle {
            visible: win.powerMenuOpen
            width: 156
            height: 152
            radius: 8
            color: "#99141822"
            border.width: 1
            border.color: "#26ffffff"
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.rightMargin: 24
            anchors.bottomMargin: 64

            Column {
                anchors.fill: parent
                anchors.margins: 6
                spacing: 2

                Repeater {
                    model: [
                        { label: "Lock",     icon: "\uE72E", cmd: "hyprlock -c ~/.cache/theme/hyprlock.conf" },
                        { label: "Sleep",    icon: "\uE708", cmd: "systemctl suspend" },
                        { label: "Restart",  icon: "\uE777", cmd: "systemctl reboot" },
                        { label: "Shut down",icon: "\uE7E8", cmd: "systemctl poweroff" }
                    ]

                    Rectangle {
                        required property var modelData
                        width: parent.width
                        height: 34
                        radius: 5
                        color: pmHover.containsMouse ? "#1affffff" : "transparent"

                        Behavior on color { ColorAnimation { duration: 140; easing.type: Easing.OutCubic } }

                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: 10
                            spacing: 10

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData.icon
                                color: "#ffffff"
                                font.family: "Segoe Fluent Icons"
                                font.pixelSize: 14
                                renderType: Text.NativeRendering
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData.label
                                color: "#ffffff"
                                font.family: "Segoe UI"
                                font.pixelSize: 13
                                renderType: Text.NativeRendering
                            }
                        }

                        MouseArea {
                            id: pmHover
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: sys.launch(modelData.cmd)
                        }
                    }
                }
            }
        }
    }
}
