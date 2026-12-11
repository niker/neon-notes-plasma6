import QtQuick
import org.kde.plasma.configuration

ConfigModel {
    ConfigCategory {
        name: "Appearance"
        icon: "preferences-desktop-color"
        source: "ConfigAppearance.qml"
    }
    ConfigCategory {
        name: "Notes & Git"
        icon: "view-text-media"
        source: "ConfigBehaviour.qml"
    }
}
