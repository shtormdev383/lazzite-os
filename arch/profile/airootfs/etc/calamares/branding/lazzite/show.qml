import QtQuick 2.15
import calamares.slideshow 1.0

Presentation {
    Rectangle {
        anchors.fill: parent
        color: "#080c18"
    }

    Slide {
        Text {
            anchors.centerIn: parent
            text: "LAZZITE OS\nArch Edition Beta 0.1"
            color: "#e5e9f0"
            font.pixelSize: 36
            horizontalAlignment: Text.AlignHCenter
        }
    }
    Slide {
        Text {
            anchors.centerIn: parent
            text: "FAST. CLEAN. YOURS."
            color: "#57dcb7"
            font.pixelSize: 32
            horizontalAlignment: Text.AlignHCenter
        }
    }
}
