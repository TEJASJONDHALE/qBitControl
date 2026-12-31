import QtQuick
import qs.Common
import qs.Widgets

Row {
    id: root
    property string label: ""
    property string value: ""
    spacing: Theme.spacingM
    width: parent.width
    StyledText {
        width: parent.width * 0.34
        text: root.label
        color: Theme.surfaceVariantText
        font.pixelSize: Theme.fontSizeSmall
        wrapMode: Text.WordWrap
    }
    StyledText {
        width: parent.width * 0.66 - Theme.spacingM
        text: root.value
        color: Theme.surfaceText
        font.pixelSize: Theme.fontSizeSmall
        wrapMode: Text.WrapAnywhere
    }
}
