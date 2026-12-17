// Raynux SDDM theme.
//
// Reuses the stock Breeze greeter (shipped by sddm-theme-breeze on Debian
// and plasma-desktop on Arch) so it keeps Breeze's accessibility, virtual
// keyboard and session handling. Only theme.conf differs: it points the
// background at the Raynux wallpaper. SDDM exposes theme.conf to Breeze's
// QML as the global `config` object.
import QtQuick 2.15
import "file:///usr/share/sddm/themes/breeze" as Breeze

Breeze.Main {
    anchors.fill: parent
}
