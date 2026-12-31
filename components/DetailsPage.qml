import QtQuick
import Quickshell
import qs.Common
import qs.Widgets
import qs.DCommon.Widgets
import "Format.js" as F

Column {
    id: root
    property var daemon: null
    property string tab: "general"
    readonly property var torrents: daemon?.snapshot.torrents || []
    readonly property string hash: torrents.some(t => t.hash === daemon?.selectedHash) ? daemon.selectedHash : (torrents[0]?.hash || "")
    readonly property var torrent: (daemon?.snapshot.torrents || []).find(t => t.hash === hash) || null
    readonly property var detail: daemon?.detail && daemon.detail.hash === hash && daemon.detail.tab === apiTab ? daemon.detail : null
    readonly property string apiTab: tab === "manage" || tab === "raw" ? "general" : tab
    readonly property var properties: detail?.data || ({})
    readonly property bool canControl: !!daemon?.connected && !daemon.busy && !!torrent
    spacing: Theme.spacingS

    function requestDetails() {
        if (daemon?.ready)
            daemon.send("select", {
                hash: hash,
                tab: apiTab,
                visible: !!hash
            });
    }
    Component.onCompleted: requestDetails()
    Component.onDestruction: {
        if (daemon?.ready)
            daemon.send("select", {
                hash: hash,
                tab: apiTab,
                visible: false
            });
    }
    onApiTabChanged: requestDetails()
    onHashChanged: requestDetails()

    StyledText {
        width: parent.width
        text: root.torrent ? (root.daemon.config.hide_names ? "Torrent · " + root.hash.slice(0, 8) : root.torrent.name || "Unnamed") : "Choose a torrent from the Torrents tab."
        elide: Text.ElideRight
        color: Theme.surfaceText
        font.pixelSize: Theme.fontSizeMedium
        font.bold: true
    }
    Flow {
        width: parent.width
        spacing: Theme.spacingXS
        Repeater {
            model: [
                {
                    key: "general",
                    name: "General"
                },
                {
                    key: "peers",
                    name: "Peers"
                },
                {
                    key: "trackers",
                    name: "Trackers"
                },
                {
                    key: "files",
                    name: "Files"
                },
                {
                    key: "manage",
                    name: "Manage"
                },
                {
                    key: "raw",
                    name: "All fields"
                }
            ]
            TButton {
                required property var modelData
                text: modelData.name
                active: root.tab === modelData.key
                enabled: !!root.hash
                onClicked: root.tab = modelData.key
            }
        }
    }
    Flow {
        width: parent.width
        spacing: Theme.spacingXS
        TButton {
            text: "Start"
            enabled: root.canControl
            onClicked: root.daemon.send("start", {
                hashes: root.hash
            })
        }
        TButton {
            text: "Stop"
            enabled: root.canControl
            onClicked: root.daemon.send("stop", {
                hashes: root.hash
            })
        }
        TButton {
            text: "Reannounce"
            enabled: root.canControl
            onClicked: root.daemon.send("reannounce", {
                hashes: root.hash
            })
        }
        TButton {
            text: "Refresh details"
            enabled: !!root.hash && !!root.daemon?.connected && !root.daemon.busy
            onClicked: root.requestDetails()
        }
    }
    StyledText {
        visible: !!root.detail?.error
        width: parent.width
        text: root.detail?.error || ""
        color: Theme.error
        font.pixelSize: Theme.fontSizeSmall
        wrapMode: Text.WordWrap
    }
    Loader {
        width: parent.width
        height: Math.max(120, root.height - y)
        active: !!root.hash
        sourceComponent: root.tab === "peers" ? peers : root.tab === "trackers" ? trackers : root.tab === "files" ? files : root.tab === "manage" ? manage : root.tab === "raw" ? raw : general
    }
    Component {
        id: general
        DFlickable {
            fadeEdges: false
            contentWidth: width
            contentHeight: body.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Column {
                id: body
                width: parent.width
                spacing: Theme.spacingS
                InfoRow {
                    label: "Status"
                    value: F.state(root.torrent?.state)
                }
                InfoRow {
                    label: "Progress / remaining"
                    value: F.percent(root.torrent?.progress) + " / " + F.bytes(root.torrent?.amount_left)
                }
                InfoRow {
                    label: "Download / upload speed"
                    value: F.rate(root.torrent?.dlspeed) + " / " + F.rate(root.torrent?.upspeed)
                }
                InfoRow {
                    label: "Connected seeds / leechers"
                    value: F.count(root.torrent?.num_seeds) + " / " + F.count(root.torrent?.num_leechs)
                }
                InfoRow {
                    label: "Swarm seeds / leechers reported"
                    value: F.count(root.torrent?.num_complete) + " / " + F.count(root.torrent?.num_incomplete)
                }
                InfoRow {
                    label: "Ratio / availability"
                    value: F.decimal(root.torrent?.ratio) + " / " + F.decimal(root.torrent?.availability)
                }
                InfoRow {
                    label: "Downloaded / uploaded"
                    value: F.bytes(root.torrent?.downloaded) + " / " + F.bytes(root.torrent?.uploaded)
                }
                InfoRow {
                    label: "Total size / selected size"
                    value: F.bytes(root.torrent?.total_size) + " / " + F.bytes(root.torrent?.size)
                }
                InfoRow {
                    label: "ETA / seeding time"
                    value: F.eta(root.torrent?.eta) + " / " + F.duration(root.torrent?.seeding_time)
                }
                InfoRow {
                    label: "Added / completed"
                    value: F.date(root.torrent?.added_on) + " / " + F.date(root.torrent?.completion_on)
                }
                InfoRow {
                    label: "Last activity"
                    value: F.date(root.torrent?.last_activity)
                }
                InfoRow {
                    label: "Category / tags"
                    value: (root.torrent?.category || "None") + " / " + (root.torrent?.tags || "None")
                }
                InfoRow {
                    label: "Save path on server"
                    value: root.torrent?.save_path || "—"
                }
                InfoRow {
                    label: "Content path on server"
                    value: root.torrent?.content_path || "—"
                }
                InfoRow {
                    label: "Hash"
                    value: root.hash
                }
                InfoRow {
                    label: "Pieces downloaded / total"
                    value: F.count(root.properties.pieces_have) + " / " + F.count(root.properties.pieces_num)
                }
                InfoRow {
                    label: "Piece size / wasted"
                    value: F.bytes(root.properties.piece_size) + " / " + F.bytes(root.properties.total_wasted)
                }
                InfoRow {
                    label: "Connections / upload slots"
                    value: F.count(root.properties.nb_connections) + " / " + F.count(root.properties.nb_upload_slots)
                }
                InfoRow {
                    label: "Average download / upload"
                    value: F.rate(root.properties.dl_speed_avg) + " / " + F.rate(root.properties.up_speed_avg)
                }
                InfoRow {
                    label: "Created by / date"
                    value: (root.properties.created_by || "—") + " / " + F.date(root.properties.creation_date)
                }
                InfoRow {
                    label: "Comment"
                    value: root.properties.comment || "—"
                }
            }
        }
    }
    Component {
        id: peers
        DListView {
            id: peersList
            fadeEdges: false
            clip: true
            spacing: Theme.spacingS
            boundsBehavior: Flickable.StopAtBounds
            model: ScriptModel {
                values: (root.detail?.peers || []).slice().sort((a, b) => ((b.dl_speed || 0) + (b.up_speed || 0)) - ((a.dl_speed || 0) + (a.up_speed || 0)))
                objectProp: "id"
            }
            delegate: Rectangle {
                required property var modelData
                width: ListView.view.width
                height: peerCardContent.implicitHeight + Theme.spacingS * 2
                radius: Theme.cornerRadiusS
                color: Theme.surfaceVariant
                Column {
                    id: peerCardContent
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: Theme.spacingS
                    spacing: Theme.spacingS
                    StyledText {
                        width: parent.width
                        text: (modelData.ip || modelData.i2p_dest || "Unknown address") + (modelData.port ? ":" + modelData.port : "") + " · " + (modelData.client || "Unknown client") + " · " + (modelData.country || "")
                        color: Theme.surfaceText
                        elide: Text.ElideRight
                        font.pixelSize: Theme.fontSizeSmall
                    }
                    StyledText {
                        width: parent.width
                        text: "↓ " + F.rate(modelData.dl_speed) + "   ↑ " + F.rate(modelData.up_speed) + "   Progress " + F.percent(modelData.progress)
                        color: Theme.surfaceText
                        font.pixelSize: Theme.fontSizeSmall
                    }
                    StyledText {
                        width: parent.width
                        text: "Received " + F.bytes(modelData.downloaded) + " · Sent " + F.bytes(modelData.uploaded) + " · " + (modelData.connection || "") + " · Flags " + (modelData.flags || "—")
                        color: Theme.surfaceVariantText
                        font.pixelSize: Theme.fontSizeSmall
                        elide: Text.ElideRight
                    }
                }
            }
            StyledText {
                parent: peersList
                anchors.centerIn: peersList
                visible: peersList.count === 0
                text: root.detail ? "No connected peers reported." : "Loading peers…"
                color: Theme.surfaceVariantText
            }
        }
    }
    Component {
        id: trackers
        DListView {
            id: trackersList
            fadeEdges: false
            clip: true
            spacing: Theme.spacingS
            boundsBehavior: Flickable.StopAtBounds
            model: ScriptModel {
                values: Array.isArray(root.detail?.data) ? root.detail.data : []
                objectProp: "url"
            }
            delegate: Rectangle {
                required property var modelData
                width: ListView.view.width
                height: trackerCardContent.implicitHeight + Theme.spacingS * 2
                radius: Theme.cornerRadiusS
                color: Theme.surfaceVariant
                Column {
                    id: trackerCardContent
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: Theme.spacingS
                    spacing: Theme.spacingS
                    StyledText {
                        width: parent.width
                        text: modelData.url || "—"
                        elide: Text.ElideRight
                        color: Theme.surfaceText
                        font.pixelSize: Theme.fontSizeSmall
                    }
                    StyledText {
                        width: parent.width
                        text: (["Disabled", "Not contacted", "Working", "Updating", "Not working"])[modelData.status] || "Unknown"
                        color: modelData.status === 4 ? Theme.error : Theme.primary
                        font.pixelSize: Theme.fontSizeSmall
                    }
                    StyledText {
                        width: parent.width
                        text: "Seeds " + F.count(modelData.num_seeds) + " · Peers " + F.count(modelData.num_peers) + " · Leeches " + F.count(modelData.num_leeches) + " · Downloaded " + F.count(modelData.num_downloaded)
                        color: Theme.surfaceVariantText
                        font.pixelSize: Theme.fontSizeSmall
                    }
                    StyledText {
                        width: parent.width
                        text: modelData.msg || "No message"
                        color: Theme.surfaceVariantText
                        font.pixelSize: Theme.fontSizeSmall
                        elide: Text.ElideRight
                    }
                }
            }
            StyledText {
                parent: trackersList
                anchors.centerIn: trackersList
                visible: trackersList.count === 0
                text: root.detail ? "No tracker information reported." : "Loading trackers…"
                color: Theme.surfaceVariantText
            }
        }
    }
    Component {
        id: files
        DListView {
            id: filesList
            fadeEdges: false
            clip: true
            spacing: Theme.spacingS
            boundsBehavior: Flickable.StopAtBounds
            model: ScriptModel {
                values: Array.isArray(root.detail?.data) ? root.detail.data.map((file, index) => Object.assign({
                        index: index
                    }, file)) : []
                objectProp: "index"
            }
            delegate: Rectangle {
                id: fileRow
                required property var modelData
                required property int index
                width: ListView.view.width
                height: fileCardContent.implicitHeight + Theme.spacingS * 2
                radius: Theme.cornerRadiusS
                color: Theme.surfaceVariant
                Column {
                    id: fileCardContent
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: Theme.spacingS
                    spacing: Theme.spacingS
                    StyledText {
                        width: parent.width
                        text: modelData.name || "Unnamed file"
                        color: Theme.surfaceText
                        font.pixelSize: Theme.fontSizeSmall
                        elide: Text.ElideRight
                    }
                    StyledText {
                        width: parent.width
                        text: F.percent(modelData.progress) + " · " + F.bytes(modelData.size) + " · Availability " + F.decimal(modelData.availability)
                        color: Theme.surfaceVariantText
                        font.pixelSize: Theme.fontSizeSmall
                    }
                    Row {
                        spacing: Theme.spacingXS
                        Repeater {
                            model: [
                                {
                                    label: "Skip",
                                    value: 0
                                },
                                {
                                    label: "Normal",
                                    value: 1
                                },
                                {
                                    label: "High",
                                    value: 6
                                },
                                {
                                    label: "Maximum",
                                    value: 7
                                }
                            ]
                            TButton {
                                required property var modelData
                                text: modelData.label
                                active: fileRow.modelData.priority === modelData.value
                                enabled: root.canControl
                                onClicked: root.daemon.send("file_priority", {
                                    hashes: root.hash,
                                    file_id: fileRow.modelData.index ?? fileRow.index,
                                    priority: modelData.value
                                })
                            }
                        }
                    }
                }
            }
            StyledText {
                parent: filesList
                anchors.centerIn: filesList
                visible: filesList.count === 0
                text: root.detail ? "No files yet; metadata may still be loading." : "Loading files…"
                color: Theme.surfaceVariantText
            }
        }
    }
    Component {
        id: manage
        ManagePage {
            daemon: root.daemon
            hash: root.hash
            torrent: root.torrent
        }
    }
    Component {
        id: raw
        DFlickable {
            fadeEdges: false
            clip: true
            contentWidth: width
            contentHeight: rawText.contentHeight
            boundsBehavior: Flickable.StopAtBounds
            TextEdit {
                id: rawText
                width: parent.width
                readOnly: true
                selectByMouse: true
                wrapMode: TextEdit.WrapAnywhere
                color: Theme.surfaceText
                font.pixelSize: Theme.fontSizeSmall
                text: JSON.stringify({
                    torrent: root.torrent,
                    properties: root.detail?.data || null
                }, null, 2)
                textFormat: TextEdit.PlainText
            }
        }
    }
}
