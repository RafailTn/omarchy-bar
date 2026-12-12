import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Takes no room of its own. It draws a capsule that reaches over the slots
// after it in the same section, so those widgets read as one group. Later
// slots are painted above it.
BarWidget {
  id: root
  moduleName: "radam.rightpill"

  implicitWidth: 0
  implicitHeight: barSize

  // The slot this widget sits in, and the row of slots around it. Found once
  // the bar has placed the widget, then followed by binding, so the capsule
  // moves in the same frame as the row and its right end stays put when the
  // row grows to the left.
  property var slotItem: null
  readonly property var rowItem: slotItem ? slotItem.parent : null
  readonly property real spanWidth: rowItem && slotItem ? Math.max(0, rowItem.width - slotItem.x) : 0

  function ownSlot() {
    var item = root.parent
    while (item && !(item.widgetKey !== undefined && item.region !== undefined)) item = item.parent
    return item
  }

  Timer {
    interval: 250
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: {
      var found = root.ownSlot()
      if (found !== root.slotItem) root.slotItem = found
    }
  }

  Rectangle {
    visible: root.spanWidth > 0 && !root.vertical
    x: -Style.space(2)
    anchors.verticalCenter: parent.verticalCenter
    width: root.spanWidth + Style.space(4)
    height: Style.space(24)
    radius: height / 2
    color: Qt.rgba(1, 1, 1, 0.05)
    border.width: 1
    border.color: Qt.rgba(Commons.Color.accent.r, Commons.Color.accent.g, Commons.Color.accent.b, 0.40)
  }
}
