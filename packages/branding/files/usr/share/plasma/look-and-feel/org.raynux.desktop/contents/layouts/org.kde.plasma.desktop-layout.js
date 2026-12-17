// Raynux default desktop layout.
// Uses KDE's stock default panel, then points the application launcher
// (Kickoff) at the Raynux logo and sets the Raynux wallpaper.

loadTemplate("org.kde.plasma.desktop.defaultPanel")

// The symbolic variant is recolored by Plasma to match light and dark
// panels. Use "raynet-logo" here for the full-color (white) logo instead.
var launcherIcon = "raynet-logo-symbolic"

var allPanels = panels()
for (var i = 0; i < allPanels.length; i++) {
    var launchers = allPanels[i].widgets("org.kde.plasma.kickoff")
    for (var j = 0; j < launchers.length; j++) {
        launchers[j].currentConfigGroup = ["General"]
        launchers[j].writeConfig("icon", launcherIcon)
    }
}

var desktopsArray = desktopsForActivity(currentActivity())
for (var k = 0; k < desktopsArray.length; k++) {
    desktopsArray[k].wallpaperPlugin = "org.kde.image"
    desktopsArray[k].currentConfigGroup = ["Wallpaper", "org.kde.image", "General"]
    desktopsArray[k].writeConfig("Image", "file:///usr/share/wallpapers/Raynux/")
}
