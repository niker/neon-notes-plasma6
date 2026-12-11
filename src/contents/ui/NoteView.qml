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

    // rendered view arrives in a later step; the plain editor is always there
    property bool rich: false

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

        PlasmaComponents3.ScrollView {
            id: scroller
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            PlasmaComponents3.TextArea {
                id: edit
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
    }

    onPathChanged: reload()
    Component.onCompleted: reload()
}
