import QtQuick
import qs.Common
import qs.Widgets
import qs.DCommon.Widgets

DFlickable {
    id: root
    fadeEdges: false
    property var daemon: null
    property bool initialized: false
    clip: true
    contentWidth: width
    contentHeight: form.implicitHeight
    boundsBehavior: Flickable.StopAtBounds

    function populate() {
        if (!daemon || daemon.status === "starting" || initialized)
            return;
        const c = daemon.config;
        address.text = c.url || "http://127.0.0.1:8080";
        username.text = c.username || "";
        interval.text = String(c.interval || 3);
        remember.checked = !!c.remember;
        notifications.checked = c.notify_completed !== false;
        privacy.checked = !!c.hide_names;
        initialized = true;
    }
    Component.onCompleted: populate()
    onDaemonChanged: populate()
    Connections {
        target: root.daemon
        function onConfigChanged() {
            root.populate();
        }
        function onStatusChanged() {
            Qt.callLater(root.populate);
        }
    }
    function connectServer() {
        if (!daemon)
            return;
        daemon.send("configure", {
            url: address.text,
            username: username.text,
            password: password.text,
            interval: interval.text,
            remember: remember.checked,
            notify_completed: notifications.checked,
            hide_names: privacy.checked
        });
        password.text = "";
    }
    Column {
        id: form
        width: parent.width
        spacing: Theme.spacingS
        StyledText {
            width: parent.width
            text: "In qBittorrent, enable Tools → Options → Web UI → Web User Interface. Enter that server's address and credentials here."
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
            font.pixelSize: Theme.fontSizeSmall
        }
        TField {
            id: address
            width: parent.width
            label: "WebUI server"
            placeholder: "http://127.0.0.1:8080"
        }
        Row {
            width: parent.width
            spacing: Theme.spacingM
            TField {
                id: username
                width: (parent.width - Theme.spacingM) / 2
                label: "WebUI username"
                placeholder: "admin"
            }
            TField {
                id: password
                width: (parent.width - Theme.spacingM) / 2
                label: "WebUI password"
                secret: true
                placeholder: "Enter password"
                onAccepted: root.connectServer()
            }
        }
        TField {
            id: interval
            width: 170
            label: "Refresh interval (2–60 seconds)"
            text: "3"
            numeric: true
        }
        TCheck {
            id: remember
            text: "Remember password in system keyring"
        }
        TCheck {
            id: notifications
            text: "Notify when a download completes"
            checked: true
        }
        TCheck {
            id: privacy
            text: "Hide torrent names in lists and completion notifications"
        }
        StyledText {
            width: parent.width
            text: "Passwords are never saved in the project or DMS settings. Remember requires secret-tool and an unlocked system keyring. Use HTTPS for remote servers; TLS certificates are verified."
            color: Theme.surfaceVariantText
            wrapMode: Text.WordWrap
            font.pixelSize: Theme.fontSizeSmall
        }
        Flow {
            width: parent.width
            spacing: Theme.spacingS
            TButton {
                text: root.daemon?.busy ? "Working…" : "Connect & save"
                active: true
                enabled: !!root.daemon?.ready && !root.daemon.busy
                onClicked: root.connectServer()
            }
            TButton {
                text: "Forget saved password"
                enabled: !!root.daemon?.ready && !root.daemon.busy
                onClicked: root.daemon.send("forget")
            }
            TButton {
                text: "Disconnect"
                enabled: !!root.daemon?.ready && !root.daemon.busy
                onClicked: root.daemon.send("disconnect")
            }
            TButton {
                text: "Restart bridge"
                enabled: !!root.daemon
                onClicked: root.daemon.restart()
            }
        }
    }
}
