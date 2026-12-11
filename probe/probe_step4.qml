// Runtime smoke test for the pieces step 4 wires together: markdown heading
// labels, the note view round trip (read -> toggle todo -> write) and the git
// adoption chain through the executable data engine.
import QtQuick

import "../src/contents/ui"
import "../src/contents/code/neonmd.js" as MD

Item {
    id: p

    property string dir: "/tmp/neonstep4"
    property string file: "/tmp/neonstep4/todo.md"

    property Exec exec: Exec {}
    property FileStore store: FileStore { exec: p.exec }
    property GitCtl git: GitCtl { store: p.store }

    function log(msg) {
        console.log("[step4] " + msg);
    }

    Connections {
        target: p.store
        function onFileRead(path, ok, text) {
            if (path !== p.file) {
                return;
            }
            p.log("READ " + path + " ok=" + ok + " len=" + text.length
                + " heading=" + JSON.stringify(MD.headingLabel(text)));
            if (!view.seen) {
                view.seen = true;
                view.text0 = text;
                p.git.adopt(p.dir, p.file, false, function(gok, msg) {
                    p.log("ADOPT ok=" + gok + " msg=" + JSON.stringify(msg));
                    p.store.dispatch("/usr/bin/git -C " + p.store.shq(p.dir)
                        + " log --oneline 2>&1", function(out, err, rc) {
                        p.log("GITLOG rc=" + rc + " out=" + JSON.stringify(out.trim()));
                        Qt.quit();
                    });
                });
            }
        }
        function onFileWritten(path, ok, error) {
            p.log("WRITE " + path + " ok=" + ok + " err=" + JSON.stringify(error));
        }
    }

    NoteView {
        id: view
        width: 400
        height: 300
        anchors.centerIn: parent
        property bool seen: false
        property string text0: ""
        store: p.store
        path: p.file
    }

    TabBar {
        id: bar
        anchors.top: parent.top
        paths: [p.file]
        labels: ({})
        activeSlot: 1
        showZen: true
    }

    Component.onCompleted: {
        console.log("[step4] headingLabel('> Work\\n\\nx')=" + JSON.stringify(MD.headingLabel("> Work\n\nx")));
        console.log("[step4] setHeadingLabel('a\\nb','Tab 2')="
            + JSON.stringify(MD.setHeadingLabel("a\nb", "Tab 2")));
        console.log("[step4] bar.labelFor(file)=" + JSON.stringify(bar.labelFor(p.file)));
        p.store.dispatch("/bin/mkdir -p " + p.dir + " && printf '> Work\\n\\n- [ ] alpha\\n- [x] beta\\n' > "
            + p.store.shq(p.file) + " ; /usr/bin/rm -rf " + p.dir + "/.git", function(out, err, rc) {
            p.log("setup rc=" + rc + " out=" + JSON.stringify(out));
            view.reload();
        });
    }
}
