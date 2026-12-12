// Text file access for the widget.
//
// Reading uses XMLHttpRequest over file:// which works because plasmashell runs
// with QML_XHR_ALLOW_FILE_READ=1; when that is not the case (or the file does
// not exist) it falls back to the "executable" data engine. Writing always goes
// through the data engine: XHR PUT would need QML_XHR_ALLOW_FILE_WRITE=1, which
// this widget deliberately does not depend on. The text travels base64 encoded,
// so no quoting or escaping problem can corrupt it.
import QtQuick

QtObject {
    id: store

    property Exec exec

    signal fileRead(string path, bool ok, string text)
    signal fileWritten(string path, bool ok, string error)
    signal dirState(string path, bool isDir, bool exists)

    property var handlers: ({})

    // path -> { mode: "xhr"|"exec", at: epochMs }. The guard timer rescues reads
    // whose XHR never reports anything, which is what happens when plasmashell
    // lacks QML_XHR_ALLOW_FILE_READ: the request stays silent forever.
    property var reading: ({})
    property int readingCount: 0

    property Timer readGuard: Timer {
        interval: 400
        repeat: true
        onTriggered: {
            const now = Date.now();
            // the data engine can answer connectSource synchronously, which
            // deletes the entry being visited; iterate a snapshot and skip
            // whatever vanished in the meantime
            const keys = Object.keys(store.reading === undefined ? ({}) : store.reading);
            for (let i = 0; i < keys.length; ++i) {
                const p = keys[i];
                const r = store.reading[p];
                if (r === undefined) {
                    continue;
                }
                if (r.mode === "xhr" && now - r.at >= 350) {
                    store.toExec(p);
                }
            }
        }
    }

    // mark a pending read as being served by the data engine
    function toExec(path) {
        const r = store.reading[path];
        if (r !== undefined) {
            r.mode = "exec";
            r.at = Date.now();
        }
        store.readViaExec(path);
    }

    function finishRead(path, ok, text) {
        if (store.reading[path] === undefined) {
            return;
        }
        delete store.reading[path];
        --store.readingCount;
        if (store.readingCount <= 0 && store.readGuard.running) {
            store.readGuard.stop();
        }
        store.fileRead(path, ok, text);
    }

    // ---------------------------------------------------------------- helpers
    function urlFor(path) {
        const parts = String(path).split("/");
        let out = "";
        for (let i = 0; i < parts.length; ++i) {
            if (parts[i].length > 0) {
                out += "/" + encodeURIComponent(parts[i]);
            }
        }
        return "file://" + out;
    }

    // single-quote for the shell the data engine runs
    function shq(value) {
        return "'" + String(value).replace(/'/g, "'\\''") + "'";
    }

    function dispatch(cmd, handler) {
        if (!exec) {
            handler("", "no exec engine", -1);
            return "";
        }
        const source = exec.run(cmd);
        store.handlers[source] = handler;
        return source;
    }

    property Connections sink: Connections {
        target: store.exec
        function onFinished(source, stdout, stderr, rc) {
            const handler = store.handlers[source];
            if (handler !== undefined) {
                delete store.handlers[source];
                handler(stdout, stderr, rc);
            }
        }
    }

    // ------------------------------------------------------------------ read
    function read(path) {
        const existing = store.reading[path];
        if (existing === undefined) {
            store.reading[path] = { mode: "xhr", at: Date.now() };
            ++store.readingCount;
        } else {
            existing.mode = "xhr";
            existing.at = Date.now();
        }
        if (!store.readGuard.running) {
            store.readGuard.start();
        }
        try {
            const xhr = new XMLHttpRequest();
            xhr.open("GET", urlFor(path), true);
            xhr.onreadystatechange = function() {
                if (xhr.readyState !== 4) {
                    return;
                }
                if (xhr.status === 200) {
                    finishRead(path, true, xhr.responseText);
                } else {
                    // status 0: reads disabled, or the file is gone - let the
                    // data engine tell us which one it was
                    store.toExec(path);
                }
            };
            xhr.onerror = function() {
                store.toExec(path);
            };
            xhr.send();
        } catch (e) {
            store.toExec(path);
        }
    }

    function readViaExec(path) {
        dispatch("/usr/bin/base64 < " + shq(path), function(stdout, stderr, rc) {
            if (rc !== 0) {
                finishRead(path, false, "");
                return;
            }
            const clean = stdout.replace(/\s+/g, "");
            finishRead(path, true, Qt.atob(clean));
        });
    }

    // ----------------------------------------------------------------- write
    function write(path, text) {
        const b64 = Qt.btoa(text);
        dispatch("printf %s " + b64 + " | /usr/bin/base64 -d > " + shq(path),
            function(stdout, stderr, rc) {
                store.fileWritten(path, rc === 0, rc === 0 ? "" : (stderr || "write failed"));
            });
    }

    // ------------------------------------------------------------- filesystem
    function stat(path) {
        dispatch("/usr/bin/test -d " + shq(path) + " && echo DIR"
                 + " || { /usr/bin/test -e " + shq(path) + " && echo FILE; } || echo NONE",
            function(stdout) {
                const s = stdout.trim();
                store.dirState(path, s === "DIR", s !== "NONE");
            });
    }

    function mkpath(dir) {
        return dispatch("/bin/mkdir -p " + shq(dir), function(stdout, stderr, rc) {
            store.dirState(dir, rc === 0, rc === 0);
        });
    }
}
