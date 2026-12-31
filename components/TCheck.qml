import QtQuick
import qs.DCommon.Widgets

DToggle {
    id: root
    onToggled: value => root.checked = value
}
