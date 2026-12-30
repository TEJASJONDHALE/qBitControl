import QtQuick
import qs.Common
import qs.Widgets
import "components"

Column {
    id: root
    property var daemon: null
    property int tab: daemon?.connected ? 0 : 5
    spacing: 10

    Row {
        width: parent.width
        spacing: 8
        Rectangle {
            width: 8
            height: 8
            radius: 4
            anchors.verticalCenter: parent.verticalCenter
            color: root.daemon?.connected ? Theme.primary : Theme.error
        }
        StyledText {
            width: parent.width - 190
            text: root.daemon?.connected ? "Connected · qBittorrent " + root.daemon.snapshot.version : root.daemon?.statusMessage || "Loading service…"
            elide: Text.ElideRight
            color: Theme.surfaceText
            font.pixelSize: Theme.fontSizeSmall
            anchors.verticalCenter: parent.verticalCenter
        }
        TButton {
            text: "Refresh"
            enabled: !!root.daemon?.ready && !root.daemon.busy
            onClicked: root.daemon.send("refresh")
        }
        TButton {
            text: "Web UI"
            enabled: !!root.daemon?.config.url
            onClicked: Qt.openUrlExternally(root.daemon.config.url)
        }
    }
    Flow {
        width: parent.width
        spacing: 6
        Repeater {
            model: ["Overview", "Torrents", "Details", "Add", "Limits", "Connection"]
            TButton {
                required property int index
                required property string modelData
                text: modelData
                active: root.tab === index
                onClicked: root.tab = index
            }
        }
    }
    Rectangle {
        visible: !!root.daemon?.notice || (!!root.daemon && !root.daemon.connected && root.daemon.lastUpdated > 0)
        width: parent.width
        height: note.implicitHeight + 14
        radius: 8
        color: Theme.surfaceVariant
        StyledText {
            id: note
            anchors.fill: parent
            anchors.margins: 7
            text: (root.daemon?.notice || "") + (root.daemon && !root.daemon.connected && root.daemon.lastUpdated > 0 ? "\nShowing stale data from " + new Date(root.daemon.lastUpdated * 1000).toLocaleTimeString() : "")
            color: root.daemon?.noticeError ? Theme.error : Theme.surfaceText
            font.pixelSize: Theme.fontSizeSmall
            wrapMode: Text.WordWrap
        }
    }
    Loader {
        width: parent.width
        height: Math.max(180, root.height - y)
        sourceComponent: [overview, torrents, details, add, limits, connection][root.tab]
    }
    Component {
        id: overview
        OverviewPage {
            daemon: root.daemon
            onBrowse: root.tab = 1
        }
    }
    Component {
        id: torrents
        TorrentsPage {
            daemon: root.daemon
            onInspect: hash => {
                if (root.daemon)
                    root.daemon.selectedHash = hash;
                root.tab = 2;
            }
        }
    }
    Component {
        id: details
        DetailsPage {
            daemon: root.daemon
        }
    }
    Component {
        id: add
        AddPage {
            daemon: root.daemon
        }
    }
    Component {
        id: limits
        LimitsPage {
            daemon: root.daemon
        }
    }
    Component {
        id: connection
        ConnectionPage {
            daemon: root.daemon
        }
    }
}
