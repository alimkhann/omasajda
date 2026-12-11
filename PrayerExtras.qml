pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import qs.Commons
import qs.Commons as Commons
import "Extras.js" as ExtraSchedule

FocusScope {
  id: root

  required property var widget
  required property var day
  signal exitRequested()
  signal guideRequested(string id)
  readonly property var strings: widget.strings
  readonly property color ink: Commons.Color.popups.text
  readonly property color accent: Style.selectedStateColor(ink, Commons.Color.accent)
  readonly property color popupColor: Commons.Color.popups.background
  readonly property color tabBase: Qt.rgba(popupColor.r, popupColor.g, popupColor.b, 1)
  readonly property color railColor: Qt.tint(tabBase, Util.alpha(ink, 0.055))
  readonly property color selectedColor: Qt.tint(tabBase, Util.alpha(ink, 0.12))
  readonly property var entries: ExtraSchedule.extraEntries(day, widget.tradition)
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
    if (tabs.count) tabs.itemAt(0).forceActiveFocus(Qt.TabFocusReason)
  }

  ColumnLayout {
    id: stack
    width: root.width
    spacing: 0

    Rectangle {
      Layout.fillWidth: true
      implicitHeight: rail.implicitHeight
      color: root.railColor
      radius: Style.cornerRadius

      RowLayout {
        id: rail
        anchors.fill: parent
        spacing: 0
        uniformCellSizes: true

        Repeater {
          id: tabs
          model: root.entries

          delegate: Controls.AbstractButton {
            id: tab
            required property int index
            required property var modelData
            readonly property bool selected: root.selectedId === modelData.id
            readonly property bool pinned: !modelData.mosque && root.widget.pinnedExtras.includes(modelData.id)
            readonly property string label: root.strings.t("extra." + modelData.id)
            readonly property string meaning: root.strings.t("meaning." + modelData.id)
            readonly property string time: root.widget.extraTiming(modelData)
            readonly property string description: time ? root.strings.t("extraTooltip").arg(meaning).arg(time) : meaning
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            implicitHeight: Style.space(30)
            padding: 0
            focusPolicy: Qt.TabFocus
            hoverEnabled: true
            KeyNavigation.left: index > 0 ? tabs.itemAt(index - 1) : null
            KeyNavigation.right: index + 1 < tabs.count ? tabs.itemAt(index + 1) : null
            onClicked: {
              root.selectedId = selected ? "" : modelData.id
              if (root.selectedId && hovered && Style.duration(1) > 0) detailsFade.restart()
            }
            Keys.onReturnPressed: clicked()
            Keys.onEnterPressed: clicked()
            Accessible.role: Accessible.PageTab
            Accessible.name: label
            Accessible.description: description
            Accessible.selected: selected
            Accessible.onPressAction: clicked()
            HoverHandler { cursorShape: Qt.PointingHandCursor }

            Controls.ToolTip {
              id: tabTooltip
              delay: 400
              visible: tab.hovered && !tab.selected
              text: root.strings.t("extraTooltip").arg(tab.label).arg(tab.description)
              width: Math.min(implicitWidth, root.width)
              padding: Style.space(6)
              margins: Style.space(6)

              background: Rectangle {
                color: Commons.Color.tooltip.background
                border.color: Commons.Color.tooltip.border
              }

              contentItem: Text {
                text: tabTooltip.text
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                font.family: Style.font.family
                font.pixelSize: Style.font.bodySmall
                color: Commons.Color.tooltip.text
              }
            }

            background: Rectangle {
              color: tab.selected ? root.selectedColor : tab.hovered ? Util.alpha(root.ink, 0.075) : "transparent"
              radius: Style.cornerRadius
              bottomLeftRadius: 0
              bottomRightRadius: 0
              border.width: tab.visualFocus ? 1 : 0
              border.color: root.accent
              Behavior on color {
                enabled: !tab.selected && !tab.visualFocus
                ColorAnimation { duration: Style.duration(95) }
              }
            }

            contentItem: PrayerGlyph {
              text: root.widget.prayerIcon(tab.modelData.id)
              color: tab.selected ? root.accent : root.ink
              font.family: Style.font.family
              font.pixelSize: Style.font.iconLarge
              Accessible.ignored: true
            }

            Rectangle {
              visible: tab.pinned
              anchors.top: parent.top
              anchors.right: parent.right
              anchors.margins: Style.space(5)
              width: Style.space(3)
              height: width
              radius: width / 2
              color: root.accent
            }
          }
        }
      }
    }

    Rectangle {
      visible: !!root.selected
      Layout.fillWidth: true
      implicitHeight: details.implicitHeight + Style.space(18)
      color: root.selectedColor
      radius: Style.cornerRadius
      topLeftRadius: 0
      topRightRadius: 0

      NumberAnimation {
        id: detailsFade
        target: details
        property: "opacity"
        from: 0.78
        to: 1
        duration: Style.duration(140)
      }

      PrayerExtraDetail {
        id: details
        anchors.fill: parent
        anchors.margins: Style.space(9)
        widget: root.widget
        item: root.selected
        showTitle: true
        pinnable: !root.selected?.mosque
        onGuideRequested: id => root.guideRequested(id)
      }
    }
  }
}
