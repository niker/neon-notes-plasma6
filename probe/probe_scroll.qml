// Which width/scroll API works here: the QQC2 attached ScrollView.viewport,
// Flickable.availableWidth, or a Plasma ScrollBar attached to a Flickable?
import QtQuick
import QtQuick.Controls as QQC
import org.kde.plasma.components as PC3

Item {
    id: p
    width: 400
    height: 300

    function tryIt(label, fn) {
        try {
            console.log("[scroll] " + label + " => " + String(fn()));
        } catch (e) {
            console.log("[scroll] " + label + " THROW: " + e);
        }
    }

    PC3.ScrollView {
        id: sv
        width: 200
        height: 100

        Text {
            id: t
            width: ScrollView.viewport.width
            text: "hello"
        }
    }

    Flickable {
        id: fl
        x: 210
        width: 180
        height: 100
        contentWidth: width
        contentHeight: inner.height

        Text {
            id: inner
            width: Math.max(20, fl.availableWidth - 8)
            text: "flickable body text that is long enough to wrap around a few lines maybe"
        }

        QQC.ScrollBar.vertical: QQC.ScrollBar {}
    }

    PC3.ScrollView {
        id: sv2
        y: 120
        width: 200
        height: 100

        Flickable {
            id: fl2
            contentWidth: width
            contentHeight: inner2.height
            Text {
                id: inner2
                width: Math.max(20, fl2.availableWidth - 8)
                text: "nested body"
            }
        }
    }

    Component.onCompleted: {
        tryIt("sv.availableWidth", function() { return sv.availableWidth; });
        tryIt("sv.contentItem", function() { return String(sv.contentItem); });
        tryIt("attached viewport on t", function() { return ScrollView.viewport(t).width; });
        tryIt("fl.availableWidth", function() { return fl.availableWidth; });
        tryIt("fl2 availableWidth", function() { return fl2.availableWidth; });
        tryIt("sv2.contentItem", function() { return String(sv2.contentItem); });
        tryIt("sv2.contentItem.width", function() { return sv2.contentItem.width; });
        Qt.quit();
    }
}
