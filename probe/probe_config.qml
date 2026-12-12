// Loads the appearance page offscreen to catch runtime errors in the theme
// rows and the preview mock-up, then pokes themes through the dropdown.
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
        console.log("CFG " + m);
    }

    // a user theme of our own, so the dropdown has both kinds to offer
    function seed() {
        if (page.themes.dir.length === 0) {
            log("FAIL theme folder not resolved");
            Qt.quit();
            return;
        }
        page.themes.saveAs("Mine", {
            textColor: "#FF00AA", accentColor: "#00FFFF", bgColor: "#101014",
            bgOpacity: 0.9, zenOpacity: 0.2, glow: true, textGlow: 80,
            scanlines: false, frameRadius: 4, borderWidth: 2
        }, function(okFlag, msg) {
            host.log("seed=" + okFlag + " " + msg);
        });
    }

    function poke() {
        log("dir=" + page.themes.dir + " options=" + page.themeOptions.length
            + " names=" + JSON.stringify(page.themes.names));
        if (page.themeOptions.length !== 8) {
            log("FAIL expected 7 builtins + Mine");
            Qt.quit();
            return;
        }
        const idx = page.themeIndex("Mine");
        log("mineIndex=" + idx + " builtinFlag=" + page.themeOptions[idx].builtin);
        log("freeName Post-it -> " + page.themes.freeName("Post-it"));
        log("freeName Mine -> " + page.themes.freeName("Mine (copy)"));
        page.pickTheme("Post-it");
        const t = page.screenTheme();
        log("postit text=" + t.textColor + " bg=" + t.bgColor + " op=" + t.bgOpacity
            + " glow=" + t.glow + " radius=" + t.frameRadius + " border=" + t.borderWidth);
        page.pickTheme("Amber CRT");
        const u = page.screenTheme();
        log("amber text=" + u.textColor + " bloom=" + u.textGlow + " scan=" + u.scanlines);
        page.pickTheme("Mine");
        const v = page.screenTheme();
        log("mine text=" + v.textColor + " accent=" + v.accentColor + " bloom=" + v.textGlow
            + " applied=" + page.selectedTheme());
        page.themeMsg = "Saved \"Mine\"";
        log("CFG_OK");
    }

    // the Save button on a built-in: "Post-it" -> "Post-it (copy)"
    function saveCopy() {
        page.pickTheme("Post-it");
        page.doSave();
    }

    // Rename on the copy (the custom path), plus the url helper
    function renameFlow() {
        log("after save names=" + JSON.stringify(page.themes.names)
            + " msg=" + page.themeMsg);
        const idx = page.themeIndex("Post-it (copy)");
        log("copyIndex=" + idx + " builtin=" + page.themeOptions[idx].builtin);
        page.pickTheme("Post-it (copy)");
        page.beginRename();
        log("renameOpen=" + page.renameOpen);
        page.commitRename();
        log("pathOf=" + page.pathOf("file:///tmp/nhome/neon%20a.yaml"));
    }

    function finish() {
        log("after rename names=" + JSON.stringify(page.themes.names)
            + " msg=" + page.themeMsg);
        page.themes.exportTo(page.pathOf("file:///tmp/nhome/exp.yaml"),
            "Post-it (copy)", function(okFlag, msg) {
                host.log("export=" + okFlag + " " + msg);
                host.log("FLOW_OK");
                Qt.quit();
            });
    }

    Timer {
        interval: 1200
        running: true
        onTriggered: host.seed()
    }

    Timer {
        interval: 2400
        running: true
        onTriggered: host.poke()
    }

    Timer {
        interval: 3200
        running: true
        onTriggered: host.saveCopy()
    }

    Timer {
        interval: 3900
        running: true
        onTriggered: host.renameFlow()
    }

    Timer {
        interval: 4500
        running: true
        onTriggered: host.finish()
    }

    Timer {
        interval: 4900
        running: true
        onTriggered: {
            host.log("TIMEOUT options=" + page.themeOptions.length);
            Qt.quit();
        }
    }
}
