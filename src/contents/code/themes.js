// Neon Notes - theme definitions and flat-YAML helpers.
//
// A theme is a flat map of appearance keys. It deliberately covers everything
// about the note "tab" except typography, which stays under the user's direct
// control: fontFamily, fontSize and boldText are never part of a theme.
//
// The on-disk format is intentionally a flat "key: value" YAML file, so themes
// can be shared by pasting them into any editor. No nesting, no anchors, no
// inline comments (a colour already contains a '#').

var THEME_KEYS = [
    "textColor", "accentColor", "bgColor", "bgOpacity", "zenOpacity",
    "glow", "textGlow", "scanlines", "frameRadius", "borderWidth"
];

var COLOR_KEYS = ["textColor", "accentColor", "bgColor"];
var BOOL_KEYS = ["glow", "scanlines"];

// key: [min, max, default, integer?]
var NUM_RANGES = {
    bgOpacity: [0.05, 1.0, 0.8, false],
    zenOpacity: [0.0, 1.0, 0.25, false],
    textGlow: [0, 100, 40, true],
    frameRadius: [0, 24, 3, true],
    borderWidth: [0, 6, 1, true]
};

function defaults() {
    return {
        textColor: "#8FF7D4",
        accentColor: "#39E6C8",
        bgColor: "#060A0F",
        bgOpacity: 0.8,
        zenOpacity: 0.25,
        glow: true,
        textGlow: 40,
        scanlines: true,
        frameRadius: 3,
        borderWidth: 1
    };
}

function isHex(text) {
    return /^#[0-9a-fA-F]{6}$/.test(String(text));
}

function normColor(text) {
    var s = String(text).trim();
    if (s.charAt(0) !== "#") {
        s = "#" + s;
    }
    if (s.length === 4) {
        // #abc -> #aabbcc, handy for hand written themes.
        s = "#" + s.charAt(1) + s.charAt(1) + s.charAt(2) + s.charAt(2)
            + s.charAt(3) + s.charAt(3);
    }
    return isHex(s) ? s.toUpperCase() : "";
}

function truthy(text) {
    var s = String(text).trim().toLowerCase();
    return s === "true" || s === "yes" || s === "on" || s === "1";
}

function clampNum(key, value, problems, where) {
    var range = NUM_RANGES[key];
    var n = Number(value);
    if (isNaN(n)) {
        problems.push(where + key + ": '" + value + "' is not a number, using the default");
        return range[2];
    }
    if (range[3]) {
        n = Math.round(n);
    }
    if (n < range[0] || n > range[1]) {
        var clamped = Math.min(range[1], Math.max(range[0], n));
        problems.push(where + key + ": " + n + " is out of range, using " + clamped);
        n = clamped;
    }
    return n;
}

// Accepts anything loosely YAML-ish and returns { theme, name, problems }.
// Unknown keys are reported but never fatal, so a theme from a newer version
// still loads.
function parseYaml(text) {
    var out = defaults();
    var problems = [];
    var name = "";
    var lines = String(text).split("\n");
    for (var i = 0; i < lines.length; ++i) {
        var line = lines[i].replace(/\r$/, "");
        var trimmed = line.trim();
        if (trimmed === "" || trimmed.charAt(0) === "#") {
            continue;
        }
        var cut = trimmed.indexOf(":");
        if (cut < 1) {
            problems.push("line " + (i + 1) + ": '" + trimmed + "' is not a key: value pair");
            continue;
        }
        var key = trimmed.substring(0, cut).trim();
        var raw = trimmed.substring(cut + 1).trim();
        if (raw.length > 1
                && ((raw.charAt(0) === "\"" && raw.charAt(raw.length - 1) === "\"")
                    || (raw.charAt(0) === "'" && raw.charAt(raw.length - 1) === "'"))) {
            raw = raw.substring(1, raw.length - 1).trim();
        }
        if (key === "name" || key === "Name") {
            name = raw;
            continue;
        }
        if (THEME_KEYS.indexOf(key) < 0) {
            problems.push("line " + (i + 1) + ": '" + key + "' is not a theme key, ignored");
            continue;
        }
        if (COLOR_KEYS.indexOf(key) >= 0) {
            var color = normColor(raw);
            if (color === "") {
                problems.push("line " + (i + 1) + ": " + key + " '" + raw + "' is not a #rrggbb colour");
            } else {
                out[key] = color;
            }
        } else if (BOOL_KEYS.indexOf(key) >= 0) {
            out[key] = truthy(raw);
        } else {
            out[key] = clampNum(key, raw, problems, "line " + (i + 1) + ": ");
        }
    }
    return { theme: out, name: name, problems: problems };
}

function serializeYaml(name, theme) {
    var head = "# Neon Notes theme\n"
             + "# Appearance of the note itself; fonts stay yours.\n"
             + "# Drop this file into ~/.config/neon-notes/themes/ to install it.\n\n";
    var lines = [head];
    lines.push("name: " + String(name).trim() + "\n");
    for (var i = 0; i < THEME_KEYS.length; ++i) {
        var key = THEME_KEYS[i];
        var value = theme[key];
        if (value === undefined || value === null) {
            value = defaults()[key];
        }
        lines.push(key + ": " + value + "\n");
    }
    return lines.join("");
}

// Built-in themes. Never written to disk, so they can never be clobbered.
var BUILTIN = [
    {
        name: "Neon Terminal",
        theme: defaults()
    },
    {
        name: "Bare",
        theme: {
            textColor: "#1F2328", accentColor: "#5A6472", bgColor: "#FBFBFA",
            bgOpacity: 0.95, zenOpacity: 0.2, glow: false, textGlow: 0,
            scanlines: false, frameRadius: 0, borderWidth: 1
        }
    },
    {
        name: "Modern Flat",
        theme: {
            textColor: "#DCE3EF", accentColor: "#78A9FF", bgColor: "#1B2027",
            bgOpacity: 0.94, zenOpacity: 0.22, glow: false, textGlow: 0,
            scanlines: false, frameRadius: 6, borderWidth: 0
        }
    },
    {
        name: "Post-it",
        theme: {
            textColor: "#3B3222", accentColor: "#A8781C", bgColor: "#F2E15C",
            bgOpacity: 1.0, zenOpacity: 0.25, glow: false, textGlow: 0,
            scanlines: false, frameRadius: 0, borderWidth: 0
        }
    },
    {
        name: "Amber CRT",
        theme: {
            textColor: "#FFB65C", accentColor: "#FFD166", bgColor: "#140A02",
            bgOpacity: 0.9, zenOpacity: 0.25, glow: true, textGlow: 65,
            scanlines: true, frameRadius: 8, borderWidth: 2
        }
    },
    {
        name: "Amber Minimal",
        theme: {
            textColor: "#FFB65C", accentColor: "#FFD166", bgColor: "#140A02",
            bgOpacity: 0.9, zenOpacity: 0.25, glow: true, textGlow: 65,
            scanlines: true, frameRadius: 0, borderWidth: 0
        }
    },
    {
        name: "Terminal Green",
        theme: {
            textColor: "#7CFFA0", accentColor: "#2BE86B", bgColor: "#02100A",
            bgOpacity: 0.85, zenOpacity: 0.25, glow: true, textGlow: 55,
            scanlines: true, frameRadius: 2, borderWidth: 1
        }
    },
    {
        name: "High Contrast",
        theme: {
            textColor: "#FFFFFF", accentColor: "#00E5FF", bgColor: "#000000",
            bgOpacity: 1.0, zenOpacity: 0.3, glow: true, textGlow: 20,
            scanlines: false, frameRadius: 2, borderWidth: 2
        }
    }
];

function builtinList() {
    return BUILTIN;
}

function builtinNames() {
    var names = [];
    for (var i = 0; i < BUILTIN.length; ++i) {
        names.push(BUILTIN[i].name);
    }
    return names;
}

function isBuiltinName(name) {
    return builtinNames().indexOf(String(name).trim()) >= 0;
}

function themeByName(name) {
    var want = String(name).trim();
    for (var i = 0; i < BUILTIN.length; ++i) {
        if (BUILTIN[i].name === want) {
            return BUILTIN[i].theme;
        }
    }
    return null;
}

// Merge a partial theme over the defaults so applying it can never leave a
// stale value behind.
function complete(theme) {
    var out = defaults();
    for (var i = 0; i < THEME_KEYS.length; ++i) {
        var key = THEME_KEYS[i];
        if (theme !== null && theme !== undefined && theme[key] !== undefined) {
            out[key] = theme[key];
        }
    }
    return out;
}
