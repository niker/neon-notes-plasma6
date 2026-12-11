import QtQuick
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

PlasmoidItem {
    id: pi
    switchWidth: 320
    switchHeight: 240
    Plasmoid.title: "Neon Notes"
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    Plasmoid.status: PlasmaCore.Types.PassiveStatus
    property string cfgProbe: String(Plasmoid.configuration.autoCommit)
    Component.onCompleted: {
        console.log("API OK", switchWidth, switchHeight, Plasmoid.title);
        console.log("config autoCommit =", cfgProbe);
        Qt.quit();
    }
}
