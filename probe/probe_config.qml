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
        log("path=" + page.exportPathFor("Mine"));
        log("CFG_OK");
        Qt.quit();
    }

    Timer {
        interval: 1600
        running: true
        onTriggered: host.poke()
    }

    Timer {
        interval: 3200
        running: true
        onTriggered: {
            host.log("TIMEOUT options=" + page.themeOptions.length);
            Qt.quit();
        }
    }
}
