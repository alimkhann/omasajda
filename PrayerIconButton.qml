pragma ComponentBehavior: Bound

import QtQuick
import qs.Commons
import qs.Ui

Button {
  id: root

  property string glyph: ""
  property int buttonSize: Style.space(28)

  implicitWidth: buttonSize
  implicitHeight: buttonSize

  PrayerGlyph {
    anchors.right: parent.right
    width: root.buttonSize
    height: parent.height
    text: root.glyph
    color: root.foreground
    font.pixelSize: root.iconSize
  }
}
