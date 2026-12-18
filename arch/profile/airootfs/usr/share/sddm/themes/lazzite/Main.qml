import QtQuick 2.15
import QtQuick.Controls 2.15
import SddmComponents 2.0

Rectangle {
    width: 1920
    height: 1080
    color: "#080c18"

    Image {
        anchors.fill: parent
        source: "background.svg"
        fillMode: Image.PreserveAspectCrop
    }

    Rectangle {
        anchors.centerIn: parent
        width: 380
        height: 420
        radius: 12
        color: "#101a30"
        opacity: 0.96
        border.color: "#57dcb7"
        border.width: 1

        Column {
            anchors.fill: parent
            anchors.margins: 36
            spacing: 14

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "LAZZITE"
                color: "#e5e9f0"
                font.pixelSize: 36
                font.bold: true
                font.letterSpacing: 6
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "FAST. CLEAN. YOURS."
                color: "#a9b5d1"
                font.pixelSize: 11
                font.letterSpacing: 2
            }
            TextField {
                id: username
                width: parent.width
                text: userModel.lastUser
                placeholderText: "Username"
            }
            TextField {
                id: password
                width: parent.width
                echoMode: TextInput.Password
                placeholderText: "Password"
                Keys.onReturnPressed: sddm.login(username.text, password.text, sessionModel.lastIndex)
            }
            ComboBox {
                id: session
                width: parent.width
                model: sessionModel
                textRole: "name"
            }
            Button {
                width: parent.width
                text: "Sign In"
                onClicked: sddm.login(username.text, password.text, session.currentIndex)
            }
        }
    }
}
