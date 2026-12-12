// User themes for Neon Notes.
//
// A theme is a small YAML file holding the ten look keys listed in
// code/themes.js; font, size and bold deliberately stay outside of it. The
// built-in themes live in that script, the user's live in
// ~/.config/neon-notes/themes/*.yaml and may never reuse a built-in name, so
// the shipped set can always be restored.
//
// QML has no file API here: every read, write and listing goes through
// FileStore/Exec, which drive the Plasma "executable" data engine as the
// session user. The whole folder is read with one shell command, and each
// operation reports back through a cb(ok, message) callback.
import QtQuick

import "../code/themes.js" as TH

QtObject {
    id: themeStore

    property Exec exec: Exec {}
    property FileStore store: FileStore { exec: themeStore.exec }

    // resolved from $HOME the first time the page opens; empty until known
    property string dir: ""

    // user theme names, sorted; name -> partial theme as parsed from disk
    property var names: []
    property var themes: ({})

    // name -> human readable parse complaints, shown in the config page
    property var problems: ({})

    // listings are answered out of order by the data engine; only the newest
    // answer may replace the local state
    property int listSeq: 0

    // path -> callback awaiting that file (reads go through FileStore.read)
    property var readCb: ({})

    // fires whenever names/themes changed
    signal changed()

    readonly property var builtinNames: TH.builtinList()

    // ----------------------------------------------------------------- paths
    function pathFor(name) {
        return themeStore.dir + "/" + name + ".yaml";
    }

    function ok(name) {
        const clean = String(name).trim().slice(0, 48);
        if (clean.length === 0) {
            return false;
        }
        if (clean.charAt(0) === ".") {
            return false;
        }
        return /^[A-Za-z0-9 .()_+-]+$/.test(clean);
    }

    function cleanName(name) {
        return String(name).trim().slice(0, 48);
    }

    // ------------------------------------------------------------------ load
    function resolve() {
        themeStore.store.dispatch("/bin/echo $HOME", function(stdout, stderr, rc) {
            if (rc !== 0 || stdout.trim().length === 0) {
                return;
            }
            const home = stdout.trim();
            themeStore.dir = home + "/.config/neon-notes/themes";
            // mkdir first and only then list: the data engine runs commands
            // concurrently, so a listing dispatched beside the mkdir can lose
            themeStore.store.dispatch("/bin/mkdir -p " + themeStore.store.shq(themeStore.dir),
                function(stdoutMk, stderrMk, rcMk) {
                    if (rcMk === 0) {
                        themeStore.reload();
                    }
                });
        });
    }

    // one command lists and dumps every theme file: name marker, then the
    // base64 body, so no quoting or encoding problem can corrupt the text
    function reload() {
        if (themeStore.dir.length === 0) {
            resolve();
            return;
        }
        const dir = themeStore.store.shq(themeStore.dir);
        const seq = ++themeStore.listSeq;
        themeStore.store.dispatch("cd " + dir + " 2>/dev/null || exit 0;"
            + " for f in *.yaml *.yml; do [ -f \"$f\" ] || continue;"
            + " printf '===NEON=== %s\\n' \"$f\"; /usr/bin/base64 < \"$f\"; done",
            function(stdout, stderr, rc) {
                if (seq !== themeStore.listSeq) {
                    return;
                }
                const names = [];
                const themes = {};
                const problems = {};
                let cur = null;
                let buf = [];

                function flush() {
                    if (cur === null) {
                        return;
                    }
                    const name = cur.replace(/\.(yaml|yml)$/, "");
                    if (!themeStore.ok(name)) {
                        cur = null;
                        buf = [];
                        return;
                    }
                    const parsed = TH.parseYaml(Qt.atob(buf.join("").replace(/\s+/g, "")));
                    themes[name] = parsed.theme;
                    if (parsed.problems.length > 0) {
                        problems[name] = parsed.problems.join("; ");
                    }
                    names.push(name);
                    cur = null;
                    buf = [];
                }

                const lines = String(stdout).split("\n");
                for (let i = 0; i < lines.length; ++i) {
                    const line = lines[i];
                    if (line.indexOf("===NEON=== ") === 0) {
                        flush();
                        cur = line.slice(11).trim();
                    } else if (cur !== null) {
                        buf.push(line);
                    }
                }
                flush();

                names.sort(function(a, b) { return a < b ? -1 : (a > b ? 1 : 0); });
                themeStore.names = names;
                themeStore.themes = themes;
                themeStore.problems = problems;
                themeStore.changed();
            });
    }

    // ----------------------------------------------------------------- query
    function isBuiltin(name) {
        return TH.isBuiltinName(cleanName(name));
    }

    function has(name) {
        return themeStore.themes[cleanName(name)] !== undefined;
    }

    // a name is spoken for when a user theme or a built-in already owns it
    function taken(name) {
        const n = cleanName(name);
        return themeStore.has(n) || themeStore.isBuiltin(n);
    }

    // the first free spelling of a name: "Amber CRT" is taken, so the copy
    // becomes "Amber CRT (copy)", then "(copy 2)", "(copy 3)" and so on.
    function freeName(base) {
        let b = cleanName(base);
        if (b.length === 0) {
            b = "Theme";
        }
        if (!themeStore.taken(b)) {
            return b;
        }
        const stem = b.replace(/ \(copy( \d+)?\)$/, "");
        let out = cleanName(stem + " (copy)");
        for (let i = 2; i < 40 && themeStore.taken(out); ++i) {
            out = cleanName(stem + " (copy " + i + ")");
        }
        return out;
    }

    // the local state is updated as soon as an operation succeeded, so the
    // dropdown reacts without waiting for the next listing to come back
    function localSet(name, theme) {
        const n = cleanName(name);
        const t = themeStore.themes;
        if (t[n] === undefined) {
            const list = themeStore.names.slice();
            list.push(n);
            list.sort(function(x, y) { return x < y ? -1 : (x > y ? 1 : 0); });
            themeStore.names = list;
        }
        t[n] = theme;
        themeStore.themes = t;
        themeStore.changed();
    }

    function localDrop(name) {
        const n = cleanName(name);
        const t = themeStore.themes;
        delete t[n];
        themeStore.themes = t;
        themeStore.names = themeStore.names.filter(function(x) { return x !== n; });
        themeStore.changed();
    }

    // the full look of a theme name, built-in or user, ready to apply
    function themeFor(name) {
        const n = cleanName(name);
        if (themeStore.themes[n] !== undefined) {
            return TH.complete(themeStore.themes[n]);
        }
        const b = TH.themeByName(n);
        return b === null ? TH.defaults() : b;
    }

    function labelFor(name) {
        return cleanName(name);
    }

    // options for the dropdown: built-ins first, then the user's own
    function options() {
        const out = [];
        const list = themeStore.builtinNames;
        for (let i = 0; i < list.length; ++i) {
            out.push({ name: list[i].name, builtin: true });
        }
        for (let i = 0; i < themeStore.names.length; ++i) {
            out.push({ name: themeStore.names[i], builtin: false });
        }
        return out;
    }

    // ------------------------------------------------------------------ save
    // the folder is created again with every write: saves must not depend on
    // the resolve() mkdir having landed first
    function writeFile(name, text, cb) {
        if (themeStore.dir.length === 0) {
            report(cb, false, "Theme folder is not resolved yet, try again.");
            return;
        }
        const dir = themeStore.store.shq(themeStore.dir);
        const p = themeStore.store.shq(themeStore.pathFor(name));
        themeStore.store.dispatch("/bin/mkdir -p " + dir + " && printf %s "
            + Qt.btoa(text) + " | /usr/bin/base64 -d > " + p,
            function(stdout, stderr, rc) {
                report(cb, rc === 0, rc === 0 ? "" : (stderr || "could not write " + name));
            });
    }

    // a built-in name is reserved: the shipped look can always be restored
    function saveAs(name, theme, cb) {
        const n = cleanName(name);
        if (!themeStore.ok(n)) {
            report(cb, false, "Use letters, digits, space, ( ) . _ + - (max 48).");
            return;
        }
        if (themeStore.isBuiltin(n)) {
            report(cb, false, "\"" + n + "\" is built in - pick another name.");
            return;
        }
        if (themeStore.dir.length === 0) {
            report(cb, false, "Theme folder is not resolved yet, try again.");
            return;
        }
        themeStore.writeFile(n, TH.serializeYaml(n, TH.complete(theme)), function(okWrite, msg) {
            if (!okWrite) {
                report(cb, false, msg);
                return;
            }
            themeStore.localSet(n, TH.complete(theme));
            themeStore.reload();
            report(cb, true, "Saved \"" + n + "\"");
        });
    }

    function rename(oldName, newName, cb) {
        const a = cleanName(oldName);
        const b = cleanName(newName);
        if (!themeStore.has(a)) {
            report(cb, false, "\"" + a + "\" is not a user theme.");
            return;
        }
        if (!themeStore.ok(b)) {
            report(cb, false, "Use letters, digits, space, ( ) . _ + - (max 48).");
            return;
        }
        if (themeStore.isBuiltin(b)) {
            report(cb, false, "\"" + b + "\" is built in - pick another name.");
            return;
        }
        if (b !== a && themeStore.has(b)) {
            report(cb, false, "\"" + b + "\" already exists.");
            return;
        }
        const text = TH.serializeYaml(b, themeStore.themes[a]);
        themeStore.writeFile(b, text, function(okWrite, msg) {
            if (!okWrite) {
                report(cb, false, msg);
                return;
            }
            if (b === a) {
                themeStore.localSet(b, themeStore.themes[a]);
                themeStore.reload();
                report(cb, true, "Updated \"" + b + "\"");
                return;
            }
            const moved = themeStore.themes[a];
            themeStore.removeFile(a, function() {
                themeStore.localSet(b, moved);
                themeStore.localDrop(a);
                themeStore.reload();
                report(cb, true, "Renamed to \"" + b + "\"");
            });
        });
    }

    function remove(name, cb) {
        const n = cleanName(name);
        if (!themeStore.has(n)) {
            report(cb, false, "\"" + n + "\" is not a user theme.");
            return;
        }
        themeStore.removeFile(n, function(okRemove, msg) {
            if (!okRemove) {
                report(cb, false, msg);
                return;
            }
            themeStore.localDrop(n);
            themeStore.reload();
            report(cb, true, "Removed \"" + n + "\"");
        });
    }

    function removeFile(name, cb) {
        themeStore.store.dispatch("/bin/rm -f " + themeStore.store.shq(themeStore.pathFor(name)),
            function(stdout, stderr, rc) {
                report(cb, rc === 0, rc === 0 ? "" : (stderr || "remove failed"));
            });
    }

    // ---------------------------------------------------------------- transfer
    function exportTo(path, name, cb) {
        const n = cleanName(name);
        const p = String(path).trim();
        if (p.length === 0) {
            report(cb, false, "Enter a file path to write.");
            return;
        }
        const text = TH.serializeYaml(n, themeStore.themeFor(n));
        const b64 = Qt.btoa(text);
        themeStore.store.dispatch("printf %s " + b64
            + " | /usr/bin/base64 -d > " + themeStore.store.shq(p),
            function(stdout, stderr, rc) {
                if (rc !== 0) {
                    report(cb, false, stderr || "could not write " + p);
                    return;
                }
                report(cb, true, "Wrote " + p);
            });
    }

    function importFrom(path, cb) {
        const p = String(path).trim();
        if (p.length === 0) {
            report(cb, false, "Enter the .yaml file to import.");
            return;
        }
        themeStore.readCb[p] = function(okRead, text) {
            if (!okRead || text.length === 0) {
                report(cb, false, "Cannot read " + p);
                return;
            }
            const parsed = TH.parseYaml(text);
            const n = cleanName(parsed.name);
            if (!themeStore.ok(n)) {
                report(cb, false, "The file has no usable \"name:\" line.");
                return;
            }
            if (themeStore.isBuiltin(n)) {
                report(cb, false, "\"" + n + "\" is built in - rename it first.");
                return;
            }
            themeStore.writeFile(n, TH.serializeYaml(n, parsed.theme), function(okWrite, msg) {
                if (!okWrite) {
                    report(cb, false, msg);
                    return;
                }
                themeStore.localSet(n, parsed.theme);
                themeStore.reload();
                const extra = parsed.problems.length > 0 ? " (" + parsed.problems.join("; ") + ")" : "";
                report(cb, true, "Imported \"" + n + "\"" + extra);
            });
        };
        themeStore.store.read(p);
    }

    function report(cb, okFlag, msg) {
        if (cb !== undefined && cb !== null) {
            cb(okFlag, msg);
        }
    }

    // ------------------------------------------------------------- callbacks
    property Connections sink: Connections {
        target: themeStore.store

        function onFileRead(path, isOk, text) {
            const cb = themeStore.readCb[path];
            if (cb !== undefined) {
                delete themeStore.readCb[path];
                cb(isOk, isOk ? text : "");
            }
        }
    }

    Component.onCompleted: themeStore.resolve()
}
