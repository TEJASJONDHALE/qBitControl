import QtQuick
import qs.Common
import qs.Widgets
import qs.DCommon.Widgets

DFlickable {
    id: root
    fadeEdges: false
    property var daemon: null
    contentWidth: width
    contentHeight: body.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    Column {
        id: body
        width: parent.width
        spacing: Theme.spacingM
        StyledText {
            text: "Add magnet links or torrent URLs, one per line"
            color: Theme.surfaceText
            font.bold: true
        }
        Rectangle {
            width: parent.width
            height: 100
            radius: Theme.cornerRadiusS
            color: Theme.surfaceVariant
            DFlickable {
                fadeEdges: false
                anchors.fill: parent
                anchors.margins: Theme.spacingS
                clip: true
                contentWidth: width
                contentHeight: links.contentHeight
                TextEdit {
                    id: links
                    width: parent.width
                    height: Math.max(80, contentHeight)
                    color: Theme.surfaceText
                    font.pixelSize: Theme.fontSizeSmall
                    wrapMode: TextEdit.WrapAnywhere
                    selectByMouse: true
                    textFormat: TextEdit.PlainText
                }
            }
        }
        TField {
            id: destination
            width: parent.width
            label: "Save path on server (blank uses default)"
            placeholder: "/home/user/Downloads"
        }
        Row {
            width: parent.width
            spacing: Theme.spacingM
            TField {
                id: category
                width: (parent.width - Theme.spacingM) / 2
                label: "Category (optional, existing)"
            }
            TField {
                id: tags
                width: (parent.width - Theme.spacingM) / 2
                label: "Tags (optional, comma-separated)"
            }
        }
        TCheck {
            id: stopped
            text: "Add in stopped state"
        }
        TButton {
            text: "Add links"
            active: true
            enabled: !!root.daemon?.connected && !root.daemon.busy && !!links.text.trim()
            onClicked: root.daemon.send("add", {
                urls: links.text,
                savepath: destination.text,
                category: category.text,
                tags: tags.text,
                stopped: stopped.checked
            })
        }
        Rectangle {
            width: parent.width
            height: 1
            color: Theme.surfaceVariant
        }
        TField {
            id: file
            width: parent.width
            label: "Or add a .torrent file from this computer"
            placeholder: "/home/user/Downloads/example.torrent"
        }
        StyledText {
            width: parent.width
            text: "The .torrent file is sent to the configured qBittorrent server. This uses the server's default add settings; the options above apply to links only."
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
            font.pixelSize: Theme.fontSizeSmall
        }
        TButton {
            text: "Upload .torrent file"
            enabled: !!root.daemon?.connected && !root.daemon.busy && !!file.text.trim()
            onClicked: root.daemon.send("add_file", {
                path: file.text
            })
        }
    }
}
