import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

// Mirrors the panel/frame/bodyClip structure of main.qml to check that the
// edge-anchored shrinking frame really leaves only the strip visible.
Window {
    width: 400
    height: 300
    visible: true

    Item {
        id: panel
        x: 0
        y: 0
        width: 400
        height: 300

        property bool rollToBottom: false
        property bool rolledUp: false
        readonly property real stripHeight: stripHost.height + Kirigami.Units.largeSpacing * 2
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
            radius: 3
            color: "#203040"
            border.width: 1
        }

        Item {
            id: bodyClip
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: panel.rollToBottom ? undefined : parent.top
            anchors.bottom: panel.rollToBottom ? parent.bottom : undefined
            height: panel.frameHeight
            clip: true

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Kirigami.Units.largeSpacing
                spacing: 0

                ColumnLayout {
                    id: stripHost
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.smallSpacing

                    RowLayout {
                        Layout.fillWidth: true
                        Kirigami.Heading { text: "tab A" }
                        Item { Layout.fillWidth: true }
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        height: 1
                        color: "#39E6C8"
                    }
                }

                Item {
                    id: bodyItem
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    Rectangle {
                        anchors.fill: parent
                        visible: height > 4
                        color: "#10507a"
                    }
                }
            }
        }

        function dump(tag) {
            console.log("ROLLUP " + tag
                + " | panel " + Math.round(panel.height)
                + " | frame y=" + Math.round(frame.y) + " h=" + Math.round(frame.height)
                + " | clip y=" + Math.round(bodyClip.y) + " h=" + Math.round(bodyClip.height)
                + " | strip y=" + Math.round(stripHost.mapToItem(panel, 0, 0).y)
                + " h=" + Math.round(stripHost.height)
                + " | body h=" + Math.round(bodyItem.height));
        }

        Timer { running: true; interval: 200; onTriggered: { panel.dump("expanded   "); panel.rolledUp = true; } }
        Timer { running: true; interval: 1400; onTriggered: { panel.dump("top-collapsed"); panel.rollToBottom = true; } }
        Timer { running: true; interval: 2000; onTriggered: panel.dump("bottom-anchor ") }
        Timer { running: true; interval: 2600; onTriggered: { panel.rolledUp = false; } }
        Timer { running: true; interval: 3400; onTriggered: { panel.dump("bottom-opened  "); Qt.quit(); } }
    }
}
