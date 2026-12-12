import QtQuick
import QtQuick.Effects
import qs.Commons
import qs.Commons as Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "omarchy.menu"

  readonly property real logoWidth: 54
  readonly property real logoHeight: logoWidth * 194 / 822

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  // Pixel-art OMARCHY wordmark, tinted with the theme accent. Same clicks as
  // the stock menu button.
  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    fixedWidth: root.logoWidth + 2 * scaledHorizontalMargin
    labelVisible: false
    hasVisualContent: true
    onPressed: function(button) {
      if (!root.bar) return
      if (button === Qt.RightButton) root.bar.run("xdg-terminal-exec")
      else if (!root.bar.shell || typeof root.bar.shell.toggle !== "function" || !root.bar.shell.toggle("omarchy.menu", JSON.stringify({ menu: "root" })))
        root.bar.run("omarchy-shell shell toggle omarchy.menu '{\"menu\":\"root\"}'")
    }

    Image {
      id: logo
      anchors.centerIn: parent
      width: root.logoWidth
      height: root.logoHeight
      source: Qt.resolvedUrl("logo.png")
      sourceSize: Qt.size(822, 194)
      smooth: true
      mipmap: true
      visible: false
    }
    MultiEffect {
      anchors.fill: logo
      source: logo
      colorization: 1.0
      colorizationColor: Commons.Color.accent
    }
  }
}
