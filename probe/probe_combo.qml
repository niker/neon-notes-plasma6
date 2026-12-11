import QtQuick
import org.kde.plasma.components as PC3

Item {
    PC3.ComboBox {
        id: cb
        editable: true
        model: ["JetBrains Mono", "IBM Plex Mono", "DejaVu Sans Mono"]
        Component.onCompleted: {
            console.log("initial editText:", JSON.stringify(cb.editText), "displayText:", JSON.stringify(cb.displayText));
            cb.editText = "Custom Font X";
            console.log("after typing -> editText:", JSON.stringify(cb.editText), "display:", JSON.stringify(cb.displayText), "idx:", cb.currentIndex);
            cb.currentIndex = 1;
            console.log("after select idx1 -> editText:", JSON.stringify(cb.editText), "display:", JSON.stringify(cb.displayText));
            cb.editText = "IBM Plex Mono";
            cb.currentIndex = -1;
            console.log("reset idx-1 -> display:", JSON.stringify(cb.displayText));
            Qt.quit();
        }
    }
}
