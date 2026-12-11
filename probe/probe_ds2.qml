import QtQuick
import org.kde.plasma.plasma5support as P5

Item {
    function logIt(s) {
        console.log("PROBE " + s);
    }
    function tryIt(label, fn) {
        try {
            return String(fn());
        } catch (e) {
            logIt(label + " THROW: " + e);
            return null;
        }
    }
    function dumpData(label, d) {
        if (d === undefined || d === null) {
            logIt(label + ": " + d);
            return "(none)";
        }
        const out = [];
        for (const k in d) {
            out.push(k + "=" + JSON.stringify(d[k]).substring(0, 300));
        }
        const s = out.join(" | ") || "(empty map)";
        logIt(label + " >> " + s);
        return s;
    }

    P5.DataSource {
        id: ds
        engine: "executable"
    }

    Component.onCompleted: {
        ds.newData.connect(function(source, data) {
            logIt("### newData " + JSON.stringify(source));
            dumpData("    ", data);
        });
        ds.sourceConnected.connect(function(source) {
            logIt("### sourceConnected " + JSON.stringify(source));
            dumpData("    immediate", undefined);
            logIt("    ds.data[src]=" + tryIt("d", () => dumpData("", ds.data[source])));
        });

        logIt("typeof ds.data: " + typeof ds.data + " keys=" + tryIt("k", () => JSON.stringify(Object.keys(ds.data))));

        const cmd = "/bin/echo hello-from-source";
        logIt("connectSource: " + tryIt("cs", () => {
            ds.connectSource(cmd);
            return "dispatched";
        }));

        // after a tick, inspect the data property
        Qt.callLater(function() {
            logIt("--- later: typeof ds.data=" + typeof ds.data);
            logIt("--- later keys=" + tryIt("k2", () => JSON.stringify(Object.keys(ds.data))));
            logIt("--- later data[cmd]=" + tryIt("d2", () => dumpData("", ds.data[cmd])));
        });

        const svc = tryIt("svc", () => ds.serviceForSource(cmd));
        if (svc) {
            logIt("svc.name=" + tryIt("n", () => svc.name));
            logIt("svc.operationNames=" + tryIt("on", () => JSON.stringify(svc.operationNames)));
            logIt("svc opDescription: " + tryIt("od", () => {
                const names = svc.operationNames;
                const res = [];
                for (let i = 0; i < names.length; ++i) {
                    const od = svc.operationDescription(names[i]);
                    const out = [];
                    for (const k in od) {
                        out.push(k + "=" + JSON.stringify(od[k]).substring(0, 120));
                    }
                    res.push("[" + names[i] + "] " + out.join(","));
                }
                return res.join(" ;; ");
            }));
            logIt("startOperationCall run: " + tryIt("soc", () => {
                svc.startOperationCall("run", {
                    "program": "/bin/echo",
                    "arguments": ["hello-from-service"]
                });
                return "dispatched";
            }));
        }

        // write-through-shell test
        logIt("write test: " + tryIt("w", () => {
            const w = ds.serviceForSource("/bin/sh");
            if (!w) {
                return "no service for /bin/sh";
            }
            w.startOperationCall("run", {
                "program": "/usr/bin/sh",
                "arguments": ["-c", "printf %s aGVsbG8td3JpdHRlbg== | /usr/bin/base64 -d > /tmp/neonprobe/exec_written.txt; echo WROTE-$?"]
            });
            return "dispatched";
        }));

        logIt("git version: " + tryIt("g", () => {
            const g = ds.serviceForSource("/usr/bin/git");
            if (!g) {
                return "no service";
            }
            g.startOperationCall("run", {
                "program": "/usr/bin/git",
                "arguments": ["--version"]
            });
            return "dispatched";
        }));
    }
}
