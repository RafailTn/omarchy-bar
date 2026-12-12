import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "radam.sysstats"
  implicitWidth: row.implicitWidth
  implicitHeight: barSize

  property real prevTotal: 0
  property real prevIdle: 0
  property int cpuPercent: 0
  property var cpuHistory: []
  property var gpuHistory: []
  readonly property int maxSamples: 30
  property real memUsedGiB: 0
  property real memTotalGiB: 0
  property string gpuState: "none"
  property int gpuPercent: 0
  property real vramUsedGiB: 0
  property real vramTotalGiB: 0
  property int tempC: 0

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  function gib(value, decimals) { return Commons.I18n.formatNumber(value, decimals) }

  function parse(line) {
    const f = line.trim().split(/\s+/)
    if (f.length < 8) return
    const total = Number(f[0]), idle = Number(f[1])
    if (root.prevTotal > 0 && total > root.prevTotal) {
      const busy = 1 - (idle - root.prevIdle) / (total - root.prevTotal)
      root.cpuPercent = Math.max(0, Math.min(100, Math.round(busy * 100)))
    }
    root.prevTotal = total
    root.prevIdle = idle
    root.memUsedGiB = Number(f[2]) / 1048576
    root.memTotalGiB = Number(f[3]) / 1048576
    root.gpuState = ["on", "off", "none"].indexOf(f[4]) >= 0 ? f[4] : "none"
    root.gpuPercent = Math.max(0, Math.min(100, Number(f[5]) || 0))
    root.vramUsedGiB = (Number(f[6]) || 0) / 1024
    root.vramTotalGiB = (Number(f[7]) || 0) / 1024
    root.tempC = f.length > 8 ? Math.max(0, Math.round(Number(f[8]) || 0)) : 0
    var ch = root.cpuHistory.concat([root.cpuPercent / 100])
    root.cpuHistory = ch.slice(Math.max(0, ch.length - root.maxSamples))
    var gh = root.gpuHistory.concat([root.gpuState === "on" ? root.gpuPercent / 100 : 0])
    root.gpuHistory = gh.slice(Math.max(0, gh.length - root.maxSamples))
  }

  Process {
    id: statsProc
    command: [Qt.resolvedUrl("stats.sh").toString().replace(/^file:\/\//, "")]
    stdout: StdioCollector {
      onStreamFinished: root.parse(this.text)
    }
  }

  Timer {
    interval: 2000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: if (!statsProc.running) statsProc.running = true
  }

  readonly property string gpuText: gpuState === "on" ? gpuPercent + "%" : "–"
  readonly property string vramText: gpuState === "on" ? gib(vramUsedGiB, 1) + "G" : "–"

  readonly property color blueColor: "#5aa9ff"
  readonly property color greenColor: "#4cc27a"
  // Amber while cool, orange when warm, red when hot.
  readonly property color tempColor: tempC >= 85 ? "#e5484d" : (tempC >= 70 ? "#f76b15" : "#f0b429")
  readonly property string tip: strings.t("tooltip")
      .arg(root.cpuPercent)
      .arg(root.gib(root.memUsedGiB, 1))
      .arg(root.gib(root.memTotalGiB, 1))
      .arg(root.gpuState === "on" ? strings.t("gpuPercent").arg(root.gpuPercent)
           : strings.t(root.gpuState === "off" ? "gpuOff" : "gpuNone"))
      .arg(root.gpuState === "on" ? strings.t("vram").arg(root.gib(root.vramUsedGiB, 1)).arg(root.gib(root.vramTotalGiB, 1))
           : "–")

  readonly property string fontFamily: root.bar ? root.bar.fontFamily : Style.font.family
  readonly property color dimText: Qt.rgba(1, 1, 1, 0.6)

  // One pill per reading: LABEL, a small graph, then the value.
  component Reading: Rectangle {
    id: pill
    property string label: ""
    property string value: ""
    property color tint: "white"
    property string graph: "none"      // "none", "bar" or "wave"
    property real fraction: 0
    property var history: []
    property string widthRef: ""

    anchors.verticalCenter: parent.verticalCenter
    height: Style.space(20)
    width: content.implicitWidth + Style.space(12)
    radius: height / 2
    color: Qt.rgba(1, 1, 1, 0.05)
    border.width: 1
    border.color: Qt.rgba(tint.r, tint.g, tint.b, 0.40)

    Row {
      id: content
      anchors.centerIn: parent
      spacing: Style.space(4)

      Text {
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: pill.label
        color: pill.tint
        font.family: root.fontFamily
        font.pixelSize: Style.font.body
      }

      // Thin fill bar for a share of a total.
      Rectangle {
        visible: pill.graph === "bar"
        anchors.verticalCenter: parent.verticalCenter
        width: Style.space(18)
        height: Style.space(4)
        radius: height / 2
        color: Qt.rgba(pill.tint.r, pill.tint.g, pill.tint.b, 0.20)

        Rectangle {
          width: parent.width * Math.max(0, Math.min(1, pill.fraction))
          height: parent.height
          radius: height / 2
          color: pill.tint
          Behavior on width { NumberAnimation { duration: Style.duration(200); easing.type: Easing.OutCubic } }
        }
      }

      // Rolling line of recent readings.
      Canvas {
        id: wave
        visible: pill.graph === "wave"
        width: Style.space(22)
        height: Style.space(11)
        anchors.verticalCenter: parent.verticalCenter

        onPaint: {
          var ctx = getContext("2d")
          ctx.clearRect(0, 0, width, height)
          var h = pill.history
          if (!h || h.length < 2) return
          var maxV = 0.25
          for (var n = 0; n < h.length; n++) if (h[n] > maxV) maxV = h[n]
          maxV = Math.min(1, Math.max(0.25, maxV * 1.15))
          var pts = []
          for (var i = 0; i < h.length; i++)
            pts.push({ x: (i / (root.maxSamples - 1)) * width, y: height - (h[i] / maxV) * height })
          ctx.beginPath()
          ctx.moveTo(pts[0].x, pts[0].y)
          for (var k = 1; k < pts.length; k++) {
            var mx = (pts[k - 1].x + pts[k].x) / 2
            ctx.bezierCurveTo(mx, pts[k - 1].y, mx, pts[k].y, pts[k].x, pts[k].y)
          }
          ctx.strokeStyle = pill.tint
          ctx.lineWidth = 1.5
          ctx.lineCap = "round"
          ctx.lineJoin = "round"
          ctx.stroke()
        }
        Connections {
          target: pill
          function onHistoryChanged() { wave.requestPaint() }
        }
        Component.onCompleted: requestPaint()
      }

      Text {
        id: valueText
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: pill.value
        color: pill.tint
        font.family: root.fontFamily
        font.pixelSize: Style.font.bodySmall
        // Reserve room for the widest value, so the pill doesn't change size
        // as the number goes between 1 and 3 digits.
        width: pill.widthRef !== "" ? Math.max(implicitWidth, refMetrics.advanceWidth) : implicitWidth
        horizontalAlignment: Text.AlignRight
      }

      TextMetrics {
        id: refMetrics
        font: valueText.font
        text: pill.widthRef
      }
    }

    MouseArea {
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onEntered: if (root.bar) root.bar.showTooltip(pill, root.tip)
      onExited: if (root.bar) root.bar.hideTooltip(pill)
      onClicked: {
        if (root.bar) { root.bar.hideTooltip(pill); root.bar.run("xdg-terminal-exec btop") }
      }
    }
  }

  Row {
    id: row
    spacing: Style.space(3)
    anchors.verticalCenter: parent.verticalCenter

    Reading {
      tint: root.blueColor; label: "\u{F061A}"; graph: "bar"
      fraction: root.memTotalGiB > 0 ? root.memUsedGiB / root.memTotalGiB : 0
      value: root.gib(root.memUsedGiB, 1) + "G"
    }
    Reading {
      tint: root.blueColor; label: "\u{F0EE0}"; graph: "wave"
      history: root.cpuHistory
      widthRef: "100%"
      value: root.cpuPercent + "%"
    }
    Reading {
      tint: root.greenColor; label: "\u{F035B}"; graph: "bar"
      fraction: root.vramTotalGiB > 0 ? root.vramUsedGiB / root.vramTotalGiB : 0
      value: root.vramText
    }
    Reading {
      tint: root.greenColor; label: "\u{F08AE}"; graph: "wave"
      history: root.gpuHistory
      widthRef: "100%"
      value: root.gpuText
    }
    Reading {
      tint: root.tempColor; label: "\u{F050F}"
      widthRef: "100°"
      value: root.tempC > 0 ? root.tempC + "°" : "–"
    }
  }
}
