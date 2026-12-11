import QtQuick
import org.kde.plasma.plasma5support as P5

Item {
    function logIt(s) {
        console.log("PROBE " + s);
    }
    function tryIt(label, fn) {
        try {
            return fn();
        } catch (e) {
            logIt(label + " THROW: " + e);
            return null;
        }
    }

    property int counter: 0
    property var pending: ({})

    P5.DataSource {
        id: ds
        engine: "executable"
    }

    function runCmd(cmd, cb) {
        counter += 1;
        const src = cmd + " #neon" + counter;
        pending[src] = cb;
        ds.newData.connect(function(source, data) {
            if (pending[source] === undefined) {
                return;
            }
            const f = pending[source];
            delete pending[source];
            f(data["stdout"] ?? "", data["stderr"] ?? "", data["exit code"] ?? -1);
            tryIt("disconnect", () => ds.disconnectSource(source));
        });
        tryIt("connect " + counter, () => ds.connectSource(src));
    }

    function xhrWrite(url, body, cb) {
        const x = new XMLHttpRequest();
        x.onreadystatechange = function() {
            if (x.readyState === XMLHttpRequest.DONE) {
                cb(x.status, "err=" + x.errorString);
            }
        };
        try {
            x.open("PUT", url, true);
            x.send(body);
        } catch (e) {
            cb(-1, "throw: " + e);
        }
    }

    function xhrRead(url, cb) {
        const x = new XMLHttpRequest();
        x.onreadystatechange = function() {
            if (x.readyState === XMLHttpRequest.DONE) {
                cb(x.status, x.responseText, "err=" + x.errorString);
            }
        };
        try {
            x.open("GET", url, false);
            x.send();
            cb(x.status, x.responseText, "sync err=" + x.errorString);
        } catch (e) {
            cb(-1, "", "throw: " + e);
        }
    }

    Component.onCompleted: {
        const md = "# Notes\n\n- [ ] alpha\n- [x] done one\n\nemoji éü日本語\n";

        // 1. exec write via base64 (multi-line, unicode)
        const b64 = Qt.btoa ? Qt.btoa(md) : null;
        logIt("Qt.btoa available: " + (b64 !== null) + " sample=" + String(b64).substring(0, 40));
        runCmd("/usr/bin/sh -c 'printf %s " + b64 + " | /usr/bin/base64 -d > /tmp/neonprobe/md_note.md; echo EXIT=$?'",
            function(out, err, code) {
                logIt("exec write out=" + JSON.stringify(out) + " err=" + JSON.stringify(err) + " code=" + code);
            });

        // 2. XHR read of that file (needs QML_XHR_ALLOW_FILE_READ=1)
        Qt.callLater(function() {
            xhrRead("file:///tmp/neonprobe/md_note.md", function(status, text, err) {
                logIt("XHR READ status=" + status + " len=" + String(text).length + " body=" + JSON.stringify(String(text).substring(0, 60)) + " " + err);
            });
        });

        // 3. XHR write (needs QML_XHR_ALLOW_FILE_WRITE=1)
        Qt.callLater(function() {
            xhrWrite("file:///tmp/neonprobe/xhr_note.md", "XHR-WROTE-THIS\nsecond line é\n", function(status, extra) {
                logIt("XHR WRITE status=" + status + " " + extra);
            });
        });

        // 4. same command twice (idempotence of connectSource)
        Qt.callLater(function() {
            runCmd("/usr/bin/git --version", function(out, err, code) {
                logIt("git#1 out=" + JSON.stringify(out) + " code=" + code);
                Qt.callLater(function() {
                    runCmd("/usr/bin/git --version", function(o2, e2, c2) {
                        logIt("git#2 out=" + JSON.stringify(o2) + " err=" + JSON.stringify(e2) + " code=" + c2);
                    });
                });
            });
        });

        // 5. git init + add + commit in a scratch repo
        Qt.callLater(function() {
            const R = "/tmp/neonprobe/repo";
            runCmd("/usr/bin/sh -c 'rm -rf " + R + "; mkdir -p " + R + "; cd " + R + " && /usr/bin/git init -q -b main && /usr/bin/git add -A && /usr/bin/git -c user.email=a@b -c user.name=bot commit -q -m init && /usr/bin/git log --oneline && echo OK'",
                function(out, err, code) {
                    logIt("git repo test out=" + JSON.stringify(out) + " err=" + JSON.stringify(err) + " code=" + code);
                });
        });

        // 6. does the engine need absolute paths / does it use PATH?
        Qt.callLater(function() {
            runCmd("echo path-test", function(out, err, code) {
                logIt("bare echo out=" + JSON.stringify(out) + " code=" + code);
            });
        });
    }
}
