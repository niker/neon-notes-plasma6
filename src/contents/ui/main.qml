import QtQuick
import QtQuick.Layouts
import QtQuick.Effects

import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.plasmoid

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

    // runtime state; activeSlot is display independent: 0 = nothing shown
    // (the eye/zen view), 1..n = the n-th entry of `tabs`
    property int activeSlot: 0
    property string statusText: ""

    // ------------------------------------------------------------ io plumbing
    property Exec exec: Exec {}
    property FileStore store: FileStore { exec: root.exec }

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
        if (root.activeSlot > tabs.length) {
            root.activeSlot = tabs.length;
        }
    }

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    Plasmoid.title: "Neon Notes"
    switchWidth: Kirigami.Units.gridUnit * 18
    switchHeight: Kirigami.Units.gridUnit * 14

    fullRepresentation: Item {
        id: panel

        // the eye/zen tab will drive this; normal opacity comes from config
        property real targetOpacity: Plasmoid.configuration.bgOpacity

        Rectangle {
            id: frame
            anchors.fill: parent
            radius: 3
            color: alpha(root.backdrop, panel.targetOpacity)
            border.width: 1
            border.color: alpha(root.accent, 0.55)
            Behavior on color { ColorAnimation { duration: 220; easing.type: Easing.OutCubic } }
        }

        // neon halo: blurred copy of the border, no shader cost on the text
        MultiEffect {
            source: frame
            anchors.fill: frame
            blurEnabled: true
            blur: 0.7
            blurMax: 24
            opacity: Plasmoid.configuration.glow ? 0.5 : 0.0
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

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Kirigami.Units.largeSpacing
            spacing: 0

            // ------------------------------------------------------ header
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: Kirigami.Units.gridUnit * 1.4

                PlasmaComponents3.Label {
                    text: "NEON NOTES"
                    color: root.accent
                    font.family: root.mono
                    font.bold: true
                    font.letterSpacing: 2
                    font.pointSize: Math.max(8, Plasmoid.configuration.fontSize - 2)
                }

                Item {
                    Layout.fillWidth: true
                }

                PlasmaComponents3.Label {
                    text: root.statusText
                    color: root.alpha(root.body, 0.45)
                    font.family: root.mono
                    font.pointSize: Math.max(7, Plasmoid.configuration.fontSize - 3)
                    font.letterSpacing: 1
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.topMargin: Kirigami.Units.smallSpacing
                Layout.bottomMargin: Kirigami.Units.largeSpacing
                height: 1
                color: root.alpha(root.accent, 0.35)
            }

            // ------------------------------------------------------- body
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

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
                    watchMs: Plasmoid.configuration.watchIntervalMs

                    onSaved: root.statusText = "saved"
                    onExternallyChanged: root.statusText = "external edit"
                }

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: Kirigami.Units.largeSpacing
                    visible: root.currentPath.length === 0

                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter
                        width: Kirigami.Units.gridUnit * 3
                        height: Kirigami.Units.gridUnit * 3
                        radius: 3
                        color: alphaHover ? root.alpha(root.accent, 0.18) : "transparent"
                        border.width: 1
                        border.color: root.alpha(root.accent, 0.7)
                        property bool alphaHover: hover.hovered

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
