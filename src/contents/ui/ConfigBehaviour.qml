import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents3
import org.kde.kirigami as Kirigami

Kirigami.FormLayout {
    id: page

    property alias cfg_autoCommit: autoCommitCheck.checked
    property alias cfg_commitIntervalMinutes: intervalSpin.value
    property alias cfg_autoPush: autoPushCheck.checked
    property alias cfg_hideZenTab: hideZenCheck.checked
    property alias cfg_gitUserName: userField.text
    property alias cfg_gitUserEmail: emailField.text
    property alias cfg_rollDirection: rollDirValue.value
    property alias cfg_autoRollup: autoRollupCheck.checked
    property alias cfg_autoRollupSeconds: autoRollupSpin.value

    // the config key is a string, so the combo maps its index through this holder
    QtObject {
        id: rollDirValue
        property string value: "top"
    }

    RowLayout {
        Kirigami.Heading {
            level: 3
            text: "Version control"
        }
        Item {
            Layout.fillWidth: true
        }
    }

    PlasmaComponents3.CheckBox {
        id: autoCommitCheck
        text: "Commit changes automatically"
    }

    RowLayout {
        PlasmaComponents3.Label {
            text: "Every"
        }
        PlasmaComponents3.SpinBox {
            id: intervalSpin
            from: 1
            to: 240
            Layout.preferredWidth: Kirigami.Units.gridUnit * 6
        }
        PlasmaComponents3.Label {
            text: "minutes, only when the text changed"
        }
    }

    PlasmaComponents3.CheckBox {
        id: autoPushCheck
        text: "Push to remote after committing (needs a remote)"
    }

    RowLayout {
        PlasmaComponents3.Label {
            text: "Commit author"
        }
        PlasmaComponents3.TextField {
            id: userField
            Layout.fillWidth: true
            placeholderText: "neon-notes"
        }
    }

    RowLayout {
        PlasmaComponents3.Label {
            text: "Author e-mail"
        }
        PlasmaComponents3.TextField {
            id: emailField
            Layout.fillWidth: true
            placeholderText: "neon-notes@local"
        }
    }

    Item {
        Layout.fillWidth: true
        Layout.preferredHeight: Kirigami.Units.largeSpacing
    }

    RowLayout {
        Kirigami.Heading {
            level: 3
            text: "Tabs"
        }
        Item {
            Layout.fillWidth: true
        }
    }

    PlasmaComponents3.CheckBox {
        id: hideZenCheck
        text: "Hide the eye tab (first tab, raises transparency)"
    }

    RowLayout {
        Layout.fillWidth: true
        PlasmaComponents3.Label {
            text: "Roll-up keeps tabs"
        }
        PlasmaComponents3.ComboBox {
            id: rollDirCombo
            Layout.fillWidth: true
            model: ["at the top", "at the bottom"]
            currentIndex: cfg_rollDirection === "bottom" ? 1 : 0
            onActivated: function(index) {
                cfg_rollDirection = index === 1 ? "bottom" : "top";
            }
        }
    }

    PlasmaComponents3.CheckBox {
        id: autoRollupCheck
        text: "Auto roll-up when inactive"
    }

    RowLayout {
        Layout.fillWidth: true
        enabled: autoRollupCheck.checked
        PlasmaComponents3.Label {
            text: "After"
        }
        PlasmaComponents3.SpinBox {
            id: autoRollupSpin
            from: 15
            to: 900
            stepSize: 15
            Layout.preferredWidth: Kirigami.Units.gridUnit * 6
        }
        PlasmaComponents3.Label {
            text: "seconds without interaction (max 900)"
        }
    }

    Kirigami.InlineMessage {
        Layout.fillWidth: true
        type: Kirigami.MessageType.Information
        text: "The roll-up button hides the note body and leaves only the tab strip visible. The space the widget occupies on the desktop does not change."
    }

    Kirigami.InlineMessage {
        Layout.fillWidth: true
        visible: autoRollupCheck.checked
        type: Kirigami.MessageType.Information
        text: "Idle counting restarts on every tab click, rename and edit session; editing the text never rolls up by itself."
    }

    Kirigami.InlineMessage {
        Layout.fillWidth: true
        visible: autoPushCheck.checked
        type: Kirigami.MessageType.Information
        text: "Push runs `git push` in each file's repository after an automatic commit."
    }
}
