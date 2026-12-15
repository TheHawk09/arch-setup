import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

PanelWindow {
    id: win
    required property var sys

    readonly property bool isOpen: sys.activePopup === "calendar"
    visible: isOpen || closeAnim.running
    anchors {
        bottom: true
        right: true
    }
    margins.bottom: sys.s(48) + 8
    margins.right: 12
    implicitWidth: 356
    implicitHeight: 404
    focusable: true
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    color: "transparent"

    property date nowDate: new Date()
    property int viewYear: nowDate.getFullYear()
    property int viewMonth: nowDate.getMonth()

    onIsOpenChanged: {
        if (isOpen) {
            closeAnim.stop()
            nowDate = new Date()
            viewYear = nowDate.getFullYear()
            viewMonth = nowDate.getMonth()
            openAnim.restart()
        } else {
            openAnim.stop()
            closeAnim.restart()
        }
    }

    Timer {
        interval: 1000
        running: win.visible
        repeat: true
        onTriggered: win.nowDate = new Date()
    }

    readonly property var monthNames: [
        "January", "February", "March", "April", "May", "June",
        "July", "August", "September", "October", "November", "December"
    ]

    readonly property var calendarCells: {
        var first = new Date(viewYear, viewMonth, 1)
        var startOffset = (first.getDay() + 6) % 7 // Monday = 0
        var daysInMonth = new Date(viewYear, viewMonth + 1, 0).getDate()
        var daysInPrev = new Date(viewYear, viewMonth, 0).getDate()
        var todayY = nowDate.getFullYear()
        var todayM = nowDate.getMonth()
        var todayD = nowDate.getDate()

        var cells = []
        for (var i = 0; i < 42; i++) {
            var dayNum = 0
            var currentMonth = false
            var isToday = false
            if (i < startOffset) {
                dayNum = daysInPrev - startOffset + i + 1
            } else if (i < startOffset + daysInMonth) {
                dayNum = i - startOffset + 1
                currentMonth = true
                isToday = (viewYear === todayY && viewMonth === todayM && dayNum === todayD)
            } else {
                dayNum = i - (startOffset + daysInMonth) + 1
            }
            cells.push({ day: dayNum, currentMonth: currentMonth, isToday: isToday })
        }
        return cells
    }

    Item {
        anchors.fill: parent
        focus: win.visible
        Keys.onEscapePressed: sys.closePopup()

        Rectangle {
            id: card
            anchors.fill: parent
            radius: 10
            color: "#6610141e"
        border.width: 1
        border.color: "#26ffffff"
        clip: true
        transform: Translate { id: slideY; y: 0 }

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

        Column {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 14

            // Header: Live seconds + Full date
            Column {
                width: parent.width
                spacing: 2

                Text {
                    text: Qt.formatDateTime(win.nowDate, "HH:mm:ss")
                    color: "#ffffff"
                    font.family: "Segoe UI"
                    font.pixelSize: 30
                    font.weight: Font.Light
                    renderType: Text.NativeRendering
                }

                Text {
                    text: Qt.locale("en_US").toString(win.nowDate, "dddd, d MMMM yyyy")
                    color: "#60cdff"
                    font.family: "Segoe UI"
                    font.pixelSize: 14
                    renderType: Text.NativeRendering

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            win.viewYear = win.nowDate.getFullYear()
                            win.viewMonth = win.nowDate.getMonth()
                        }
                    }
                }
            }

            Rectangle {
                width: parent.width
                height: 1
                color: "#1affffff"
            }

            // Month navigation
            RowLayout {
                width: parent.width

                Text {
                    text: win.monthNames[win.viewMonth] + " " + win.viewYear
                    color: "#ffffff"
                    font.family: "Segoe UI"
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                    renderType: Text.NativeRendering
                }

                Item { Layout.fillWidth: true }

                Rectangle {
                    width: 30
                    height: 30
                    radius: 4
                    color: prevHover.containsMouse ? "#1affffff" : "transparent"

                    Behavior on color { ColorAnimation { duration: 140; easing.type: Easing.OutCubic } }

                    Text {
                        anchors.centerIn: parent
                        text: "\uE70E"
                        color: "#ffffff"
                        font.family: "Segoe Fluent Icons"
                        font.pixelSize: 12
                        renderType: Text.NativeRendering
                    }

                    MouseArea {
                        id: prevHover
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            if (win.viewMonth === 0) {
                                win.viewMonth = 11
                                win.viewYear--
                            } else {
                                win.viewMonth--
                            }
                        }
                    }
                }

                Rectangle {
                    width: 30
                    height: 30
                    radius: 4
                    color: nextHover.containsMouse ? "#1affffff" : "transparent"

                    Behavior on color { ColorAnimation { duration: 140; easing.type: Easing.OutCubic } }

                    Text {
                        anchors.centerIn: parent
                        text: "\uE70D"
                        color: "#ffffff"
                        font.family: "Segoe Fluent Icons"
                        font.pixelSize: 12
                        renderType: Text.NativeRendering
                    }

                    MouseArea {
                        id: nextHover
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            if (win.viewMonth === 11) {
                                win.viewMonth = 0
                                win.viewYear++
                            } else {
                                win.viewMonth++
                            }
                        }
                    }
                }
            }

            // Weekday headers (Mon - Sun)
            Grid {
                width: parent.width
                columns: 7

                Repeater {
                    model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
                    Text {
                        required property string modelData
                        width: Math.floor((356 - 36) / 7)
                        height: 26
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        text: modelData
                        color: "#ccffffff"
                        font.family: "Segoe UI"
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                        renderType: Text.NativeRendering
                    }
                }
            }

            // Days grid
            Grid {
                width: parent.width
                columns: 7
                rowSpacing: 2

                Repeater {
                    model: win.calendarCells

                    Item {
                        required property var modelData
                        width: Math.floor((356 - 36) / 7)
                        height: 34

                        Rectangle {
                            anchors.centerIn: parent
                            width: 32
                            height: 32
                            radius: 16
                            color: modelData.isToday
                                   ? "#60cdff"
                                   : (dayMouse.containsMouse ? "#1affffff" : "transparent")

                            Behavior on color { ColorAnimation { duration: 140; easing.type: Easing.OutCubic } }

                            Text {
                                anchors.centerIn: parent
                                text: modelData.day
                                color: modelData.isToday
                                       ? "#1e1e1e"
                                       : (modelData.currentMonth ? "#ffffff" : "#66ffffff")
                                font.family: "Segoe UI"
                                font.pixelSize: 13
                                font.bold: modelData.isToday
                                renderType: Text.NativeRendering
                            }

                            MouseArea {
                                id: dayMouse
                                anchors.fill: parent
                                hoverEnabled: true
                            }
                        }
                    }
                }
            }
        }
        }
    }
}
