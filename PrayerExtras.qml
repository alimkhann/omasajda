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
  readonly property var entries: visible ? ExtraSchedule.extraEntries(day, widget.tradition, widget.yearRoundTarawih) : []
  property string selectedId: ""
  readonly property var selected: entries.find(entry => entry.id === selectedId)

  implicitHeight: stack.implicitHeight
  Keys.onEscapePressed: {
    if (selectedId) selectedId = ""
    else exitRequested()
  }
  onVisibleChanged: if (!visible) selectedId = ""

  function focusFirst() {
    if (icons.count) icons.itemAt(0).forceActiveFocus()
  }

  function title(entry) {
    return strings.t("extra." + entry.id)
  }

  function timing(entry) {
    if (!entry.start) return ""
    return entry.end ? strings.t("extraRange").arg(entry.start.time).arg(entry.end.time) : entry.start.time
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
          readonly property bool activeCaution: modelData.restricted === true &&
            modelData.start.at <= root.widget.now && root.widget.now < modelData.end.at
          readonly property string time: root.timing(modelData)
          readonly property string label: root.title(modelData)
          width: Style.space(25)
          height: Style.space(29)
          focusable: true
          iconText: root.widget.prayerIcon(modelData.id)
          iconSize: Style.font.iconLarge
          horizontalPadding: Style.space(2)
          verticalPadding: Style.space(3)
          foreground: modelData.restricted === true ? Commons.Color.urgent : root.ink
          accent: foreground
          bordered: activeCaution || (modelData.restricted === true && root.selectedId === modelData.id)
          hasCursor: bordered
          selected: modelData.restricted !== true && root.selectedId === modelData.id
          tooltipText: time ? root.strings.t("extraTooltip").arg(label).arg(time) : label
          onClicked: root.selectedId = root.selectedId === modelData.id ? "" : modelData.id
          Accessible.role: Accessible.Button
          Accessible.name: label
          Accessible.description: time
          Accessible.onPressAction: root.selectedId = root.selectedId === modelData.id ? "" : modelData.id
        }
      }
    }

    RowLayout {
      visible: !!root.selected
      Layout.fillWidth: true
      spacing: Style.space(8)

      ColumnLayout {
        Layout.fillWidth: true
        spacing: Style.space(3)

        Text {
          Layout.fillWidth: true
          textFormat: Text.PlainText
          wrapMode: Text.WordWrap
          color: root.selected && root.selected.restricted ? Commons.Color.urgent : root.ink
          font.family: Style.font.family
          font.pixelSize: Style.font.body
          font.bold: true
          text: {
            if (!root.selected) return ""
            const time = root.timing(root.selected)
            return time ? root.strings.t("extraTooltip").arg(root.title(root.selected)).arg(time)
              : root.title(root.selected)
          }
        }

        Text {
          Layout.fillWidth: true
          textFormat: Text.PlainText
          wrapMode: Text.WordWrap
          color: Util.alpha(root.ink, 0.72)
          font.family: Style.font.family
          font.pixelSize: Style.font.bodySmall
          text: root.selected ? root.strings.t("extraHint." + (root.selected.hint || root.selected.id)) : ""
        }
      }

      Button {
        text: root.strings.t("extraGuide")
        foreground: root.ink
        bordered: true
        focusable: true
        onClicked: if (root.selected) Qt.openUrlExternally(root.selected.guide)
        Accessible.role: Accessible.Button
        Accessible.name: root.selected ? root.strings.t("extraGuideFor").arg(root.title(root.selected)) : text
        Accessible.onPressAction: if (root.selected) Qt.openUrlExternally(root.selected.guide)
      }
    }
  }
}
