import QtQuick
import qs.Common
import qs.Widgets
import qs.Modules.Plugins
import qs.Services
import "components/Format.js" as F

PluginComponent {
    id: root
    pluginId: "qBitControl"
    pluginService: PluginService
    readonly property var daemon: PluginService.pluginDaemonInstances[pluginId] ?? null
    popoutWidth: 760
    popoutHeight: 710

    horizontalBarPill: Component {
        Row {
            spacing: Theme.spacingS
            DankIcon {
                name: "download"
                color: root.daemon?.connected ? Theme.primary : Theme.surfaceVariantText
                anchors.verticalCenter: parent.verticalCenter
            }
            StyledText {
                text: root.daemon?.connected ? "↓ " + F.rate(root.daemon.snapshot.server.dl_info_speed) + "  ↑ " + F.rate(root.daemon.snapshot.server.up_info_speed) : "qBit · " + (root.daemon?.status === "setup" ? "Connect" : "Offline")
                color: Theme.surfaceText
                font.pixelSize: Theme.fontSizeSmall
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }
    verticalBarPill: Component {
        Column {
            spacing: 2
            DankIcon {
                name: "download"
                color: Theme.primary
                anchors.horizontalCenter: parent.horizontalCenter
            }
            StyledText {
                text: root.daemon?.connected ? String(root.daemon.snapshot.counts.downloading ?? 0) : "—"
                color: Theme.surfaceText
                font.pixelSize: Theme.fontSizeSmall
                anchors.horizontalCenter: parent.horizontalCenter
            }
        }
    }
    popoutContent: Component {
        PopoutComponent {
            headerText: "qBit Control"
            TransferPanel {
                width: parent.width
                height: root.popoutHeight - parent.headerHeight - parent.detailsHeight - 32
                daemon: root.daemon
            }
        }
    }
}
