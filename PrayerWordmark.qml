pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Commons as Commons

RowLayout {
  id: root

  property string version: ""
  readonly property color ink: Commons.Color.popups.text
  readonly property color background: blend(Commons.Color.background, Commons.Color.popups.background,
                                             Commons.Color.popups.background.a)
  readonly property color contrastPole: contrast("#ffffff", background) > contrast("#000000", background)
                                        ? "#ffffff" : "#000000"
  readonly property color themeInk: legible(blend(background, ink, ink.a))
  readonly property color accent: Commons.Color.accent
  readonly property color themeAccent: legible(blend(background, accent, accent.a))
  readonly property color low: themeAccent
  readonly property color mid: legible(blend(themeAccent, themeInk, 0.28))
  readonly property color high: legible(blend(themeInk, themeAccent, 0.24))
  readonly property color shineLow: blend(themeAccent, contrastPole, 0.88)
  readonly property color shineMid: blend(themeInk, contrastPole, 0.88)
  readonly property color shineHigh: contrastPole
  readonly property int pixel: Math.max(1, Style.space(2))
  readonly property bool hovered: pointer.hovered || mouseHover.containsMouse
  readonly property bool colorized: hovered && !Style.reduceMotion
  property real colorOpacity: colorized ? 1 : 0
  readonly property int nativeFrameRate: 120
  readonly property real waveDuration: 100 * 1000 / nativeFrameRate
  readonly property real cellFrameDuration: 2 * 1000 / nativeFrameRate
  readonly property int shimmerDuration: Math.ceil(waveDuration + 14 * cellFrameDuration)
  property real sweep: -12
  property bool versionShown: false

  onSweepChanged: if (colorized && sweep >= waveDuration * 0.90) versionShown = true

  Behavior on colorOpacity {
    NumberAnimation {
      duration: Style.duration(root.colorized ? 90 : 185)
      easing.type: root.colorized ? Easing.OutCubic : Easing.InOutQuad
    }
  }

  spacing: Style.space(5)
  Accessible.name: root.version ? "OmaSajda v" + root.version : "OmaSajda"

  function blend(a: color, b: color, amount: real): color {
    return Qt.rgba(a.r + (b.r - a.r) * amount,
                   a.g + (b.g - a.g) * amount,
                   a.b + (b.b - a.b) * amount, 1)
  }

  function luminance(color: color): real {
    function linear(value) {
      return value <= 0.04045 ? value / 12.92 : Math.pow((value + 0.055) / 1.055, 2.4)
    }
    return 0.2126 * linear(color.r) + 0.7152 * linear(color.g) + 0.0722 * linear(color.b)
  }

  function contrast(a: color, b: color): real {
    const first = luminance(a)
    const second = luminance(b)
    return (Math.max(first, second) + 0.05) / (Math.min(first, second) + 0.05)
  }

  function legible(color: color): color {
    let candidate = color
    for (let step = 0; step < 8; ++step) {
      if (contrast(candidate, background) >= 4.5) return candidate
      candidate = blend(candidate, contrastPole, 0.32)
    }
    return contrastPole
  }

  onColorizedChanged: {
    if (colorized) {
      shimmer.restart()
      replay.restart()
    } else {
      replay.stop()
      shimmer.stop()
      versionShown = false
    }
  }

  FontLoader {
    id: face
    source: Qt.resolvedUrl("assets/omarchy-font/OmarchyFont.ttf")
  }

  component WordmarkText: Text {
    text: "OmaSajda"
    textFormat: Text.PlainText
    font.family: face.status === FontLoader.Ready ? face.name : Style.font.family
    font.pixelSize: Style.font.heading + Style.space(2)
    Accessible.ignored: true
  }

  Item {
    id: title
    implicitWidth: base.width
    implicitHeight: base.height

    WordmarkText {
      id: base
      color: root.ink
    }

    Loader {
      anchors.fill: base
      active: root.colorized || root.colorOpacity > 0
      opacity: root.colorOpacity
      sourceComponent: Item {
        id: pixelGrid
        readonly property int cell: root.pixel
        readonly property int rows: Math.ceil(height / cell)
        readonly property int columns: Math.ceil(width / cell)
        readonly property int lastGroup: Math.max(1, columns + rows - 2)
        readonly property real elapsed: root.sweep + 12
        function colorAtRow(row, low, mid, high) {
          const steps = Math.floor((rows - row) / rows * 24)
          return steps < 12 ? root.blend(low, mid, steps / 12)
                            : root.blend(mid, high, (steps - 12) / 12)
        }

        function lastStartedGroup(tick) {
          const time = (elapsed - tick * root.cellFrameDuration) / root.waveDuration
          if (time < 0)
            return -1
          if (time >= 1)
            return lastGroup
          const step = time < 0.5
                       ? (1 - Math.sqrt(1 - Math.pow(2 * time, 2))) / 2
                       : (Math.sqrt(1 - Math.pow(2 - 2 * time, 2)) + 1) / 2
          return Math.floor(step * lastGroup)
        }

        Repeater {
          model: pixelGrid.rows
          delegate: Item {
            id: row
            required property int index
            readonly property int offset: pixelGrid.rows - 1 - index
            readonly property color normal: pixelGrid.colorAtRow(index, root.low, root.mid, root.high)
            readonly property color bright: pixelGrid.colorAtRow(index, root.shineLow, root.shineMid, root.shineHigh)
            y: index * pixelGrid.cell
            width: pixelGrid.width
            height: Math.min(pixelGrid.cell, pixelGrid.height - y)
            clip: true

            WordmarkText {
              y: -row.y
              color: row.normal
            }

            Repeater {
              model: [
                { from: 1, to: 2, amount: 1 / 3 },
                { from: 2, to: 3, amount: 2 / 3 },
                { from: 3, to: 12, amount: 1 },
                { from: 12, to: 13, amount: 2 / 3 },
                { from: 13, to: 14, amount: 1 / 3 }
              ]
              delegate: Item {
                id: patch
                required property var modelData
                readonly property int first: Math.max(0, pixelGrid.lastStartedGroup(modelData.to) - row.offset + 1)
                readonly property int last: Math.min(pixelGrid.columns - 1, pixelGrid.lastStartedGroup(modelData.from) - row.offset)
                x: first * pixelGrid.cell
                width: Math.max(0, last - first + 1) * pixelGrid.cell
                height: row.height
                visible: width > 0
                clip: true

                WordmarkText {
                  x: -patch.x
                  y: -row.y
                  color: root.blend(row.normal, row.bright, patch.modelData.amount)
                }
              }
            }
          }
        }
      }
    }

    HoverHandler {
      id: pointer
      margin: Style.space(4)
    }

    MouseArea {
      id: mouseHover
      anchors.fill: parent
      anchors.margins: -Style.space(4)
      hoverEnabled: true
      acceptedButtons: Qt.NoButton
    }
  }

  Text {
    Layout.alignment: Qt.AlignBottom
    text: root.version ? "v" + root.version : ""
    opacity: root.hovered && (Style.reduceMotion || root.versionShown) ? 1 : 0
    color: root.legible(root.blend(root.themeInk, root.background, 0.25))
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
    Behavior on opacity {
      NumberAnimation {
        duration: Style.duration(root.hovered ? 150 : 160)
        easing.type: Easing.OutCubic
      }
    }
    Accessible.ignored: true
  }

  Timer {
    id: replay
    interval: 2300
    onTriggered: if (root.colorized) shimmer.restart()
  }

  NumberAnimation {
    id: shimmer
    target: root
    property: "sweep"
    from: -12
    to: root.shimmerDuration - 12
    duration: root.shimmerDuration
    easing.type: Easing.Linear
  }
}
