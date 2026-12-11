import QtQuick
import QtQuick.Dialogs
import Qt.labs.folderlistmodel
import org.kde.plasma.components as PC3

Item {
    id: p

    function tryIt(label, fn) {
        try {
            console.log(label, "=>", String(fn()));
        } catch (e) {
            console.log(label, "THROW:", e);
        }
    }

    FolderDialog {
        id: folderDlg
        Component.onCompleted: {
            p.tryIt("FolderDialog selectedFolder", function() { return folderDlg.selectedFolder; });
            p.tryIt("FolderDialog title", function() { return folderDlg.title; });
        }
    }

    FileDialog {
        id: fileDlg
        nameFilters: ["Markdown (*.md *.markdown)", "All files (*)"]
        Component.onCompleted: {
            p.tryIt("FileDialog OpenFile", function() { return FileDialog.OpenFile; });
            p.tryIt("FileDialog SaveFile", function() { return FileDialog.SaveFile; });
            p.tryIt("FileDialog defaultSuffix", function() { return fileDlg.defaultSuffix; });
            p.tryIt("FileDialog currentFolder set", function() {
                fileDlg.currentFolder = "file:///home/niker";
                return fileDlg.currentFolder;
            });
        }
    }

    FolderListModel {
        id: flm
        folder: "file:///home/niker/projects/system/plasma-neon-notes"
        nameFilters: ["*.md", "*.qml"]
        showDirs: false
        sortField: FolderListModel.Name
        Component.onCompleted: {
            p.tryIt("folderlist count", function() { return flm.count; });
            p.tryIt("folderlist names", function() {
                const out = [];
                for (let i = 0; i < flm.count; ++i) {
                    out.push(flm.get(i, "fileName") + "|" + flm.get(i, "fileURL"));
                }
                return out.join(" ");
            });
        }
    }

    PC3.Menu {
        id: menu
        Component.onCompleted: {
            p.tryIt("Menu items prop", function() { return typeof menu.items; });
        }
        PC3.MenuItem {
            text: "Rename"
            Component.onCompleted: p.tryIt("MenuItem instantiable", function() { return menuRe.text; })
        }
    }

    property Component menuItemComp: Component {
        PC3.MenuItem {
            id: menuRe
            text: "x"
        }
    }

    PC3.TextField {
        id: tf
        placeholderText: "name"
        Component.onCompleted: p.tryIt("TextField placeholder", function() { return tf.placeholderText; })
    }

    PC3.Dialog {
        id: dlg
        title: "confirm"
        Component.onCompleted: {
            p.tryIt("Dialog instantiable", function() { return dlg.title; });
            Qt.quit();
        }
    }
}
