pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import qs.Commons
import qs.Commons as Commons
import qs.Ui

Controls.AbstractButton {
  id: root

  property string glyph: ""
  property int buttonSize: Style.space(28)
  property int iconSize: Style.font.icon
  property color foreground: Commons.Color.popups.text
  property string tooltipText: ""
  property bool bordered: false
  property bool focusable: false
  property bool selected: false
  property bool hasCursor: false
  readonly property bool hot: hovered || hasCursor

  implicitWidth: buttonSize
  implicitHeight: buttonSize
  padding: 0
  hoverEnabled: true
  focusPolicy: focusable ? Qt.TabFocus : Qt.NoFocus
  Keys.onReturnPressed: if (enabled) clicked()
  Keys.onEnterPressed: if (enabled) clicked()

  background: BorderSurface {
    radius: Style.cornerRadius
    color: root.pressed ? Style.pressedFillFor(root.foreground, Commons.Color.accent)
      : root.visualFocus ? Style.focusFillFor(root.foreground, Commons.Color.accent)
      : root.hot ? Style.hoverFillFor(root.foreground, Commons.Color.accent)
      : root.selected ? Style.selectedFillFor(root.foreground, Commons.Color.accent) : "transparent"
    borderSpec: root.visualFocus || root.hot || root.bordered
      ? Border.controlSpec(root.visualFocus ? "focus" : root.hot ? "hover-cursor" : "normal",
        root.foreground, Commons.Color.accent) : Border.none()
    Behavior on color {
      enabled: !root.visualFocus
      ColorAnimation { duration: Style.duration(root.pressed ? 70 : 110) }
    }
  }

  contentItem: Item {
    PrayerGlyph {
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      width: root.buttonSize
      height: parent.height
      text: root.glyph
      color: root.selected ? Style.selectedStateColor(root.foreground, Commons.Color.accent) : root.foreground
      font.pixelSize: root.iconSize
      scale: root.pressed && root.hovered ? 0.92 : 1
      Behavior on scale {
        NumberAnimation {
          duration: Style.duration(root.pressed ? 75 : 130)
          easing.type: Easing.Bezier
          easing.bezierCurve: Style.easeOut
        }
      }
    }
  }

  HoverHandler { cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor }

  Controls.ToolTip {
    visible: root.hovered && !root.pressed && root.tooltipText !== ""
    text: root.tooltipText
    delay: 400
    padding: Style.space(6)
    background: BorderSurface {
      color: Commons.Color.tooltip.background
      border.color: Commons.Color.tooltip.border
      border.width: 1
    }
    contentItem: Text {
      text: root.tooltipText
      color: Commons.Color.tooltip.text
      font.family: Style.font.family
      font.pixelSize: Style.font.bodySmall
    }
  }
}
