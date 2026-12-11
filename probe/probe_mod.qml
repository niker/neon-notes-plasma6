import QtQuick
import "code/modtest.js" as M

Item {
    Component.onCompleted: {
        console.log("MODULE:", M.hello(42), M.TAG);
        Qt.quit();
    }
}
