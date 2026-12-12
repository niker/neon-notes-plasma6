// End-to-end check of ThemeStore: folder resolution, save, built-in name
// protection, listing, rename, export, import and remove - all through the
// real Exec/FileStore stack. Run with HOME pointed at a scratch folder:
//   env HOME=/tmp/neonthome QT_QPA_PLATFORM=offscreen python3 probe/run.py probe/probe_themestore.qml
import QtQuick
import "../src/contents/ui"

Item {
    id: root

    property ThemeStore ts: ThemeStore {}

    property bool first: true
    property var logLines: []

    function log(m) {
        console.log("TS " + m);
    }

    function fail(m) {
        log("FAIL " + m);
        Qt.quit();
    }

    function done() {
        log("THEMESTORE_OK");
        Qt.quit();
    }

    function cb(tag) {
        return function(okFlag, msg) {
            log(tag + " ok=" + okFlag + " msg=" + msg);
            root.step(tag, okFlag);
        };
    }

    function step(tag, okFlag) {
        if (tag === "save1") {
            if (!ts.has("Probe One")) {
                fail("Probe One missing after save");
            }
            ts.saveAs("Bare", { textColor: "#112233" }, cb("saveBuiltin"));
            return;
        }
        if (tag === "saveBuiltin") {
            if (okFlag) {
                fail("built-in name was accepted");
            }
            ts.saveAs("Probe Two", { accentColor: "#FFAA00", textGlow: 7 }, cb("save2"));
            return;
        }
        if (tag === "save2") {
            const t = ts.themeFor("Probe Two");
            if (t.accentColor !== "#FFAA00" || t.textGlow !== 7 || t.textColor !== "#8FF7D4") {
                fail("themeFor wrong " + JSON.stringify(t));
            }
            ts.rename("Probe Two", "Probe Three", cb("rename"));
            return;
        }
        if (tag === "rename") {
            if (ts.has("Probe Two")) {
                fail("old name still present after rename");
            }
            ts.exportTo("/tmp/neonthome/out.yaml", "Post-it", cb("export"));
            return;
        }
        if (tag === "export") {
            ts.importFrom("/tmp/neonthome/out.yaml", cb("importBuiltin"));
            return;
        }
        if (tag === "importBuiltin") {
            if (okFlag) {
                fail("import kept a built-in name");
            }
            ts.exportTo("/tmp/neonthome/out2.yaml", "Probe One", cb("export2"));
            return;
        }
        if (tag === "export2") {
            ts.importFrom("/tmp/neonthome/out2.yaml", cb("importDup"));
            return;
        }
        if (tag === "importDup") {
            if (!okFlag) {
                fail("re-import of a user theme failed");
            }
            ts.remove("Probe One", cb("remove"));
            return;
        }
        if (tag === "remove") {
            if (ts.has("Probe One")) {
                fail("Probe One still listed after remove");
            }
            if (!ts.has("Probe Three")) {
                fail("Probe Three lost");
            }
            ts.remove("Bare", cb("removeBuiltin"));
            return;
        }
        if (tag === "removeBuiltin") {
            if (okFlag) {
                fail("remove accepted a built-in name");
            }
            ts.saveAs("Bad Name/", {}, cb("saveBad"));
            return;
        }
        if (tag === "saveBad") {
            if (okFlag) {
                fail("bad name accepted");
            }
            log("names=" + JSON.stringify(ts.names));
            log("options=" + ts.options().length + " builtinFirst=" + ts.options()[0].builtin);
            log("problemsProbeThree=" + (ts.problems["Probe Three"] === undefined ? "none" : ts.problems["Probe Three"]));
            ts.store.dispatch("/bin/ls -1 " + ts.store.shq(ts.dir), function(stdout, stderr, rc) {
                log("files=" + stdout.replace(/\n/g, ","));
                root.done();
            });
            return;
        }
        fail("unexpected step " + tag);
    }

    Connections {
        target: root.ts
        function onChanged() {
            if (!root.first) {
                return;
            }
            root.first = false;
            log("dir=" + ts.dir + " names=" + JSON.stringify(ts.names));
            if (ts.dir.length === 0) {
                fail("dir not resolved");
            }
            ts.saveAs("Probe One", { bgColor: "#101018", bgOpacity: 0.5 }, cb("save1"));
        }
    }

    Timer {
        interval: 4200
        onTriggered: {
            root.log("TIMEOUT");
            Qt.quit();
        }
    }
}
