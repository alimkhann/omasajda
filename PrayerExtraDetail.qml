pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Commons as Commons
import qs.Ui

ColumnLayout {
  id: root

  required property var widget
  required property var item
  property bool showTitle: false
  property bool caution: false
  readonly property var strings: widget.strings
  readonly property color ink: Commons.Color.popups.text
  readonly property string title: item ? strings.t("extra." + item.id) : ""
  readonly property string meaning: item ? strings.t("meaning." + item.id) : ""
  readonly property string hint: item ? strings.t("extraHint." + (item.hint || item.id)) : ""
  readonly property bool pinned: item ? widget.pinnedExtras.includes(item.id) : false

  spacing: Style.space(5)

  component DetailText: Text {
    textFormat: Text.PlainText
    wrapMode: Text.Wrap
    color: Util.alpha(root.ink, 0.82)
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
  }

  component DetailButton: PrayerIconButton {
    foreground: root.ink
    bordered: true
    focusable: true
    verticalPadding: Style.space(4)
    horizontalPadding: Style.space(5)
    Accessible.role: Accessible.Button
    Accessible.name: tooltipText
    Accessible.onPressAction: if (enabled) clicked()
  }

  RowLayout {
    Layout.fillWidth: true
    spacing: Style.space(6)

    ColumnLayout {
      Layout.fillWidth: true
      spacing: Style.space(1)

      DetailText {
        visible: root.showTitle
        Layout.fillWidth: true
        color: root.ink
        font.pixelSize: Style.font.body
        font.bold: true
        text: root.title
      }

      DetailText {
        Layout.fillWidth: true
        text: {
          if (!root.showTitle) return root.hint
          const time = root.item ? root.widget.extraTiming(root.item) : ""
          return time ? root.strings.t("extraTooltip").arg(root.meaning).arg(time) : root.meaning
        }
        font.pixelSize: root.showTitle ? Style.font.caption : Style.font.bodySmall
      }
    }

    DetailButton {
      Layout.alignment: Qt.AlignTop
      glyph: root.widget.prayerIcon("guide")
      tooltipText: root.strings.t("extraGuideFor").arg(root.title)
      onClicked: if (root.item) Qt.openUrlExternally(root.item.guide)
    }

    DetailButton {
      Layout.alignment: Qt.AlignTop
      visible: !!root.item && !root.caution
      glyph: root.widget.prayerIcon(root.pinned ? "remove" : "add")
      tooltipText: root.strings.t(root.pinned ? "removeFromTable" : "addToTable")
      enabled: !root.widget.savingSettings
      Accessible.description: root.title
      onClicked: if (root.item) root.widget.toggleExtraPin(root.item.id)
    }
  }

  DetailText {
    visible: root.showTitle
    Layout.fillWidth: true
    text: root.hint
  }

  DetailText {
    visible: !root.caution && root.widget.settingsFailed
    Layout.fillWidth: true
    color: Commons.Color.urgent
    text: root.strings.t("saveFailed")
  }
}
