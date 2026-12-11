import QtQuick
import Qt.labs.folderlistmodel as FLM
import org.kde.plasma.plasma5support as P5

Item {
    id: root

    P5.DataSource {
        id: execSrc
        engine: "executable"
        onDataChanged: function(source) {
            var d = execSrc.data(source);
            var keys = Object.keys(d);
            console.log("A dataChanged source:", JSON.stringify(source), "keys:", JSON.stringify(keys));
            for (var i = 0; i < keys.length; ++i) {
                console.log("   role", keys[i], "=", JSON.stringify(d[keys[i]]).substring(0, 300));
            }
        }
    }

    FLM.FolderListModel {
        id: flm
        folder: "file:///tmp/neonprobe"
        nameFilters: ["watch.txt"]
        showDirs: false
    }

    function xhrCall(method, path, body) {
        var xhr = new XMLHttpRequest;
        xhr.open(method, "file://" + path, false);
        try {
            xhr.send(body);
        } catch (e) {
            return method + " THROW:" + e;
        }
        return method + " status=" + xhr.status + " len=" + (xhr.responseText === undefined ? -1 : String(xhr.responseText).length);
    }

    function tryIt(label, fn) {
        try {
            console.log(label, "=>", String(fn()));
        } catch (e) {
            console.log(label, "THROW:", e);
        }
    }

    Component.onCompleted: {
        console.log("PROBE START");

        // ---- C/D: XHR read + write -------------------------------------
        console.log("C read:", xhrCall("GET", "/tmp/neonprobe/watch.txt"));
        console.log("D write PUT:", xhrCall("PUT", "/tmp/neonprobe/written.txt", "hello-put"));
        console.log("D write POST:", xhrCall("POST", "/tmp/neonprobe/written2.txt", "hello-post"));
        console.log("C readback PUT:", xhrCall("GET", "/tmp/neonprobe/written.txt"));

        // ---- B: FolderListModel ----------------------------------------
        console.log("B count:", flm.count, "file:", flm.count ? flm.get(0, "fileName") : "-");
        if (flm.count) {
            console.log("B modified:", flm.get(0, "fileModified"), "size:", flm.get(0, "fileSize"));
        }

        // ---- A: executable dataengine discovery ------------------------
        var de = null;
        tryIt("A typeof dataEngine", function() { return typeof execSrc.dataEngine; });
        try {
            de = execSrc.dataEngine;
            if (typeof de === "function") {
                de = execSrc.dataEngine();
            }
        } catch (e) {
            console.log("A dataEngine access THROW:", e);
        }
        if (!de) {
            console.log("A: no DataEngine object");
        } else {
            tryIt("A typeof de", function() { return typeof de; });
            tryIt("A supported", function() { return de.supported("executable"); });
            tryIt("A serviceNames", function() { return JSON.stringify(de.serviceNames); });
            tryIt("A serviceNames()", function() { return JSON.stringify(de.serviceNames()); });
            tryIt("A sources()", function() { return JSON.stringify(de.sources()); });
            tryIt("A metadata", function() {
                var md = de.metadata("executable");
                var out = [];
                for (var m in md) {
                    out.push(m + "=" + JSON.stringify(md[m]).substring(0, 150));
                }
                return out.join(" | ");
            });
            tryIt("A serviceDescription(run)", function() {
                var sd = de.serviceDescription("run");
                if (!sd) {
                    return "null";
                }
                var out = [];
                for (var k in sd) {
                    out.push(k + "=" + JSON.stringify(sd[k]).substring(0, 80));
                }
                return out.join(" | ");
            });
            tryIt("A serviceDescription list", function() {
                var names = de.serviceNames();
                var res = [];
                for (var n = 0; n < names.length; ++n) {
                    var sd = de.serviceDescription(names[n]);
                    var out = [];
                    for (var k in sd) {
                        out.push(k + "=" + JSON.stringify(sd[k]).substring(0, 60));
                    }
                    res.push("[" + names[n] + "] " + out.join(","));
                }
                return res.join(" ;; ");
            });

            // attempt to run git --version
            tryIt("A startService run", function() {
                var op = de.serviceDescription("run");
                op.program = "/usr/bin/git";
                op.arguments = ["--version"];
                de.startService("run", op);
                return "dispatched";
            });
            tryIt("A connectSource git", function() {
                execSrc.sources = ["/usr/bin/git --version"];
                return JSON.stringify(execSrc.connectedSources);
            });
        }

        Qt.timeredCall(3000, function() { Qt.quit(); });
    }
}
