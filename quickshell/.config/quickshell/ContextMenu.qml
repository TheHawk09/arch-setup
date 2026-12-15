import Quickshell
import Quickshell.Wayland
import QtQuick

PanelWindow {
    id: win
    required property var sys

    readonly property bool isOpen: sys.activePopup === "context" && sys.ctxMenuItems.length > 0
    visible: isOpen || closeAnim.running
    anchors {
        top: true
        left: true
    }
    margins.top: sys.ctxMenuY >= 0
                 ? Math.max(8, Math.min(Screen.height - implicitHeight - 8, sys.ctxMenuY))
                 : Math.max(8, Screen.height - sys.s(48) - implicitHeight - 8)
    margins.left: sys.ctxMenuY >= 0
                  ? Math.max(8, Math.min(Screen.width - implicitWidth - 8, sys.ctxMenuX))
                  : Math.max(8, Math.min(Screen.width - implicitWidth - 8, sys.ctxMenuX - Math.round(implicitWidth / 2)))
    implicitWidth: 210
    implicitHeight: menuCol.implicitHeight + 12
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
            radius: 10
            color: "#6610141e"
            border.width: 1
            border.color: "#28ffffff"
            clip: true
            transform: Translate { id: slideY; y: 0 }

            ParallelAnimation {
                id: openAnim
                NumberAnimation { target: card; property: "opacity"; from: 0.0; to: 1.0; duration: 160; easing.type: Easing.OutCubic }
                NumberAnimation { target: slideY; property: "y"; from: 10; to: 0; duration: 160; easing.type: Easing.OutCubic }
            }

            ParallelAnimation {
                id: closeAnim
                NumberAnimation { target: card; property: "opacity"; from: 1.0; to: 0.0; duration: 120; easing.type: Easing.InCubic }
                NumberAnimation { target: slideY; property: "y"; from: 0; to: 8; duration: 120; easing.type: Easing.InCubic }
            }

            Column {
                id: menuCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 6
                spacing: 2

                Repeater {
                    model: sys.ctxMenuItems

                    Item {
                        required property var modelData
                        width: menuCol.width
                        height: modelData.sep ? 7 : 32

                        // Divider
                        Rectangle {
                            visible: !!modelData.sep
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.leftMargin: 6
                            anchors.rightMargin: 6
                            height: 1
                            color: "#22ffffff"
                        }

                        // Action row
                        Rectangle {
                            visible: !modelData.sep
                            anchors.fill: parent
                            radius: 5
                            color: rowMouse.containsMouse ? "#24ffffff" : "transparent"

                            Behavior on color { ColorAnimation { duration: 120; easing.type: Easing.OutCubic } }

                            Row {
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.left: parent.left
                                anchors.leftMargin: 10
                                spacing: 10

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: modelData.icon || ""
                                    color: "#eaeaea"
                                    font.family: "Segoe Fluent Icons"
                                    font.pixelSize: 13
                                    renderType: Text.NativeRendering
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: modelData.label || ""
                                    color: "#ffffff"
                                    font.family: "Segoe UI"
                                    font.pixelSize: 13
                                    renderType: Text.NativeRendering
                                }
                            }

                            MouseArea {
                                id: rowMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: {
                                    if (modelData.action) modelData.action()
                                    else sys.closePopup()
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
