pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Extras.js" as ExtraSchedule

FocusScope {
  id: root

  required property var widget
  required property var day
  signal exitRequested()
  readonly property var strings: widget.strings
  readonly property color ink: Commons.Color.popups.text
  readonly property var entries: ExtraSchedule.extraEntries(day, widget.tradition, widget.yearRoundTarawih)
  property string selectedId: ""
  readonly property var selected: entries.find(entry => entry.id === selectedId)

  implicitHeight: stack.implicitHeight
  Keys.onEscapePressed: {
    if (selectedId) selectedId = ""
    else exitRequested()
  }
  onVisibleChanged: if (!visible) selectedId = ""
  onDayChanged: selectedId = ""

  function focusFirst() {
    if (icons.count) icons.itemAt(0).forceActiveFocus()
  }

  function title(entry) {
    return strings.t("extra." + entry.id)
  }

  ColumnLayout {
    id: stack
    width: root.width
    spacing: Style.space(7)

    Flow {
      Layout.fillWidth: true
      spacing: Style.space(2)

      Repeater {
        id: icons
        model: root.entries

        delegate: Button {
          id: extraIcon
          required property var modelData
          readonly property string time: root.widget.extraTiming(modelData)
          readonly property string label: root.title(modelData)
          width: Style.space(25)
          height: Style.space(29)
          focusable: true
          iconText: root.widget.prayerIcon(modelData.id)
          iconSize: Style.font.iconLarge
          horizontalPadding: Style.space(2)
          verticalPadding: Style.space(3)
          foreground: root.ink
          accent: Commons.Color.accent
          selected: root.selectedId === modelData.id
          active: root.widget.pinnedExtras.includes(modelData.id)
          tooltipText: time ? root.strings.t("extraTooltip").arg(label).arg(time) : label
          onClicked: root.selectedId = root.selectedId === modelData.id ? "" : modelData.id
          Accessible.role: Accessible.Button
          Accessible.name: label
          Accessible.description: time
          Accessible.onPressAction: root.selectedId = root.selectedId === modelData.id ? "" : modelData.id
        }
      }
    }

    PrayerExtraDetail {
      visible: !!root.selected
      Layout.fillWidth: true
      widget: root.widget
      item: root.selected
      showTitle: true
    }
  }
}
