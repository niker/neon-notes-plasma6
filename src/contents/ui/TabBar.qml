// The minimal top bar: [eye] [file tabs ...] [+]
//
// Slots match main.qml's activeSlot: 0 is the zen/eye view, 1..n are the files
// in `paths`. The bar is pure presentation - it never touches files, it only
// reports what the user clicked so its owner can do the reading and writing.
import QtQuick
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents3

RowLayout {
    id: bar

    property var paths: []
    // path -> label taken from the "> heading" first line; empty means filename
    property var labels: ({})
    property int activeSlot: 0
    property bool showZen: true

    property color accent: "#39E6C8"
    property color fg: "#8FF7D4"
    property string family: "JetBrains Mono"
    property int pointSize: 11

    signal tabPicked(int slot)
    signal addRequested()
    // right click, or the "more" button on the selected tab: the owner shows
    // its own inline actions, this bar never opens a popup itself
    signal actionsRequested(string path)

    spacing: Kirigami.Units.smallSpacing

    function fileName(path) {
        const parts = String(path).split("/");
        return parts[parts.length - 1];
    }

    function labelFor(path) {
        const custom = bar.labels[path];
        if (custom !== undefined && String(custom).trim().length > 0) {
            return String(custom).trim();
        }
        return bar.fileName(path).replace(/\.(md|markdown|txt)$/i, "");
    }

    function pickZen() {
        bar.tabPicked(0);
    }

    // ------------------------------------------------------------------ zen
    NeonTab {
        visible: bar.showZen
        label: "\u25CE"
        tip: "zen \u2014 transparent, nothing shown"
        active: bar.activeSlot === 0
        onClicked: bar.pickZen()
    }

    // ----------------------------------------------------------------- files
    Repeater {
        model: bar.paths.length

        delegate: NeonTab {
            id: fileTab
            required property int index

            readonly property string tabPath: String(bar.paths[index])
            // slots are display independent: file n is always slot n + 1
            readonly property int slotOf: index + 1

            label: bar.labelFor(tabPath)
            tip: tabPath
            active: bar.activeSlot === fileTab.slotOf
            showMore: bar.activeSlot === fileTab.slotOf

            onClicked: bar.tabPicked(fileTab.slotOf)
            onRightClicked: bar.actionsRequested(fileTab.tabPath)
            onMoreClicked: bar.actionsRequested(fileTab.tabPath)
        }
    }

    // -------------------------------------------------------------------- add
    NeonTab {
        label: "+"
        tip: "open or create a markdown file"
        active: false
        onClicked: bar.addRequested()
    }

    Item {
        Layout.fillWidth: true
    }

    // ------------------------------------------------------------- tab piece
    component NeonTab: Rectangle {
        id: tab

        property string label: ""
        property string tip: ""
        property bool active: false
        property bool showMore: false

        signal clicked()
        signal rightClicked()
        signal moreClicked()

        Layout.preferredHeight: Kirigami.Units.gridUnit * 1.5
        Layout.minimumWidth: Kirigami.Units.gridUnit
        Layout.maximumWidth: Kirigami.Units.gridUnit * 9
        // a Rectangle has no implicit size, so the row layout would otherwise
        // give every tab zero width and the labels would vanish
        Layout.preferredWidth: Math.max(Layout.minimumWidth,
            tabLabel.implicitWidth + 2 * Kirigami.Units.smallSpacing
            + (tab.showMore ? moreButton.width + Kirigami.Units.smallSpacing : 0))
        radius: 2
        color: hover.hovered || tab.active
            ? Qt.alpha(bar.accent, tab.active ? 0.16 : 0.08)
            : "transparent"
        Behavior on color { ColorAnimation { duration: 140 } }

        PlasmaComponents3.Label {
            id: tabLabel
            anchors.left: parent.left
            anchors.right: tab.showMore ? moreButton.left : parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: Kirigami.Units.smallSpacing
            anchors.rightMargin: Kirigami.Units.smallSpacing
            text: tab.label
            elide: Text.ElideRight
            color: tab.active ? bar.accent : Qt.alpha(bar.fg, 0.55)
            font.family: bar.family
            font.pointSize: Math.max(8, bar.pointSize - 1)
            font.bold: tab.active
            font.letterSpacing: 0.5
        }

        // neon underline on the selected tab
        Rectangle {
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            height: 1
            color: tab.active ? bar.accent : Qt.alpha(bar.accent, 0.12)
        }

        HoverHandler {
            id: hover
            cursorShape: Qt.PointingHandCursor
        }

        PlasmaComponents3.ToolTip {
            visible: hover.hovered && tab.tip.length > 0
            text: tab.tip
            timeout: 3000
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            // the strip is chrome: pressing a tab takes focus from the editor,
            // which makes the note save and fall back to view mode
            onPressed: forceActiveFocus()
            onClicked: function(mouse) {
                if (mouse.button === Qt.RightButton) {
                    tab.rightClicked();
                } else {
                    tab.clicked();
                }
            }
        }

        // Popups are unreliable from a desktop applet, so the selected tab
        // carries its own actions button; it is declared after the MouseArea so
        // that it stays on top and keeps its clicks. Right button still falls
        // through to the MouseArea below.
        Rectangle {
            id: moreButton
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.rightMargin: Kirigami.Units.smallSpacing / 2
            width: moreGlyph.implicitWidth + Kirigami.Units.smallSpacing
            height: moreGlyph.implicitHeight + Kirigami.Units.smallSpacing
            visible: tab.showMore
            radius: 2
            color: moreHover.pressed ? Qt.alpha(bar.accent, 0.35)
                : moreHover.hovered ? Qt.alpha(bar.accent, 0.18) : "transparent"

            PlasmaComponents3.Label {
                id: moreGlyph
                anchors.centerIn: parent
                text: "\u22EF"
                color: bar.fg
                font.family: bar.family
                font.pointSize: Math.max(8, bar.pointSize - 1)
            }

            HoverHandler {
                id: moreHover
                cursorShape: Qt.PointingHandCursor
            }

            TapHandler {
                onTapped: tab.moreClicked()
            }
        }
    }
}
