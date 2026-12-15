import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts

PanelWindow {
    id: win
    required property var sys

    readonly property bool isOpen: sys.activePopup === "search" || (sys.activePopup === "context" && sys._returnPopup === "search")
    visible: isOpen || closeAnim.running
    anchors {
        bottom: true
    }
    margins.bottom: sys.s(48) + 10
    implicitWidth: sys.s(400)
    implicitHeight: sys.s(440)
    focusable: true
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    color: "transparent"

    property string query: ""

    onIsOpenChanged: {
        if (isOpen) {
            closeAnim.stop()
            query = ""
            searchBox.forceActiveFocus()
            openAnim.restart()
        } else {
            openAnim.stop()
            closeAnim.restart()
        }
    }

    readonly property bool showBrightnessAction: {
        var q = query.trim().toLowerCase()
        return sys.hasBrightness && q !== "" && ("brightness screen display".indexOf(q) !== -1 || q.indexOf("bright") !== -1)
    }

    readonly property bool showVolumeAction: {
        var q = query.trim().toLowerCase()
        return q !== "" && ("volume sound audio mute".indexOf(q) !== -1 || q.indexOf("vol") !== -1)
    }

    readonly property var quickActions: [
        { name: "File Explorer",      sub: "System",          icon: Qt.resolvedUrl("assets/explorer.png"), cmd: "thunar" },
        { name: "Bluetooth settings", sub: "System settings", icon: Quickshell.iconPath("blueman", "bluetooth"), cmd: "blueman-manager" },
        { name: "Audio mixer",        sub: "System settings", icon: Quickshell.iconPath("org.pulseaudio.pavucontrol", "audio-card"), cmd: "pavucontrol" },
        { name: "Snipping Tool",      sub: "App",             icon: Qt.resolvedUrl("file:///usr/share/icons/Papirus/48x48/apps/accessories-screenshot.svg"), cmd: 'sh -c \'mkdir -p ~/Pictures/Screenshots && grim -g "$(slurp)" ~/Pictures/Screenshots/$(date +%Y-%m-%d_%H-%M-%S).png\'' },
        { name: "Lock screen",        sub: "System",          icon: Qt.resolvedUrl("file:///usr/share/icons/Papirus/48x48/apps/system-lock-screen.svg"), cmd: "hyprlock -c ~/.cache/theme/hyprlock.conf" }
    ]

    readonly property var matchedApps: {
        var q = query.trim().toLowerCase()
        var results = []
        var entries = DesktopEntries.applications.values
        for (var i = 0; i < entries.length; i++) {
            var e = entries[i]
            if (!e || e.noDisplay) continue
            var name = e.name || ""
            if (q === "" || name.toLowerCase().indexOf(q) !== -1) {
                results.push({ type: "app", name: name, sub: "App", entry: e })
            }
        }
        results.sort(function(a, b) { return a.name.localeCompare(b.name) })

        for (var j = 0; j < quickActions.length; j++) {
            var qa = quickActions[j]
            if (q === "" || qa.name.toLowerCase().indexOf(q) !== -1) {
                results.push({ type: "cmd", name: qa.name, sub: qa.sub, icon: qa.icon, cmd: qa.cmd })
            }
        }
        return results.slice(0, 12)
    }

    function openTopResult() {
        if (matchedApps.length > 0) {
            var top = matchedApps[0]
            if (top.type === "app") {
                top.entry.execute()
                sys.closePopup()
            } else {
                sys.launch(top.cmd)
            }
        }
    }

    // Build 26340 Glass Acrylic Search Card (Results on TOP, Search Box at BOTTOM)
    Rectangle {
        id: card
        anchors.fill: parent
        radius: 12
        color: "#6610141e"
        border.width: 1
        border.color: "#28ffffff"
        clip: true
        transform: Translate { id: slideY; y: 0 }
        Keys.onEscapePressed: sys.closePopup()

        // Click anywhere on SearchPopup while ContextMenu is open to dismiss ContextMenu
        MouseArea {
            visible: sys.activePopup === "context"
            anchors.fill: parent
            z: 99
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: sys.activePopup = "search"
        }

        ParallelAnimation {
            id: openAnim
            NumberAnimation { target: card; property: "opacity"; from: 0.0; to: 1.0; duration: 180; easing.type: Easing.OutCubic }
            NumberAnimation { target: slideY; property: "y"; from: 14; to: 0; duration: 180; easing.type: Easing.OutCubic }
        }

        ParallelAnimation {
            id: closeAnim
            NumberAnimation { target: card; property: "opacity"; from: 1.0; to: 0.0; duration: 140; easing.type: Easing.InCubic }
            NumberAnimation { target: slideY; property: "y"; from: 0; to: 12; duration: 140; easing.type: Easing.InCubic }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 10

            // Top: Scrollable Results + Inline ⚡ Action Sliders
            Flickable {
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentWidth: width
                contentHeight: resCol.implicitHeight
                clip: true

                Column {
                    id: resCol
                    width: parent.width
                    spacing: 6

                    // Inline ⚡ Action: Brightness (matches Screenshot 2026-12-14 221340.png)
                    Rectangle {
                        visible: win.showBrightnessAction
                        width: parent.width
                        height: 142
                        radius: 8
                        color: "#18ffffff"
                        border.width: 1
                        border.color: "#22ffffff"

                        // Left #60cdff active indicator pill
                        Rectangle {
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.topMargin: 12
                            width: 3
                            height: 20
                            radius: 1.5
                            color: "#60cdff"
                        }

                        Column {
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 10

                            RowLayout {
                                width: parent.width
                                spacing: 10

                                Text {
                                    text: "\uE706"
                                    color: "#ffffff"
                                    font.family: "Segoe Fluent Icons"
                                    font.pixelSize: 16
                                    renderType: Text.NativeRendering
                                }

                                Column {
                                    Layout.fillWidth: true
                                    spacing: 1

                                    Text {
                                        text: "Increase brightness"
                                        color: "#ffffff"
                                        font.family: "Segoe UI"
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                        renderType: Text.NativeRendering
                                    }
                                    Text {
                                        text: "⚡ Action"
                                        color: "#60cdff"
                                        font.family: "Segoe UI"
                                        font.pixelSize: 11
                                        renderType: Text.NativeRendering
                                    }
                                }

                                Text {
                                    text: "\uE712"
                                    color: "#99ffffff"
                                    font.family: "Segoe Fluent Icons"
                                    font.pixelSize: 13
                                    renderType: Text.NativeRendering
                                }
                                Text {
                                    text: "\uE751"
                                    color: "#99ffffff"
                                    font.family: "Segoe Fluent Icons"
                                    font.pixelSize: 13
                                    renderType: Text.NativeRendering
                                }
                            }

                            Rectangle {
                                width: parent.width
                                height: 70
                                radius: 6
                                color: "#14ffffff"

                                Column {
                                    anchors.fill: parent
                                    anchors.margins: 10
                                    spacing: 6

                                    RowLayout {
                                        width: parent.width
                                        Column {
                                            Layout.fillWidth: true
                                            spacing: 1
                                            Text {
                                                text: "Brightness"
                                                color: "#ffffff"
                                                font.family: "Segoe UI"
                                                font.pixelSize: 12
                                                font.weight: Font.DemiBold
                                                renderType: Text.NativeRendering
                                            }
                                            Text {
                                                text: "Adjust the brightness of the built-in display"
                                                color: "#aaffffff"
                                                font.family: "Segoe UI"
                                                font.pixelSize: 11
                                                renderType: Text.NativeRendering
                                            }
                                        }
                                        Text {
                                            text: sys.brightness + "%"
                                            color: "#ffffff"
                                            font.family: "Segoe UI"
                                            font.pixelSize: 11
                                            renderType: Text.NativeRendering
                                        }
                                    }

                                    Item {
                                        width: parent.width
                                        height: 18

                                        Rectangle {
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: parent.width
                                            height: 4
                                            radius: 2
                                            color: "#33ffffff"

                                            Rectangle {
                                                width: Math.max(0, Math.min(parent.width, parent.width * (sys.brightness / 100)))
                                                height: 4
                                                radius: 2
                                                color: "#60cdff"
                                            }
                                        }

                                        Rectangle {
                                            anchors.verticalCenter: parent.verticalCenter
                                            x: parent.width * (sys.brightness / 100) - width / 2
                                            width: 14
                                            height: 14
                                            radius: 7
                                            color: "#ffffff"

                                            Rectangle {
                                                anchors.centerIn: parent
                                                width: 8
                                                height: 8
                                                radius: 4
                                                color: "#60cdff"
                                            }
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            onPressed: function(mouse) { sys.setBrightness((mouse.x / width) * 100) }
                                            onPositionChanged: function(mouse) {
                                                if (pressed) sys.setBrightness((mouse.x / width) * 100)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Inline ⚡ Action: Volume
                    Rectangle {
                        visible: win.showVolumeAction
                        width: parent.width
                        height: 142
                        radius: 8
                        color: "#18ffffff"
                        border.width: 1
                        border.color: "#22ffffff"

                        Rectangle {
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.topMargin: 12
                            width: 3
                            height: 20
                            radius: 1.5
                            color: "#60cdff"
                        }

                        Column {
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 10

                            RowLayout {
                                width: parent.width
                                spacing: 10

                                Text {
                                    text: (sys.volMuted || sys.volPct <= 0) ? "\uE74F" : "\uE995"
                                    color: "#ffffff"
                                    font.family: "Segoe Fluent Icons"
                                    font.pixelSize: 16
                                    renderType: Text.NativeRendering
                                }

                                Column {
                                    Layout.fillWidth: true
                                    spacing: 1

                                    Text {
                                        text: "Adjust output volume"
                                        color: "#ffffff"
                                        font.family: "Segoe UI"
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                        renderType: Text.NativeRendering
                                    }
                                    Text {
                                        text: "⚡ Action"
                                        color: "#60cdff"
                                        font.family: "Segoe UI"
                                        font.pixelSize: 11
                                        renderType: Text.NativeRendering
                                    }
                                }

                                Text {
                                    text: "\uE712"
                                    color: "#99ffffff"
                                    font.family: "Segoe Fluent Icons"
                                    font.pixelSize: 13
                                    renderType: Text.NativeRendering
                                }
                                Text {
                                    text: "\uE751"
                                    color: "#99ffffff"
                                    font.family: "Segoe Fluent Icons"
                                    font.pixelSize: 13
                                    renderType: Text.NativeRendering
                                }
                            }

                            Rectangle {
                                width: parent.width
                                height: 70
                                radius: 6
                                color: "#14ffffff"

                                Column {
                                    anchors.fill: parent
                                    anchors.margins: 10
                                    spacing: 6

                                    RowLayout {
                                        width: parent.width
                                        Column {
                                            Layout.fillWidth: true
                                            spacing: 1
                                            Text {
                                                text: "Volume"
                                                color: "#ffffff"
                                                font.family: "Segoe UI"
                                                font.pixelSize: 12
                                                font.weight: Font.DemiBold
                                                renderType: Text.NativeRendering
                                            }
                                            Text {
                                                text: sys.volMuted ? "Muted (click icon to unmute)" : "Adjust the system output volume"
                                                color: "#aaffffff"
                                                font.family: "Segoe UI"
                                                font.pixelSize: 11
                                                renderType: Text.NativeRendering
                                            }
                                        }
                                        Text {
                                            text: sys.volPct + "%"
                                            color: "#ffffff"
                                            font.family: "Segoe UI"
                                            font.pixelSize: 11
                                            renderType: Text.NativeRendering
                                        }
                                    }

                                    Item {
                                        width: parent.width
                                        height: 18

                                        Rectangle {
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: parent.width
                                            height: 4
                                            radius: 2
                                            color: "#33ffffff"

                                            Rectangle {
                                                width: Math.max(0, Math.min(parent.width, parent.width * ((sys.volMuted ? 0 : sys.volPct) / 100)))
                                                height: 4
                                                radius: 2
                                                color: "#60cdff"
                                            }
                                        }

                                        Rectangle {
                                            anchors.verticalCenter: parent.verticalCenter
                                            x: parent.width * ((sys.volMuted ? 0 : sys.volPct) / 100) - width / 2
                                            width: 14
                                            height: 14
                                            radius: 7
                                            color: "#ffffff"

                                            Rectangle {
                                                anchors.centerIn: parent
                                                width: 8
                                                height: 8
                                                radius: 4
                                                color: "#60cdff"
                                            }
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            onPressed: function(mouse) { sys.setVolume((mouse.x / width) * 100) }
                                            onPositionChanged: function(mouse) {
                                                if (pressed) sys.setVolume((mouse.x / width) * 100)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // App & Setting Matches
                    Repeater {
                        model: win.matchedApps

                        Rectangle {
                            id: searchRowItem
                            required property var modelData
                            width: parent.width
                            height: 48
                            radius: 8
                            color: rowHover.containsMouse ? "#1affffff" : "transparent"

                            Behavior on color { ColorAnimation { duration: 140; easing.type: Easing.OutCubic } }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                spacing: 12

                                IconImage {
                                    visible: modelData.type === "app"
                                    Layout.preferredWidth: 26
                                    Layout.preferredHeight: 26
                                    source: (modelData.type === "app" && modelData.entry.icon)
                                            ? (modelData.entry.icon.toLowerCase().indexOf("vesktop") !== -1
                                               ? Qt.resolvedUrl("file:///usr/share/icons/hicolor/scalable/apps/vesktop.svg")
                                               : (modelData.entry.icon.toLowerCase().indexOf("antigravity") !== -1
                                                  ? Qt.resolvedUrl("file:///usr/share/icons/Papirus/48x48/apps/antigravity.svg")
                                                  : (modelData.entry.icon === "multimedia-photo-viewer"
                                                     ? Qt.resolvedUrl("file:///usr/share/icons/Papirus/48x48/apps/multimedia-photo-viewer.svg")
                                                     : Quickshell.iconPath(modelData.entry.icon, "application-x-executable"))))
                                            : ""
                                    mipmap: true
                                }

                                IconImage {
                                    visible: modelData.type === "cmd"
                                    Layout.preferredWidth: 26
                                    Layout.preferredHeight: 26
                                    source: modelData.type === "cmd" ? modelData.icon : ""
                                    mipmap: true
                                }

                                Column {
                                    Layout.fillWidth: true
                                    spacing: 1

                                    Text {
                                        width: parent.width
                                        elide: Text.ElideRight
                                        text: modelData.name
                                        color: "#ffffff"
                                        font.family: "Segoe UI"
                                        font.pixelSize: 13
                                        renderType: Text.NativeRendering
                                    }
                                    Text {
                                        text: modelData.sub
                                        color: "#99ffffff"
                                        font.family: "Segoe UI"
                                        font.pixelSize: 11
                                        renderType: Text.NativeRendering
                                    }
                                }
                            }

                            MouseArea {
                                id: rowHover
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                onClicked: function(mouse) {
                                    if (mouse.button === Qt.RightButton) {
                                        var itemRef = modelData
                                        var pos = searchRowItem.mapToItem(card, mouse.x, mouse.y)
                                        var gx = Math.round((Screen.width - win.width) / 2 + pos.x)
                                        var gy = Math.round(Screen.height - sys.s(48) - 10 - win.height + pos.y)
                                        var cmdStr = itemRef.type === "app" ? (itemRef.entry.execString || itemRef.name.toLowerCase()) : itemRef.cmd
                                        var matchStr = (cmdStr.split(" ")[0] || itemRef.name).toLowerCase()
                                        var iconUrl = itemRef.type === "app" ? sys.resolveIcon(matchStr) : itemRef.icon
                                        var tbPinned = sys.isTaskbarPinned(matchStr)
                                        sys.openContextMenu(gx, [
                                            { label: "Open " + itemRef.name, icon: "\uE8A7", action: function() {
                                                if (itemRef.type === "app") { itemRef.entry.execute(); sys.closePopup() }
                                                else sys.launch(itemRef.cmd)
                                            } },
                                            tbPinned
                                                ? { label: "Unpin from taskbar", icon: "\uE77A", action: function() { sys.unpinTaskbarApp(matchStr); sys.activePopup = "search" } }
                                                : { label: "Pin to taskbar",     icon: "\uE718", action: function() { sys.pinTaskbarApp(itemRef.name, iconUrl, cmdStr, matchStr); sys.activePopup = "search" } }
                                        ], gy)
                                    } else if (modelData.type === "app") {
                                        modelData.entry.execute()
                                        sys.closePopup()
                                    } else {
                                        sys.launch(modelData.cmd)
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Bottom Search Input Card (Build 26340 style with Open pill)
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 82
                radius: 10
                color: "#18ffffff"
                border.width: 1
                border.color: searchBox.activeFocus ? "#60cdff" : "#26ffffff"

                Item {
                    anchors.fill: parent
                    anchors.margins: 12

                    TextInput {
                        id: searchBox
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        color: "#ffffff"
                        font.family: "Segoe UI"
                        font.pixelSize: 14
                        renderType: TextInput.NativeRendering
                        text: win.query
                        onTextChanged: win.query = text
                        Keys.onEscapePressed: sys.closePopup()
                        Keys.onReturnPressed: win.openTopResult()

                        Text {
                            visible: searchBox.text === ""
                            text: "Search"
                            color: "#99ffffff"
                            font.family: "Segoe UI"
                            font.pixelSize: 14
                            renderType: Text.NativeRendering
                        }
                    }

                    // Blue "Open" pill button in bottom-right when typing
                    Rectangle {
                        visible: win.query.trim() !== "" && win.matchedApps.length > 0
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        width: 66
                        height: 30
                        radius: 6
                        color: openBtnMouse.containsMouse ? "#78d6ff" : "#60cdff"

                        Behavior on color { ColorAnimation { duration: 140; easing.type: Easing.OutCubic } }

                        Text {
                            anchors.centerIn: parent
                            text: "Open"
                            color: "#141822"
                            font.family: "Segoe UI"
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                            renderType: Text.NativeRendering
                        }

                        MouseArea {
                            id: openBtnMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: win.openTopResult()
                        }
                    }
                }
            }
        }
    }
}
