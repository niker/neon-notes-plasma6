import QtQuick
import QtQuick.Dialogs

Item {
    FileDialog { id: fd; title: "pick" }
    Component.onCompleted: { console.log("DIALOGS OK", fd.title); Qt.quit(); }
}
