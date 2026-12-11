// One markdown file, shown as an editable neon terminal pane.
//
// The view owns three things: the text on screen, the text last known to be on
// disk (buffer) and the dirty flag. Saving is fired shortly after the last
// keystroke rather than per keystroke, because every write costs a shell command
// through the data engine; from the user's point of view it is still immediate.
// External changes are only adopted while the buffer is clean, so a checkout or
// an edit in another editor can never clobber unsaved typing.
//
// Two details are deliberate:
//
//   * Modes are automatic. The rendered view is on screen until the user clicks
//     it, which drops straight into the editor with the caret under the pointer;
//     losing focus saves and returns to the rendered view. A click on a checkbox
//     is a link, so it only toggles - no mode change.
//   * The "> label" first line is tab metadata, not content. It is kept in
//     `head`, stripped from what is shown in both modes and put back verbatim on
//     every write, so the round trip is lossless.
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects

import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents3

import "../code/neonmd.js" as MD

Item {
    id: view

    required property FileStore store
    property string path: ""

    property color fg: "#8FF7D4"
    property color accent: "#39E6C8"
    property string family: "JetBrains Mono"
    property int pointSize: 11
    property bool boldText: false
    property int textGlow: 40
    property int watchMs: 1000

    // false: rendered markdown (default). true: plain markdown source.
    property bool editing: false

    // colours for the html the markdown converter produces
    function hex(c) {
        function part(v) {
            const s = Math.round(Math.max(0, Math.min(1, v)) * 255).toString(16);
            return s.length < 2 ? "0" + s : s;
        }
        return "#" + part(c.r) + part(c.g) + part(c.b);
    }

    function mix(a, b, t) {
        return Qt.rgba(a.r * (1 - t) + b.r * t, a.g * (1 - t) + b.b * t, 1.0);
    }

    readonly property var theme: ({
        accent: hex(view.accent),
        dim: hex(mix(view.fg, view.backdrop, 0.55)),
        codeBg: hex(mix(view.backdrop, view.fg, 0.07))
    })

    // ------------------------------------------------------- hidden label line
    // the raw first line of the file when it is "> something"; never displayed
    property string head: ""

    // the text the tab bar should show ("" means: fall back to the file name)
    readonly property string heading: MD.headingLabel(view.head)

    function splitDoc(raw) {
        const lines = String(raw).split("\n");
        if (lines.length > 0 && /^\s*>\s*\S/.test(lines[0])) {
            const first = lines.shift();
            while (lines.length > 0 && lines[0].trim().length === 0) {
                lines.shift();
            }
            return [first, lines.join("\n")];
        }
        return ["", String(raw)];
    }

    function joinDoc(headLine, body) {
        return headLine.length > 0 ? headLine + "\n\n" + body : body;
    }

    // the document as it would go to disk right now
    function rawText() {
        return view.joinDoc(view.head, edit.text);
    }

    // ---------------------------------------------------------- a click on text
    function handleLink(link) {
        const l = String(link);
        const todo = /^todo-set:(\d+):([01])$/.exec(l);
        if (todo !== null) {
            view.applyBody(MD.setTodo(edit.text, parseInt(todo[1], 10), todo[2] === "1"));
            return;
        }
        if (/^(https?|mailto|file):\/\//.test(l) || l.indexOf("mailto:") === 0) {
            const e = view.store ? view.store.exec : null;
            if (e) {
                e.run("/usr/bin/xdg-open " + view.store.shq(l) + " >/dev/null 2>&1");
            }
        }
    }

    // a body edit that comes from a click rather than from typing: the rendered
    // view stays on screen, so the change goes straight to disk
    function applyBody(body) {
        if (body === edit.text) {
            return;
        }
        view.applying = true;
        edit.text = body;
        view.applying = false;
        view.dirty = view.rawText() !== view.buffer;
        view.saveNow();
    }

    // the rendered view and the editor must put every glyph on exactly the same
    // pixel, otherwise switching to edit mode reflows the text and it visibly
    // jumps. Both items therefore share one inset and one content width.
    readonly property real textInset: Kirigami.Units.smallSpacing * 1.5

    // the first line needs a little air under the tab strip; both the editor and
    // the rendered view use the same value so the text never jumps between modes
    readonly property real textTopInset: view.textInset + Kirigami.Units.smallSpacing

    // drop into the editor with the caret where the user clicked
    //
    // A widget sitting on the desktop is not always in the active window, and
    // Plasma's own handlers can take focus back right after we ask for it. So
    // the request is retried for a moment, and only a focus that was really
    // held counts as "the user is done" - otherwise the pane would bounce back
    // to the rendered view before a single keystroke could land.
    property bool focusHeld: false

    function enterEdit(scenePoint) {
        view.editing = true;
        focusRetry.restart();
        Qt.callLater(function() {
            if (scenePoint === undefined) {
                return;
            }
            const local = edit.mapFromItem(null, scenePoint);
            if (local.x < 0 || local.y < 0) {
                return;
            }
            try {
                edit.cursorPosition = edit.positionAt(local);
            } catch (e) {
                edit.cursorPosition = edit.text.length;   // no positionAt here
            }
        });
    }

    function leaveEdit() {
        view.saveNow();
        view.editing = false;
        view.focusHeld = false;
    }

    // ------------------------------------------------------- list continuation
    // Enter inside a "- ", "- [ ] " or "3. " line starts the next item with the
    // same marker; Enter on an item that is already empty gives up the marker
    // and leaves a plain blank line, which is how every markdown editor behaves.
    function lineBounds(text, pos) {
        const start = text.lastIndexOf("\n", pos - 1) + 1;
        let end = text.indexOf("\n", pos);
        if (end < 0) {
            end = text.length;
        }
        return [start, end];
    }

    // returns the text to insert for continuing the line, or "" for no effect
    function continuation(line) {
        // the checkbox group allows no trailing space so that "- [ ]" alone
        // counts as an empty item and loses its marker on the second Enter
        const m = /^(\s*)([-*+]|(\d+)[.)])\s+(\[[ xX]\]\s*)?(.*)$/.exec(line);
        if (m === null) {
            return "";
        }
        const rest = m[5];
        if (rest.trim().length === 0) {
            return null;
        }
        const numbered = m[3] !== undefined;
        let next = m[1] + (numbered ? String(parseInt(m[3], 10) + 1) + ". " : m[2] + " ");
        if (m[4] !== undefined) {
            next += "[ ] ";
        }
        return next;
    }

    function handleReturn(event) {
        if (edit.selectionStart !== edit.selectionEnd) {
            return;                                     // typing over a selection
        }
        const pos = edit.cursorPosition;
        const bounds = view.lineBounds(edit.text, pos);
        const prefix = view.continuation(edit.text.substring(bounds[0], bounds[1]));
        if (prefix === "") {
            return;                                     // not a list line
        }
        event.accepted = true;
        if (prefix === null) {
            edit.remove(bounds[0], bounds[1]);          // empty item -> blank line
            edit.cursorPosition = bounds[0];
            return;
        }
        edit.insert(pos, "\n" + prefix);
        edit.cursorPosition = pos + prefix.length + 1;
    }

    property color backdrop: "#060A0F"

    signal saved(string path)
    signal externallyChanged(string path)

    property string buffer: ""
    property bool dirty: false
    property string note: ""

    // transient message from the widget, shown in the same footer row
    property string status: ""

    property bool applying: false

    // put a whole document on screen, keeping the caret where it was
    function setDocument(raw) {
        const parts = view.splitDoc(raw);
        const caret = edit.cursorPosition;
        view.applying = true;
        view.head = parts[0];
        edit.text = parts[1];
        view.applying = false;
        edit.cursorPosition = Math.min(caret, edit.text.length);
    }

    function reload() {
        if (!view.store) {
            return;                                     // still being created
        }
        if (view.path.length === 0) {
            view.buffer = "";
            view.head = "";
            edit.text = "";
            view.dirty = false;
            view.note = "";
            return;
        }
        view.store.read(view.path);
    }

    function saveNow() {
        if (!view.store || view.path.length === 0 || !view.dirty) {
            return;
        }
        saveTimer.stop();
        view.store.write(view.path, view.rawText());
    }

    // the markdown source currently on screen, without the hidden label line
    readonly property string text: edit.text

    // replace the whole document (label line included) and save it at once; used
    // by tab renaming so the buffer in here never disagrees with what is on disk
    function replaceText(raw) {
        if (!view.store || view.path.length === 0) {
            return;
        }
        view.setDocument(raw);
        view.dirty = true;
        view.saveNow();
    }

    // name the tab without touching the content; "" removes the label line
    function setHeading(label) {
        const trimmed = String(label).trim();
        view.head = trimmed.length > 0 ? "> " + trimmed : "";
        if (!view.store || view.path.length === 0) {
            return;
        }
        view.dirty = true;
        view.saveNow();
    }

    // ---------------------------------------------------------------- timers
    Timer {
        id: saveTimer
        interval: 400
        onTriggered: view.saveNow()
    }

    // asks for keyboard focus until the editor really has it, then stops
    Timer {
        id: focusRetry
        interval: 130
        repeat: true
        onTriggered: {
            if (!view.editing) {
                focusRetry.stop();
                return;
            }
            if (edit.activeFocus) {
                focusRetry.stop();
                return;
            }
            edit.forceActiveFocus();
        }
    }

    Timer {
        id: pollTimer
        interval: Math.max(250, view.watchMs)
        repeat: true
        running: view.path.length > 0
        onTriggered: {
            if (view.store && !view.dirty && !view.applying) {
                view.store.read(view.path);
            }
        }
    }

    Connections {
        target: view.store

        function onFileRead(p, ok, text) {
            if (p !== view.path || view.applying) {
                return;
            }
            if (!ok) {
                view.note = "unreadable";
                return;
            }
            view.buffer = text;
            if (!view.dirty && text !== view.rawText()) {
                view.setDocument(text);
                view.note = "reloaded";
                view.externallyChanged(p);
            }
        }

        function onFileWritten(p, ok, error) {
            if (p !== view.path) {
                return;
            }
            if (ok) {
                view.buffer = view.rawText();
                view.dirty = false;
                const now = new Date();
                view.note = "saved " + Qt.formatTime(now, "hh:mm:ss");
                view.saved(p);
            } else {
                view.note = error.length > 0 ? error : "write failed";
            }
        }
    }

    // ------------------------------------------------------------------ body
    ColumnLayout {
        anchors.fill: parent
        spacing: Kirigami.Units.smallSpacing

        Item {
            id: body
            Layout.fillWidth: true
            Layout.fillHeight: true

            // empty space below short notes still belongs to the note: clicking
            // it opens the editor with the caret at the end of the text
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton
                onClicked: function(mouse) {
                    if (view.editing || view.path.length === 0) {
                        return;
                    }
                    view.enterEdit(body.mapToItem(null, mouse.x, mouse.y));
                }
            }

            // markdown source: underneath the rendered view, on screen while
            // editing. It is the same text in the same font, so the caret lands
            // close to where the user clicked without any position mapping.
            PlasmaComponents3.ScrollView {
                id: scroller
                anchors.fill: parent
                visible: view.editing
                clip: true

                // the Plasma style paints a framed lineedit box behind every
                // ScrollView, and its focus ring is blue: that was the border
                // appearing only while editing
                background: Item {}

                PlasmaComponents3.TextArea {
                    id: edit
                    width: Math.max(20, scroller.availableWidth)
                    text: ""
                    color: view.fg
                    font.family: view.family
                    font.pointSize: view.pointSize
                    font.bold: view.boldText
                    selectionColor: view.accent
                    selectedTextColor: "#04070B"
                    wrapMode: TextEdit.Wrap
                    selectByMouse: true
                    persistentSelection: true
                    cursorVisible: true
                    activeFocusOnPress: true
                    leftPadding: view.textInset
                    topPadding: view.textTopInset
                    rightPadding: view.textInset

                    // the Plasma style paints a lineedit SVG plus a blue focus
                    // ring behind every TextArea; that box is what looked like a
                    // "blue border while editing", and it also appeared on hover.
                    // The note already has its own frame, so drop the widget's.
                    background: Item {}

                    // the halo belongs to the text item's own layer, so it can
                    // never drift out of register with the glyphs; a separate
                    // blurred copy always ended up offset and rescaling itself
                    // every time the text block changed size
                    layer.enabled: view.textGlow > 0
                    layer.effect: MultiEffect {
                        shadowEnabled: true
                        shadowColor: view.accent
                        shadowBlur: view.textGlow / 100 * 0.8
                        shadowOpacity: view.textGlow / 100 * 0.7
                        shadowScale: 1.0
                    }

                    onTextChanged: {
                        if (view.applying) {
                            return;
                        }
                        if (view.rawText() !== view.buffer) {
                            view.dirty = true;
                            saveTimer.restart();
                        } else {
                            view.dirty = false;
                        }
                    }

                    // losing focus is the signal that the note is done with -
                    // but only if the editor had actually managed to take it
                    onActiveFocusChanged: {
                        if (activeFocus) {
                            focusRetry.stop();
                            view.focusHeld = true;
                            return;
                        }
                        if (!view.editing) {
                            return;
                        }
                        view.saveNow();
                        if (view.focusHeld) {
                            view.leaveEdit();
                        } else {
                            focusRetry.restart();
                        }
                    }

                    Keys.onPressed: function(event) {
                        if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_S) {
                            event.accepted = true;
                            view.saveNow();
                            return;
                        }
                        if (event.key === Qt.Key_Escape) {
                            event.accepted = true;
                            view.leaveEdit();
                            return;
                        }
                        if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                                && !(event.modifiers & Qt.ShiftModifier)) {
                            view.handleReturn(event);
                        }
                    }
                }

            }

            // rendered markdown, on top while not editing
            PlasmaComponents3.ScrollView {
                id: richScroll
                anchors.fill: parent
                visible: !view.editing
                clip: true
                background: Item {}

                Text {
                    id: richText
                    // the Plasma ScrollView has no "viewport" member here; its
                    // availableWidth is the width the content can take
                    width: Math.max(20, richScroll.availableWidth - 2 * view.textInset)
                    x: view.textInset
                    topPadding: view.textTopInset
                    textFormat: Text.RichText
                    text: MD.toHtml(edit.text, view.theme)
                    color: view.fg
                    linkColor: view.accent
                    font.family: view.family
                    font.pointSize: view.pointSize
                    font.bold: view.boldText
                    wrapMode: TextEdit.Wrap

                    layer.enabled: view.textGlow > 0
                    layer.effect: MultiEffect {
                        shadowEnabled: true
                        shadowColor: view.accent
                        shadowBlur: view.textGlow / 100 * 0.9
                        shadowOpacity: view.textGlow / 100 * 0.8
                        shadowScale: 1.0
                    }

                    // linkActivated is kept as a fallback: whether the press
                    // reaches our TapHandler or the item's own link handling
                    // first depends on Qt internals, and because the todo href
                    // carries a target state instead of a flip, delivering the
                    // same press twice still leaves one checkbox state.
                    onLinkActivated: function(link) {
                        view.handleLink(link);
                    }

                    // a MouseArea rather than a TapHandler: the TapEvent given to
                    // onTapped has no "point" in this Qt, so every click on the
                    // note threw a TypeError before it could open the editor.
                    // mouse.x/y are already in this item's own coordinates, which
                    // is exactly what linkAt() expects.
                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton
                        onClicked: function(mouse) {
                            const link = richText.linkAt(mouse.x, mouse.y);
                            if (link !== undefined && String(link).length > 0) {
                                view.handleLink(link);
                            } else {
                                view.enterEdit(richText.mapToItem(null, mouse.x, mouse.y));
                            }
                        }
                    }
                }
            }
        }

        // one compact status line: file, state, mode
        PlasmaComponents3.Label {
            id: footerLabel
            Layout.fillWidth: true
            text: view.path.length > 0
                ? view.path.split("/").pop()
                  + (view.dirty ? "  \u00b7  unsaved" : "")
                  + (view.note.length > 0 ? "  \u00b7  " + view.note : "")
                  + (view.status.length > 0 ? "  \u00b7  " + view.status : "")
                  + "  \u00b7  " + (view.editing
                      ? (view.focusHeld ? "edit" : "edit \u00b7 click to type")
                      : "view")
                : ""
            color: view.dirty ? view.accent : Qt.alpha(view.fg, 0.4)
            font.family: view.family
            font.pointSize: Math.max(7, view.pointSize - 3)
            font.letterSpacing: 1
            elide: Text.ElideMiddle
            visible: text.length > 0

            // the status line is chrome, not text: pressing on it takes focus
            // away from the editor, which saves and returns the pane to view
            // mode. It sits inside the label because a sibling of an item that
            // is managed by a layout must not use anchors.
            MouseArea {
                anchors.fill: parent
                onPressed: forceActiveFocus()
                cursorShape: Qt.ArrowCursor
            }
        }
    }

    onPathChanged: {
        view.editing = false;
        view.focusHeld = false;
        reload();
    }
    Component.onCompleted: reload()
}
