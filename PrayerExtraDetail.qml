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
  readonly property bool pinned: item ? widget.pinnedExtras.includes(item.id) : false

  spacing: Style.space(6)

  Text {
    visible: root.showTitle
    Layout.fillWidth: true
    textFormat: Text.PlainText
    wrapMode: Text.WordWrap
    color: root.ink
    font.family: Style.font.family
    font.pixelSize: Style.font.body
    font.bold: true
    text: {
      const time = root.item ? root.widget.extraTiming(root.item) : ""
      return time ? root.strings.t("extraTooltip").arg(root.title).arg(time) : root.title
    }
  }

  Text {
    Layout.fillWidth: true
    textFormat: Text.PlainText
    wrapMode: Text.Wrap
    color: Util.alpha(root.ink, 0.8)
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
    text: root.item ? root.strings.t("extraHint." + (root.item.hint || root.item.id)) : ""
  }

  RowLayout {
    Layout.alignment: Qt.AlignRight
    spacing: Style.space(6)

    Button {
      text: root.strings.t("extraGuide")
      foreground: root.ink
      bordered: true
      focusable: true
      onClicked: if (root.item) Qt.openUrlExternally(root.item.guide)
      Accessible.role: Accessible.Button
      Accessible.name: root.strings.t("extraGuideFor").arg(root.title)
      Accessible.onPressAction: clicked()
    }

    Button {
      visible: !!root.item && !root.caution
      text: root.strings.t(root.pinned ? "removeFromTable" : "addToTable")
      foreground: root.ink
      bordered: true
      focusable: true
      enabled: !root.widget.savingSettings
      onClicked: if (root.item) root.widget.toggleExtraPin(root.item.id)
      Accessible.role: Accessible.Button
      Accessible.name: text
      Accessible.description: root.title
      Accessible.onPressAction: if (enabled) clicked()
    }
  }

  Text {
    visible: !root.caution && root.widget.settingsFailed
    Layout.fillWidth: true
    textFormat: Text.PlainText
    wrapMode: Text.Wrap
    color: Commons.Color.urgent
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
    text: root.strings.t("saveFailed")
  }
}
