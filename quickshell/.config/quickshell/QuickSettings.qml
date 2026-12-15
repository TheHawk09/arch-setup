import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

PanelWindow {
    id: win
    required property var sys

    readonly property bool isOpen: sys.activePopup === "quick"
    visible: isOpen || closeAnim.running
    anchors {
        bottom: true
        right: true
    }
    margins.bottom: sys.s(48) + 8
    margins.right: 12
    implicitWidth: 380
    implicitHeight: stackCol.implicitHeight
    focusable: true
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    color: "transparent"

    onIsOpenChanged: {
        if (isOpen) {
            closeAnim.stop()
            openAnim.restart()
        } else {
            openAnim.stop()
            closeAnim.restart()
        }
    }

    Item {
        anchors.fill: parent
        focus: win.visible
        Keys.onEscapePressed: sys.closePopup()

        Column {
            id: stackCol
            width: parent.width
            spacing: 10
            transform: Translate { id: slideY; y: 0 }

            ParallelAnimation {
                id: openAnim
                NumberAnimation { target: stackCol; property: "opacity"; from: 0.0; to: 1.0; duration: 180; easing.type: Easing.OutCubic }
                NumberAnimation { target: slideY; property: "y"; from: 14; to: 0; duration: 180; easing.type: Easing.OutCubic }
            }

            ParallelAnimation {
                id: closeAnim
                NumberAnimation { target: stackCol; property: "opacity"; from: 1.0; to: 0.0; duration: 140; easing.type: Easing.InCubic }
                NumberAnimation { target: slideY; property: "y"; from: 0; to: 12; duration: 140; easing.type: Easing.InCubic }
            }

            // Top Floating Media Player Card (Build 26340 style, auto-shows when playerctl active)
            Rectangle {
                visible: sys.mediaActive
                width: parent.width
                height: 136
                radius: 10
                color: "#6610141e"
                border.width: 1
                border.color: "#26ffffff"
                clip: true

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 8

                Row {
                    spacing: 8

                    Image {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 16
                        height: 16
                        source: (sys.mediaActive && sys.mediaPlayer !== "") ? sys.resolveIcon(sys.mediaPlayer) : ""
                        sourceSize.width: 32
                        sourceSize.height: 32
                        mipmap: true
                        smooth: true
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: sys.mediaPlayer
                        color: "#ccffffff"
                        font.family: "Segoe UI"
                        font.pixelSize: 12
                        renderType: Text.NativeRendering
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: sys.mediaTitle
                    color: "#ffffff"
                    font.family: "Segoe UI"
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                    renderType: Text.NativeRendering
                }

                Item { Layout.fillHeight: true }

                Row {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 24

                    Rectangle {
                        width: 36
                        height: 36
                        radius: 6
                        color: prevMediaHover.containsMouse ? "#1affffff" : "transparent"

                        Behavior on color { ColorAnimation { duration: 140; easing.type: Easing.OutCubic } }

                        Text {
                            anchors.centerIn: parent
                            text: "\uE892"
                            color: "#ffffff"
                            font.family: "Segoe Fluent Icons"
                            font.pixelSize: 15
                            renderType: Text.NativeRendering
                        }

                        MouseArea {
                            id: prevMediaHover
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: sys.mediaPrev()
                        }
                    }

                    Rectangle {
                        width: 40
                        height: 36
                        radius: 6
                        color: playHover.containsMouse ? "#1affffff" : "transparent"

                        Behavior on color { ColorAnimation { duration: 140; easing.type: Easing.OutCubic } }

                        Text {
                            anchors.centerIn: parent
                            text: sys.mediaStatus === "Playing" ? "\uE769" : "\uE768"
                            color: "#ffffff"
                            font.family: "Segoe Fluent Icons"
                            font.pixelSize: 18
                            renderType: Text.NativeRendering
                        }

                        MouseArea {
                            id: playHover
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: sys.mediaPlayPause()
                        }
                    }

                    Rectangle {
                        width: 36
                        height: 36
                        radius: 6
                        color: nextMediaHover.containsMouse ? "#1affffff" : "transparent"

                        Behavior on color { ColorAnimation { duration: 140; easing.type: Easing.OutCubic } }

                        Text {
                            anchors.centerIn: parent
                            text: "\uE893"
                            color: "#ffffff"
                            font.family: "Segoe Fluent Icons"
                            font.pixelSize: 15
                            renderType: Text.NativeRendering
                        }

                        MouseArea {
                            id: nextMediaHover
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: sys.mediaNext()
                        }
                    }
                }
            }
        }

        // Main Quick Settings Card
        Rectangle {
            width: parent.width
            height: quickCol.implicitHeight + 48
            radius: 10
            color: "#6610141e"
            border.width: 1
            border.color: "#26ffffff"
            clip: true

            ColumnLayout {
                anchors.fill: parent
                spacing: 0

                // Top: 2x3 Quick Toggles + Brightness & Volume Sliders
                Column {
                    id: quickCol
                    Layout.fillWidth: true
                    padding: 18
                    spacing: 18

                    // 2x3 Toggle Tiles Grid (with Win11 split | > tiles on Wi-Fi & Bluetooth)
                    Grid {
                        width: parent.width - 36
                        columns: 3
                        columnSpacing: 8
                        rowSpacing: 12

                        Repeater {
                            model: [
                                {
                                    title: "Wi-Fi",
                                    sub: sys.wifiSsid,
                                    icon: sys.wifiConnected ? "\uE701" : "\uF384",
                                    active: sys.wifiConnected,
                                    split: true,
                                    action: function() { sys.toggleWifi() },
                                    subAction: function() { sys.launch("kitty -e nmtui") }
                                },
                                {
                                    title: "Bluetooth",
                                    sub: sys.hasBluetooth ? (sys.btPowered ? "On" : "Off") : "N/A",
                                    icon: "\uE702",
                                    active: sys.btPowered,
                                    split: true,
                                    action: function() { sys.toggleBluetooth() },
                                    subAction: function() { sys.launch("blueman-manager") }
                                },
                                {
                                    title: "Energy saver",
                                    sub: sys.hasPowerProfiles ? (sys.powerProfile === "power-saver" ? "On" : "Off") : "N/A",
                                    icon: "\uEBB6",
                                    active: sys.powerProfile === "power-saver",
                                    split: false,
                                    action: function() { sys.toggleEnergySaver() },
                                    subAction: function() {}
                                },
                                {
                                    title: "Night light",
                                    sub: sys.nightLight ? "On" : "Off",
                                    icon: "\uE708",
                                    active: sys.nightLight,
                                    split: false,
                                    action: function() { sys.toggleNightLight() },
                                    subAction: function() {}
                                },
                                {
                                    title: "Performance",
                                    sub: sys.hasPowerProfiles ? (sys.powerProfile === "performance" ? "On" : "Balanced") : "N/A",
                                    icon: "\uE945",
                                    active: sys.powerProfile === "performance",
                                    split: false,
                                    action: function() { sys.togglePerformance() },
                                    subAction: function() {}
                                },
                                {
                                    title: "Snip",
                                    sub: "Screenshot",
                                    icon: "\uF407",
                                    active: false,
                                    split: false,
                                    action: function() {
                                        sys.closePopup()
                                        sys.launch('sh -c \'mkdir -p ~/Pictures/Screenshots && grim -g "$(slurp)" ~/Pictures/Screenshots/$(date +%Y-%m-%d_%H-%M-%S).png\'')
                                    },
                                    subAction: function() {}
                                }
                            ]

                            Column {
                                required property var modelData
                                width: Math.floor((344 - 16) / 3)
                                spacing: 5

                                Rectangle {
                                    width: parent.width
                                    height: 48
                                    radius: 6
                                    color: modelData.active
                                           ? "#60cdff"
                                           : "#14ffffff"
                                    border.width: 1
                                    border.color: modelData.active ? "#00ffffff" : "#1affffff"
                                    clip: true

                                    Behavior on color { ColorAnimation { duration: 150; easing.type: Easing.OutCubic } }

                                    RowLayout {
                                        anchors.fill: parent
                                        spacing: 0

                                        // Left toggle half (or full tile if !split)
                                        Rectangle {
                                            Layout.fillWidth: true
                                            Layout.fillHeight: true
                                            color: leftTileMouse.containsMouse
                                                   ? (modelData.active ? "#22ffffff" : "#14ffffff")
                                                   : "transparent"

                                            Behavior on color { ColorAnimation { duration: 140; easing.type: Easing.OutCubic } }

                                            Text {
                                                anchors.centerIn: parent
                                                text: modelData.icon
                                                color: modelData.active ? "#1e1e1e" : "#ffffff"
                                                font.family: "Segoe Fluent Icons"
                                                font.pixelSize: 16
                                                renderType: Text.NativeRendering
                                            }

                                            MouseArea {
                                                id: leftTileMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                onClicked: modelData.action()
                                            }
                                        }

                                        // Split divider
                                        Rectangle {
                                            visible: modelData.split
                                            Layout.preferredWidth: 1
                                            Layout.fillHeight: true
                                            color: modelData.active ? "#33000000" : "#22ffffff"
                                        }

                                        // Right chevron > half
                                        Rectangle {
                                            visible: modelData.split
                                            Layout.preferredWidth: 34
                                            Layout.fillHeight: true
                                            color: rightTileMouse.containsMouse
                                                   ? (modelData.active ? "#22ffffff" : "#14ffffff")
                                                   : "transparent"

                                            Behavior on color { ColorAnimation { duration: 140; easing.type: Easing.OutCubic } }

                                            Text {
                                                anchors.centerIn: parent
                                                text: "\uE76C"
                                                color: modelData.active ? "#1e1e1e" : "#ffffff"
                                                font.family: "Segoe Fluent Icons"
                                                font.pixelSize: 11
                                                renderType: Text.NativeRendering
                                            }

                                            MouseArea {
                                                id: rightTileMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                onClicked: modelData.subAction()
                                            }
                                        }
                                    }
                                }

                                Text {
                                    width: parent.width
                                    horizontalAlignment: Text.AlignHCenter
                                    elide: Text.ElideRight
                                    text: modelData.title
                                    color: "#ffffff"
                                    font.family: "Segoe UI"
                                    font.pixelSize: 12
                                    renderType: Text.NativeRendering
                                }
                                Text {
                                    width: parent.width
                                    horizontalAlignment: Text.AlignHCenter
                                    elide: Text.ElideRight
                                    text: modelData.sub
                                    color: "#99ffffff"
                                    font.family: "Segoe UI"
                                    font.pixelSize: 11
                                    renderType: Text.NativeRendering
                                }
                            }
                        }
                    }

                    // Brightness Slider (hidden if no backlight hardware)
                    RowLayout {
                        visible: sys.hasBrightness
                        width: parent.width - 36
                        spacing: 16

                        Item {
                            Layout.preferredWidth: 26
                            Layout.preferredHeight: 26

                            Text {
                                anchors.fill: parent
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                                text: "\uE706"
                                color: "#ffffff"
                                font.family: "Segoe Fluent Icons"
                                font.pixelSize: 16
                                renderType: Text.NativeRendering
                            }
                        }

                        Item {
                            Layout.fillWidth: true
                            height: 24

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
                                width: brMouse.containsMouse || brMouse.pressed ? 18 : 16
                                height: width
                                radius: width / 2
                                color: "#ffffff"

                                Rectangle {
                                    anchors.centerIn: parent
                                    width: brMouse.pressed ? 8 : 10
                                    height: width
                                    radius: width / 2
                                    color: "#60cdff"
                                }
                            }

                            MouseArea {
                                id: brMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                onPressed: function(mouse) { sys.setBrightness((mouse.x / width) * 100) }
                                onPositionChanged: function(mouse) {
                                    if (pressed) sys.setBrightness((mouse.x / width) * 100)
                                }
                            }
                        }

                        Text {
                            Layout.preferredWidth: 32
                            horizontalAlignment: Text.AlignRight
                            text: sys.brightness + "%"
                            color: "#ccffffff"
                            font.family: "Segoe UI"
                            font.pixelSize: 12
                            renderType: Text.NativeRendering
                        }
                    }

                    // Volume Slider
                    RowLayout {
                        width: parent.width - 36
                        spacing: 16

                        Rectangle {
                            Layout.preferredWidth: 26
                            height: 26
                            radius: 4
                            color: muteMouse.containsMouse ? "#1affffff" : "transparent"

                            Behavior on color { ColorAnimation { duration: 140; easing.type: Easing.OutCubic } }

                            Text {
                                anchors.fill: parent
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                                text: (sys.volMuted || sys.volPct <= 0)
                                      ? "\uE74F"
                                      : (sys.volPct < 33 ? "\uE993" : (sys.volPct < 66 ? "\uE994" : "\uE995"))
                                color: "#ffffff"
                                font.family: "Segoe Fluent Icons"
                                font.pixelSize: 16
                                renderType: Text.NativeRendering
                            }

                            MouseArea {
                                id: muteMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: sys.toggleMute()
                            }
                        }

                        Item {
                            Layout.fillWidth: true
                            height: 24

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
                                    color: sys.volMuted ? "#88ffffff" : "#60cdff"

                                    Behavior on width { enabled: !volMouse.pressed; NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                                }
                            }

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                x: parent.width * ((sys.volMuted ? 0 : sys.volPct) / 100) - width / 2

                                Behavior on x { enabled: !volMouse.pressed; NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                                width: volMouse.containsMouse || volMouse.pressed ? 18 : 16
                                height: width
                                radius: width / 2
                                color: "#ffffff"

                                Rectangle {
                                    anchors.centerIn: parent
                                    width: volMouse.pressed ? 8 : 10
                                    height: width
                                    radius: width / 2
                                    color: sys.volMuted ? "#888888" : "#60cdff"
                                }
                            }

                            MouseArea {
                                id: volMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                onPressed: function(mouse) { sys.setVolume((mouse.x / width) * 100) }
                                onPositionChanged: function(mouse) {
                                    if (pressed) sys.setVolume((mouse.x / width) * 100)
                                }
                            }
                        }

                        Rectangle {
                            Layout.preferredWidth: 32
                            height: 26
                            radius: 4
                            color: mixMouse.containsMouse ? "#1affffff" : "transparent"

                            Behavior on color { ColorAnimation { duration: 140; easing.type: Easing.OutCubic } }

                            Text {
                                anchors.centerIn: parent
                                text: "\uE76C"
                                color: "#ccffffff"
                                font.family: "Segoe Fluent Icons"
                                font.pixelSize: 13
                                renderType: Text.NativeRendering
                            }

                            MouseArea {
                                id: mixMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: sys.launch("pavucontrol")
                            }
                        }
                    }
                }

                // Clean Footer: Colored 26H2 Battery + % (hidden on desktops) + Settings Gear
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 48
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
                        anchors.leftMargin: 18
                        anchors.rightMargin: 14

                        Row {
                            visible: sys.hasBattery
                            spacing: 9

                            Item {
                                width: 30
                                height: 15
                                anchors.verticalCenter: parent.verticalCenter

                                property bool isCharging: sys.batStatus === "Charging"
                                property bool isSaver: sys.powerProfile === "power-saver"
                                property color fillColor: isCharging
                                    ? "#6ccb5f"
                                    : (isSaver ? "#f7b93e" : (sys.batCap <= 20 ? "#ff4343" : "#ffffff"))

                                Rectangle {
                                    id: footBatShell
                                    anchors.left: parent.left
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 26
                                    height: 14
                                    radius: 3.5
                                    color: "transparent"
                                    border.width: 2
                                    border.color: "#ffffff"
                                    antialiasing: true

                                    Rectangle {
                                        anchors.left: parent.left
                                        anchors.leftMargin: 3
                                        anchors.verticalCenter: parent.verticalCenter
                                        height: 8
                                        width: Math.max(2, Math.round(20 * (sys.batCap / 100)))
                                        radius: 1.5
                                        color: parent.parent.fillColor

                                        Behavior on color { ColorAnimation { duration: 200 } }
                                    }
                                }

                                Rectangle {
                                    anchors.left: footBatShell.right
                                    anchors.leftMargin: 1.5
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 2.5
                                    height: 6
                                    radius: 1.5
                                    color: "#ffffff"
                                }

                                Image {
                                    visible: parent.isCharging || parent.isSaver
                                    anchors.centerIn: footBatShell
                                    width: 10
                                    height: 10
                                    source: Qt.resolvedUrl(parent.isCharging ? "assets/bolt.svg" : "assets/leaf.svg")
                                    sourceSize.width: 32
                                    sourceSize.height: 32
                                    mipmap: true
                                    smooth: true
                                    antialiasing: true
                                }
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: sys.batCap + "%"
                                color: "#ffffff"
                                font.family: "Segoe UI"
                                font.pixelSize: 13
                                renderType: Text.NativeRendering
                            }
                        }

                        Item { Layout.fillWidth: true }

                        Rectangle {
                            width: 34
                            height: 34
                            radius: 6
                            color: gearMouse.containsMouse ? "#1affffff" : "transparent"

                            Behavior on color { ColorAnimation { duration: 140; easing.type: Easing.OutCubic } }

                            Text {
                                anchors.centerIn: parent
                                text: "\uE713"
                                color: "#ffffff"
                                font.family: "Segoe Fluent Icons"
                                font.pixelSize: 15
                                renderType: Text.NativeRendering
                            }

                            MouseArea {
                                id: gearMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: sys.launch("kitty -e nvim ~/arch-setup/quickshell/.config/quickshell/shell.qml")
                            }
                        }
                    }
                }
            }
        }
        }
    }
}
