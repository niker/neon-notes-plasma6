// Checks the markdown converter: html output, todo toggling, tab labels, and
// that the produced html loads into a Text item without rich-text errors.
import QtQuick
import "../src/contents/code/neonmd.js" as MD

Item {
    id: root

    readonly property string sample: [
        "> Work board",
        "",
        "# Today",
        "- [x] ship **step 3** renderer",
        "- [ ] add `tabs` to the panel",
        "  - [ ] nested todo",
        "1. numbered thing",
        "*italic* and _under_ and ~~gone~~ [link](https://kde.org)",
        "",
        "> quoted note",
        "---",
        "```",
        "git commit -m 'raw <html> & stuff'",
        "```",
        "done"
    ].join("\n")

    function log(m) {
        console.log("MD " + m);
    }

    Text {
        id: probeText
        width: 400
        textFormat: Text.RichText
        onLinkActivated: function(link) {
            root.log("link " + link);
        }
    }

    Component.onCompleted: {
        const html = MD.toHtml(root.sample, { accent: "#39E6C8", dim: "#5f8a7c", codeBg: "#0d1620" });
        log("todos=" + MD.todoCount(root.sample));
        log("label=" + JSON.stringify(MD.headingLabel(root.sample)));
        log("html=" + html);
        probeText.text = html;
        log("rendered height=" + probeText.paintedHeight + " width=" + probeText.paintedWidth);

        let t = MD.toggleTodo(root.sample, 0);
        log("t0: " + JSON.stringify(t.split("\n")[3]));
        t = MD.toggleTodo(t, 0);
        log("t0 back: " + JSON.stringify(t.split("\n")[3]));
        log("t2: " + JSON.stringify(MD.toggleTodo(root.sample, 2).split("\n")[5]));
        log("rename: " + JSON.stringify(MD.setHeadingLabel(root.sample, "Renamed").split("\n")[0]));
        log("rename twice: " + JSON.stringify(MD.setHeadingLabel(MD.setHeadingLabel(root.sample, "A"), "B").split("\n").slice(0, 3)));
        log("no label: " + JSON.stringify(MD.headingLabel("# plain\nbody")));
        log("strip label: " + JSON.stringify(MD.setHeadingLabel(root.sample, "").split("\n")[0]));

        const t2 = Qt.createQmlObject("import QtQuick; import org.kde.plasma.components as P3; P3.TextArea {}", root);
        log("textarea created=" + (t2 !== null));
        Qt.quit();
    }
}
