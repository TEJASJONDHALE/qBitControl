import QtQuick
import qs.Common
import qs.Widgets

Item {
    id: root
    property string text: ""
    property bool checked: false
    signal toggled(bool value)
    implicitHeight: Math.max(24, label.implicitHeight)
    implicitWidth: label.implicitWidth + 32
    activeFocusOnTab: enabled
    Accessible.role: Accessible.CheckBox
    Accessible.name: text
    Accessible.checked: checked
    function toggle() {
        checked = !checked;
        toggled(checked);
    }
    Keys.onSpacePressed: toggle()
    Rectangle {
        width: 20
        height: 20
        radius: 5
        anchors.verticalCenter: parent.verticalCenter
        color: root.checked ? Theme.primary : Theme.surfaceVariant
        border.width: root.activeFocus ? 2 : 1
        border.color: Theme.primary
        StyledText {
            anchors.centerIn: parent
            text: root.checked ? "✓" : ""
            color: Theme.primaryText
        }
    }
    StyledText {
        id: label
        anchors.left: parent.left
        anchors.leftMargin: 30
        anchors.verticalCenter: parent.verticalCenter
        text: root.text
        color: Theme.surfaceText
        font.pixelSize: Theme.fontSizeSmall
    }
    MouseArea {
        anchors.fill: parent
        onClicked: root.toggle()
    }
}
