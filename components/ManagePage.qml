import QtQuick
import qs.Common
import qs.Widgets
import qs.DCommon.Widgets

DFlickable {
    id: root
    fadeEdges: false
    property var daemon: null
    property string hash: ""
    property var torrent: null
    property string confirmation: ""
    property string limitsHash: ""
    property bool applyingSpeedLimits: false

    function fillSpeedLimits() {
        if (!hash || torrent?.hash !== hash
                || typeof torrent.dl_limit !== "number" || !isFinite(torrent.dl_limit)
                || typeof torrent.up_limit !== "number" || !isFinite(torrent.up_limit)) return;
        down.text = String(Math.max(0, torrent.dl_limit) / 1024);
        up.text = String(Math.max(0, torrent.up_limit) / 1024);
        limitsHash = hash;
    }
    function resetSpeedLimits() {
        limitsHash = "";
        applyingSpeedLimits = false;
        down.text = "";
        up.text = "";
        fillSpeedLimits();
    }
    Component.onCompleted: fillSpeedLimits()
    onHashChanged: Qt.callLater(root.resetSpeedLimits)
    onTorrentChanged: { if (limitsHash !== hash) Qt.callLater(root.fillSpeedLimits); }
    Connections {
        target: root.daemon
        function onActionFinished(action, ok) {
            if (action === "torrent_limits" && root.applyingSpeedLimits) {
                root.applyingSpeedLimits = false;
                if (ok) root.fillSpeedLimits();
            }
        }
    }
    readonly property bool canControl: !!daemon?.connected && !daemon.busy && !!torrent
    contentWidth: width
    contentHeight: body.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    function send(action, extra) {
        if (daemon)
            daemon.send(action, Object.assign({
                hashes: hash
            }, extra || {}));
    }
    Column {
        id: body
        width: parent.width
        spacing: Theme.spacingM
        Flow {
            width: parent.width
            spacing: Theme.spacingXS
            TButton {
                text: "Recheck data"
                enabled: root.canControl
                onClicked: root.confirmation = "recheck"
            }
            TButton {
                text: "Move up queue"
                enabled: root.canControl
                onClicked: root.send("queue_up")
            }
            TButton {
                text: "Move down queue"
                enabled: root.canControl
                onClicked: root.send("queue_down")
            }
            TButton {
                text: root.torrent?.force_start ? "Disable force start" : "Force start"
                enabled: root.canControl
                onClicked: root.send("force_start", {
                    enabled: !root.torrent.force_start
                })
            }
            TButton {
                text: root.torrent?.seq_dl ? "Disable sequential" : "Sequential download"
                enabled: root.canControl
                onClicked: root.send("sequential")
            }
            TButton {
                text: root.torrent?.f_l_piece_prio ? "Disable first/last priority" : "Prioritize first/last pieces"
                enabled: root.canControl
                onClicked: root.send("first_last")
            }
        }
        Row {
            visible: root.confirmation === "recheck"
            spacing: Theme.spacingS
            StyledText {
                text: "Recheck all downloaded data?"
                color: Theme.surfaceText
                anchors.verticalCenter: parent.verticalCenter
            }
            TButton {
                text: "Confirm"
                enabled: root.canControl
                onClicked: {
                    root.send("recheck");
                    root.confirmation = "";
                }
            }
            TButton {
                text: "Cancel"
                onClicked: root.confirmation = ""
            }
        }
        TField {
            id: name
            width: parent.width
            label: "Rename torrent"
            placeholder: root.torrent?.name || "New name"
        }
        TButton {
            text: "Rename"
            enabled: root.canControl && !!name.text.trim()
            onClicked: root.send("rename", {
                value: name.text
            })
        }
        Row {
            width: parent.width
            spacing: Theme.spacingM
            TField {
                id: category
                width: (parent.width - Theme.spacingM) / 2
                label: "Existing category (blank clears)"
                placeholder: root.torrent?.category || "Category"
            }
            TField {
                id: tags
                width: (parent.width - Theme.spacingM) / 2
                label: "Tags (comma-separated)"
                placeholder: "linux, archive"
            }
        }
        Flow {
            width: parent.width
            spacing: Theme.spacingXS
            TButton {
                text: "Set category"
                enabled: root.canControl
                onClicked: root.send("category", {
                    value: category.text
                })
            }
            TButton {
                text: "Add tags"
                enabled: root.canControl && !!tags.text.trim()
                onClicked: root.send("tags_add", {
                    value: tags.text
                })
            }
            TButton {
                text: "Remove tags"
                enabled: root.canControl && !!tags.text.trim()
                onClicked: root.send("tags_remove", {
                    value: tags.text
                })
            }
        }
        Row {
            width: parent.width
            spacing: Theme.spacingM
            TField {
                id: down
                width: (parent.width - Theme.spacingM) / 2
                label: "Download limit (KiB/s, 0 unlimited)"
                text: ""
                numeric: true
            }
            TField {
                id: up
                width: (parent.width - Theme.spacingM) / 2
                label: "Upload limit (KiB/s, 0 unlimited)"
                text: ""
                numeric: true
            }
        }
        TButton {
            text: "Apply torrent speed limits"
            enabled: root.canControl && root.limitsHash === root.hash
            onClicked: {
                root.applyingSpeedLimits = true;
                root.send("torrent_limits", {
                    download: String(Number(down.text) * 1024),
                    upload: String(Number(up.text) * 1024)
                });
            }
        }
        Row {
            width: parent.width
            spacing: Theme.spacingM
            TField {
                id: ratio
                width: (parent.width - Theme.spacingM * 2) / 3
                label: "Seeding ratio"
                text: "-2"
                numeric: true
            }
            TField {
                id: minutes
                width: (parent.width - Theme.spacingM * 2) / 3
                label: "Seeding minutes"
                text: "-2"
                numeric: true
            }
            TField {
                id: inactive
                width: (parent.width - Theme.spacingM * 2) / 3
                label: "Inactive seeding minutes"
                text: "-2"
                numeric: true
            }
        }
        StyledText {
            text: "Share limits: -2 uses global settings; -1 means unlimited."
            color: Theme.surfaceVariantText
            font.pixelSize: Theme.fontSizeSmall
        }
        TButton {
            text: "Apply seeding limits"
            enabled: root.canControl
            onClicked: root.send("share_limits", {
                ratio: ratio.text,
                minutes: minutes.text,
                inactive_minutes: inactive.text
            })
        }
        TField {
            id: location
            width: parent.width
            label: "Move data to a path on the qBittorrent server"
            placeholder: "/path/on/server"
        }
        TButton {
            text: "Move data…"
            enabled: root.canControl && !!location.text.trim()
            onClicked: root.confirmation = "move"
        }
        Row {
            visible: root.confirmation === "move"
            spacing: Theme.spacingS
            StyledText {
                text: "Move this torrent's downloaded files?"
                color: Theme.surfaceText
                anchors.verticalCenter: parent.verticalCenter
            }
            TButton {
                text: "Confirm move"
                enabled: root.canControl
                onClicked: {
                    root.send("location", {
                        value: location.text
                    });
                    root.confirmation = "";
                }
            }
            TButton {
                text: "Cancel"
                onClicked: root.confirmation = ""
            }
        }
        Rectangle {
            width: parent.width
            height: 1
            color: Theme.surfaceVariant
        }
        StyledText {
            text: "Remove selected torrent"
            color: Theme.error
            font.bold: true
        }
        TCheck {
            id: deleteFiles
            text: "Also permanently delete its downloaded files"
        }
        TField {
            id: removeWord
            width: parent.width
            label: "Type REMOVE to confirm"
            placeholder: "REMOVE"
        }
        TButton {
            text: deleteFiles.checked ? "Delete torrent AND files" : "Remove torrent (keep files)"
            danger: true
            enabled: root.canControl && removeWord.text === "REMOVE"
            onClicked: {
                root.send("remove", {
                    confirm_hash: root.hash,
                    delete_files: deleteFiles.checked
                });
                removeWord.text = "";
            }
        }
    }
}
