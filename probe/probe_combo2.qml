import QtQuick
import org.kde.plasma.components as PC3

Item {
    readonly property var presets: ["JetBrains Mono", "IBM Plex Mono", "Hack"]

    PC3.ComboBox {
        id: cb
        editable: true
        model: presets
        currentIndex: model.indexOf(editText)
        onEditTextChanged: {
            if (editText.length > 0 && model.indexOf(editText) < 0) {
                cb.model = presets.concat([editText]);
            }
        }
    }

    function simulateConfigLoad(v) {
        cb.editText = v;
        console.log("load", JSON.stringify(v), "-> display:", JSON.stringify(cb.displayText),
                    "idx:", cb.currentIndex, "model:", JSON.stringify(cb.model));
    }

    Component.onCompleted: {
        simulateConfigLoad("IBM Plex Mono");
        simulateConfigLoad("Cascadia Code");
        simulateConfigLoad("JetBrains Mono");
        cb.currentIndex = 1;
        console.log("pick idx1 -> editText:", JSON.stringify(cb.editText), "display:", JSON.stringify(cb.displayText));
        Qt.quit();
    }
}
