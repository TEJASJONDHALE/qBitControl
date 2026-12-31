import QtQuick
import qs.Common
import qs.Widgets
import qs.DCommon.Widgets

Column {
    id: root
    property string label: ""
    property string placeholder: ""
    property alias text: field.text
    property bool secret: false
    property bool numeric: false
    signal accepted
    spacing: Theme.spacingXS

    StyledText {
        width: parent.width
        text: root.label
        color: Theme.surfaceVariantText
        font.pixelSize: Theme.fontSizeSmall
    }
    DoubleValidator {
        id: numberValidator
        locale: "C"
        notation: DoubleValidator.StandardNotation
    }
    DTextField {
        id: field
        width: parent.width
        validator: root.numeric ? numberValidator : null
        placeholderText: root.placeholder
        backgroundColor: Theme.surfaceVariant
        cornerRadius: Theme.cornerRadiusS
        font.pixelSize: Theme.fontSizeSmall
        maximumLength: root.secret ? 4096 : 8192
        echoMode: root.secret ? TextInput.Password : TextInput.Normal
        Accessible.name: root.label
        onAccepted: root.accepted()
    }
}
