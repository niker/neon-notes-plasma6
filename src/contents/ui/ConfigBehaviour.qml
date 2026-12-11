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

    Kirigami.InlineMessage {
        Layout.fillWidth: true
        visible: autoPushCheck.checked
        type: Kirigami.MessageType.Information
        text: "Push runs `git push` in each file's repository after an automatic commit."
    }
}
