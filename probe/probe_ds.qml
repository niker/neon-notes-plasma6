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

    P5.DataSource {
        id: ds
        engine: "executable"
    }

    Component.onCompleted: {
        logIt("keys: " + JSON.stringify(Object.keys(ds)));
        logIt("dataUpdated connect: " + tryIt("connect", () => {
            ds.dataUpdated.connect(function(source, data) {
                const out = [];
                for (const k in data) {
                    out.push(k + "=" + JSON.stringify(data[k]).substring(0, 300));
                }
                logIt("dataUpdated " + JSON.stringify(source) + " >> " + out.join(" | "));
            });
            return "ok";
        }));
        logIt("dataChanged connect: " + tryIt("connect2", () => {
            ds.dataChanged.connect(function(source) {
                logIt("dataChanged " + JSON.stringify(source));
            });
            return "ok";
        }));
        logIt("sourceFailed connect: " + tryIt("connect3", () => {
            ds.sourceFailed.connect(function(source, error) {
                logIt("sourceFailed " + JSON.stringify(source) + " err=" + error);
            });
            return "ok";
        }));
        logIt("connectSource: " + tryIt("cs", () => {
            ds.connectSource("/bin/echo hello-from-source");
            return "dispatched";
        }));
        logIt("connectedSources: " + tryIt("cs2", () => JSON.stringify(ds.connectedSources)));
        logIt("data immediate: " + tryIt("d0", () => {
            const d = ds.data("/bin/echo hello-from-source");
            const out = [];
            for (const k in d) {
                out.push(k + "=" + JSON.stringify(d[k]).substring(0, 300));
            }
            return out.join(" | ") || "(empty)";
        }));
        logIt("serviceForSource: " + tryIt("svc", () => {
            const s = ds.serviceForSource("/bin/echo");
            if (!s) {
                return "null service";
            }
            logIt("service keys: " + JSON.stringify(Object.keys(s)));
            logIt("operationNames: " + tryIt("opn", () => JSON.stringify(s.operationNames())));
            s.finished.connect(function(op) {
                logIt("finished op=" + op + " keys=" + JSON.stringify(Object.keys(op)));
                logIt("op.name=" + tryIt("n", () => op.name));
                logIt("op.errorString=" + tryIt("es", () => op.errorString));
                logIt("op.data=" + tryIt("od", () => {
                    const d = op.data;
                    const out = [];
                    for (const k in d) {
                        out.push(k + "=" + JSON.stringify(d[k]).substring(0, 300));
                    }
                    return out.join(" | ") || "(empty)";
                }));
            });
            logIt("startOperation: " + tryIt("so", () => {
                s.startOperation("run", {
                    "program": "/bin/echo",
                    "arguments": ["hello-from-service"]
                });
                return "dispatched";
            }));
            return "ok";
        }));
    }
}
