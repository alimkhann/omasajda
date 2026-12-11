pragma ComponentBehavior: Bound

import QtQuick
import qs.Commons as Commons

PrayerIconButton {
  id: root

  required property var widget
  glyph: widget.prayerIcon(Commons.I18n.rightToLeft ? "forward" : "back")
  focusable: true
  Accessible.role: Accessible.Button
  Accessible.name: tooltipText
  Accessible.onPressAction: if (enabled) clicked()
}
