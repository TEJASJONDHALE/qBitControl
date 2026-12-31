import QtQuick
import Quickshell
import qs.Common
import qs.Widgets
import qs.DCommon.Widgets
import "Format.js" as F

Column {
    id: root
    property var daemon: null
    property string filter: "All"
    property string sorting: "Activity"
    property string category: "All categories"
    property string pendingBulk: ""
    signal inspect(string hash)
    readonly property var rows: {
        const query = search.text.trim().toLowerCase();
        let result = (daemon?.snapshot.torrents || []).filter(t => F.matches(t, filter) && (!query || (t.name || "").toLowerCase().indexOf(query) >= 0 || (t.tags || "").toLowerCase().indexOf(query) >= 0) && (category === "All categories" || t.category === category));
        result = result.slice();
        result.sort((a, b) => sorting === "Name" ? (a.name || "").localeCompare(b.name || "") : sorting === "Progress" ? (b.progress || 0) - (a.progress || 0) : sorting === "Ratio" ? (b.ratio || 0) - (a.ratio || 0) : sorting === "Added" ? (b.added_on || 0) - (a.added_on || 0) : ((b.dlspeed || 0) + (b.upspeed || 0)) - ((a.dlspeed || 0) + (a.upspeed || 0)));
        return result;
    }
    spacing: Theme.spacingS
    TField {
        id: search
        width: parent.width
        label: "Search names or tags"
        placeholder: "Filter your torrents…"
    }
    Flow {
        width: parent.width
        spacing: Theme.spacingXS
        Repeater {
            model: ["All", "Downloading", "Seeding", "Uploading", "Stopped", "Queued", "Errors"]
            TButton {
                required property string modelData
                text: modelData
                active: root.filter === modelData
                onClicked: root.filter = modelData
            }
        }
    }
    Flow {
        width: parent.width
        spacing: Theme.spacingXS
        TButton {
            text: "Sort: " + root.sorting
            onClicked: {
                const modes = ["Activity", "Name", "Progress", "Ratio", "Added"];
                root.sorting = modes[(modes.indexOf(root.sorting) + 1) % modes.length];
            }
        }
        TButton {
            text: root.category
            onClicked: {
                const modes = ["All categories"].concat(Object.keys(root.daemon?.snapshot.categories || {}));
                root.category = modes[(modes.indexOf(root.category) + 1) % modes.length];
            }
        }
        TButton {
            text: "Start all"
            enabled: !!root.daemon?.connected && !root.daemon.busy
            onClicked: root.pendingBulk = "start"
        }
        TButton {
            text: "Stop all"
            enabled: !!root.daemon?.connected && !root.daemon.busy
            onClicked: root.pendingBulk = "stop"
        }
    }
    Row {
        visible: !!root.pendingBulk
        spacing: Theme.spacingS
        StyledText {
            text: root.pendingBulk + " every torrent?"
            color: Theme.surfaceText
            anchors.verticalCenter: parent.verticalCenter
        }
        TButton {
            text: "Confirm"
            enabled: !!root.daemon?.connected && !root.daemon.busy
            onClicked: {
                root.daemon.send(root.pendingBulk, {
                    hashes: "all"
                });
                root.pendingBulk = "";
            }
        }
        TButton {
            text: "Cancel"
            onClicked: root.pendingBulk = ""
        }
    }
    StyledText {
        text: root.rows.length + " matching torrents"
        color: Theme.surfaceVariantText
        font.pixelSize: Theme.fontSizeSmall
    }
    DListView {
        fadeEdges: false
        width: parent.width
        height: Math.max(100, root.height - y)
        clip: true
        spacing: Theme.spacingS
        model: ScriptModel {
            values: root.rows
            objectProp: "hash"
        }
        boundsBehavior: Flickable.StopAtBounds
        delegate: Rectangle {
            id: row
            required property var modelData
            width: ListView.view.width
            height: torrentCardContent.implicitHeight + Theme.spacingS * 2
            radius: Theme.cornerRadiusS
            color: Theme.surfaceVariant
            Column {
                id: torrentCardContent
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Theme.spacingS
                spacing: Theme.spacingXS
                Row {
                    width: parent.width
                    height: Math.max(torrentTitle.implicitHeight, detailsButton.implicitHeight, stateButton.implicitHeight)
                    spacing: Theme.spacingS
                    StyledText {
                        id: torrentTitle
                        width: parent.width - detailsButton.width - stateButton.width - parent.spacing * 2
                        text: root.daemon?.config.hide_names ? "Torrent · " + row.modelData.hash.slice(0, 8) : row.modelData.name || "Unnamed"
                        elide: Text.ElideRight
                        color: Theme.surfaceText
                        font.bold: true
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    TButton {
                        id: detailsButton
                        text: "Details"
                        onClicked: root.inspect(row.modelData.hash)
                    }
                    TButton {
                        id: stateButton
                        text: /^(paused|stopped)/.test(row.modelData.state) ? "Start" : "Stop"
                        enabled: !!root.daemon?.connected && !root.daemon.busy
                        onClicked: root.daemon.send(/^(paused|stopped)/.test(row.modelData.state) ? "start" : "stop", {
                            hashes: row.modelData.hash
                        })
                    }
                }
                Rectangle {
                    width: parent.width
                    height: 4
                    radius: Theme.cornerRadiusXXS
                    color: Theme.surfaceContainerHigh
                    Rectangle {
                        width: parent.width * Math.max(0, Math.min(1, row.modelData.progress || 0))
                        height: 4
                        radius: Theme.cornerRadiusXXS
                        color: Theme.primary
                    }
                }
                StyledText {
                    width: parent.width
                    text: F.percent(row.modelData.progress) + " · " + F.state(row.modelData.state) + " · " + F.bytes(row.modelData.size) + " · ETA " + F.eta(row.modelData.eta)
                    elide: Text.ElideRight
                    color: Theme.surfaceVariantText
                    font.pixelSize: Theme.fontSizeSmall
                }
                StyledText {
                    width: parent.width
                    text: "↓ " + F.rate(row.modelData.dlspeed) + "   ↑ " + F.rate(row.modelData.upspeed) + "   Seeds " + F.count(row.modelData.num_seeds) + "   Leechers " + F.count(row.modelData.num_leechs) + "   Ratio " + F.decimal(row.modelData.ratio)
                    elide: Text.ElideRight
                    color: Theme.surfaceText
                    font.pixelSize: Theme.fontSizeSmall
                }
            }
        }
        StyledText {
            anchors.centerIn: parent
            visible: !root.rows.length
            text: root.daemon?.connected ? "No torrents match this filter." : "Connect to qBittorrent to load transfers."
            color: Theme.surfaceVariantText
        }
    }
}
