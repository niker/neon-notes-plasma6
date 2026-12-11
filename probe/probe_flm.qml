import QtQuick
import Qt.labs.folderlistmodel

Item {
    id: p

    FolderListModel {
        id: flm
        nameFilters: ["*.md", "*.qml"]
        showDirs: false
        sortField: FolderListModel.Name
    }

    Timer {
        running: true
        interval: 800
        onTriggered: {
            console.log("count after delay:", flm.count);
            const out = [];
            for (let i = 0; i < Math.min(flm.count, 6); ++i) {
                out.push(flm.get(i, "fileName") + " | " + flm.get(i, "fileURL")
                    + " | isDir=" + flm.get(i, "isFolder"));
            }
            console.log("entries:", out.join(" ;; "));
            flm.folder = "/home/niker/projects/system/plasma-neon-notes/src/contents/ui";
            Qt.callLater(function() {
                console.log("plain-path folder accepted, count now:", flm.count);
                Qt.quit();
            });
        }
    }

    Component.onCompleted: {
        flm.folder = "file:///home/niker/projects/system/plasma-neon-notes";
        console.log("set at completion, immediate count:", flm.count);
    }
}
