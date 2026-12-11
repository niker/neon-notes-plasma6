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
            tryIt("dc", () => ds.disconnectSource(source));
        });
        tryIt("cc", () => ds.connectSource(src));
    }

    function xhrRead(url, cb) {
        const x = new XMLHttpRequest();
        x.onreadystatechange = function() {
            if (x.readyState === XMLHttpRequest.DONE) {
                cb(x.status, x.responseText, x.errorString);
            }
        };
        try {
            x.open("GET", url, true);
            x.send();
        } catch (e) {
            cb(-1, "", "throw: " + e);
        }
    }

    function urlFor(p) {
        return "file:///" + p.split("/").map(encodeURIComponent).join("/");
    }

    Component.onCompleted: {
        // 1. read an existing file
        xhrRead(urlFor("/tmp/neonprobe/md_note.md"), function(status, text, err) {
            logIt("READ existing status=" + status + " len=" + String(text).length + " body=" + JSON.stringify(String(text)));
        });

        // 2. create a file with spaces+unicode through exec, then read it back
        const weird = "/tmp/neonprobe/dir with space/note é 日本 #1.md";
        const b64 = Qt.btoa("# Weird path\n\n- [x] ünïcode ok\n");
        runCmd("/usr/bin/sh -c 'mkdir -p \"/tmp/neonprobe/dir with space\"; printf %s " + b64 + " | /usr/bin/base64 -d > \"" + weird + "\"; echo RC=$?'",
            function(out, err, code) {
                logIt("CREATE weird out=" + JSON.stringify(out) + " code=" + code);
                Qt.callLater(function() {
                    xhrRead(urlFor(weird), function(status, text, e2) {
                        logIt("READ weird status=" + status + " len=" + String(text).length + " body=" + JSON.stringify(String(text)) + " err=" + e2);
                    });
                    xhrRead(urlFor("/tmp/neonprobe/does-not-exist.md"), function(status, text, e3) {
                        logIt("READ missing status=" + status + " len=" + String(text).length + " err=" + e3);
                    });
                });
            });

        // 3. read via exec base64 fallback
        runCmd("/usr/bin/base64 /tmp/neonprobe/md_note.md", function(out, err, code) {
            let decoded = null;
            tryIt("dec", () => {
                decoded = Qt.atob(out.trim());
            });
            logIt("EXEC READ code=" + code + " b64len=" + out.length + " decoded=" + JSON.stringify(decoded));
        });

        // 4. full git flow with a real file
        const R = "/tmp/neonprobe/repo2";
        runCmd("/usr/bin/sh -c 'rm -rf " + R + "; mkdir -p " + R + "; printf %s " + b64 + " > " + R + "/note.md; cd " + R + " && /usr/bin/git init -q -b main && /usr/bin/git -c user.email=neon@local -c user.name=neon-notes add note.md && /usr/bin/git -c user.email=neon@local -c user.name=neon-notes commit -q -m \"neon notes: initial\" && echo COMMITTED'",
            function(out, err, code) {
                logIt("GIT init out=" + JSON.stringify(out) + " err=" + JSON.stringify(err) + " code=" + code);
                Qt.callLater(function() {
                    runCmd("/usr/bin/sh -c 'cd " + R + " && /usr/bin/git log --oneline && /usr/bin/git status --porcelain && echo CLEAN'",
                        function(o2, e2, c2) {
                            logIt("GIT status out=" + JSON.stringify(o2) + " code=" + c2);
                        });
                    runCmd("/usr/bin/sh -c 'cd " + R + " && /usr/bin/git rev-parse --is-inside-work-tree && /usr/bin/git ls-files --error-unmatch note.md && echo TRACKED'",
                        function(o3, e3, c3) {
                            logIt("GIT tracked check out=" + JSON.stringify(o3) + " code=" + c3);
                        });
                });
            });

        // 5. multi-line stdout with unicode round trip
        runCmd("/usr/bin/sh -c 'printf \"héllo\\nsecond\\n\"'", function(out, err, code) {
            logIt("MULTILINE out=" + JSON.stringify(out) + " code=" + code);
        });

        // 6. is git identity configured for niker? (probe as current user)
        runCmd("/usr/bin/sh -c '/usr/bin/git config --global user.name; /usr/bin/git config --global user.email; echo RC=$?'",
            function(out, err, code) {
                logIt("GIT identity raw=" + JSON.stringify(out) + " code=" + code);
            });
    }
}
