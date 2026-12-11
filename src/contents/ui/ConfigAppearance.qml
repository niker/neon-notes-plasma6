import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami

Kirigami.FormLayout {
    id: page

    readonly property var presets: [
        "JetBrains Mono",
        "IBM Plex Mono",
        "DM Mono",
        "Hack",
        "Ubuntu Mono",
        "Ubuntu Sans Mono",
        "DejaVu Sans Mono",
        "Liberation Mono",
        "Noto Sans Mono",
        "monospace"
    ]

    function isHex(s) {
        return /^#[0-9a-fA-F]{6}$/.test(s);
    }

    property alias cfg_fontFamily: fontCombo.editText
    property alias cfg_fontSize: fontSize.value
    property alias cfg_boldText: boldCheck.checked
    property alias cfg_textColor: textColour.text
    property alias cfg_accentColor: accentColour.text
    property alias cfg_bgColor: bgColour.text
    property alias cfg_bgOpacity: opacitySlider.value
    property alias cfg_zenOpacity: zenSlider.value
    property alias cfg_glow: glowCheck.checked
    property alias cfg_scanlines: scanlineCheck.checked

    Item {
        Layout.fillWidth: true
        Layout.preferredHeight: Kirigami.Units.largeSpacing
    }

    RowLayout {
        Layout.fillWidth: true
        Kirigami.Heading {
            level: 3
            text: "Terminal"
        }
        Item {
            Layout.fillWidth: true
        }
    }

    RowLayout {
        Layout.fillWidth: true
        PlasmaComponents3.Label {
            text: "Font"
        }
        PlasmaComponents3.ComboBox {
            id: fontCombo
            Layout.fillWidth: true
            editable: true
            model: page.presets
            // selection always mirrors the text, so a value written by the
            // config system highlights its entry and a typed one does not
            currentIndex: model.indexOf(editText)
            onEditTextChanged: {
                if (editText.length > 0 && model.indexOf(editText) < 0) {
                    const extended = page.presets.concat([editText]);
                    fontCombo.model = extended;
                    Qt.callLater(function() {
                        fontCombo.currentIndex = extended.indexOf(fontCombo.editText);
                    });
                }
            }
        }
        PlasmaComponents3.SpinBox {
            id: fontSize
            from: 6
            to: 48
            Layout.preferredWidth: Kirigami.Units.gridUnit * 5
        }
        PlasmaComponents3.CheckBox {
            id: boldCheck
            text: "Bold"
        }
    }

    RowLayout {
        Layout.fillWidth: true
        PlasmaComponents3.Label {
            text: "Text"
        }
        Rectangle {
            width: Kirigami.Units.gridUnit * 2
            height: Kirigami.Units.gridUnit * 2
            radius: 2
            border.width: 1
            border.color: Kirigami.Theme.neutralTextColor
            color: page.isHex(textColour.text) ? textColour.text : "transparent"
        }
        PlasmaComponents3.TextField {
            id: textColour
            Layout.fillWidth: true
            placeholderText: "#8FF7D4"
        }
    }

    RowLayout {
        Layout.fillWidth: true
        PlasmaComponents3.Label {
            text: "Accent"
        }
        Rectangle {
            width: Kirigami.Units.gridUnit * 2
            height: Kirigami.Units.gridUnit * 2
            radius: 2
            border.width: 1
            border.color: Kirigami.Theme.neutralTextColor
            color: page.isHex(accentColour.text) ? accentColour.text : "transparent"
        }
        PlasmaComponents3.TextField {
            id: accentColour
            Layout.fillWidth: true
            placeholderText: "#39E6C8"
        }
    }

    RowLayout {
        Layout.fillWidth: true
        PlasmaComponents3.Label {
            text: "Backdrop"
        }
        Rectangle {
            width: Kirigami.Units.gridUnit * 2
            height: Kirigami.Units.gridUnit * 2
            radius: 2
            border.width: 1
            border.color: Kirigami.Theme.neutralTextColor
            color: page.isHex(bgColour.text) ? bgColour.text : "transparent"
        }
        PlasmaComponents3.TextField {
            id: bgColour
            Layout.fillWidth: true
            placeholderText: "#060A0F"
        }
    }

    RowLayout {
        Layout.fillWidth: true
        PlasmaComponents3.Label {
            text: "Opacity"
        }
        PlasmaComponents3.Slider {
            id: opacitySlider
            Layout.fillWidth: true
            from: 0.05
            to: 1.0
            stepSize: 0.01
        }
        PlasmaComponents3.Label {
            text: Math.round(opacitySlider.value * 100) + "%"
        }
    }

    RowLayout {
        Layout.fillWidth: true
        PlasmaComponents3.Label {
            text: "Eye tab opacity"
        }
        PlasmaComponents3.Slider {
            id: zenSlider
            Layout.fillWidth: true
            from: 0.0
            to: 1.0
            stepSize: 0.01
        }
        PlasmaComponents3.Label {
            text: Math.round(zenSlider.value * 100) + "%"
        }
    }

    RowLayout {
        PlasmaComponents3.CheckBox {
            id: glowCheck
            text: "Neon glow"
        }
        PlasmaComponents3.CheckBox {
            id: scanlineCheck
            text: "Scanlines"
        }
    }

    Item {
        Layout.fillWidth: true
        Layout.preferredHeight: Kirigami.Units.largeSpacing
    }

    RowLayout {
        Kirigami.Heading {
            level: 3
            text: "Preview"
        }
        Item {
            Layout.fillWidth: true
        }
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: previewCol.implicitHeight + Kirigami.Units.largeSpacing * 2
        radius: 3
        color: page.isHex(bgColour.text) ? bgColour.text : "#060A0F"
        opacity: opacitySlider.value

        border.width: 1
        border.color: page.isHex(accentColour.text) ? accentColour.text : "#39E6C8"

        ColumnLayout {
            id: previewCol
            anchors.fill: parent
            anchors.margins: Kirigami.Units.largeSpacing
            spacing: Kirigami.Units.smallSpacing

            PlasmaComponents3.Label {
                text: "> PREVIEW"
                color: page.isHex(accentColour.text) ? accentColour.text : "#39E6C8"
                font.family: fontCombo.displayText
                font.pointSize: fontSize.value
                font.bold: true
                font.letterSpacing: 1.5
            }
            PlasmaComponents3.Label {
                text: "- [x] sharp and readable"
                color: page.isHex(textColour.text) ? textColour.text : "#8FF7D4"
                font.family: fontCombo.displayText
                font.pointSize: fontSize.value
                font.bold: boldCheck.checked
            }
            PlasmaComponents3.Label {
                text: "- [ ] tweak me in the config"
                color: page.isHex(textColour.text) ? textColour.text : "#8FF7D4"
                font.family: fontCombo.displayText
                font.pointSize: fontSize.value
                font.bold: boldCheck.checked
            }
        }
    }
}
