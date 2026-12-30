import QtQuick
import qs.Common
import qs.Widgets
import "Format.js" as F

Flickable {
    id: root
    property var daemon: null
    readonly property var server: daemon?.snapshot.server || ({})
    contentWidth: width
    contentHeight: body.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    Column {
        id: body
        width: parent.width
        spacing: 14
        StyledText {
            text: "Global speed limits"
            color: Theme.surfaceText
            font.bold: true
        }
        InfoRow {
            label: "Current download limit"
            value: root.server.dl_rate_limit === 0 ? "Unlimited" : F.rate(root.server.dl_rate_limit)
        }
        InfoRow {
            label: "Current upload limit"
            value: root.server.up_rate_limit === 0 ? "Unlimited" : F.rate(root.server.up_rate_limit)
        }
        Row {
            width: parent.width
            spacing: 12
            TField {
                id: down
                width: (parent.width - 12) / 2
                label: "Download (KiB/s, 0 unlimited)"
                text: root.server.dl_rate_limit >= 0 ? String(root.server.dl_rate_limit / 1024) : "0"
                numeric: true
            }
            TField {
                id: up
                width: (parent.width - 12) / 2
                label: "Upload (KiB/s, 0 unlimited)"
                text: root.server.up_rate_limit >= 0 ? String(root.server.up_rate_limit / 1024) : "0"
                numeric: true
            }
        }
        TButton {
            text: "Apply global limits"
            active: true
            enabled: !!root.daemon?.connected && !root.daemon.busy
            onClicked: root.daemon.send("global_limits", {
                download: String(Number(down.text) * 1024),
                upload: String(Number(up.text) * 1024)
            })
        }
        Rectangle {
            width: parent.width
            height: 1
            color: Theme.surfaceVariant
        }
        InfoRow {
            label: "Alternative limits"
            value: root.server.use_alt_speed_limits === undefined ? "—" : root.server.use_alt_speed_limits ? "Enabled" : "Disabled"
        }
        TButton {
            text: root.server.use_alt_speed_limits ? "Disable alternative limits" : "Enable alternative limits"
            enabled: !!root.daemon?.connected && !root.daemon.busy
            onClicked: root.daemon.send("alternative_limits", {
                enabled: !root.server.use_alt_speed_limits
            })
        }
        StyledText {
            width: parent.width
            text: "Alternative-limit values and schedules are configured in qBittorrent. These are bandwidth controls; connection and VPN settings are left to the client."
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
            font.pixelSize: Theme.fontSizeSmall
        }
    }
}
