import QtQuick

Window {
    width: 420
    height: 200
    visible: true

    Text {
        id: t
        width: 380
        x: 4
        y: 4
        textFormat: Text.RichText
        text: '<a href="todo-set:0:1"><span style="text-decoration:none;">\u25ce</span></a>&nbsp;buy milk<br>plain line<br><a href="https://example.invalid">the link</a>'

        TapHandler {
            acceptedButtons: Qt.LeftButton
            onTapped: function(event) {
                console.log("TAP pos", JSON.stringify(event.point.position),
                    "scene", JSON.stringify(event.point.scenePosition),
                    "link", String(t.linkAt(event.point.position.x, event.point.position.y)));
            }
        }

        Component.onCompleted: {
            console.log("typeof linkAt:", typeof t.linkAt);
            console.log("typeof positionAtOffset:", typeof t.positionAtOffset);
            const box = Qt.rect(0, 0, t.width, t.height);
            console.log("size", t.width, t.height);
            // probe a grid of points and report which ones resolve to a link
            let hits = [];
            for (let y = 2; y < Math.min(120, box.height); y += 6) {
                for (let x = 2; x < 380; x += 6) {
                    const l = t.linkAt(x, y);
                    if (l !== undefined && String(l).length > 0) {
                        hits.push(x + "," + y + "=" + String(l));
                    }
                }
            }
            console.log("LINKHITS", hits.length, JSON.stringify(hits.slice(0, 6)));
            Qt.callLater(function() { Qt.quit(); });
        }
    }
}
