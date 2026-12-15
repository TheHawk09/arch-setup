import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick

ShellRoot {
    id: root

    SysState {
        id: sys
    }

    // Fullscreen click-away scrim when any flyout is open (Top layer, beneath Overlay taskbar & flyouss)
    PanelWindow {
        visible: sys.activePopup !== ""
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Top
        color: "transparent"

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: sys.closePopup()
        }
    }

    StartMenu { sys: sys }
    SearchPopup { sys: sys }
    QuickSettings { sys: sys }
    CalendarPopup { sys: sys }
    TrayPopup { sys: sys }
    ContextMenu { sys: sys }

    PanelWindow {
        id: taskbar
        anchors {
            bottom: true
            left: true
            right: true
        }
        implicitHeight: sys.s(48)
        WlrLayershell.layer: WlrLayer.Overlay
        color: "transparent"

        // Combined pinned apps + dynamic open unpinned windows
        readonly property var taskbarItems: {
            var items = []
            for (var i = 0; i < sys.pinnedApps.length; i++) {
                var p = sys.pinnedApps[i]
                var mLower = p.match.toLowerCase()
                var firstAddr = ""
                for (var ci = 0; ci < sys.openClients.length; ci++) {
                    if ((sys.openClients[ci].class || "").toLowerCase().indexOf(mLower) !== -1) {
                        firstAddr = sys.openClients[ci].address || ""
                        break
                    }
                }
                items.push({
                    pinned: true,
                    name: p.name,
                    icon: p.icon,
                    cmd: p.cmd,
                    match: p.match,
                    address: firstAddr
                })
            }

            // Append open unpinned windows (grouped by lowercase class)
            var seen = {}
            for (var j = 0; j < sys.openClients.length; j++) {
                var c = sys.openClients[j]
                var cls = c.class || ""
                if (cls === "") continue
                var lc = cls.toLowerCase()

                // Skip if already covered by a pinned app
                var isPinned = false
                for (var k = 0; k < sys.pinnedApps.length; k++) {
                    if (lc.indexOf(sys.pinnedApps[k].match.toLowerCase()) !== -1) {
                        isPinned = true
                        break
                    }
                }
                if (isPinned || seen[lc]) continue
                seen[lc] = true

                items.push({
                    pinned: false,
                    name: c.title || cls,
                    icon: sys.resolveIcon(cls),
                    cmd: "",
                    match: cls,
                    address: c.address || ""
                })
            }
            return items
        }

        // Windows 11 26H2 Glass Acrylic Surface (~35% opacity + Hyprland blur)
        Rectangle {
            id: taskbarRect
            anchors.fill: parent
            color: "#5910141e"

            // Empty taskbar background click/right-click handler
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: function(mouse) {
                    if (mouse.button === Qt.RightButton) {
                        sys.openContextMenu(mouse.x, [
                            { label: "Task Manager", icon: "\uE9D9", action: function() { sys.launch("kitty -e btop") } },
                            { label: "Volume Mixer", icon: "\uE767", action: function() { sys.launch("pavucontrol") } },
                            { sep: true },
                            { label: "Reload Shell", icon: "\uE72C", action: function() { sys.launch("pkill -x quickshell; sleep 0.2; nohup quickshell >/dev/null 2>&1 &") } },
                            { label: "Taskbar Settings", icon: "\uE713", action: function() { sys.launch("kitty -e nvim ~/arch-setup/quickshell/.config/quickshell/shell.qml") } }
                        ])
                    } else {
                        sys.closePopup()
                    }
                }
            }

            // CENTER GROUP: Dead-center Start + Search + Pinned & Open Apps
            Row {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: 2
                spacing: sys.s(6)

                // Windows 11 Start Button (SVG)
                Rectangle {
                    id: startBtn
                    anchors.verticalCenter: parent.verticalCenter
                    width: sys.s(42)
                    height: sys.s(42)
                    radius: sys.s(5)
                    color: sys.activePopup === "start"
                           ? "#22ffffff"
                           : (startHover.containsMouse ? "#1affffff" : "transparent")

                    Behavior on color { ColorAnimation { duration: 140; easing.type: Easing.OutCubic } }

                    Image {
                        anchors.centerIn: parent
                        width: sys.s(24)
                        height: sys.s(24)
                        source: Qt.resolvedUrl("assets/start.svg")
                        sourceSize.width: 64
                        sourceSize.height: 64
                        mipmap: true
                        smooth: true
                        antialiasing: true
                        scale: startHover.pressed ? 0.90 : 1.0

                        Behavior on scale { NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }
                    }

                    MouseArea {
                        id: startHover
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: function(mouse) {
                            if (mouse.button === Qt.RightButton) {
                                var gx = startBtn.mapToItem(null, startBtn.width / 2, 0).x
                                sys.openContextMenu(gx, [
                                    { label: "Terminal",     icon: "\uE756", action: function() { sys.launch("kitty") } },
                                    { label: "Task Manager", icon: "\uE9D9", action: function() { sys.launch("kitty -e btop") } },
                                    { label: "File Explorer",icon: "\uE8B7", action: function() { sys.launch("thunar") } },
                                    { label: "Volume Mixer", icon: "\uE767", action: function() { sys.launch("pavucontrol") } },
                                    { label: "Network",      icon: "\uE701", action: function() { sys.launch("kitty -e nmtui") } },
                                    { label: "Bluetooth",    icon: "\uE702", action: function() { sys.launch("blueman-manager") } },
                                    { sep: true },
                                    { label: "Lock",         icon: "\uE72E", action: function() { sys.launch("hyprlock -c ~/.cache/theme/hyprlock.conf") } },
                                    { label: "Sleep",        icon: "\uE708", action: function() { sys.launch("systemctl suspend") } },
                                    { label: "Restart",      icon: "\uE777", action: function() { sys.launch("systemctl reboot") } },
                                    { label: "Shut down",    icon: "\uE7E8", action: function() { sys.launch("systemctl poweroff") } }
                                ])
                            } else {
                                sys.togglePopup("start")
                            }
                        }
                    }
                }

                // Windows 11 26H2 Search Pill (morphs into ••• when SearchPopup is open)
                Rectangle {
                    id: searchPill
                    width: sys.activePopup === "search" ? sys.s(78) : sys.s(186)
                    height: sys.s(32)
                    anchors.verticalCenter: parent.verticalCenter
                    radius: sys.s(16)
                    color: sys.activePopup === "search"
                           ? "#28ffffff"
                           : (searchHover.containsMouse ? "#28ffffff" : "#1cffffff")
                    border.width: 1
                    border.color: searchHover.containsMouse ? "#3affffff" : "#26ffffff"

                    Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                    Behavior on color { ColorAnimation { duration: 140; easing.type: Easing.OutCubic } }
                    Behavior on border.color { ColorAnimation { duration: 140; easing.type: Easing.OutCubic } }

                    // Normal Search label + sparkle icon (crossfades to purple->blue gradient on hover)
                    Row {
                        visible: sys.activePopup !== "search"
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: sys.s(12)
                        spacing: sys.s(9)

                        Item {
                            anchors.verticalCenter: parent.verticalCenter
                            width: sys.s(18)
                            height: sys.s(18)

                            Image {
                                anchors.fill: parent
                                source: Qt.resolvedUrl("assets/search.svg")
                                sourceSize.width: 48
                                sourceSize.height: 48
                                mipmap: true
                                smooth: true
                                antialiasing: true
                                opacity: searchHover.containsMouse ? 0.0 : 1.0

                                Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                            }

                            Image {
                                anchors.fill: parent
                                source: Qt.resolvedUrl("assets/search_hover.svg")
                                sourceSize.width: 48
                                sourceSize.height: 48
                                mipmap: true
                                smooth: true
                                antialiasing: true
                                opacity: searchHover.containsMouse ? 1.0 : 0.0

                                Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                            }
                        }
                        Text {
                            text: "Search"
                            color: "#eaeaea"
                            font.family: "Segoe UI"
                            font.pixelSize: sys.s(13.5)
                            renderType: Text.NativeRendering
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    // Active Search ••• pill indicator (scale + fade ONLY, no jumping)
                    Row {
                        visible: sys.activePopup === "search"
                        anchors.centerIn: parent
                        spacing: sys.s(6)

                        Repeater {
                            model: 3
                            Rectangle {
                                id: dotItem
                                required property int index
                                width: sys.s(4.5)
                                height: sys.s(4.5)
                                radius: width / 2
                                color: "#ffffff"
                                opacity: 0.35
                                scale: 0.72

                                SequentialAnimation {
                                    running: sys.activePopup === "search"
                                    loops: Animation.Infinite
                                    PauseAnimation { duration: dotItem.index * 160 }
                                    ParallelAnimation {
                                        NumberAnimation { target: dotItem; property: "scale"; from: 0.72; to: 1.25; duration: 300; easing.type: Easing.InOutSine }
                                        NumberAnimation { target: dotItem; property: "opacity"; from: 0.35; to: 1.0; duration: 300; easing.type: Easing.InOutSine }
                                    }
                                    ParallelAnimation {
                                        NumberAnimation { target: dotItem; property: "scale"; from: 1.25; to: 0.72; duration: 300; easing.type: Easing.InOutSine }
                                        NumberAnimation { target: dotItem; property: "opacity"; from: 1.0; to: 0.35; duration: 300; easing.type: Easing.InOutSine }
                                    }
                                    PauseAnimation { duration: (2 - dotItem.index) * 160 + 200 }
                                }
                            }
                        }
                    }

                    MouseArea {
                        id: searchHover
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: function(mouse) {
                            if (mouse.button === Qt.RightButton) {
                                var gx = searchPill.mapToItem(null, searchPill.width / 2, 0).x
                                sys.openContextMenu(gx, [
                                    { label: "Open Search",     icon: "\uE721", action: function() { sys.togglePopup("search") } },
                                    { label: "Open Start Menu", icon: "\uE8A9", action: function() { sys.togglePopup("start") } },
                                    { sep: true },
                                    { label: "Snipping Tool",   icon: "\uF407", action: function() { sys.launch('sh -c \'mkdir -p ~/Pictures/Screenshots && grim -g "$(slurp)" ~/Pictures/Screenshots/$(date +%Y-%m-%d_%H-%M-%S).png\'') } }
                                ])
                            } else {
                                sys.togglePopup("search")
                            }
                        }
                    }
                }

                // Pinned + Open Dynamic Apps
                Repeater {
                    model: taskbar.taskbarItems

                    Rectangle {
                        id: appBtn
                        required property var modelData
                        readonly property bool isRunning: modelData.pinned ? sys.isAppRunning(modelData.match) : true
                        readonly property bool isActive: modelData.pinned ? sys.isAppActive(modelData.match) : (sys.activeClass.toLowerCase() === modelData.match.toLowerCase())
                        anchors.verticalCenter: parent.verticalCenter
                        width: sys.s(42)
                        height: sys.s(42)
                        radius: sys.s(5)
                        color: appHover.containsMouse
                               ? "#1affffff"
                               : (isActive ? "#18ffffff" : "transparent")

                        Behavior on color { ColorAnimation { duration: 200; easing.type: Easing.OutCubic } }

                        Image {
                            anchors.centerIn: parent
                            width: sys.s(24)
                            height: sys.s(24)
                            source: modelData.icon
                            sourceSize.width: 64
                            sourceSize.height: 64
                            mipmap: true
                            smooth: true
                            antialiasing: true
                            scale: appHover.pressed ? 0.88 : (appBtn.isActive ? 1.07 : 1.0)

                            Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                        }

                        // Windows 11 bottom running/active pill
                        Rectangle {
                            visible: appBtn.isRunning
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: sys.s(2)
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: appBtn.isActive ? sys.s(16) : sys.s(6)
                            height: sys.s(3)
                            radius: sys.s(1.5)
                            color: appBtn.isActive ? "#60cdff" : "#99ffffff"

                            Behavior on width { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
                            Behavior on color { ColorAnimation { duration: 220; easing.type: Easing.OutCubic } }
                        }

                        MouseArea {
                            id: appHover
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                            onClicked: function(mouse) {
                                if (mouse.button === Qt.RightButton) {
                                    var gx = appBtn.mapToItem(null, appBtn.width / 2, 0).x
                                    var menu = []
                                    if (appBtn.isRunning && appBtn.modelData.address !== "") {
                                        menu.push({ label: "Focus window", icon: "\uE8A7", action: function() { sys.focusAddress(appBtn.modelData.address) } })
                                    }
                                    if (appBtn.modelData.cmd !== "") {
                                        menu.push({ label: appBtn.isRunning ? "New window" : "Open " + appBtn.modelData.name, icon: "\uE710", action: function() { sys.launch(appBtn.modelData.cmd) } })
                                    }
                                    menu.push(appBtn.modelData.pinned
                                              ? { label: "Unpin from taskbar", icon: "\uE77A", action: function() { sys.unpinTaskbarApp(appBtn.modelData.match); sys.closePopup() } }
                                              : { label: "Pin to taskbar",     icon: "\uE718", action: function() { sys.pinTaskbarApp(appBtn.modelData.name, appBtn.modelData.icon, appBtn.modelData.cmd, appBtn.modelData.match); sys.closePopup() } })
                                    if (appBtn.isRunning && appBtn.modelData.address !== "") {
                                        if (menu.length > 0) menu.push({ sep: true })
                                        var winCount = sys.countRunning(appBtn.modelData.match)
                                        var deskCount = sys.countRunningOnDesktop(appBtn.modelData.match)
                                        if (deskCount > 1) {
                                            menu.push({ label: "Close all on this desktop (" + deskCount + ")", icon: "\uE711", action: function() { sys.closeAllWindowsOnDesktop(appBtn.modelData.match) } })
                                        }
                                        if (winCount > 1) {
                                            menu.push({ label: "Close all windows (" + winCount + ")", icon: "\uE711", action: function() { sys.closeAllWindows(appBtn.modelData.match) } })
                                        } else {
                                            menu.push({ label: "Close window", icon: "\uE711", action: function() { sys.closeWindow(appBtn.modelData.address) } })
                                        }
                                    }
                                    if (menu.length > 0) sys.openContextMenu(gx, menu)
                                } else if (mouse.button === Qt.MiddleButton && appBtn.modelData.cmd !== "") {
                                    sys.launch(appBtn.modelData.cmd)
                                } else if (appBtn.modelData.pinned) {
                                    sys.focusOrLaunch(appBtn.modelData.match, appBtn.modelData.cmd)
                                } else {
                                    sys.focusAddress(appBtn.modelData.address)
                                }
                            }
                        }
                    }
                }
            }

            // RIGHT GROUP: Pinned to far right edge (1:1 Win11 26H2 layout)
            Row {
                anchors.right: parent.right
                anchors.rightMargin: sys.s(12)
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: 2
                spacing: sys.s(4)

                // Hidden Tray Chevron (^)
                Rectangle {
                    id: trayBtn
                    width: sys.s(28)
                    height: sys.s(40)
                    radius: sys.s(5)
                    color: sys.activePopup === "tray"
                           ? "#22ffffff"
                           : (chevronHover.containsMouse ? "#1affffff" : "transparent")

                    Behavior on color { ColorAnimation { duration: 140; easing.type: Easing.OutCubic } }

                    Text {
                        anchors.centerIn: parent
                        text: sys.activePopup === "tray" ? "\uE70D" : "\uE70E"
                        color: "#ffffff"
                        font.family: "Segoe Fluent Icons"
                        font.pixelSize: sys.s(12)
                        renderType: Text.NativeRendering
                    }

                    MouseArea {
                        id: chevronHover
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: function(mouse) {
                            if (mouse.button === Qt.RightButton) {
                                var gx = trayBtn.mapToItem(null, trayBtn.width / 2, 0).x
                                sys.openContextMenu(gx, [
                                    { label: "Open System Tray", icon: "\uE70E", action: function() { sys.togglePopup("tray") } },
                                    { label: "Reload Shell",     icon: "\uE72C", action: function() { sys.launch("pkill -x quickshell; sleep 0.2; nohup quickshell >/dev/null 2>&1 &") } }
                                ])
                            } else {
                                sys.togglePopup("tray")
                            }
                        }
                    }
                }

                // Quick Settings Pill (Live Wi-Fi + Live Volume + Win11 26H2 Colored Battery + %)
                Rectangle {
                    id: quickBtn
                    width: quickRow.implicitWidth + sys.s(16)
                    height: sys.s(40)
                    radius: sys.s(5)
                    color: sys.activePopup === "quick"
                           ? "#22ffffff"
                           : (quickHover.containsMouse ? "#1affffff" : "transparent")

                    Behavior on color { ColorAnimation { duration: 140; easing.type: Easing.OutCubic } }

                    Row {
                        id: quickRow
                        anchors.centerIn: parent
                        spacing: sys.s(11)

                        // Wi-Fi
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: sys.wifiConnected ? "\uE701" : "\uF384"
                            color: "#ffffff"
                            font.family: "Segoe Fluent Icons"
                            font.pixelSize: sys.s(16)
                            renderType: Text.NativeRendering
                        }

                        // Volume (shows × when muted or 0%)
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: (sys.volMuted || sys.volPct <= 0)
                                  ? "\uE74F"
                                  : (sys.volPct < 33
                                     ? "\uE993"
                                     : (sys.volPct < 66 ? "\uE994" : "\uE995"))
                            color: "#ffffff"
                            font.family: "Segoe Fluent Icons"
                            font.pixelSize: sys.s(16)
                            renderType: Text.NativeRendering
                        }

                        // Windows 11 26H2 Colored Battery + Percentage (hidden on desktops)
                        Row {
                            visible: sys.hasBattery
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: sys.s(6)

                            Item {
                                readonly property int shellW: Math.round(sys.s(22) / 2) * 2
                                readonly property int shellH: Math.round(sys.s(12) / 2) * 2
                                width: shellW + Math.max(4, sys.s(3.5))
                                height: shellH
                                anchors.verticalCenter: parent.verticalCenter

                                property bool isCharging: sys.batStatus === "Charging"
                                property bool isSaver: sys.powerProfile === "power-saver"
                                property color fillColor: isCharging
                                    ? "#6ccb5f"
                                    : (isSaver
                                       ? "#f7b93e"
                                       : (sys.batCap <= 20 ? "#ff4343" : "#ffffff"))

                                // Outer rounded battery shell (even dims for exact vertical centering)
                                Rectangle {
                                    id: batShell
                                    anchors.left: parent.left
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.shellW
                                    height: parent.shellH
                                    radius: sys.s(3)
                                    color: "transparent"
                                    border.width: 2
                                    border.color: "#ffffff"
                                    antialiasing: true

                                    // Live inner fill (even height -> exact 3px top & bottom gap)
                                    Rectangle {
                                        anchors.left: parent.left
                                        anchors.leftMargin: 3
                                        anchors.verticalCenter: parent.verticalCenter
                                        height: batShell.height - 6
                                        width: Math.max(2, Math.round((batShell.width - 6) * (sys.batCap / 100)))
                                        radius: 1.5
                                        color: parent.parent.fillColor

                                        Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                                        Behavior on color { ColorAnimation { duration: 200 } }
                                    }
                                }

                                // Right terminal nub (even height centered on batShell)
                                Rectangle {
                                    anchors.left: batShell.right
                                    anchors.leftMargin: 1.5
                                    anchors.verticalCenter: batShell.verticalCenter
                                    width: Math.max(2, Math.round(sys.s(1.8)))
                                    height: Math.max(4, Math.round(sys.s(5) / 2) * 2)
                                    radius: 1.5
                                    color: "#ffffff"
                                }

                                // Crisp SVG badge overlay (bolt / leaf) centered on battery shell
                                Image {
                                    visible: parent.isCharging || parent.isSaver
                                    anchors.centerIn: batShell
                                    width: Math.round(sys.s(10) / 2) * 2
                                    height: Math.round(sys.s(10) / 2) * 2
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
                                font.pixelSize: sys.s(12)
                                renderType: Text.NativeRendering
                            }
                        }
                    }

                    MouseArea {
                        id: quickHover
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: function(mouse) {
                            if (mouse.button === Qt.RightButton) {
                                var gx = quickBtn.mapToItem(null, quickBtn.width / 2, 0).x
                                sys.openContextMenu(gx, [
                                    { label: sys.volMuted ? "Unmute Audio" : "Mute Audio", icon: "\uE74F", action: function() { sys.toggleMute(); sys.closePopup() } },
                                    { label: "Volume Mixer",     icon: "\uE767", action: function() { sys.launch("pavucontrol") } },
                                    { label: "Network Settings", icon: "\uE701", action: function() { sys.launch("kitty -e nmtui") } },
                                    { label: "Bluetooth Settings", icon: "\uE702", action: function() { sys.launch("blueman-manager") } },
                                    { sep: true },
                                    { label: sys.powerProfile === "power-saver" ? "Disable Energy Saver" : "Enable Energy Saver", icon: "\uEBB6", action: function() { sys.toggleEnergySaver(); sys.closePopup() } }
                                ])
                            } else {
                                sys.togglePopup("quick")
                            }
                        }
                        onWheel: function(wheel) {
                            var delta = wheel.angleDelta.y > 0 ? 2 : -2
                            sys.setVolume(sys.volPct + delta)
                        }
                    }
                }

                // Two-line Windows 11 Clock & Date (matches Win11 screenshot 1:1)
                Rectangle {
                    id: clockBtn
                    width: clockCol.implicitWidth + sys.s(16)
                    height: sys.s(40)
                    radius: sys.s(5)
                    color: sys.activePopup === "calendar"
                           ? "#22ffffff"
                           : (clockHover.containsMouse ? "#1affffff" : "transparent")

                    Behavior on color { ColorAnimation { duration: 140; easing.type: Easing.OutCubic } }

                    Column {
                        id: clockCol
                        anchors.centerIn: parent
                        spacing: 1

                        Text {
                            id: timeText
                            anchors.right: parent.right
                            color: "#ffffff"
                            font.family: "Segoe UI"
                            font.pixelSize: sys.s(12)
                            renderType: Text.NativeRendering
                            text: Qt.formatDateTime(new Date(), "HH:mm")
                        }
                        Text {
                            id: dateText
                            anchors.right: parent.right
                            color: "#ffffff"
                            font.family: "Segoe UI"
                            font.pixelSize: sys.s(12)
                            renderType: Text.NativeRendering
                            text: Qt.formatDateTime(new Date(), "yyyy-MM-dd")
                        }
                    }

                    Timer {
                        interval: 1000
                        running: true
                        repeat: true
                        onTriggered: {
                            var now = new Date()
                            timeText.text = Qt.formatDateTime(now, "HH:mm")
                            dateText.text = Qt.formatDateTime(now, "yyyy-MM-dd")
                        }
                    }

                    MouseArea {
                        id: clockHover
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: function(mouse) {
                            if (mouse.button === Qt.RightButton) {
                                var gx = clockBtn.mapToItem(null, clockBtn.width / 2, 0).x
                                sys.openContextMenu(gx, [
                                    { label: "Open Calendar", icon: "\uE787", action: function() { sys.togglePopup("calendar") } },
                                    { label: "Copy Time",     icon: "\uE8C8", action: function() { sys.launch("wl-copy '" + Qt.formatDateTime(new Date(), "HH:mm:ss") + "'") } },
                                    { label: "Copy Date",     icon: "\uE8C8", action: function() { sys.launch("wl-copy '" + Qt.formatDateTime(new Date(), "yyyy-MM-dd") + "'") } }
                                ])
                            } else {
                                sys.togglePopup("calendar")
                            }
                        }
                    }
                }
            }
        }
    }
}
