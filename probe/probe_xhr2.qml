// What does an XHR GET on file:// do when QML_XHR_ALLOW_FILE_READ is unset?
import QtQuick

Item {
    id: root

    function log(m) {
        console.log("XHRP " + m);
    }

    Timer {
        id: g
        interval: 1200
        onTriggered: Qt.quit()
    }

    Component.onCompleted: {
        const xhr = new XMLHttpRequest();
        try {
            xhr.open("GET", "file:///tmp/neonio/probe.md", true);
            log("opened");
            xhr.onreadystatechange = function() {
                root.log("readyState=" + xhr.readyState + " status=" + xhr.status
                    + " len=" + (xhr.responseText === undefined ? "undef" : xhr.responseText.length));
            };
            xhr.onerror = function() {
                root.log("onerror");
            };
            xhr.onload = function() {
                root.log("onload status=" + xhr.status);
            };
            xhr.send();
            root.log("sent");
        } catch (e) {
            root.log("THROW " + e);
        }
        g.start();
    }
}
