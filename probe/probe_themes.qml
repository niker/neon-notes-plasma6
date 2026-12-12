import QtQuick
import "../src/contents/code/themes.js" as T

Item {
    Component.onCompleted: {
        var fail = 0;
        function ck(cond, label) {
            if (!cond) { fail++; console.log("FAIL " + label); }
        }

        ck(T.builtinNames().length === 7, "seven builtins");
        ck(T.isBuiltinName("Post-it"), "postit is builtin");
        ck(!T.isBuiltinName("My Thing"), "user name not builtin");

        // round trip of every builtin through yaml
        var list = T.builtinList();
        for (var i = 0; i < list.length; ++i) {
            var text = T.serializeYaml(list[i].name, list[i].theme);
            var back = T.parseYaml(text);
            ck(back.problems.length === 0, list[i].name + " roundtrip clean");
            ck(back.name === list[i].name, list[i].name + " name kept");
            for (var k = 0; k < T.THEME_KEYS.length; ++k) {
                var key = T.THEME_KEYS[k];
                ck(String(back.theme[key]) === String(list[i].theme[key]),
                   list[i].name + "/" + key + " value kept (" + back.theme[key] + ")");
            }
        }

        // coercion and reporting
        var a = T.parseYaml("bgOpacity: 3\ntextGlow: 47\nframeRadius: 99\ntextColor: abc\nbogusKey: 1\n");
        ck(a.theme.bgOpacity === 1, "opacity clamped to 1");
        ck(a.theme.textGlow === 47, "int rounded");
        ck(a.theme.frameRadius === 24, "radius clamped");
        ck(a.theme.textColor === "#AABBCC", "bare hex accepted as short form");
        ck(a.problems.length === 3, "three problems, got " + a.problems.length);

        var bad = T.parseYaml("textColor: notacolor\naccentColor: #12\n");
        ck(bad.theme.textColor === "#8FF7D4", "garbage colour falls back");
        ck(bad.theme.accentColor === "#39E6C8", "wrong length hex falls back");
        ck(bad.problems.length === 2, "two colour problems, got " + bad.problems.length);

        var b = T.parseYaml("# comment\nname: 'My Note'\naccentColor: #0af\nglow: no\n");
        ck(b.name === "My Note", "quoted name");
        ck(b.theme.accentColor === "#00AAFF", "short hex expanded");
        ck(b.theme.glow === false, "no -> false");
        ck(b.problems.length === 0, "clean parse, got " + b.problems.length);

        var c = T.parseYaml("garbage line\nscanlines: yes\n");
        ck(c.problems.length === 1, "garbage reported");
        ck(c.theme.scanlines === true, "yes -> true");

        var d = T.complete({ accentColor: "#FF0000" });
        ck(d.accentColor === "#FF0000" && d.bgColor === "#060A0F", "complete merges");

        console.log(fail === 0 ? "THEMES_OK" : "THEMES_FAIL " + fail);
        Qt.quit();
    }
}
