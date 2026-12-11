import QtQuick
import QtQuick.Window
import "../src/contents/ui" as N

Window {
    width: 420
    height: 120
    visible: true

    N.TabBar {
        id: bar
        width: 420
        height: 30
        paths: ["/tmp/x/todo.md", "/tmp/x/other.md"]
        labels: ({})
        activeSlot: 1
    }

    function dump() {
        console.log("QTALPHA:", JSON.stringify(Qt.alpha("#39E6C8", 0.16)),
            "typeof", typeof Qt.alpha("#39E6C8", 0.16));
        console.log("BAR size", bar.width, bar.height,
            "implicit", bar.implicitWidth, bar.implicitHeight, "spacing", bar.spacing);
        const kids = bar.children;
        console.log("visual children:", kids.length);
        for (let i = 0; i < kids.length; ++i) {
            const c = kids[i];
            if (!c) {
                console.log(" child", i, "NULL");
                continue;
            }
            let extra = "";
            if (c.label !== undefined) {
                extra += " label=" + JSON.stringify(c.label) + " active=" + c.active;
            }
            if (c.text !== undefined) {
                extra += " text=" + JSON.stringify(c.text) + " color=" + c.color;
            }
            console.log(" child", i, c.toString(),
                "x/y", c.x, c.y, "w/h", c.width, c.height,
                "visible", c.visible, "color", c.color !== undefined ? String(c.color) : "-",
                extra);
            if (c.children) {
                for (let j = 0; j < c.children.length; ++j) {
                    const g = c.children[j];
                    if (!g) {
                        continue;
                    }
                    console.log("    sub", j, g.toString(), "w/h", g.width, g.height,
                        g.text !== undefined ? ("text=" + JSON.stringify(g.text) + " color=" + g.color) : "",
                        g.label !== undefined ? ("label=" + JSON.stringify(g.label)) : "");
                }
            }
        }
        Qt.quit();
    }

    Component.onCompleted: Qt.callLater(dump)
}
