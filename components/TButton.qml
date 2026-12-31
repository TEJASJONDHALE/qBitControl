import QtQuick
import qs.Common
import qs.DCommon.Widgets

DButton {
    id: root
    property bool active: false
    buttonHeight: Theme.buttonHeightXS
    minimumWidth: 0
    horizontalPadding: Theme.spacingM
    shape: "square"
    variant: active ? "filled" : "tonal"
    backgroundColor: active ? Theme.primary : Theme.surfaceContainerHigh
    textColor: active ? Theme.primaryText : (danger ? Theme.error : Theme.surfaceText)
}
