pragma ComponentBehavior: Bound

import QtQuick
import qs.Commons

Item {
  id: root

  property alias text: glyph.text
  property alias color: glyph.color
  property alias font: glyph.font

  implicitWidth: Math.max(metrics.advanceWidth, metrics.tightBoundingRect.width)
  implicitHeight: glyph.implicitHeight
  Accessible.ignored: true

  TextMetrics {
    id: metrics
    text: glyph.text
    font: glyph.font
    renderType: glyph.renderType
  }

  Text {
    id: glyph
    x: Math.round((root.width - metrics.tightBoundingRect.width) / 2 - metrics.tightBoundingRect.x)
    y: Math.round((root.height - metrics.tightBoundingRect.height) / 2 - metrics.tightBoundingRect.y - baselineOffset)
    textFormat: Text.PlainText
    font.family: Style.font.family
    font.pixelSize: Style.font.icon
  }
}
