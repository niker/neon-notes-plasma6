import QtQuick
import QtQuick.Layouts
import QtQuick.Effects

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
    property alias cfg_editColor: editColour.text
    property alias cfg_textGlow: glowSlider.value

    function col(text, fallback) {
        return isHex(text) ? text : fallback;
    }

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
            text: "Edit border"
        }
        Rectangle {
            width: Kirigami.Units.gridUnit * 2
            height: Kirigami.Units.gridUnit * 2
            radius: 2
            border.width: 1
            border.color: Kirigami.Theme.neutralTextColor
            color: page.isHex(editColour.text) ? editColour.text : "transparent"
        }
        PlasmaComponents3.TextField {
            id: editColour
            Layout.fillWidth: true
            placeholderText: "#3AA0FF"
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
        Layout.fillWidth: true
        PlasmaComponents3.Label {
            text: "Text bloom"
        }
        PlasmaComponents3.Slider {
            id: glowSlider
            Layout.fillWidth: true
            from: 0
            to: 100
            stepSize: 5
        }
        PlasmaComponents3.Label {
            text: Math.round(glowSlider.value)
        }
    }

    RowLayout {
        PlasmaComponents3.CheckBox {
            id: glowCheck
            text: "Panel edge glow"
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

    // A plain Column inside a fixed-size box: the layout attached properties of
    // a ColumnLayout that filled a FormLayout row collapsed the rows onto each
    // other, which made the sample lines pile up in one place.
    Rectangle {
        id: previewBox
        Layout.fillWidth: true
        Layout.preferredHeight: previewCol.height + Kirigami.Units.largeSpacing * 2
        radius: 3
        color: page.col(bgColour.text, "#060A0F")
        opacity: Math.max(0.35, opacitySlider.value)

        border.width: 1
        border.color: page.col(accentColour.text, "#39E6C8")

        Column {
            id: previewCol
            x: Kirigami.Units.largeSpacing
            y: Kirigami.Units.largeSpacing
            width: Math.max(40, previewBox.width - Kirigami.Units.largeSpacing * 2)
            spacing: Kirigami.Units.smallSpacing

            Item {
                width: previewCol.width
                height: pvHead.implicitHeight

                MultiEffect {
                    anchors.fill: parent
                    anchors.margins: -6
                    source: pvHead
                    blurEnabled: true
                    blur: 0.6
                    blurMax: 16
                    opacity: glowSlider.value / 100 * 0.8
                }
                PlasmaComponents3.Label {
                    id: pvHead
                    width: parent.width
                    text: "> PREVIEW"
                    color: page.col(accentColour.text, "#39E6C8")
                    font.family: fontCombo.displayText
                    font.pointSize: fontSize.value
                    font.bold: true
                    font.letterSpacing: 1.5
                }
            }

            Item {
                width: previewCol.width
                height: pvBody.implicitHeight

                MultiEffect {
                    anchors.fill: parent
                    anchors.margins: -6
                    source: pvBody
                    blurEnabled: true
                    blur: 0.5
                    blurMax: 12
                    opacity: glowSlider.value / 100 * 0.7
                }
                PlasmaComponents3.Label {
                    id: pvBody
                    width: parent.width
                    text: "- [x] sharp and readable\n- [ ] tweak me in the config"
                    color: page.col(textColour.text, "#8FF7D4")
                    font.family: fontCombo.displayText
                    font.pointSize: fontSize.value
                    font.bold: boldCheck.checked
                }
            }
        }
    }
}
