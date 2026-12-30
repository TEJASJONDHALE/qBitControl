import QtQuick
import qs.Common
import qs.Widgets
import qs.Modules.Plugins

PluginSettings {
    pluginId: "qBitControl"
    StyledText {
        width: parent.width
        text: "Add qBit Control to the bar, then open its Connection tab. Enable Web User Interface in qBittorrent → Tools → Options → Web UI. Connection preferences are saved separately; passwords can be kept in the system keyring."
        wrapMode: Text.WordWrap
        color: Theme.surfaceText
        font.pixelSize: Theme.fontSizeMedium
    }
}
