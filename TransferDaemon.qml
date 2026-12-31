import QtQuick
import Quickshell.Io
import qs.Common
import qs.Modules.Plugins
import qs.Services

PluginComponent {
    id: root
    pluginId: "qBitControl"
    pluginService: PluginService

    property var snapshot: ({
            torrents: [],
            server: {},
            counts: {},
            categories: {},
            tags: []
        })
    property var detail: null
    property var config: ({
            url: "http://127.0.0.1:8080",
            username: "",
            interval: 3,
            remember: false,
            notify_completed: true,
            hide_names: false
        })
    property string status: "starting"
    property string statusMessage: "Starting qBittorrent bridge…"
    property string notice: ""
    property bool noticeError: false
    property real lastUpdated: 0
    property bool ready: false
    property int nextId: 0
    property var pending: ({})
    property int pendingCount: 0
    property var samples: []
    property string selectedHash: ""
    property var openPopouts: []
    signal actionFinished(string action, bool ok)

    function setPopoutVisible(owner, visible) {
        const owners = openPopouts.slice();
        const index = owners.indexOf(owner);
        if (visible && index < 0) owners.push(owner);
        if (!visible && index >= 0) owners.splice(index, 1);
        const wasOpen = openPopouts.length > 0;
        openPopouts = owners;
        if (ready && wasOpen !== (owners.length > 0))
            send("visibility", {visible: owners.length > 0});
    }

    readonly property bool connected: status === "connected"
    readonly property bool busy: pendingCount > 0

    function send(action, values) {
        if (!ready) {
            notice = "The bridge is not running. Use Restart bridge on the Connection tab.";
            noticeError = true;
            return;
        }
        if (action !== "select") {
            notice = "";
            noticeError = false;
        }
        const id = ++nextId;
        const message = Object.assign({}, values || {}, {
            action: action,
            id: id
        });
        const waiting = Object.assign({}, pending);
        waiting[id] = {started: Date.now(), action: action};
        pending = waiting;
        pendingCount = Object.keys(waiting).length;
        bridge.write(JSON.stringify(message) + "\n");
    }

    function receive(line) {
        try {
            const message = JSON.parse(line);
            if (message.type === "state") {
                status = message.status;
                statusMessage = message.message || "";
                config = message.config || config;
                detail = message.detail;
                if (message.snapshot) {
                    // Closed-popout updates carry only the pill's summary. Keep the cached lists.
                    snapshot = Object.assign({}, snapshot, message.snapshot);
                } else {
                    snapshot = {torrents: [], server: {}, counts: {}, categories: {}, tags: []};
                }
                if (!message.snapshot) {
                    samples = [];
                    selectedHash = "";
                }
                if (message.last_updated > lastUpdated && message.snapshot) {
                    const server = message.snapshot.server || {};
                    samples = samples.concat([
                        {
                            down: server.dl_info_speed ?? null,
                            up: server.up_info_speed ?? null
                        }
                    ]).slice(-60);
                }
                lastUpdated = message.last_updated || 0;
            } else if (message.type === "result") {
                const waiting = Object.assign({}, pending);
                const action = waiting[message.id]?.action || "";
                delete waiting[message.id];
                pending = waiting;
                pendingCount = Object.keys(waiting).length;
                actionFinished(action, !!message.ok);
                if (message.message !== "Done.") {
                    notice = message.message || "";
                    noticeError = !message.ok;
                }
            } else if (message.type === "completed") {
                const body = message.name ? "Finished downloading: " + message.name : "A torrent finished downloading.";
                Proc.runCommand("qBitControl.completed." + message.hash, [Proc.dmsBin, "notify", "--app-name", "qBit Control", "--icon", "download", "--", "Download complete", body]);
            }
        } catch (error) {
            notice = "The bridge returned an invalid response.";
            noticeError = true;
        }
    }

    function restart() {
        bridge.running = false;
        restartTimer.restart();
    }

    Timer {
        id: restartTimer
        interval: 350
        onTriggered: bridge.running = true
    }

    Process {
        id: bridge
        command: ["python3", "-u", decodeURIComponent(Qt.resolvedUrl("backend/bridge.py").toString().replace(/^file:\/\//, ""))]
        stdinEnabled: true
        running: true
        onStarted: {
            root.ready = true;
            root.send("visibility", {visible: root.openPopouts.length > 0});
        }
        stdout: SplitParser {
            onRead: data => root.receive(data)
        }
        stderr: StdioCollector {}
        onExited: (exitCode, exitStatus) => {
            root.ready = false;
            root.status = "offline";
            root.statusMessage = "The bridge stopped. Restart it from the Connection tab.";
            root.pending = ({});
            root.pendingCount = 0;
        }
    }
}
