import QtQuick
import qs.Common
import qs.Widgets

Column {
    id: root
    property string label: ""
    property string placeholder: ""
    property alias text: input.text
    property bool secret: false
    property bool numeric: false
    signal accepted
    spacing: 5
    StyledText {
        id: labelText
        text: root.label
        color: Theme.surfaceVariantText
        font.pixelSize: Theme.fontSizeSmall
    }
    Rectangle {
        width: parent.width
        height: 36
        radius: 8
        color: Theme.surfaceVariant
        border.width: input.activeFocus ? 1 : 0
        border.color: Theme.primary
        TextInput {
            id: input
            anchors.fill: parent
            anchors.margins: 9
            clip: true
            color: Theme.surfaceText
            selectionColor: Theme.primary
            selectedTextColor: Theme.primaryText
            font.pixelSize: Theme.fontSizeSmall
            selectByMouse: true
            maximumLength: root.secret ? 4096 : 8192
            echoMode: root.secret ? TextInput.Password : TextInput.Normal
            inputMethodHints: root.secret ? Qt.ImhHiddenText | Qt.ImhNoPredictiveText : root.numeric ? Qt.ImhFormattedNumbersOnly : Qt.ImhNone
            onAccepted: root.accepted()
            Accessible.name: root.label
            StyledText {
                visible: !input.text && !input.activeFocus
                text: root.placeholder
                color: Theme.surfaceVariantText
                font.pixelSize: Theme.fontSizeSmall
            }
        }
    }
}
