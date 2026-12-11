// Neon Notes - a markdown sticky note that lives in a git repo.
//
// The applet keeps a list of open files (tab order) in the configuration, one
// NoteView that shows whichever tab is selected, and a git layer that adopts
// every file it is given. There is no process or file API in QML, so all disk
// and git traffic goes through FileStore/Exec, which drive the Plasma
// "executable" data engine one shell command at a time.
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects

import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.plasmoid

import "../code/neonmd.js" as MD

PlasmoidItem {
    id: root

    // ---------------------------------------------------------------- theme
    readonly property color accent: validColor(Plasmoid.configuration.accentColor, "#39E6C8")
    readonly property color body: validColor(Plasmoid.configuration.textColor, "#8FF7D4")
    readonly property color backdrop: validColor(Plasmoid.configuration.bgColor, "#060A0F")
    readonly property string mono: Plasmoid.configuration.fontFamily.length > 0
        ? Plasmoid.configuration.fontFamily : "JetBrains Mono"

    function validColor(c, fallback) {
        return /^#[0-9a-fA-F]{6}$/.test(c) ? c : fallback;
    }
    function alpha(c, a) {
        return Qt.rgba(c.r, c.g, c.b, a);
    }

    // ---------------------------------------------------------------- state
    // activeSlot is display independent: 0 = nothing shown (the eye/zen view),
    // 1..n = the n-th entry of `tabs`
    property int activeSlot: 0
    // transient message for the footer line; cleared by statusTimer so the row
    // goes back to just file, save state and mode
    property string statusText: ""

    onStatusTextChanged: if (statusText.length > 0) {
        statusTimer.restart();
    }

    Timer {
        id: statusTimer
        interval: 6000
        onTriggered: root.statusText = ""
    }

    // path -> label taken from the "> heading" first line, "" when there is none
    property var tabLabels: ({})

    // folder of the last dialog, plus $HOME as its fallback; the folder is
    // remembered across restarts and only reused while it still exists
    property string homeDir: ""
    readonly property string lastDir: Plasmoid.configuration.lastDir
    property string probeDir: ""      // folder whose stat() answer is awaited

    // git bookkeeping: text that changed since the last commit attempt
    property bool gitDirty: false
    property int gitBusy: 0

    // short lived flows
    property var pendingRename: null   // { path, label } waiting for a read
    property var renameWrites: ({})    // paths whose rename write is in flight
    property string pendingSeed: ""    // new file written, waiting to be adopted
    property var repSetHeading: null   // bridge into the view's setHeading()
    property var repPrepareRename: null // bridge into the rename row's field
    property var repPrepareClose: null  // bridge into the close row's label
    property string tabActionPath: "" // the tab the inline actions are about
    property string tabMode: ""       // "", "actions", "rename", "close"

    // the answer to the folder probe decides where the dialog opens
    property Connections dirProbe: Connections {
        target: root.store

        function onDirState(path, isDir, exists) {
            if (root.probeDir.length === 0 || path !== root.probeDir) {
                return;
            }
            root.probeDir = "";
            sheet.open(exists && isDir ? path : root.homeDir);
        }
    }

    // ------------------------------------------------------------ io plumbing
    property Exec exec: Exec {}
    property FileStore store: FileStore { exec: root.exec }
    property GitCtl git: GitCtl {
        store: root.store
        authorName: Plasmoid.configuration.gitUserName
        authorEmail: Plasmoid.configuration.gitUserEmail
        onActivity: function(text) {
            root.statusText = text;
        }
    }

    // absolute paths of the open files, in tab order
    readonly property var tabs: {
        try {
            const parsed = JSON.parse(Plasmoid.configuration.files);
            return Array.isArray(parsed) ? parsed : [];
        } catch (e) {
            return [];
        }
    }

    readonly property string currentPath: root.activeSlot >= 1 && root.activeSlot <= tabs.length
        ? String(tabs[root.activeSlot - 1])
        : ""

    onTabsChanged: {
        if (root.activeSlot > root.tabs.length) {
            root.activeSlot = root.tabs.length;
        }
        root.refreshLabels();
    }
    onActiveSlotChanged: Plasmoid.configuration.activeTab = root.activeSlot

    // ---------------------------------------------------------------- helpers
    function pathList() {
        return root.tabs.map(function(p) {
            return String(p);
        });
    }

    function setFiles(list) {
        Plasmoid.configuration.files = JSON.stringify(list);
    }

    function dirOf(path) {
        const p = String(path);
        const i = p.lastIndexOf("/");
        return i > 0 ? p.substring(0, i) : "";
    }

    function baseName(path) {
        const name = String(path).substring(String(path).lastIndexOf("/") + 1);
        return name.replace(/\.(md|markdown|txt)$/i, "");
    }

    function pickSlot(slot) {
        let s = Math.round(Number(slot));
        if (isNaN(s)) {
            return;
        }
        if (Plasmoid.configuration.hideZenTab && s === 0) {
            s = 1;
        }
        root.activeSlot = Math.max(0, Math.min(s, root.tabs.length));
    }

    // the label map is replaced wholesale so the tab bar sees a real change
    function setLabel(path, label) {
        const cur = root.tabLabels[path] === undefined ? "" : String(root.tabLabels[path]);
        if (cur === String(label)) {
            return;
        }
        const next = {};
        for (const key in root.tabLabels) {
            next[key] = root.tabLabels[key];
        }
        next[path] = label;
        root.tabLabels = next;
    }

    // headings of the tabs we are not looking at come from disk
    function refreshLabels() {
        for (let i = 0; i < root.tabs.length; ++i) {
            const p = String(root.tabs[i]);
            if (p !== root.currentPath) {
                root.store.read(p);
            }
        }
    }

    function openSheet() {
        const last = root.lastDir;
        if (last.length === 0) {
            sheet.open(root.homeDir);
            return;
        }
        // a folder that has been moved or deleted since would leave the file
        // list empty for no visible reason, so it is checked first
        root.probeDir = last;
        root.store.stat(last);
    }

    // ------------------------------------------------------------- tab actions
    // The actions live in a row under the tab bar instead of a popup menu: a
    // popup opened by an inactive desktop applet can be dismissed again before
    // it is ever drawn, while the strip itself is always painted.
    function openTabActions(path) {
        if (root.tabMode === "actions" && root.tabActionPath === path) {
            root.dismissTabActions();
            return;
        }
        root.tabActionPath = path;
        root.tabMode = "actions";
    }

    function dismissTabActions() {
        root.tabMode = "";
        root.tabActionPath = "";
    }

    function beginRename(path) {
        root.tabActionPath = path;
        const stored = root.tabLabels[path] === undefined ? "" : String(root.tabLabels[path]);
        const label = stored.length > 0 ? stored : root.baseName(path);
        root.tabMode = "rename";
        if (root.repPrepareRename !== null) {
            root.repPrepareRename(label);
        }
    }

    function applyRename(rawLabel) {
        const path = root.tabActionPath;
        const label = String(rawLabel).trim();
        root.dismissTabActions();
        if (path.length === 0 || label.length === 0) {
            return;
        }
        if (path === root.currentPath) {
            if (root.repSetHeading !== null) {
                root.repSetHeading(path, label);
            }
            root.setLabel(path, label);
            root.gitDirty = true;
            return;
        }
        // not the visible file: read it, rewrite its first line, write it back
        root.pendingRename = { path: path, label: label };
        root.store.read(path);
    }

    function beginClose(path) {
        root.tabActionPath = path;
        root.tabMode = "close";
        if (root.repPrepareClose !== null) {
            root.repPrepareClose("close the tab \u201c" + root.baseName(path)
                + "\u201d? the file stays on disk and in git.");
        }
    }

    // closing a tab never touches the file
    function applyClose() {
        const path = root.tabActionPath;
        root.dismissTabActions();
        const list = root.pathList();
        const idx = list.indexOf(path);
        if (idx < 0) {
            return;
        }
        list.splice(idx, 1);
        const slot = idx + 1;
        const next = {};
        for (const key in root.tabLabels) {
            if (key !== path) {
                next[key] = root.tabLabels[key];
            }
        }
        root.tabLabels = next;

        root.setFiles(list);
        if (root.activeSlot === slot) {
            root.activeSlot = Math.min(slot, list.length);
        } else if (root.activeSlot > slot) {
            root.activeSlot = root.activeSlot - 1;
        }
        root.statusText = "tab closed";
    }

    // the add dialog hands back a path; everything else follows from here
    function addFile(path, isNew) {
        path = String(path);
        if (path.length === 0) {
            return;
        }
        const dir = root.dirOf(path);
        Plasmoid.configuration.lastDir = dir;

        const list = root.pathList();
        if (list.indexOf(path) < 0) {
            list.push(path);
            root.setFiles(list);
        }
        root.activeSlot = list.indexOf(path) + 1;
        root.store.read(path);

        if (!isNew) {
            root.git.adopt(dir, path, false, function(ok, msg) {
                root.statusText = "git: " + msg;
            });
            return;
        }

        // a brand new note gets a heading and one open task to start from
        const seed = "> " + root.baseName(path) + "\n\n- [ ] first task\n";
        root.pendingSeed = path;
        root.store.dispatch("/bin/mkdir -p " + root.store.shq(dir),
            function(stdout, stderr, rc) {
                if (rc !== 0) {
                    root.pendingSeed = "";
                    root.statusText = "cannot create folder";
                    return;
                }
                root.store.write(path, seed);
            });
    }

    // ------------------------------------------------------------------- git
    // one commit per folder that holds open files, only when something changed
    function flushCommits() {
        if (root.gitBusy > 0) {
            return;
        }
        const dirs = {};
        for (let i = 0; i < root.tabs.length; ++i) {
            const p = String(root.tabs[i]);
            const d = root.dirOf(p);
            if (d.length === 0) {
                continue;
            }
            if (dirs[d] === undefined) {
                dirs[d] = [];
            }
            dirs[d].push(p);
        }
        const keys = Object.keys(dirs);
        if (keys.length === 0) {
            return;
        }
        root.gitDirty = false;
        root.gitBusy = keys.length;
        for (let k = 0; k < keys.length; ++k) {
            const dir = keys[k];
            root.git.commit(dir, dirs[dir], root.git.stamp("autosave"), function(ok) {
                if (ok && Plasmoid.configuration.autoPush) {
                    root.git.push(dir, function() {
                        root.finishFlush();
                    });
                    return;
                }
                root.finishFlush();
            });
        }
    }

    function finishFlush() {
        root.gitBusy = Math.max(0, root.gitBusy - 1);
    }

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    Plasmoid.title: "Neon Notes"
    switchWidth: Kirigami.Units.gridUnit * 18
    switchHeight: Kirigami.Units.gridUnit * 14

    fullRepresentation: Item {
        id: panel

        // the eye tab and a rolled-up panel both fade the backdrop back, so a
        // widget that is only a tab strip reads as desktop furniture
        property real targetOpacity: (panel.rolledUp
            || (root.activeSlot === 0 && !Plasmoid.configuration.hideZenTab))
            ? Plasmoid.configuration.zenOpacity : Plasmoid.configuration.bgOpacity

        // ------------------------------------------------------------- roll up
        // Rolling up only changes the height of this frame, never the geometry
        // the containment gave the applet, so the icons behind it do not move.
        // Anchoring the shrinking frame to one edge is what decides whether the
        // tab strip stays at the top or at the bottom of that reserved space.
        readonly property bool rollToBottom: Plasmoid.configuration.rollDirection === "bottom"
        readonly property bool rolledUp: Plasmoid.configuration.rolledUp
        readonly property real stripHeight: stripHost.height
            + Kirigami.Units.largeSpacing * 2
        readonly property real frameHeight: rolledUp
            ? Math.max(24, stripHeight)
            : Math.max(stripHeight, height)

        Rectangle {
            id: frame
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: panel.rollToBottom ? undefined : parent.top
            anchors.bottom: panel.rollToBottom ? parent.bottom : undefined
            height: panel.frameHeight
            clip: true
            radius: 3
            color: root.alpha(root.backdrop, panel.targetOpacity)
            border.width: 1
            // the frame does not announce the edit mode: a colour change here
            // read as a blue box around the note and the footer already says
            // whether the pane is in view or edit state
            border.color: root.alpha(root.accent, 0.55)
            Behavior on color { ColorAnimation { duration: 220; easing.type: Easing.OutCubic } }
            Behavior on border.color { ColorAnimation { duration: 180 } }
            Behavior on height { NumberAnimation { duration: 260; easing.type: Easing.InOutCubic } }
        }

        // neon halo: blurred copy of the border, no shader cost on the text
        MultiEffect {
            source: frame
            anchors.fill: frame
            blurEnabled: true
            blur: 0.6
            blurMax: 14
            opacity: Plasmoid.configuration.glow ? 0.35 : 0.0
            z: -1
        }

        // faint CRT scanlines, drawn once per resize
        Canvas {
            id: scan
            anchors.fill: frame
            anchors.margins: 1
            opacity: Plasmoid.configuration.scanlines ? 0.35 : 0.0
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                ctx.strokeStyle = root.alpha(root.accent, 0.055);
                ctx.lineWidth = 1;
                for (let y = 0.5; y < height; y += 3) {
                    ctx.beginPath();
                    ctx.moveTo(0, y);
                    ctx.lineTo(width, y);
                    ctx.stroke();
                }
            }
        }

        // the note lives in a host that mirrors the frame and clips it, so a
        // rolled-up panel really shows nothing but the tab strip while the
        // geometry the containment gave the applet stays exactly as it was
        Item {
            id: bodyClip
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: panel.rollToBottom ? undefined : parent.top
            anchors.bottom: panel.rollToBottom ? parent.bottom : undefined
            height: panel.frameHeight
            clip: true
            Behavior on height {
                NumberAnimation { duration: 260; easing.type: Easing.InOutCubic }
            }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Kirigami.Units.largeSpacing
            spacing: 0

            // ------------------------------------------------------ tab strip
            ColumnLayout {
                id: stripHost
                Layout.fillWidth: true
                spacing: Kirigami.Units.smallSpacing

                // the action rows are declared in this scope, so they hand their
                // items to the root functions that fill them in: an id inside
                // fullRepresentation is invisible - and fatal - at root scope
                Component.onCompleted: {
                    root.repPrepareRename = function(label) {
                        renameField.text = label;
                        renameField.select(0, label.length);
                    };
                    root.repPrepareClose = function(message) {
                        closeText.text = message;
                    };
                }

                RowLayout {
                    id: tabStrip
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.smallSpacing

                    TabBar {
                        id: tabBar
                        Layout.fillWidth: true
                        paths: root.tabs
                        labels: root.tabLabels
                        activeSlot: root.activeSlot
                        showZen: !Plasmoid.configuration.hideZenTab
                        accent: root.accent
                        fg: root.body
                        family: root.mono
                        pointSize: Math.max(8, Plasmoid.configuration.fontSize - 2)

                        onTabPicked: function(slot) {
                            root.pickSlot(slot);
                        }
                        onAddRequested: root.openSheet()
                        onActionsRequested: function(path) {
                            root.openTabActions(path);
                        }
                    }

                    // the roll-up control lives where the status text used to
                    // be, so the strip costs one line and nothing more
                    PlasmaComponents3.Button {
                        id: rollButton
                        Layout.preferredWidth: implicitContentWidth + Kirigami.Units.smallSpacing * 2
                        flat: true
                        text: panel.rollToBottom
                            ? (panel.rolledUp ? "\u25B4" : "\u25BE")
                            : (panel.rolledUp ? "\u25BE" : "\u25B4")
                        font.family: root.mono
                        font.pointSize: Math.max(8, Plasmoid.configuration.fontSize - 1)
                        // Controls.Button has no `color`; the glyph colour goes on
                        // the content item instead.
                        contentItem: PlasmaComponents3.Label {
                            text: rollButton.text
                            color: root.alpha(root.body, 0.7)
                            font: rollButton.font
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                        Accessible.name: panel.rolledUp ? "roll the panel down" : "roll the panel up"
                        onClicked: Plasmoid.configuration.rolledUp = !Plasmoid.configuration.rolledUp
                    }
                }

                // ------------------------------------ inline tab action rows
                RowLayout {
                    id: actionRow
                    Layout.fillWidth: true
                    visible: root.tabMode === "actions"
                    spacing: Kirigami.Units.smallSpacing

                    PlasmaComponents3.Label {
                        text: tabBar.labelFor(root.tabActionPath)
                        color: root.accent
                        font.family: root.mono
                        font.bold: true
                        font.letterSpacing: 1
                        font.pointSize: Math.max(8, Plasmoid.configuration.fontSize - 2)
                        elide: Text.ElideRight
                        Layout.maximumWidth: Kirigami.Units.gridUnit * 10
                    }

                    PlasmaComponents3.Button {
                        text: "rename"
                        font.family: root.mono
                        font.pointSize: Math.max(8, Plasmoid.configuration.fontSize - 2)
                        onClicked: root.beginRename(root.tabActionPath)
                    }

                    PlasmaComponents3.Button {
                        text: "close tab"
                        font.family: root.mono
                        font.pointSize: Math.max(8, Plasmoid.configuration.fontSize - 2)
                        onClicked: root.beginClose(root.tabActionPath)
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    PlasmaComponents3.Button {
                        flat: true
                        text: "\u2715"
                        font.family: root.mono
                        Accessible.name: "dismiss"
                        onClicked: root.dismissTabActions()
                    }
                }

                RowLayout {
                    id: renameRow
                    Layout.fillWidth: true
                    visible: root.tabMode === "rename"
                    spacing: Kirigami.Units.smallSpacing

                    PlasmaComponents3.Label {
                        text: "name \u2192 \u201cheading\u201d line"
                        color: root.alpha(root.body, 0.45)
                        font.family: root.mono
                        font.pointSize: Math.max(7, Plasmoid.configuration.fontSize - 3)
                    }

                    PlasmaComponents3.TextField {
                        id: renameField
                        Layout.fillWidth: true
                        color: root.body
                        font.family: root.mono
                        font.pointSize: Plasmoid.configuration.fontSize
                        onAccepted: root.applyRename(text)
                        Keys.onEscapePressed: root.dismissTabActions()
                    }

                    PlasmaComponents3.Button {
                        text: "save"
                        font.family: root.mono
                        font.pointSize: Math.max(8, Plasmoid.configuration.fontSize - 2)
                        onClicked: root.applyRename(renameField.text)
                    }

                    PlasmaComponents3.Button {
                        flat: true
                        text: "\u2715"
                        font.family: root.mono
                        Accessible.name: "cancel rename"
                        onClicked: root.dismissTabActions()
                    }

                    // a desktop applet window is usually inactive, so one
                    // forceActiveFocus() rarely sticks; retry until it does
                    Timer {
                        id: renameFocus
                        interval: 120
                        repeat: true
                        running: renameRow.visible
                        onTriggered: {
                            if (renameField.activeFocus) {
                                renameFocus.stop();
                            } else {
                                renameField.forceActiveFocus();
                            }
                        }
                    }
                }

                RowLayout {
                    id: closeRow
                    Layout.fillWidth: true
                    visible: root.tabMode === "close"
                    spacing: Kirigami.Units.smallSpacing

                    PlasmaComponents3.Label {
                        id: closeText
                        Layout.fillWidth: true
                        text: "close this tab?"
                        elide: Text.ElideRight
                        color: root.body
                        font.family: root.mono
                        font.pointSize: Math.max(8, Plasmoid.configuration.fontSize - 2)
                    }

                    PlasmaComponents3.Button {
                        text: "keep it"
                        font.family: root.mono
                        font.pointSize: Math.max(8, Plasmoid.configuration.fontSize - 2)
                        onClicked: root.dismissTabActions()
                    }

                    PlasmaComponents3.Button {
                        text: "close tab"
                        font.family: root.mono
                        font.pointSize: Math.max(8, Plasmoid.configuration.fontSize - 2)
                        onClicked: root.applyClose()
                    }
                }

                Rectangle {
                    id: separator
                    Layout.fillWidth: true
                    height: 1
                    color: root.alpha(root.accent, 0.35)
                }
            }

            // ------------------------------------------------------- body
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                // the body host is clipped by bodyClip, but the text glow is a
                // layer effect and a layer can bleed past its ancestor clip,
                // so the rolled-up state also fades the whole note out: only
                // the tab strip survives, which is what rolling up means
                opacity: panel.rolledUp ? 0 : 1
                Behavior on opacity {
                    NumberAnimation { duration: 200; easing.type: Easing.InOutCubic }
                }

                NoteView {
                    id: note
                    anchors.fill: parent
                    visible: root.currentPath.length > 0
                    store: root.store
                    path: root.currentPath
                    fg: root.body
                    backdrop: root.backdrop
                    accent: root.accent
                    family: root.mono
                    pointSize: Plasmoid.configuration.fontSize
                    boldText: Plasmoid.configuration.boldText
                    textGlow: Plasmoid.configuration.textGlow
                    watchMs: Plasmoid.configuration.watchIntervalMs
                    status: root.statusText

                    // the tab follows the file's "&gt; heading" line, which only
                    // changes when the file is (re)read or renamed
                    onHeadingChanged: {
                        if (root.currentPath.length > 0) {
                            root.setLabel(root.currentPath, note.heading);
                        }
                    }

                    Component.onCompleted: {
                        root.repSetHeading = function(path, label) {
                            if (path === note.path) {
                                note.setHeading(label);
                            }
                        };
                    }

                    onExternallyChanged: root.statusText = "external edit"
                }

                // the zen tab shows nothing at all; only a widget with no
                // files at all asks to be given one
                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: Kirigami.Units.largeSpacing
                    visible: root.tabs.length === 0

                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter
                        width: Kirigami.Units.gridUnit * 3
                        height: Kirigami.Units.gridUnit * 3
                        radius: 3
                        color: hover.pressed ? root.alpha(root.accent, 0.28)
                            : hover.hovered ? root.alpha(root.accent, 0.18) : "transparent"
                        border.width: 1
                        border.color: root.alpha(root.accent, 0.7)

                        PlasmaComponents3.Label {
                            anchors.centerIn: parent
                            text: "+"
                            color: root.accent
                            font.family: root.mono
                            font.bold: true
                            font.pointSize: Plasmoid.configuration.fontSize + 6
                        }

                        HoverHandler {
                            id: hover
                            cursorShape: Qt.PointingHandCursor
                        }

                        TapHandler {
                            onTapped: root.openSheet()
                        }
                    }

                    PlasmaComponents3.Label {
                        Layout.alignment: Qt.AlignHCenter
                        text: "no file open"
                        color: root.alpha(root.body, 0.6)
                        font.family: root.mono
                        font.pointSize: Plasmoid.configuration.fontSize
                    }

                    PlasmaComponents3.Label {
                        Layout.alignment: Qt.AlignHCenter
                        text: "pick a folder and a markdown file"
                        color: root.alpha(root.body, 0.35)
                        font.family: root.mono
                        font.pointSize: Math.max(7, Plasmoid.configuration.fontSize - 2)
                    }
                }
            }
        }
        }
    }

    // ------------------------------------------------------------ add a file
    AddFileSheet {
        id: sheet
        git: root.git
        accent: root.accent
        fg: root.body
        backdrop: root.backdrop
        family: root.mono
        pointSize: Plasmoid.configuration.fontSize

        onChosen: function(path, isNew) {
            root.addFile(path, isNew);
        }
    }

    // ------------------------------------------------------------- io signals
    Connections {
        target: root.store

        function onFileRead(p, ok, text) {
            p = String(p);
            if (root.pendingRename !== null && root.pendingRename.path === p) {
                const label = root.pendingRename.label;
                root.pendingRename = null;
                if (!ok) {
                    root.statusText = "cannot rename: unreadable";
                    return;
                }
                root.renameWrites[p] = true;
                root.store.write(p, MD.setHeadingLabel(text, label));
                return;
            }
            if (ok && root.pathList().indexOf(p) >= 0) {
                root.setLabel(p, MD.headingLabel(text));
            }
        }

        function onFileWritten(p, ok, error) {
            p = String(p);
            if (!ok) {
                return;
            }
            if (root.renameWrites[p] === true) {
                delete root.renameWrites[p];
                root.store.read(p);
            }
            if (root.pathList().indexOf(p) >= 0) {
                root.gitDirty = true;
            }
            if (root.pendingSeed === p) {
                root.pendingSeed = "";
                root.git.adopt(root.dirOf(p), p, true, function(gok, msg) {
                    root.statusText = "git: " + msg;
                });
            }
        }
    }

    // headings of the other tabs are re-read from disk, in case they changed
    Timer {
        id: labelPoll
        interval: 10000
        repeat: true
        running: root.tabs.length > 1
        onTriggered: root.refreshLabels()
    }

    Timer {
        id: commitTimer
        interval: Math.max(1, Plasmoid.configuration.commitIntervalMinutes) * 60000
        repeat: true
        running: Plasmoid.configuration.autoCommit && root.tabs.length > 0
        onTriggered: {
            if (root.gitDirty) {
                root.flushCommits();
            }
        }
    }

    Component.onCompleted: {
        let slot = Number(Plasmoid.configuration.activeTab);
        if (isNaN(slot)) {
            slot = 0;
        }
        slot = Math.max(0, Math.min(Math.round(slot), root.tabs.length));
        if (Plasmoid.configuration.hideZenTab && slot === 0 && root.tabs.length > 0) {
            slot = 1;
        }
        root.activeSlot = slot;

        root.store.dispatch("/bin/echo $HOME", function(stdout, stderr, rc) {
            if (rc === 0) {
                root.homeDir = String(stdout).trim();
                if (root.tabs.length === 0 && !sheet.visible) {
                    sheet.open(root.homeDir);
                }
            }
        });
    }

    compactRepresentation: Item {
        PlasmaComponents3.Label {
            anchors.centerIn: parent
            text: "NEON"
            color: root.accent
            font.family: root.mono
            font.bold: true
            font.letterSpacing: 1
        }
    }
}
