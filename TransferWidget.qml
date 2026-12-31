import QtQuick
import qs.Common
import qs.Widgets
import qs.DCommon.Widgets
import qs.Modules.Plugins
import qs.Services
import "components/Format.js" as F

PluginComponent {
    id: root
    pluginId: "qBitControl"
    pluginService: PluginService
    readonly property var daemon: PluginService.pluginDaemonInstances[pluginId] ?? null
    function syncPopoutVisibility() {
        if (daemon) daemon.setPopoutVisible(root, interactionActive);
    }
    onDaemonChanged: syncPopoutVisibility()
    onInteractionActiveChanged: syncPopoutVisibility()
    Component.onCompleted: syncPopoutVisibility()
    Component.onDestruction: { if (daemon) daemon.setPopoutVisible(root, false) }

    popoutWidth: 760
    popoutHeight: 710

    horizontalBarPill: Component {
        Row {
            spacing: Theme.spacingS
            DIcon {
                name: "download"
                color: Theme.widgetIconColor
                anchors.verticalCenter: parent.verticalCenter
            }
            StyledText {
                text: root.daemon?.connected ? "↓ " + F.rate(root.daemon.snapshot.server.dl_info_speed) + "  ↑ " + F.rate(root.daemon.snapshot.server.up_info_speed) : "qBit · " + (root.daemon?.status === "setup" ? "Connect" : "Offline")
                color: Theme.widgetTextColor
                font.pixelSize: Theme.fontSizeSmall
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }
    verticalBarPill: Component {
        Column {
            spacing: Theme.spacingXXS
            DIcon {
                name: "download"
                color: Theme.widgetIconColor
                anchors.horizontalCenter: parent.horizontalCenter
            }
            StyledText {
                text: root.daemon?.connected ? String(root.daemon.snapshot.counts.downloading ?? 0) : "—"
                color: Theme.widgetTextColor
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
                height: root.popoutHeight - parent.headerHeight - parent.detailsHeight - Theme.spacingL * 2
                daemon: root.daemon
            }
        }
    }
}
