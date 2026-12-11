import QtQuick

import "../src/contents/ui" as N
import "../src/contents/code/neonmd.js" as MD

Window {
    width: 360
    height: 240
    visible: true

    N.Exec { id: ex }
    N.FileStore { id: st; exec: ex }

    N.NoteView {
        id: nv
        anchors.fill: parent
        store: st
        path: "/tmp/neonb/todo.md"
    }

    function show(label, value) {
        console.log("T " + label + " => " + JSON.stringify(value));
    }

    Component.onCompleted: {
        show("continuation '- [x] done'", nv.continuation("- [x] done"));
        show("continuation '- [ ]'", nv.continuation("- [ ]"));
        show("continuation '  - '", nv.continuation("  - "));
        show("continuation '3. item'", nv.continuation("3. item"));
        show("continuation '* item'", nv.continuation("* item"));
        show("continuation 'plain'", nv.continuation("plain"));
        show("lineBounds", nv.lineBounds("ab\ncd\nef", 6));
        show("splitDoc with label", nv.splitDoc("> Work\n\n- [ ] a\n- [x] b\n"));
        show("splitDoc without label", nv.splitDoc("- [ ] a\n"));
        show("joinDoc", nv.joinDoc("> Work", "- [ ] a"));
        show("setTodo 1 -> done", MD.setTodo("- [ ] a\n- [ ] b\n", 1, true));
        show("setTodo idempotent", MD.setTodo(MD.setTodo("- [ ] a\n", 0, true), 0, true));
        show("html todo href", MD.toHtml("- [ ] a", {}).indexOf("todo-set:0:1") >= 0);

        Qt.callLater(function() {
            show("head", nv.head);
            show("heading", nv.heading);
            show("body (no '> todo' line)", nv.text);
            nv.setHeading("Renamed");
            Qt.callLater(function() {
                show("after setHeading head", nv.head);
                show("after setHeading heading", nv.heading);
                show("after setHeading body", nv.text);
                Qt.quit();
            });
        });
    }
}
