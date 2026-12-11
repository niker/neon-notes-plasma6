.pragma library

// Minimal markdown -> Qt RichText HTML converter tuned for a neon terminal.
//
// It deliberately implements only what a note needs: headings, bullet and
// numbered lists, task checkboxes, quotes, fenced code, rules, links and the
// usual inline emphasis. Everything is rendered with spans and <br/> instead of
// block elements, because Qt's rich text layout adds unpredictable paragraph
// spacing while spans keep the tight terminal rhythm.
//
// Checkboxes become links so a read-only Text item can toggle them without any
// editor involved. The href carries the state to write ("todo-set:<n>:<0|1>")
// rather than the intent to flip, which makes applying a click idempotent: if
// both the built-in link handler and our own tap handler deliver the same
// press, the checkbox still ends up in one state instead of flipping twice.
// n is the ordinal of the checkbox in document order.

function esc(s) {
    const t = String(s);
    let out = "";
    for (let i = 0; i < t.length; ++i) {
        const c = t.charAt(i);
        if (c === "&") {
            out += "&amp;";
        } else if (c === "<") {
            out += "&lt;";
        } else if (c === ">") {
            out += "&gt;";
        } else {
            out += c;
        }
    }
    return out;
}

// inline emphasis, code spans and links for one already-escaped-free fragment
function inline(raw, th) {
    const chunks = String(raw).split("`");
    let out = "";
    for (let i = 0; i < chunks.length; ++i) {
        if (i % 2 === 1) {
            out += '<span style="background-color:' + th.codeBg + '; color:' + th.accent
                + ';"> ' + esc(chunks[i]) + " </span>";
            continue;
        }
        out += emphasise(chunks[i], th);
    }
    return out;
}

function emphasise(raw, th) {
    let t = esc(raw);
    // links first so emphasis markers inside urls survive
    t = t.replace(/\[([^\]]+)\]\(([^)\s]+)\)/g, function(all, label, url) {
        return '<a href="' + url + '">' + label + "</a>";
    });
    t = t.replace(/~~([^~\n]+)~~/g, '<span style="text-decoration:line-through;">$1</span>');
    t = t.replace(/\*\*\*([^*\n]+)\*\*\*/g, "<b><i>$1</i></b>");
    t = t.replace(/\*\*([^*\n]+)\*\*/g, "<b>$1</b>");
    t = t.replace(/__([^_\n]+)__/g, "<b>$1</b>");
    t = t.replace(/(^|\s)\*([^*\n]+)\*(?=$|[\s.,;:!?)'"-])/g, "$1<i>$2</i>");
    t = t.replace(/(^|\s)_([^_\n]+)_(?=$|[\s.,;:!?)'"-])/g, "$1<i>$2</i>");
    return t;
}

function nbsp(n) {
    let s = "";
    for (let i = 0; i < n; ++i) {
        s += "\u00a0";
    }
    return s;
}

// ---------------------------------------------------------------- main entry
// th: { accent, dim, codeBg, done, head }
function toHtml(text, th) {
    const theme = th === undefined ? {} : th;
    const accent = theme.accent || "#39E6C8";
    const dim = theme.dim || "#5f8a7c";
    const codeBg = theme.codeBg || "#0d1620";
    const lines = String(text).split("\n");
    let out = [];
    let todoIndex = 0;
    let inFence = false;

    for (let i = 0; i < lines.length; ++i) {
        const line = lines[i];
        const fence = /^\s*(```|~~~)/.test(line);
        if (fence) {
            inFence = !inFence;
            out.push('<span style="color:' + dim + ';">' + esc(line.trim()) + "</span>");
            continue;
        }
        if (inFence) {
            out.push('<span style="background-color:' + codeBg + '; color:' + accent
                + ';">' + nbsp(2) + esc(line) + "</span>");
            continue;
        }

        if (line.trim().length === 0) {
            // the join below already supplies one break per line, so an empty
            // element here is exactly one blank row - pushing a second <br/>
            // made every blank line take two rows in the rendered view
            out.push("");
            continue;
        }

        // horizontal rule
        if (/^\s*([-*_])\s*(\1\s*){2,}$/.test(line)) {
            out.push('<span style="color:' + accent + ';">\u2500\u2500\u2500\u2500'
                + "\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500\u2500"
                + "\u2500\u2500\u2500\u2500</span>");
            continue;
        }

        // heading
        const head = /^(#{1,6})\s+(.*)$/.exec(line);
        if (head) {
            const level = head[1].length;
            const size = level === 1 ? 1.45 : level === 2 ? 1.25 : level === 3 ? 1.1 : 1.0;
            out.push('<span style="color:' + accent + '; font-weight:bold; font-size:'
                + size.toFixed(2) + 'em;">' + esc(head[2]) + "</span>");
            continue;
        }

        // blockquote (also the "> heading" tab label line, shown as-is)
        const quote = /^\s*>\s?(.*)$/.exec(line);
        if (quote) {
            out.push('<span style="color:' + dim + ';">\u2502 ' + inline(quote[1], {
                accent: accent,
                dim: dim,
                codeBg: codeBg
            }) + "</span>");
            continue;
        }

        // task item
        const task = /^(\s*)([-*+]|\d+[.)])\s+\[( |x|X)\]\s+(.*)$/.exec(line);
        if (task) {
            const idx = todoIndex++;
            const done = task[3] !== " ";
            const box = done ? "\u25c9" : "\u25ce";
            const body = inline(task[4], { accent: accent, dim: dim, codeBg: codeBg });
            const shown = done
                ? '<span style="text-decoration:line-through; color:' + dim + ';">' + body + "</span>"
                : body;
            out.push(nbsp(task[1].length)
                + '<a href="todo-set:' + idx + ':' + (done ? "0" : "1")
                + '"><span style="text-decoration:none; color:'
                + (done ? dim : accent) + ';">' + box + "</span></a>\u00a0" + shown);
            continue;
        }

        // plain list item
        const item = /^(\s*)([-*+]|(\d+)[.)])\s+(.*)$/.exec(line);
        if (item) {
            const marker = item[3] !== undefined ? item[3] + "." : "\u25b8";
            out.push(nbsp(item[1].length)
                + '<span style="color:' + accent + ';">' + marker + "</span>\u00a0"
                + inline(item[4], { accent: accent, dim: dim, codeBg: codeBg }));
            continue;
        }

        out.push(inline(line, { accent: accent, dim: dim, codeBg: codeBg }));
    }

    return out.join("<br/>");
}

// ------------------------------------------------------------------ checkboxes
function todoCount(text) {
    const re = /^\s*[-*+]\s+\[( |x|X)\]/gm;
    let n = 0;
    while (re.exec(String(text)) !== null) {
        ++n;
    }
    return n;
}

// writes the nth checkbox to a known state (done true/false); idempotent
function setTodo(text, n, done) {
    const lines = String(text).split("\n");
    let seen = 0;
    for (let i = 0; i < lines.length; ++i) {
        const m = /^(\s*[-*+]\s+\[)( |x|X)(\].*)$/.exec(lines[i]);
        if (m === null) {
            continue;
        }
        if (seen === n) {
            lines[i] = m[1] + (done ? "x" : " ") + m[3];
            break;
        }
        ++seen;
    }
    return lines.join("\n");
}

// flips the nth checkbox and returns the whole new document text
function toggleTodo(text, n) {
    const lines = String(text).split("\n");
    let seen = 0;
    for (let i = 0; i < lines.length; ++i) {
        const m = /^(\s*[-*+]\s+\[)( |x|X)(\].*)$/.exec(lines[i]);
        if (m === null) {
            continue;
        }
        if (seen === n) {
            lines[i] = m[1] + (m[2] === " " ? "x" : " ") + m[3];
            break;
        }
        ++seen;
    }
    return lines.join("\n");
}

// ---------------------------------------------------------------- tab labels
// the first line "> Something" names the tab instead of the file
function headingLabel(text) {
    const first = String(text).split("\n")[0];
    const m = /^\s*>\s*(.+?)\s*$/.exec(first);
    return m === null ? "" : m[1];
}

// writes (or removes) the "> label" first line, keeping the rest intact
function setHeadingLabel(text, label) {
    const body = String(text).split("\n");
    if (body.length > 0 && /^\s*>\s*.+$/.test(body[0])) {
        body.shift();
        while (body.length > 0 && body[0].trim().length === 0) {
            body.shift();
        }
    }
    const trimmed = String(label).trim();
    return trimmed.length > 0 ? "> " + trimmed + "\n\n" + body.join("\n") : body.join("\n");
}
