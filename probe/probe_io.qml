// End-to-end check of the step-2 io layer: Exec + FileStore.
// Verifies that unicode text survives the base64 round trip and lands in the
// file as UTF-8, and that reading falls back to the data engine when XHR file
// reads are unavailable.
import QtQuick
import "../src/contents/ui"

Item {
    id: root

    property Exec exec: Exec {}
    property FileStore store: FileStore { exec: root.exec }

    readonly property string path: "/tmp/neonio/probe.md"
    readonly property string text: "héllo ☕\n- [ ] item\n"

    function log(m) {
        console.log("PROBE_IO " + m);
    }

    function hexDump() {
        const s = store.dispatch("/usr/bin/od -An -tx1 < " + store.shq(root.path),
            function(stdout, stderr, rc) {
                log("bytes(rc=" + rc + ")=" + stdout.replace(/\s+/g, ""));
                log("expectUtf8=" + Qt.btoa(root.text));
                store.read(root.path);
            });
        log("hexdump dispatched " + s);
    }

    Connections {
        target: root.store
        function onFileWritten(p, ok, error) {
            log("written ok=" + ok + " err=" + error);
            hexDump();
        }
        function onFileRead(p, ok, text) {
            log("read ok=" + ok + " same=" + (text === root.text)
                + " len=" + text.length + " got=" + JSON.stringify(text));
            Qt.quit();
        }
        function onDirState(p, isDir, exists) {
            log("dir " + p + " isDir=" + isDir + " exists=" + exists);
            if (p === "/tmp/neonio" && isDir) {
                store.write(root.path, root.text);
            }
        }
    }

    Timer {
        id: guard
        interval: 3500
        onTriggered: {
            root.log("TIMEOUT");
            Qt.quit();
        }
    }

    Component.onCompleted: {
        log("btoa(hello)=" + Qt.btoa("héllo"));
        guard.start();
        store.mkpath("/tmp/neonio");
    }
}
