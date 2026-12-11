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
  property bool pinnable: true
  signal guideRequested(string id)
  readonly property var strings: widget.strings
  readonly property color ink: Commons.Color.popups.text
  readonly property string title: item ? strings.t("extra." + item.id) : ""
  readonly property string meaning: item ? strings.t("meaning." + item.id) : ""
  readonly property string hint: item ? strings.t("extraHint." + (item.hint || item.id)) : ""
  readonly property bool pinned: item ? widget.pinnedExtras.includes(item.id) : false
  readonly property string timing: showTitle && item ? widget.extraTiming(item) : ""

  spacing: Style.space(8)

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
    Accessible.role: Accessible.Button
    Accessible.name: tooltipText
    Accessible.onPressAction: if (enabled) clicked()
  }

  RowLayout {
    Layout.fillWidth: true
    spacing: Style.space(6)

    ColumnLayout {
      Layout.fillWidth: true
      Layout.minimumWidth: 0
      spacing: Style.space(4)

      DetailText {
        visible: root.showTitle
        Layout.fillWidth: true
        color: root.ink
        font.pixelSize: Style.font.body
        font.bold: true
        text: root.title
      }

      DetailText {
        visible: root.timing !== ""
        Layout.fillWidth: true
        text: root.timing
        color: Style.selectedStateColor(root.ink, Commons.Color.accent)
      }

      DetailText {
        Layout.fillWidth: true
        text: root.hint
        visible: !root.showTitle && text !== ""
      }
    }

    DetailButton {
      Layout.alignment: Qt.AlignTop
      glyph: root.widget.prayerIcon("guide")
      tooltipText: root.strings.t("extraGuideFor").arg(root.title)
      onClicked: if (root.item) root.guideRequested(root.item.id)
    }

    DetailButton {
      Layout.alignment: Qt.AlignTop
      visible: !!root.item && root.pinnable
      glyph: root.widget.prayerIcon(root.pinned ? "remove" : "add")
      tooltipText: root.strings.t(root.pinned ? "removeFromTable" : "addToTable")
      enabled: !root.widget.savingSettings
      Accessible.description: root.title
      onClicked: if (root.item) root.widget.toggleExtraPin(root.item.id)
    }
  }

  DetailText {
    visible: root.showTitle && root.meaning !== ""
    Layout.fillWidth: true
    text: root.meaning
  }

  DetailText {
    visible: root.showTitle && root.hint !== "" && root.hint !== root.meaning
    Layout.fillWidth: true
    text: root.hint
    color: Util.alpha(root.ink, 0.73)
  }

  DetailText {
    visible: root.pinnable && root.widget.settingsFailed
    Layout.fillWidth: true
    color: Commons.Color.urgent
    text: root.strings.t("saveFailed")
  }
}
