// Offscreen geometry dump of the appearance page, to find why the preview box
// renders empty. Prints the item tree under the page with sizes and visibility.
import QtQuick
import "../src/contents/ui"

Item {
    id: host
    width: 560
    height: 1100

    ConfigAppearance {
        id: page
        anchors.fill: parent
    }

    function log(m) {
        console.log("PV " + m);
    }

    function cls(o) {
        return String(o).split("(")[0];
    }

    function walk(it, depth, path) {
        if (depth > 5) {
            return;
        }
        const kids = it.children === undefined ? [] : it.children;
        for (let i = 0; i < kids.length; ++i) {
            const k = kids[i];
            const tag = path + "/" + i;
            let extra = "";
            if (k.text !== undefined) {
                extra = " text=" + JSON.stringify(String(k.text).slice(0, 18));
            }
            if (cls(k) === "Flickable") {
                extra += " ch=" + k.contentHeight + " cy=" + k.contentY;
            }
            log(depth + " " + cls(k) + " " + tag + " w=" + Math.round(k.width)
                + " h=" + Math.round(k.height) + " vis=" + k.visible
                + " op=" + k.opacity + " z=" + k.z + extra);
            walk(k, depth + 1, tag);
        }
    }

    // the preview box is the Rectangle that owns a Flickable child
    function findBox(it, depth) {
        const kids = it.children === undefined ? [] : it.children;
        for (let i = 0; i < kids.length; ++i) {
            const k = kids[i];
            const sub = k.children === undefined ? [] : k.children;
            let hasFlick = false;
            for (let j = 0; j < sub.length; ++j) {
                if (cls(sub[j]).indexOf("Flickable") >= 0) {
                    hasFlick = true;
                }
            }
            if (cls(k).indexOf("Rectangle") >= 0 && hasFlick) {
                return k;
            }
            const inner = findBox(k, depth + 1);
            if (inner !== null) {
                return inner;
            }
        }
        return null;
    }

    function lay(o) {
        try {
            const l = o.Layout;
            if (l === undefined) {
                return " noLayout";
            }
            return " ph=" + Math.round(l.preferredHeight) + " minH=" + Math.round(l.minimumHeight)
                + " maxH=" + Math.round(l.maximumHeight) + " fillW=" + l.fillWidth
                + " fillH=" + l.fillHeight;
        } catch (e) {
            return " layErr";
        }
    }

    function chain(it) {
        let s = "";
        let cur = it;
        let n = 0;
        while (cur !== null && n < 7) {
            let imp = 0;
            try {
                imp = Math.round(cur.implicitHeight);
            } catch (e) {
                imp = -1;
            }
            s += "\n   <- " + cls(cur) + " h=" + Math.round(cur.height) + " impH=" + imp + lay(cur);
            cur = cur.parent;
            ++n;
        }
        return s;
    }

    function findAll(it, out) {
        const kids = it.children === undefined ? [] : it.children;
        for (let i = 0; i < kids.length; ++i) {
            const k = kids[i];
            const sub = k.children === undefined ? [] : k.children;
            let hasFlick = false;
            for (let j = 0; j < sub.length; ++j) {
                if (cls(sub[j]).indexOf("Flickable") >= 0) {
                    hasFlick = true;
                }
            }
            if (cls(k).indexOf("Rectangle") >= 0 && hasFlick) {
                out.push(k);
            }
            findAll(k, out);
        }
        return out;
    }

    function run() {
        const all = findAll(host, []);
        log("boxes=" + all.length);
        for (let n = 0; n < all.length; ++n) {
            const box = all[n];
            let flick = null;
            const sub = box.children;
            for (let j = 0; j < sub.length; ++j) {
                if (cls(sub[j]).indexOf("Flickable") >= 0) {
                    flick = sub[j];
                }
            }
            log("box[" + n + "] w=" + Math.round(box.width) + " h=" + Math.round(box.height)
                + " impH=" + Math.round(box.implicitHeight) + lay(box)
                + " vis=" + box.visible + " clip=" + box.clip
                + " color=" + box.color + " flickH=" + Math.round(flick.height)
                + " contentH=" + Math.round(flick.contentHeight));
            log("chain[" + n + "]" + chain(box));
        }
        Qt.quit();
    }

    Component.onCompleted: Qt.callLater(run)
}
