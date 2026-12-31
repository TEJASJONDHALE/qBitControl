import QtQuick
import qs.Common
import qs.Widgets
import qs.DCommon.Widgets
import "Format.js" as F

DFlickable {
    id: root
    fadeEdges: false
    property var daemon: null
    readonly property var server: daemon?.snapshot.server || ({})
    readonly property var counts: daemon?.snapshot.counts || ({})
    signal browse
    contentWidth: width
    contentHeight: content.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    Column {
        id: content
        width: parent.width
        spacing: Theme.spacingM
        Row {
            width: parent.width
            spacing: Theme.spacingM
            Repeater {
                model: [
                    {
                        label: "DOWNLOAD",
                        value: F.rate(root.server.dl_info_speed)
                    },
                    {
                        label: "UPLOAD",
                        value: F.rate(root.server.up_info_speed)
                    },
                    {
                        label: "SEEDING",
                        value: F.count(root.counts.seeding)
                    }
                ]
                Rectangle {
                    required property var modelData
                    width: (content.width - Theme.spacingM * 2) / 3
                    height: statCardContent.implicitHeight + Theme.spacingM * 2
                    radius: Theme.cornerRadiusM
                    color: Theme.surfaceVariant
                    Column {
                        id: statCardContent
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: Theme.spacingM
                        spacing: Theme.spacingS
                        StyledText {
                            width: parent.width
                            text: modelData.label
                            color: Theme.surfaceVariantText
                            font.pixelSize: Theme.fontSizeSmall
                        }
                        StyledText {
                            width: parent.width
                            text: modelData.value
                            color: Theme.primary
                            font.pixelSize: Theme.fontSizeLarge
                            font.bold: true
                        }
                    }
                }
            }
        }
        Row {
            spacing: Theme.spacingM
            StyledText {
                text: "Total " + F.count(root.counts.total)
                color: Theme.surfaceText
                font.pixelSize: Theme.fontSizeSmall
            }
            StyledText {
                text: "Downloading " + F.count(root.counts.downloading)
                color: Theme.surfaceText
                font.pixelSize: Theme.fontSizeSmall
            }
            StyledText {
                text: "Uploading now " + F.count(root.counts.uploading)
                color: Theme.surfaceText
                font.pixelSize: Theme.fontSizeSmall
            }
            StyledText {
                text: "Errors " + F.count(root.counts.errors)
                color: root.counts.errors ? Theme.error : Theme.surfaceText
                font.pixelSize: Theme.fontSizeSmall
            }
        }
        Canvas {
            id: graph
            width: parent.width
            height: 95
            StyledText {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.margins: Theme.spacingS
                width: parent.width - Theme.spacingS * 2
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.surfaceText
                text: {
                    let peak = 1;
                    for (const point of root.daemon?.samples || [])
                        peak = Math.max(peak, point.down || 0, point.up || 0);
                    return F.rate(peak) + " peak · download / upload · last 60 successful polls";
                }
                elide: Text.ElideRight
            }
            onWidthChanged: requestPaint()
            Connections {
                target: root.daemon
                function onSamplesChanged() {
                    graph.requestPaint();
                }
            }
            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                ctx.fillStyle = Theme.surfaceVariant;
                ctx.fillRect(0, 0, width, height);
                const points = root.daemon?.samples || [];
                let maximum = 1;
                for (const p of points)
                    maximum = Math.max(maximum, p.down || 0, p.up || 0);
                for (const metric of ["down", "up"]) {
                    ctx.strokeStyle = metric === "down" ? Theme.primary : Theme.secondary;
                    ctx.lineWidth = 2;
                    ctx.beginPath();
                    let connected = false;
                    for (let i = 0; i < points.length; i++) {
                        const value = points[i][metric];
                        if (value === null) {
                            connected = false;
                            continue;
                        }
                        const x = Theme.spacingXS + i / Math.max(1, points.length - 1) * (width - Theme.spacingXS * 2), y = height - Theme.spacingXS - value / maximum * (height - Theme.spacingXS * 2);
                        if (connected)
                            ctx.lineTo(x, y);
                        else
                            ctx.moveTo(x, y);
                        connected = true;
                    }
                    ctx.stroke();
                }
            }
        }
        InfoRow {
            label: "Connection"
            value: root.server.connection_status || "—"
        }
        InfoRow {
            label: "DHT nodes"
            value: F.count(root.server.dht_nodes)
        }
        InfoRow {
            label: "Session downloaded / uploaded"
            value: F.bytes(root.server.dl_info_data) + " / " + F.bytes(root.server.up_info_data)
        }
        InfoRow {
            label: "All-time downloaded / uploaded"
            value: F.bytes(root.server.alltime_dl) + " / " + F.bytes(root.server.alltime_ul)
        }
        InfoRow {
            label: "Global share ratio"
            value: F.decimal(root.server.global_ratio)
        }
        InfoRow {
            label: "Free space on server"
            value: F.bytes(root.server.free_space_on_disk)
        }
        InfoRow {
            label: "Queued / stalled / stopped"
            value: F.count(root.counts.queued) + " / " + F.count(root.counts.stalled) + " / " + F.count(root.counts.stopped)
        }
        TButton {
            text: "Browse torrents"
            active: true
            onClicked: root.browse()
        }
    }
}
