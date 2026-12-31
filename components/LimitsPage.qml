import QtQuick
import qs.Common
import qs.Widgets
import qs.DCommon.Widgets
import "Format.js" as F

DFlickable {
    id: root
    fadeEdges: false
    property var daemon: null
    property bool fieldsInitialized: false
    readonly property var server: daemon?.snapshot.server || ({})
    function fillLimits() {
        if (server.dl_rate_limit === undefined || server.up_rate_limit === undefined)
            return;
        down.text = String(Math.max(0, server.dl_rate_limit) / 1024);
        up.text = String(Math.max(0, server.up_rate_limit) / 1024);
        fieldsInitialized = true;
    }
    Component.onCompleted: fillLimits()
    onDaemonChanged: Qt.callLater(root.fillLimits)
    Connections {
        target: root.daemon
        function onSnapshotChanged() {
            if (!root.fieldsInitialized)
                root.fillLimits();
        }
        function onActionFinished(action, ok) {
            if (action === "global_limits" && ok)
                root.fillLimits();
        }
    }
    contentWidth: width
    contentHeight: body.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    Column {
        id: body
        width: parent.width
        spacing: Theme.spacingM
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
            spacing: Theme.spacingM
            TField {
                id: down
                width: (parent.width - Theme.spacingM) / 2
                label: "Download (KiB/s, 0 unlimited)"
                text: "0"
                numeric: true
            }
            TField {
                id: up
                width: (parent.width - Theme.spacingM) / 2
                label: "Upload (KiB/s, 0 unlimited)"
                text: "0"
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
