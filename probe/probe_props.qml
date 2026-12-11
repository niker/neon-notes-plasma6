import QtQuick
import org.kde.plasma.plasmoid

PlasmoidItem {
    id: pi
    Plasmoid.preferredWidth: 320
    Plasmoid.preferredHeight: 240
    Plasmoid.title: "Neon Notes"
    property int t: 0
    Component.onCompleted: {
        console.log("ATTACHED preferredW/H:", Plasmoid.preferredWidth, Plasmoid.preferredHeight);
        console.log("attached names:", Object.keys(Plasmoid).length);
        Qt.quit();
    }
}
