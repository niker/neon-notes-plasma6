import QtQuick
Item {
    function xhrCall(method, path, body) {
        var xhr = new XMLHttpRequest;
        xhr.open(method, "file://" + path, false);
        xhr.send(body);
        return method + " status=" + xhr.status + " len=" + String(xhr.responseText).length;
    }
    Component.onCompleted: {
        console.log("XHR read:", xhrCall("GET", "/tmp/neonprobe/watch.txt"));
        console.log("XHR write PUT:", xhrCall("PUT", "/tmp/neonprobe/written.txt", "hello-put\nsecond\n"));
        Qt.timeredCall(300, function() {
            console.log("XHR readback:", xhrCall("GET", "/tmp/neonprobe/written.txt"));
            console.log("XHR write subdir:", xhrCall("PUT", "/tmp/neonprobe/sub/deep.txt", "deep"));
            Qt.quit();
        });
    }
}
