import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import QtQuick.Dialogs

import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami

Kirigami.FormLayout {
    id: page

    readonly property var presets: [
        "JetBrains Mono",
        "IBM Plex Mono",
        "DM Mono",
        "Hack",
        "Ubuntu Mono",
        "Ubuntu Sans Mono",
        "DejaVu Sans Mono",
        "Liberation Mono",
        "Noto Sans Mono",
        "monospace"
    ]

    function isHex(s) {
        return /^#[0-9a-fA-F]{6}$/.test(s);
    }

    property alias cfg_fontFamily: fontCombo.editText
    property alias cfg_fontSize: fontSize.value
    property alias cfg_boldText: boldCheck.checked
    property alias cfg_textColor: textColour.text
    property alias cfg_accentColor: accentColour.text
    property alias cfg_bgColor: bgColour.text
    property alias cfg_bgOpacity: opacitySlider.value
    property alias cfg_zenOpacity: zenSlider.value
    property alias cfg_glow: glowCheck.checked
    property alias cfg_scanlines: scanlineCheck.checked
    property alias cfg_textGlow: glowSlider.value
    property alias cfg_frameRadius: radiusSpin.value
    property alias cfg_borderWidth: borderSpin.value
    property alias cfg_themeName: themeApplied.text

    function col(text, fallback) {
        return isHex(text) ? text : fallback;
    }

    // "#RRGGBB" with an alpha channel, for canvas strokes and translucent fills
    function rgba(hex, a) {
        const n = parseInt(String(hex).replace("#", ""), 16);
        return "rgba(" + ((n >> 16) & 255) + "," + ((n >> 8) & 255) + ","
            + (n & 255) + "," + a + ")";
    }

    // ------------------------------------------------------------- theme store
    property ThemeStore themes: ThemeStore {}
    property var themeOptions: []        // [{ name, builtin }] in list order
    property string themeMsg: ""

    function themeIndex(name) {
        for (let i = 0; i < themeOptions.length; ++i) {
            if (themeOptions[i].name === name) {
                return i;
            }
        }
        return 0;
    }

    function themeNameAt(i) {
        return i >= 0 && i < themeOptions.length ? themeOptions[i].name : "";
    }

    function selectedTheme() {
        return themeNameAt(themeCombo.currentIndex);
    }

    function selectionIsBuiltin() {
        const i = themeCombo.currentIndex;
        if (i < 0 || i >= themeOptions.length) {
            return true;
        }
        return themeOptions[i].builtin;
    }

    // the look on screen right now, so "Save as" captures what you see
    function screenTheme() {
        return {
            textColor: textColour.text,
            accentColor: accentColour.text,
            bgColor: bgColour.text,
            bgOpacity: opacitySlider.value,
            zenOpacity: zenSlider.value,
            glow: glowCheck.checked,
            textGlow: Math.round(glowSlider.value),
            scanlines: scanlineCheck.checked,
            frameRadius: radiusSpin.value,
            borderWidth: borderSpin.value
        };
    }

    function applyTheme(name) {
        const t = themes.themeFor(name);
        textColour.text = t.textColor;
        accentColour.text = t.accentColor;
        bgColour.text = t.bgColor;
        opacitySlider.value = t.bgOpacity;
        zenSlider.value = t.zenOpacity;
        glowCheck.checked = t.glow;
        scanlineCheck.checked = t.scanlines;
        glowSlider.value = t.textGlow;
        radiusSpin.value = t.frameRadius;
        borderSpin.value = t.borderWidth;
        themeApplied.text = name;
    }

    function pickTheme(name) {
        const i = themeIndex(name);
        themeCombo.currentIndex = i;
        applyTheme(themeNameAt(i));
    }

    // the rename row stays hidden until Rename is pressed
    property bool renameOpen: false

    // writes the look above into a theme file, then selects it
    function saveUnder(name) {
        page.themes.saveAs(name, page.screenTheme(), function(okFlag, msg) {
            page.themeMsg = msg;
            if (okFlag) {
                page.pickTheme(name);
            }
        });
    }

    // a built-in can never change, so saving one makes "<name> (copy)"
    function doSave() {
        const cur = page.selectedTheme();
        page.saveUnder(page.selectionIsBuiltin()
            ? page.themes.freeName(cur + " (copy)")
            : cur);
    }

    function beginRename() {
        renameName.text = page.selectionIsBuiltin()
            ? page.selectedTheme() + " (copy)"
            : page.selectedTheme();
        page.renameOpen = true;
        renameName.forceActiveFocus();
    }

    // built-in target names are refused by the store; renaming a built-in
    // leaves it alone and creates the copy you typed
    function commitRename() {
        const cur = page.selectedTheme();
        const raw = String(renameName.text).trim();
        if (page.selectionIsBuiltin()) {
            if (page.themes.has(raw)) {
                page.themeMsg = "\"" + raw + "\" already exists.";
                return;
            }
            page.saveUnder(raw);
            page.renameOpen = false;
            return;
        }
        page.themes.rename(cur, raw, function(okFlag, msg) {
            page.themeMsg = msg;
            if (okFlag) {
                page.pickTheme(raw);
                page.renameOpen = false;
            }
        });
    }

    // a file:// url as a local path; urlToPath() is missing in plasmashell
    function pathOf(url) {
        let s = String(url);
        if (s.indexOf("file://") === 0) {
            s = s.slice(7);
        }
        return decodeURIComponent(s);
    }

    Connections {
        target: page.themes
        function onChanged() {
            const keep = page.themeNameAt(themeCombo.currentIndex);
            page.themeOptions = page.themes.options();
            themeCombo.currentIndex = page.themeIndex(keep.length > 0 ? keep : themeApplied.text);
        }
    }

    // holds the applied theme name; hidden, it only carries the kcfg value
    PlasmaComponents3.TextField {
        id: themeApplied
        visible: false
    }

    Item {
        Layout.fillWidth: true
        Layout.preferredHeight: Kirigami.Units.largeSpacing
    }

    RowLayout {
        Layout.fillWidth: true
        Kirigami.Heading {
            level: 3
            text: "Theme"
        }
        PlasmaComponents3.Label {
            text: themes.dir.length > 0 ? "" : "theme folder not reachable"
            color: Kirigami.Theme.neutralTextColor
            font.italic: true
        }
        Item {
            Layout.fillWidth: true
        }
    }

    RowLayout {
        Layout.fillWidth: true
        PlasmaComponents3.Label {
            text: "Look"
        }
        PlasmaComponents3.ComboBox {
            id: themeCombo
            Layout.fillWidth: true
            model: page.themeOptions.map(function(o) {
                return o.builtin ? o.name : o.name + " \u00b7 mine";
            })
            onActivated: function(index) {
                page.pickTheme(page.themeNameAt(index));
                page.renameOpen = false;
            }
        }
        PlasmaComponents3.Button {
            text: "Save"
            onClicked: page.doSave()
        }
        PlasmaComponents3.Button {
            text: "Rename"
            onClicked: page.beginRename()
        }
        PlasmaComponents3.Button {
            text: "Remove"
            visible: !page.selectionIsBuiltin()
            onClicked: page.themes.remove(page.selectedTheme(), function(okFlag, msg) {
                page.themeMsg = msg;
            })
        }
    }

    // only here while renaming: the current name, ready to edit
    RowLayout {
        Layout.fillWidth: true
        visible: page.renameOpen
        PlasmaComponents3.Label {
            text: "Name"
        }
        PlasmaComponents3.TextField {
            id: renameName
            Layout.fillWidth: true
            placeholderText: "built-in names are reserved"
            onAccepted: page.commitRename()
            Keys.onEscapePressed: page.renameOpen = false
        }
        PlasmaComponents3.Button {
            text: "Save"
            onClicked: page.commitRename()
        }
        PlasmaComponents3.Button {
            text: "\u2715"
            flat: true
            onClicked: page.renameOpen = false
        }
    }

    RowLayout {
        Layout.fillWidth: true
        PlasmaComponents3.Label {
            text: page.themeMsg
            visible: page.themeMsg.length > 0
            color: Kirigami.Theme.neutralTextColor
            font.italic: true
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }
        Item {
            Layout.fillWidth: true
        }
        PlasmaComponents3.Button {
            text: "Export\u2026"
            onClicked: {
                exportDialog.fileMode = 1;   // FileDialog.Save
                exportDialog.open();
            }
        }
        PlasmaComponents3.Button {
            text: "Import\u2026"
            onClicked: {
                importDialog.fileMode = 0;   // FileDialog.Open
                importDialog.open();
            }
        }
    }

    // the file pickers: QtQuick.Dialogs, mode set from js because the enums
    // are not reachable from QML here
    FileDialog {
        id: exportDialog
        title: "Export \"" + page.selectedTheme() + "\""
        nameFilters: ["Theme files (*.yaml *.yml)", "All files (*)"]
        defaultSuffix: "yaml"
        currentFolder: page.themes.dir.length > 0
            ? "file://" + page.themes.dir : "file:///"
        onAccepted: page.themes.exportTo(page.pathOf(exportDialog.selectedFile),
            page.selectedTheme(), function(okFlag, msg) {
                page.themeMsg = msg;
            })
    }

    FileDialog {
        id: importDialog
        title: "Import a theme"
        nameFilters: ["Theme files (*.yaml *.yml)", "All files (*)"]
        currentFolder: page.themes.dir.length > 0
            ? "file://" + page.themes.dir : "file:///"
        onAccepted: page.themes.importFrom(page.pathOf(importDialog.selectedFile),
            function(okFlag, msg) {
                page.themeMsg = msg;
            })
    }

    Item {
        Layout.fillWidth: true
        Layout.preferredHeight: Kirigami.Units.largeSpacing
    }

    RowLayout {
        Layout.fillWidth: true
        Kirigami.Heading {
            level: 3
            text: "Terminal"
        }
        Item {
            Layout.fillWidth: true
        }
    }

    RowLayout {
        Layout.fillWidth: true
        PlasmaComponents3.Label {
            text: "Font"
        }
        PlasmaComponents3.ComboBox {
            id: fontCombo
            Layout.fillWidth: true
            editable: true
            model: page.presets
            // selection always mirrors the text, so a value written by the
            // config system highlights its entry and a typed one does not
            currentIndex: model.indexOf(editText)
            onEditTextChanged: {
                if (editText.length > 0 && model.indexOf(editText) < 0) {
                    const extended = page.presets.concat([editText]);
                    fontCombo.model = extended;
                    Qt.callLater(function() {
                        fontCombo.currentIndex = extended.indexOf(fontCombo.editText);
                    });
                }
            }
        }
        PlasmaComponents3.SpinBox {
            id: fontSize
            from: 6
            to: 48
            Layout.preferredWidth: Kirigami.Units.gridUnit * 5
        }
        PlasmaComponents3.CheckBox {
            id: boldCheck
            text: "Bold"
        }
    }

    RowLayout {
        Layout.fillWidth: true
        PlasmaComponents3.Label {
            text: "Text"
        }
        Rectangle {
            width: Kirigami.Units.gridUnit * 2
            height: Kirigami.Units.gridUnit * 2
            radius: 2
            border.width: 1
            border.color: Kirigami.Theme.neutralTextColor
            color: page.isHex(textColour.text) ? textColour.text : "transparent"
        }
        PlasmaComponents3.TextField {
            id: textColour
            Layout.fillWidth: true
            placeholderText: "#8FF7D4"
        }
    }

    RowLayout {
        Layout.fillWidth: true
        PlasmaComponents3.Label {
            text: "Accent"
        }
        Rectangle {
            width: Kirigami.Units.gridUnit * 2
            height: Kirigami.Units.gridUnit * 2
            radius: 2
            border.width: 1
            border.color: Kirigami.Theme.neutralTextColor
            color: page.isHex(accentColour.text) ? accentColour.text : "transparent"
        }
        PlasmaComponents3.TextField {
            id: accentColour
            Layout.fillWidth: true
            placeholderText: "#39E6C8"
        }
    }

    RowLayout {
        Layout.fillWidth: true
        PlasmaComponents3.Label {
            text: "Backdrop"
        }
        Rectangle {
            width: Kirigami.Units.gridUnit * 2
            height: Kirigami.Units.gridUnit * 2
            radius: 2
            border.width: 1
            border.color: Kirigami.Theme.neutralTextColor
            color: page.isHex(bgColour.text) ? bgColour.text : "transparent"
        }
        PlasmaComponents3.TextField {
            id: bgColour
            Layout.fillWidth: true
            placeholderText: "#060A0F"
        }
    }

    RowLayout {
        Layout.fillWidth: true
        PlasmaComponents3.Label {
            text: "Opacity"
        }
        PlasmaComponents3.Slider {
            id: opacitySlider
            Layout.fillWidth: true
            from: 0.05
            to: 1.0
            stepSize: 0.01
        }
        PlasmaComponents3.Label {
            text: Math.round(opacitySlider.value * 100) + "%"
        }
    }

    RowLayout {
        Layout.fillWidth: true
        PlasmaComponents3.Label {
            text: "Eye tab opacity"
        }
        PlasmaComponents3.Slider {
            id: zenSlider
            Layout.fillWidth: true
            from: 0.0
            to: 1.0
            stepSize: 0.01
        }
        PlasmaComponents3.Label {
            text: Math.round(zenSlider.value * 100) + "%"
        }
    }

    RowLayout {
        Layout.fillWidth: true
        PlasmaComponents3.Label {
            text: "Text bloom"
        }
        PlasmaComponents3.Slider {
            id: glowSlider
            Layout.fillWidth: true
            from: 0
            to: 100
            stepSize: 5
        }
        PlasmaComponents3.Label {
            text: Math.round(glowSlider.value)
        }
    }

    RowLayout {
        PlasmaComponents3.CheckBox {
            id: glowCheck
            text: "Panel edge glow"
        }
        PlasmaComponents3.CheckBox {
            id: scanlineCheck
            text: "Scanlines"
        }
    }

    RowLayout {
        Layout.fillWidth: true
        PlasmaComponents3.Label {
            text: "Corner radius"
        }
        PlasmaComponents3.SpinBox {
            id: radiusSpin
            from: 0
            to: 24
        }
        PlasmaComponents3.Label {
            text: "Border"
        }
        PlasmaComponents3.SpinBox {
            id: borderSpin
            from: 0
            to: 6
        }
        Item {
            Layout.fillWidth: true
        }
    }

    Item {
        Layout.fillWidth: true
        Layout.preferredHeight: Kirigami.Units.largeSpacing
    }

    RowLayout {
        Kirigami.Heading {
            level: 3
            text: "Preview"
        }
        Item {
            Layout.fillWidth: true
        }
    }

    // The same chrome the widget draws: translucent frame with the configured
    // radius and border, accent halo, scanlines, a tab strip with the neon
    // underline and the heading plus todo lines of a note. A plain Column holds
    // the content - a ColumnLayout in a FormLayout row collapsed its rows - and
    // it scrolls inside a fixed box, so a big font never gets cut off.
    Rectangle {
        id: previewHost

        // A FormLayout row only copies its width onto the item (see the
        // container's onWidthChanged), so the box has to carry its own height -
        // Layout.preferredHeight alone reserves the gap but leaves us 0 px tall.
        readonly property real boxHeight: Kirigami.Units.largeSpacing * 2 + 260
        height: boxHeight
        implicitHeight: boxHeight
        Layout.fillWidth: true
        Layout.preferredHeight: boxHeight
        color: "transparent"
        clip: true

        MultiEffect {
            anchors.fill: previewFrame
            anchors.margins: -10
            source: previewFrame
            blurEnabled: true
            blur: 0.6
            blurMax: 14
            opacity: glowCheck.checked ? 0.35 : 0
            z: -1
        }

        Rectangle {
            id: previewFrame
            anchors.fill: parent
            radius: radiusSpin.value
            color: page.rgba(page.col(bgColour.text, "#060A0F"),
                Math.max(0.05, opacitySlider.value))
            border.width: borderSpin.value
            border.color: page.rgba(page.col(accentColour.text, "#39E6C8"), 0.55)
            clip: true

            Canvas {
                anchors.fill: parent
                anchors.margins: 1
                property string tint: page.rgba(page.col(accentColour.text, "#39E6C8"), 0.055)
                opacity: scanlineCheck.checked ? 0.35 : 0
                onTintChanged: requestPaint()
                onOpacityChanged: requestPaint()
                onPaint: {
                    const ctx = getContext("2d");
                    ctx.reset();
                    if (!scanlineCheck.checked) {
                        return;
                    }
                    ctx.strokeStyle = tint;
                    ctx.lineWidth = 1;
                    for (let y = 1.5; y < height; y += 3) {
                        ctx.beginPath();
                        ctx.moveTo(0, y);
                        ctx.lineTo(width, y);
                        ctx.stroke();
                    }
                }
            }
        }

        Flickable {
            id: pvScroll
            anchors.fill: parent
            anchors.margins: Kirigami.Units.largeSpacing
            contentWidth: width
            contentHeight: previewCol.height
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: previewCol
                width: Math.max(40, pvScroll.width)
                spacing: Kirigami.Units.smallSpacing

            // tab strip: the selected tab carries the neon underline
            Item {
                id: pvStrip
                width: previewCol.width
                height: pvTabs.height + Kirigami.Units.smallSpacing

                Row {
                    id: pvTabs
                    spacing: Kirigami.Units.largeSpacing
                    Repeater {
                        model: ["\u25c9", "notes", "+"]
                        Item {
                            width: Math.max(pvTab.implicitWidth, Kirigami.Units.gridUnit)
                            height: pvTab.implicitHeight + 3
                            PlasmaComponents3.Label {
                                id: pvTab
                                text: modelData
                                color: index === 1 ? page.col(accentColour.text, "#39E6C8")
                                    : page.rgba(page.col(textColour.text, "#8FF7D4"), 0.55)
                                font.family: fontCombo.displayText
                                font.pointSize: Math.max(7, fontSize.value - 1)
                                font.bold: index === 1
                            }
                            Rectangle {
                                anchors.bottom: parent.bottom
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: pvTab.implicitWidth
                                height: 2
                                radius: 1
                                color: page.col(accentColour.text, "#39E6C8")
                                opacity: index === 1 ? 1 : 0.18
                            }
                        }
                    }
                }
            }

            Item {
                width: previewCol.width
                height: pvHead.implicitHeight

                MultiEffect {
                    anchors.fill: parent
                    anchors.margins: -6
                    source: pvHead
                    blurEnabled: true
                    blur: 0.6
                    blurMax: 16
                    opacity: glowSlider.value / 100 * 0.8
                }
                PlasmaComponents3.Label {
                    id: pvHead
                    width: parent.width
                    text: "> PREVIEW"
                    color: page.col(accentColour.text, "#39E6C8")
                    font.family: fontCombo.displayText
                    font.pointSize: fontSize.value
                    font.bold: true
                    font.letterSpacing: 1.5
                }
            }

            Item {
                width: previewCol.width
                height: pvBody.implicitHeight

                MultiEffect {
                    anchors.fill: parent
                    anchors.margins: -6
                    source: pvBody
                    blurEnabled: true
                    blur: 0.5
                    blurMax: 12
                    opacity: glowSlider.value / 100 * 0.7
                }
                PlasmaComponents3.Label {
                    id: pvBody
                    width: parent.width
                    text: "- [x] sharp and readable\n- [ ] tweak me in the config\n" + "- [ ] scroll me when the font is large"
                    color: page.col(textColour.text, "#8FF7D4")
                    font.family: fontCombo.displayText
                    font.pointSize: fontSize.value
                    font.bold: boldCheck.checked
                }
            }
            }
        }

        PlasmaComponents3.ScrollBar {
            anchors.right: parent.right
            anchors.rightMargin: 2
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            visible: previewCol.height > pvScroll.height + 1
            size: Math.max(0.06, pvScroll.height / Math.max(1, previewCol.height))
            position: pvScroll.visibleArea.yPosition
            onPositionChanged: {
                if (pressed) {
                    pvScroll.contentY = position * previewCol.height;
                }
            }
        }
    }
}
