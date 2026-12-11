// Runs one shell command line through the Plasma "executable" data engine and
// reports its result. The engine keys sources by the exact command string and
// refuses a command that is still registered ("already running"), so every
// command gets a unique trailing shell comment and is disconnected again once
// its answer arrived.
import QtQuick
import org.kde.plasma.plasma5support as P5

QtObject {
    id: exec

    // source is the exact (unique) command line that was dispatched
    signal finished(string source, string stdout, string stderr, int rc)

    property int seq: 0
    property var pending: ({})

    function run(cmd) {
        const source = cmd + " #neon" + (++exec.seq);
        exec.pending[source] = true;
        bridge.connectSource(source);
        return source;
    }

    property P5.DataSource bridge: P5.DataSource {
        id: bridge
        engine: "executable"

        onNewData: function(source, data) {
            if (exec.pending[source] !== true) {
                return;
            }
            delete exec.pending[source];

            const out = data["stdout"] === undefined ? "" : String(data["stdout"]);
            const err = data["stderr"] === undefined ? "" : String(data["stderr"]);
            let rc = -1;
            if (data["exit code"] !== undefined) {
                rc = Number(data["exit code"]);
            } else if (data["exit status"] !== undefined) {
                rc = Number(data["exit status"]);
            }

            exec.finished(source, out, err, rc);
            Qt.callLater(function() {
                bridge.disconnectSource(source);
            });
        }
    }
}
