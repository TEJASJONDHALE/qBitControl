import QtQuick
import qs.Common
import qs.Widgets

Rectangle {
    id: root
    property string text: ""
    property bool active: false
    property bool danger: false
    signal clicked
    implicitWidth: caption.implicitWidth + 24
    implicitHeight: 32
    radius: 8
    color: active ? Theme.primary : (mouse.containsMouse ? Theme.surfaceVariant : Theme.surfaceContainerHigh)
    border.width: activeFocus ? 2 : 0
    border.color: Theme.primary
    opacity: enabled ? 1 : 0.45
    activeFocusOnTab: enabled
    Accessible.role: Accessible.Button
    Accessible.name: text
    Keys.onReturnPressed: clicked()
    Keys.onSpacePressed: clicked()
    StyledText {
        id: caption
        anchors.centerIn: parent
        width: Math.min(implicitWidth, parent.width - 16)
        elide: Text.ElideRight
        text: root.text
        font.pixelSize: Theme.fontSizeSmall
        color: root.active ? Theme.primaryText : (root.danger ? Theme.error : Theme.surfaceText)
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.clicked()
    }
}
