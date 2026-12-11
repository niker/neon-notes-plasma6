// One markdown file, shown as an editable neon terminal pane.
//
// The view owns three things: the text on screen, the text last known to be on
// disk (buffer) and the dirty flag. Saving is fired shortly after the last
// keystroke rather than per keystroke, because every write costs a shell
// command through the data engine; from the user's point of view it is still
// immediate. External changes are only adopted while the buffer is clean, so a
// checkout or an edit in another editor can never clobber unsaved typing.
import QtQuick
import QtQuick.Layouts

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
    property int watchMs: 1000

    // rendered view is the default; the plain editor is one click away
    property bool rich: true

    // colours for the html the markdown converter produces
    function hex(c) {
        function part(v) {
            const s = Math.round(Math.max(0, Math.min(1, v)) * 255).toString(16);
            return s.length < 2 ? "0" + s : s;
        }
        return "#" + part(c.r) + part(c.g) + part(c.b);
    }

    function mix(a, b, t) {
        return Qt.rgba(a.r * (1 - t) + b.r * t, a.g * (1 - t) + b.g * t,
            a.b * (1 - t) + b.b * t, 1.0);
    }

    readonly property var theme: ({
        accent: hex(view.accent),
        dim: hex(mix(view.fg, view.backdrop, 0.55)),
        codeBg: hex(mix(view.backdrop, view.fg, 0.07))
    })

    // a click on the rendered text: checkboxes toggle, links open outside
    function handleLink(link) {
        const l = String(link);
        if (l.indexOf("todo:") === 0) {
            const n = parseInt(l.substring(5), 10);
            if (isNaN(n)) {
                return;
            }
            view.applying = true;
            edit.text = MD.toggleTodo(edit.text, n);
            view.applying = false;
            view.dirty = true;
            view.saveNow();
            return;
        }
        if (/^(https?|mailto|file):\/\//.test(l) || l.indexOf("mailto:") === 0) {
            const e = view.store.exec;
            if (e) {
                e.run("/usr/bin/xdg-open " + view.store.shq(l) + " >/dev/null 2>&1");
            }
        }
    }

    property color backdrop: "#060A0F"

    signal saved(string path)
    signal externallyChanged(string path)

    property string buffer: ""
    property bool dirty: false
    property string note: ""

    property bool applying: false

    function reload() {
        if (view.path.length === 0) {
            view.buffer = "";
            edit.text = "";
            view.dirty = false;
            view.note = "";
            return;
        }
        view.store.read(view.path);
    }

    function saveNow() {
        if (view.path.length === 0 || !view.dirty) {
            return;
        }
        saveTimer.stop();
        writeText(edit.text);
    }

    function writeText(text) {
        view.store.write(view.path, text);
    }

    // the text currently on screen, for the owner (tab labels, renaming)
    readonly property string text: edit.text

    // replace the whole document and save it at once; used by tab renaming so
    // the buffer in here never disagrees with what goes to disk
    function replaceText(text) {
        if (view.path.length === 0) {
            return;
        }
        view.applying = true;
        edit.text = text;
        view.applying = false;
        view.dirty = true;
        view.saveNow();
    }

    // ---------------------------------------------------------------- timers
    Timer {
        id: saveTimer
        interval: 500
        onTriggered: view.saveNow()
    }

    Timer {
        id: pollTimer
        interval: Math.max(250, view.watchMs)
        repeat: true
        running: view.path.length > 0
        onTriggered: {
            if (!view.dirty && !view.applying) {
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
            if (!view.dirty && text !== edit.text) {
                view.applying = true;
                edit.text = text;
                view.applying = false;
                view.note = "reloaded";
                view.externallyChanged(p);
            }
        }

        function onFileWritten(p, ok, error) {
            if (p !== view.path) {
                return;
            }
            if (ok) {
                view.buffer = edit.text;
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

        // rendered markdown
        PlasmaComponents3.ScrollView {
            id: richScroll
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: view.rich
            clip: true

            Text {
                id: richText
                // the Plasma ScrollView has no "viewport" member here; its
                // availableWidth is the width the content can take
                width: Math.max(20, richScroll.availableWidth - 2 * Kirigami.Units.smallSpacing)
                x: Kirigami.Units.smallSpacing
                textFormat: Text.RichText
                text: MD.toHtml(edit.text, view.theme)
                color: view.fg
                linkColor: view.accent
                font.family: view.family
                font.pointSize: view.pointSize
                font.bold: view.boldText
                wrapMode: TextEdit.Wrap

                onLinkActivated: function(link) {
                    view.handleLink(link);
                }
            }
        }

        // markdown source
        PlasmaComponents3.ScrollView {
            id: scroller
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: !view.rich
            clip: true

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
                leftPadding: Kirigami.Units.smallSpacing
                topPadding: Kirigami.Units.smallSpacing

                onTextChanged: {
                    if (view.applying) {
                        return;
                    }
                    if (edit.text !== view.buffer) {
                        view.dirty = true;
                        saveTimer.restart();
                    } else {
                        view.dirty = false;
                    }
                }

                Keys.onPressed: function(event) {
                    if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_S) {
                        event.accepted = true;
                        view.saveNow();
                    }
                }
            }
        }

        PlasmaComponents3.Label {
            Layout.fillWidth: true
            text: view.path.length > 0
                ? view.path.split("/").pop() + (view.dirty ? "  ·  editing" : "")
                  + (view.note.length > 0 ? "  ·  " + view.note : "")
                : ""
            color: view.dirty ? view.accent : Qt.alpha(view.fg, 0.4)
            font.family: view.family
            font.pointSize: Math.max(7, view.pointSize - 3)
            font.letterSpacing: 1
            visible: text.length > 0
        }

        RowLayout {
            Layout.fillWidth: true

            PlasmaComponents3.Label {
                Layout.fillWidth: true
                text: view.rich ? "read" : "edit"
                color: Qt.alpha(view.accent, 0.8)
                font.family: view.family
                font.pointSize: Math.max(7, view.pointSize - 3)
                font.letterSpacing: 1
            }

            PlasmaComponents3.ToolButton {
                text: view.rich ? "\u270E" : "\u25B6"
                font.family: view.family
                font.pointSize: Math.max(9, view.pointSize - 1)
                onClicked: {
                    view.rich = !view.rich;
                    if (!view.rich) {
                        edit.forceActiveFocus();
                    }
                }
            }
        }
    }

    onPathChanged: reload()
    Component.onCompleted: reload()
}
