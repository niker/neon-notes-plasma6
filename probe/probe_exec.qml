import QtQuick
import org.kde.plasma.plasma5support as P5

Item {
    id: root

    function logIt(s) {
        console.log("PROBE " + s);
    }
    function tryIt(label, fn) {
        try {
            const r = fn();
            logIt(label + " => " + String(r));
            return r;
        } catch (e) {
            logIt(label + " THROW: " + e);
            return null;
        }
    }
    function dumpObj(label, o) {
        if (!o) {
            logIt(label + ": null");
            return;
        }
        const keys = Object.keys(o);
        logIt(label + " keys(" + keys.length + "): " + JSON.stringify(keys));
    }
    function dumpData(label, d) {
        if (!d) {
            logIt(label + ": null");
            return;
        }
        const out = [];
        for (const k in d) {
            out.push(k + "=" + JSON.stringify(d[k]).substring(0, 400));
        }
        logIt(label + " >> " + out.join(" | "));
    }

    P5.DataSource {
        id: ds
        engine: "executable"
        onDataUpdated: function(source, data) {
            logIt("dataUpdated src=" + JSON.stringify(source));
            dumpData("  data", data);
        }
        onConnectedSourcesChanged: logIt("connectedSources=" + JSON.stringify(connectedSources))
    }

    Component.onCompleted: {
        logIt("=== engine introspection ===");
        const de = tryIt("ds.dataEngine", () => ds.dataEngine);
        logIt("typeof dataEngine: " + typeof de);
        if (de && typeof de === "object") {
            dumpObj("dataEngine", de);
            tryIt("de.serviceNames", () => JSON.stringify(de.serviceNames()));
        }

        const svc = tryIt("ds.serviceForSource(/bin/echo)", () => ds.serviceForSource("/bin/echo"));
        if (svc) {
            dumpObj("service", svc);
            tryIt("svc.operationNames", () => JSON.stringify(svc.operationNames()));
            tryIt("svc.operationDescription(run)", () => {
                const od = svc.operationDescription("run");
                const out = [];
                for (const k in od) {
                    out.push(k + "=" + JSON.stringify(od[k]));
                }
                return out.join(",") || "(empty)" + " typeof=" + typeof od;
            });
            svc.finished.connect(function(op) {
                logIt("service finished: " + op);
                dumpObj("op", op);
                tryIt("op.name", () => op.name);
                tryIt("op.errorString", () => op.errorString);
                tryIt("op.data", () => {
                    const d = op.data;
                    const out = [];
                    for (const k in d) {
                        out.push(k + "=" + JSON.stringify(d[k]).substring(0, 400));
                    }
                    return out.join(" | ");
                });
            });
            tryIt("startOperation run echo", () => {
                svc.startOperation("run", {
                    "program": "/bin/echo",
                    "arguments": ["hello-from-service"]
                });
                return "dispatched";
            });
        }

        logIt("=== connectSource(command line) ===");
        tryIt("connectSource echo", () => {
            ds.connectSource("/bin/echo hello-from-source");
            return "ok";
        });
        tryIt("ds.data right after connect", () => {
            dumpData("data", ds.data("/bin/echo hello-from-source"));
            return "done";
        });

        logIt("=== connectSource(base64 write test) ===");
        const b64 = Qt.encoding ? "" : "";
        tryIt("connectSource write file", () => {
            const cmd = "/usr/bin/sh -c 'printf %s aGVsbG8td3JpdHRlbg== | /usr/bin/base64 -d > /tmp/neonprobe/exec_written.txt'";
            ds.connectSource(cmd);
            return cmd;
        });

        tryIt("git --version source", () => {
            ds.connectSource("/usr/bin/git --version");
            return "ok";
        });
    }
}
