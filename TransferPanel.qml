import QtQuick
import qs.Common
import qs.Widgets
import "components"

Column {
    id: root
    property var daemon: null
    property int tab: daemon?.connected ? 0 : 5
    spacing: Theme.spacingS

    Row {
        width: parent.width
        spacing: Theme.spacingS
        Rectangle {
            id: connectionDot
            width: Theme.spacingS
            height: width
            radius: Theme.cornerRadiusFull
            anchors.verticalCenter: parent.verticalCenter
            color: root.daemon?.connected ? Theme.primary : Theme.error
        }
        StyledText {
            width: parent.width - connectionDot.width - refreshButton.width - webButton.width - parent.spacing * 3
            text: root.daemon?.connected ? "Connected · qBittorrent " + root.daemon.snapshot.version : root.daemon?.statusMessage || "Loading service…"
            elide: Text.ElideRight
            color: Theme.surfaceText
            font.pixelSize: Theme.fontSizeSmall
            anchors.verticalCenter: parent.verticalCenter
        }
        TButton {
            id: refreshButton
            text: "Refresh"
            enabled: !!root.daemon?.ready && !root.daemon.busy
            onClicked: root.daemon.send("refresh")
        }
        TButton {
            id: webButton
            text: "Web UI"
            enabled: !!root.daemon?.config.url
            onClicked: Qt.openUrlExternally(root.daemon.config.url)
        }
    }
    Flow {
        width: parent.width
        spacing: Theme.spacingXS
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
        height: note.implicitHeight + Theme.spacingS * 2
        radius: Theme.cornerRadiusS
        color: Theme.surfaceVariant
        StyledText {
            id: note
            anchors.fill: parent
            anchors.margins: Theme.spacingS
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
