/* Raynux installer slideshow (Calamares slideshow API 2). */
import QtQuick 2.0
import calamares.slideshow 1.0

Presentation {
    id: presentation

    Timer {
        id: advanceTimer
        interval: 12000
        running: presentation.activatedInCalamares
        repeat: true
        onTriggered: presentation.goToNextSlide()
    }

    // The Raynux wallpaper behind every slide.
    Image {
        anchors.fill: parent
        source: "wallpaper.jpg"
        fillMode: Image.PreserveAspectCrop
        z: -1
    }

    Rectangle {
        anchors.fill: parent
        color: "#000000"
        opacity: 0.35
        z: -1
    }

    Slide {
        SlideText {
            title: qsTr("Welcome to Raynux")
            body: qsTr("A clean KDE Plasma desktop with only the essentials installed.")
        }
    }

    Slide {
        SlideText {
            title: qsTr("No telemetry, no extras")
            body: qsTr("Nothing is collected or sent by default. Add only the applications you want.")
        }
    }

    Slide {
        SlideText {
            title: qsTr("Flatpak and Snap are your choice")
            body: qsTr("Install raynux-flatpak for Flathub and Discover, or raynux-snap for Snap. Neither is preinstalled, and neither is blocked.")
        }
    }

    function onActivate() {
        presentation.currentSlide = 0;
    }

    function onLeave() {
    }
}
