/* Merlin Linux – pokaz slajdów podczas instalacji (Calamares slideshowAPI 2, Qt6) */
import QtQuick
import calamares.slideshow 1.0

Presentation {
    id: presentation

    function t(pl, en) {
        return Qt.locale().name.substring(0, 2) === "pl" ? pl : en
    }
    function nextSlide() { presentation.goToNextSlide() }

    Timer {
        id: advanceTimer
        interval: 9000
        running: presentation.activatedInCalamares
        repeat: true
        onTriggered: nextSlide()
    }

    component ClassicSlide: Slide {
        id: s
        property string picture
        property string heading
        property string body
        Image {
            anchors.fill: parent
            source: s.picture
            fillMode: Image.PreserveAspectCrop
            smooth: true
        }
        Rectangle {
            anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
            height: parent.height * 0.40
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#0011285c" }
                GradientStop { position: 0.35; color: "#cc11285c" }
                GradientStop { position: 1.0; color: "#ee0b1c44" }
            }
        }
        Column {
            anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
            anchors.margins: 28
            spacing: 8
            Text {
                width: parent.width
                text: s.heading
                color: "#ffffff"; font.pixelSize: 26; font.bold: true
                wrapMode: Text.WordWrap
            }
            Text {
                width: parent.width
                text: s.body
                color: "#dfe9ff"; font.pixelSize: 16
                wrapMode: Text.WordWrap
            }
        }
    }

    ClassicSlide {
        picture: "slide1.jpg"
        heading: presentation.t("Witaj w Merlin Linux", "Welcome to Merlin Linux")
        body: presentation.t(
            "Klasyczny pulpit Trinity (KDE 3.5) na nowoczesnym, szybkim Devuanie bez systemd. Prosty, lekki i przewidywalny – jak dawniej.",
            "The classic Trinity desktop (KDE 3.5) on a modern, fast, systemd-free Devuan. Simple, light and predictable – like it used to be.")
    }
    ClassicSlide {
        picture: "slide2.jpg"
        heading: presentation.t("Pulpit, który pamiętasz", "The desktop you remember")
        body: presentation.t(
            "Menu K, panel z zegarem, Konqueror, Kate, Amarok, K3b i Gwenview – w odświeżonej oprawie Ia Ora i z Merlinem na straży.",
            "K Menu, the panel and clock, Konqueror, Kate, Amarok, K3b and Gwenview – refreshed with the Ia Ora look and Merlin on guard.")
    }
    ClassicSlide {
        picture: "slide3.jpg"
        heading: presentation.t("Programy bez internetu", "Programs without internet")
        body: presentation.t(
            "Merlin Software Center instaluje programy AppImage z Twojej kolekcji – z folderu, pendrive'a albo płyty DVD. Wystarczy dwuklik na pliku. Gdy jest sieć, możesz też użyć appman.",
            "Merlin Software Center installs AppImage programs from your collection – a folder, a USB stick or a DVD. Just double-click a file. With a network connection you can also use appman.")
    }
    ClassicSlide {
        picture: "slide4.jpg"
        heading: presentation.t("Wszystko działa od razu", "Everything just works")
        body: presentation.t(
            "WiFi i sieć (NetworkManager), Bluetooth, drukarki i skanery (CUPS, SANE), dźwięk PipeWire i zarządzanie energią.",
            "WiFi and networking (NetworkManager), Bluetooth, printers and scanners (CUPS, SANE), PipeWire audio and power management.")
    }

    function onActivate() { presentation.currentSlide = 0 }
    function onLeave() { }
}
