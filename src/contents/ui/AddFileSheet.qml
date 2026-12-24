// The dialog behind the "+" tab: choose a folder, then either pick an existing
// markdown file from the list or type a new name.
//
// It only reports the chosen path - deciding what to do with git and whether
// the file has to be created is left to main.qml, which owns the tab list.
import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import QtQuick.Dialogs
import Qt.labs.folderlistmodel

import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents3

Window {
    id: sheet

    width: Kirigami.Units.gridUnit * 26
    height: Kirigami.Units.gridUnit * 22
    visible: false
    flags: Qt.Dialog
    title: "neon notes \u2014 new tab"
    color: backdrop

    property color accent: "#39E6C8"
    property color fg: "#8FF7D4"
    property color backdrop: "#060A0F"
    property string family: "JetBrains Mono"
    property int pointSize: 11

    // optional: used for the "will this be committed" hint
    property var git: null

    property string homeDir: ""
    property string dirText: ""
    property string nameText: ""
    property string hint: ""
    property bool busy: false

    signal chosen(string path, bool isNew)

    function open(startDir) {
        const start = String(startDir).length > 0 ? String(startDir) : sheet.dirText;
        sheet.dirText = start.length > 0 ? start : sheet.homeDir;
        sheet.nameText = "";
        // accept() latches busy as a double-click guard; clearing it here is what
        // lets the next add work instead of silently returning from accept().
        sheet.busy = false;
        sheet.visible = true;
        sheet.raise();
        sheet.requestActivate();
        refreshHint();
    }

    function folderUrl(dir) {
        const parts = String(dir).split("/");
        let out = "";
        for (let i = 0; i < parts.length; ++i) {
            if (parts[i].length > 0) {
                out += "/" + encodeURIComponent(parts[i]);
            }
        }
        return "file://" + out;
    }

    function baseName(path) {
        const parts = String(path).split("/");
        return parts[parts.length - 1];
    }

    function parentDir(path) {
        const parts = String(path).split("/");
        parts.pop();
        return parts.join("/");
    }

    function withSuffix(name) {
        const trimmed = String(name).trim();
        return /\.[A-Za-z0-9]+$/.test(trimmed) ? trimmed : trimmed + ".md";
    }

    function chosenPath() {
        const dir = String(sheet.dirText).replace(/\/+$/, "");
        return dir + "/" + withSuffix(sheet.nameText);
    }

    function validate() {
        const dir = String(sheet.dirText).trim();
        if (dir.length === 0 || dir.charAt(0) !== "/") {
            sheet.hint = "folder must be an absolute path";
            return false;
        }
        if (String(sheet.nameText).trim().length === 0) {
            sheet.hint = "a file name is needed";
            return false;
        }
        return true;
    }

    function accept(isNew) {
        if (!validate() || sheet.busy) {
            return;
        }
        const path = chosenPath();
        sheet.busy = true;
        sheet.visible = false;
        sheet.chosen(path, isNew);
    }

    function refreshHint() {
        const dir = String(sheet.dirText).trim().replace(/\/+$/, "");
        if (dir.length === 0 || dir.charAt(0) !== "/") {
            sheet.hint = "";
            return;
        }
        if (git === null) {
            return;
        }
        git.isRepo(dir, function(ok) {
            sheet.hint = ok
                ? "git repo here \u2014 the file will be committed"
                : "no repo here \u2014 the widget will run git init";
        });
    }

    Timer {
        id: hintTimer
        interval: 450
        onTriggered: sheet.refreshHint()
    }

    FolderListModel {
        id: files
        showDirs: false
        showFiles: true
        sortField: FolderListModel.Name
        nameFilters: ["*.md", "*.markdown", "*.txt"]
    }

    // keep the model pointed at whatever folder the user typed or browsed to
    onDirTextChanged: {
        const dir = String(sheet.dirText).trim().replace(/\/+$/, "");
        files.folder = dir.charAt(0) === "/" ? sheet.folderUrl(dir) : "";
        hintTimer.restart();
    }

    Rectangle {
        anchors.fill: parent
        color: sheet.backdrop
        border.width: 1
        border.color: Qt.alpha(sheet.accent, 0.6)

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Kirigami.Units.largeSpacing
            spacing: Kirigami.Units.smallSpacing

            PlasmaComponents3.Label {
                text: "NEW TAB"
                color: sheet.accent
                font.family: sheet.family
                font.bold: true
                font.letterSpacing: 2
                font.pointSize: sheet.pointSize
            }

            // --------------------------------------------------------- folder
            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.smallSpacing

                PlasmaComponents3.Label {
                    text: "folder"
                    color: Qt.alpha(sheet.fg, 0.6)
                    font.family: sheet.family
                    font.pointSize: Math.max(8, sheet.pointSize - 1)
                }

                PlasmaComponents3.TextField {
                    id: dirField
                    Layout.fillWidth: true
                    text: sheet.dirText
                    placeholderText: "/home/niker/notes"
                    color: sheet.fg
                    font.family: sheet.family
                    font.pointSize: Math.max(8, sheet.pointSize - 1)
                    selectByMouse: true
                    onTextChanged: sheet.dirText = text
                }

                PlasmaComponents3.ToolButton {
                    text: "\u22EF"
                    font.family: sheet.family
                    PlasmaComponents3.ToolTip.text: "browse for a folder"
                    PlasmaComponents3.ToolTip.visible: hovered
                    onClicked: {
                        folderDialog.currentFolder = sheet.folderUrl(sheet.dirText);
                        folderDialog.open();
                    }
                }
            }

            // ---------------------------------------------------- existing set
            PlasmaComponents3.ScrollView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true

                ListView {
                    id: list
                    model: files
                    spacing: 2
                    boundsBehavior: Flickable.StopAtBounds

                    delegate: PlasmaComponents3.ItemDelegate {
                        required property int index
                        width: list.width
                        text: String(files.get(index, "fileName"))
                        display: text
                        highlighted: ListView.isCurrentItem
                        font.family: sheet.family
                        font.pointSize: Math.max(8, sheet.pointSize - 1)
                        onClicked: {
                            list.currentIndex = index;
                            sheet.nameText = String(files.get(index, "fileName"));
                        }
                    }

                    PlasmaComponents3.Label {
                        anchors.centerIn: parent
                        visible: files.count === 0
                        text: "no markdown files here yet"
                        color: Qt.alpha(sheet.fg, 0.4)
                        font.family: sheet.family
                        font.pointSize: Math.max(8, sheet.pointSize - 1)
                    }
                }
            }

            // ---------------------------------------------------------- name
            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.smallSpacing

                PlasmaComponents3.Label {
                    text: "file"
                    color: Qt.alpha(sheet.fg, 0.6)
                    font.family: sheet.family
                    font.pointSize: Math.max(8, sheet.pointSize - 1)
                }

                PlasmaComponents3.TextField {
                    Layout.fillWidth: true
                    text: sheet.nameText
                    placeholderText: "todo.md"
                    color: sheet.fg
                    font.family: sheet.family
                    font.pointSize: Math.max(8, sheet.pointSize - 1)
                    selectByMouse: true
                    onTextChanged: sheet.nameText = text
                    onAccepted: sheet.accept(false)
                }
            }

            PlasmaComponents3.Label {
                Layout.fillWidth: true
                text: sheet.hint
                color: Qt.alpha(sheet.accent, 0.7)
                font.family: sheet.family
                font.pointSize: Math.max(7, sheet.pointSize - 2)
                wrapMode: Text.WordWrap
            }

            // ------------------------------------------------------- actions
            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.smallSpacing

                PlasmaComponents3.Button {
                    text: "open"
                    font.family: sheet.family
                    onClicked: sheet.accept(false)
                }
                PlasmaComponents3.Button {
                    text: "create new"
                    font.family: sheet.family
                    onClicked: sheet.accept(true)
                }
                Item {
                    Layout.fillWidth: true
                }
                PlasmaComponents3.Button {
                    text: "cancel"
                    flat: true
                    font.family: sheet.family
                    onClicked: sheet.visible = false
                }
            }
        }
    }

    FolderDialog {
        id: folderDialog
        title: "choose the notes folder"
        onAccepted: {
            const url = String(folderDialog.selectedFolder);
            let path = url.replace(/^file:\/\//, "");
            if (path.length === url.length) {
                return;
            }
            sheet.dirText = decodeURIComponent(path).replace(/\/+$/, "");
        }
    }
}
