import Quickshell
import Quickshell.Wayland
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import QtQuick

PanelWindow {
    id: win
    required property var sys

    readonly property bool isOpen: sys.activePopup === "tray"
    visible: isOpen || closeAnim.running
    anchors {
        bottom: true
        right: true
    }
    margins.bottom: sys.s(48) + 8
    margins.right: 240
    implicitWidth: Math.max(130, Math.min(4, Math.max(1, SystemTray.items.values.length)) * 42 + 16)
    implicitHeight: Math.max(60, Math.ceil(Math.max(1, SystemTray.items.values.length) / 4) * 42 + 16)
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

        Rectangle {
            id: card
            anchors.fill: parent
            radius: 8
            color: "#6610141e"
        border.width: 1
        border.color: "#26ffffff"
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

        Text {
            visible: SystemTray.items.values.length === 0
            anchors.centerIn: parent
            text: "No tray icons"
            color: "#99ffffff"
            font.family: "Segoe UI"
            font.pixelSize: 12
            renderType: Text.NativeRendering
        }

        Grid {
            visible: SystemTray.items.values.length > 0
            anchors.centerIn: parent
            columns: 4
            spacing: 4

            Repeater {
                model: SystemTray.items

                Rectangle {
                    required property var modelData
                    width: 38
                    height: 38
                    radius: 6
                    color: trayMouse.containsMouse ? "#1affffff" : "transparent"

                    Behavior on color { ColorAnimation { duration: 140; easing.type: Easing.OutCubic } }

                    IconImage {
                        anchors.centerIn: parent
                        width: 22
                        height: 22
                        source: modelData.icon
                        mipmap: true
                    }

                    MouseArea {
                        id: trayMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: function(mouse) {
                            if (mouse.button === Qt.RightButton) {
                                modelData.secondaryActivate()
                            } else {
                                modelData.activate()
                            }
                            sys.closePopup()
                        }
                    }
                }
            }
        }
        }
    }
}
