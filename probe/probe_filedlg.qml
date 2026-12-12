import QtQuick
import QtQuick.Dialogs

Item {
    id: p
    property string homeUrl: "file:///tmp"

    FileDialog {
        id: dlg
        title: "Export theme"
        fileMode: FileDialog.Save
        nameFilters: ["Theme files (*.yaml)"]
        defaultSuffix: "yaml"
        currentFolder: p.homeUrl
        onAccepted: console.log("qml: DLG accepted " + selectedFile)
        onRejected: console.log("qml: DLG rejected")
    }

    Component.onCompleted: {
        console.log("qml: DLG ok visible=" + dlg.visible + " mode=" + dlg.fileMode
            + " suffix=" + dlg.defaultSuffix);
        Qt.quit();
    }
}
