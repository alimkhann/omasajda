pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Extras.js" as ExtraSchedule

PanelKeyCatcher {
  id: root

  required property var widget
  readonly property var strings: widget.strings
  readonly property var selectedDay: widget.showTomorrow ? widget.view.tomorrow : widget.view.today
  readonly property var profile: widget.timetable ? widget.timetable.profile : null
  readonly property var current: widget.current
  readonly property var next: widget.next
  readonly property bool editing: widget.settingsOpen
  readonly property Item initialFocus: editing && settingsLoader.item ? settingsLoader.item.initialFocus : root
  property int footerFocus: 0
  property string openTableDetail: ""
  readonly property var tableRows: ExtraSchedule.timetableRows(selectedDay, widget.tradition, widget.pinnedExtras)
  readonly property color ink: Commons.Color.popups.text
  readonly property color muted: Util.alpha(ink, 0.72)
  readonly property color faded: Util.alpha(ink, 0.58)
  readonly property color accent: Style.selectedStateColor(ink, Commons.Color.accent)
  readonly property color divider: Util.alpha(ink, 0.11)

  implicitHeight: editing ? (settingsLoader.item ? settingsLoader.item.implicitHeight : 0) : stack.implicitHeight
  blocked: editing || extraPanel.activeFocus || table.activeFocus || hero.activeFocus
  onSelectedDayChanged: openTableDetail = ""
  onEditingChanged: Qt.callLater(function() { root.initialFocus.forceActiveFocus() })
  onCloseRequested: widget.close()
  onTabRequested: direction => {
    if (direction > 0 && extraPanel.visible) extraPanel.focusFirst()
    else if (direction > 0 && hero.focusNext()) return
    else if (direction > 0 && table.focusFirst()) return
    else widget.bar.switchPanelFrom(widget, direction)
  }
  onActiveFocusChanged: if (!activeFocus) footerFocus = 0
  onMoveRequested: (dx, dy) => {
    footerFocus = dy
    if (dx !== 0 && widget.view.tomorrow) widget.showTomorrow = dx > 0
  }
  onActivateRequested: {
    if (footerFocus === -1 && selectedDay) widget.saveSetting("showExtras", !widget.showExtras)
    else if (footerFocus === 1 || !widget.hasLocation) widget.settingsOpen = true
    else if (widget.failed) widget.refresh()
    else hero.toggleTiming()
  }

  component PanelText: Text {
    textFormat: Text.PlainText
    color: root.ink
    font.family: Style.font.family
    font.pixelSize: Style.font.body
  }

  Loader {
    id: settingsLoader
    anchors.fill: parent
    active: root.editing
    sourceComponent: PrayerSettings { widget: root.widget }
  }

  Flickable {
    anchors.fill: parent
    visible: !root.editing
    contentWidth: width
    contentHeight: stack.implicitHeight
    boundsBehavior: Flickable.StopAtBounds
    interactive: contentHeight > height
    clip: true

    ColumnLayout {
      id: stack
      width: parent.width
      spacing: Style.space(11)

      RowLayout {
        Layout.fillWidth: true
        spacing: Style.space(12)

        PanelText {
          text: root.strings.t("title")
          font.pixelSize: Style.font.heading
          font.bold: true
        }

        PanelText {
          visible: root.profile !== null
          Layout.fillWidth: true
          horizontalAlignment: Text.AlignRight
          text: root.profile ? root.profile.name : ""
          color: root.muted
          elide: Text.ElideRight
        }

        PrayerIconButton {
          glyph: root.widget.prayerIcon("settings")
          tooltipText: root.strings.t("settings")
          foreground: root.ink
          horizontalPadding: Style.space(7)
          verticalPadding: Style.space(4)
          hasCursor: root.footerFocus === 1
          onClicked: root.widget.settingsOpen = true
          Accessible.role: Accessible.Button
          Accessible.name: tooltipText
          Accessible.onPressAction: clicked()
        }
      }

      RowLayout {
        visible: root.widget.solarRestriction !== null
        Layout.fillWidth: true
        spacing: Style.space(6)

        PrayerGlyph {
          text: root.widget.prayerIcon("caution")
          font.pixelSize: Style.font.icon
          color: Commons.Color.urgent
          Accessible.ignored: true
        }

        ColumnLayout {
          Layout.fillWidth: true
          spacing: Style.space(2)

          PanelText {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            color: Commons.Color.urgent
            font.bold: true
            text: root.widget.solarRestriction ? root.strings.t("solarAlert")
              .arg(root.strings.t("extra." + root.widget.solarRestriction.id)).arg(root.widget.restrictionCountdown) : ""
          }

          PanelText {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            font.pixelSize: Style.font.bodySmall
            color: root.muted
            text: root.strings.t("solarScope")
          }
        }
      }

      PrayerHero {
        id: hero
        Layout.fillWidth: true
        widget: root.widget
        onExitRequested: root.forceActiveFocus()
      }

      ColumnLayout {
        visible: root.selectedDay === null
        Layout.fillWidth: true
        spacing: Style.space(5)

        PanelText {
          Layout.fillWidth: true
          wrapMode: Text.WordWrap
          text: root.strings.t(root.widget.loading ? "loading" : root.widget.failed ? "unavailable" : "chooseCity")
        }

        PanelText {
          visible: root.widget.failed && !root.widget.loading
          Layout.fillWidth: true
          wrapMode: Text.WordWrap
          color: root.muted
          text: root.strings.t("checkSettings")
        }

        Button {
          visible: root.widget.failed && !root.widget.loading
          text: root.strings.t("tryAgain")
          foreground: root.ink
          bordered: true
          onClicked: root.widget.refresh()
          Accessible.role: Accessible.Button
          Accessible.name: text
          Accessible.onPressAction: root.widget.refresh()
        }
      }

      PanelText {
        visible: root.selectedDay !== null && root.next === null
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        color: root.muted
        text: root.strings.t("noNext")
      }

      RowLayout {
        visible: root.selectedDay !== null
        Layout.fillWidth: true
        spacing: Style.space(8)

        RowLayout {
          spacing: Style.space(3)

          Repeater {
            model: ["today", "tomorrow"]

            delegate: Controls.AbstractButton {
              id: dayButton
              required property string modelData
              readonly property bool selectedDay: root.widget.showTomorrow === (modelData === "tomorrow")
              implicitWidth: dayLabel.implicitWidth + Style.space(18)
              implicitHeight: Style.space(29)
              hoverEnabled: true
              focusPolicy: Qt.NoFocus
              onClicked: root.widget.showTomorrow = modelData === "tomorrow"
              Accessible.role: Accessible.PageTab
              Accessible.name: dayLabel.text
              Accessible.selected: selectedDay
              Accessible.onPressAction: clicked()

              HoverHandler { cursorShape: Qt.PointingHandCursor }

              background: Rectangle {
                color: dayButton.selectedDay ? Util.alpha(root.accent, 0.18)
                  : dayButton.hovered ? Util.alpha(root.ink, 0.075) : "transparent"
                radius: Style.cornerRadius

                Behavior on color { ColorAnimation { duration: Style.duration(120) } }
              }

              contentItem: PanelText {
                id: dayLabel
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: root.strings.t(dayButton.modelData)
                font.pixelSize: Style.font.bodySmall
                font.bold: true
                color: dayButton.selectedDay ? root.ink : root.muted
              }
            }
          }
        }

        PanelText {
          Layout.fillWidth: true
          horizontalAlignment: Text.AlignRight
          color: root.muted
          font.pixelSize: Style.font.bodySmall
          text: root.widget.dateLabel(root.selectedDay)
          elide: Text.ElideRight
        }
      }

      FocusScope {
        id: table
        Layout.fillWidth: true
        visible: root.selectedDay !== null
        implicitHeight: rows.implicitHeight + Style.space(6)
        Keys.onEscapePressed: {
          root.openTableDetail = ""
          root.forceActiveFocus()
        }

        function focusFirst() {
          const index = root.tableRows.findIndex(row => !!row.detail)
          const first = index < 0 ? null : rowRepeater.itemAt(index)
          if (!first) return false
          first.disclosure.forceActiveFocus(Qt.TabFocusReason)
          return true
        }

        Rectangle {
          anchors.fill: parent
          radius: Style.cornerRadius
          color: Util.alpha(root.ink, 0.025)
          border.color: root.divider
        }

        ColumnLayout {
          id: rows
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.top: parent.top
          anchors.margins: Style.space(3)
          spacing: 0

          Repeater {
            id: rowRepeater
            model: root.tableRows

            delegate: ColumnLayout {
              id: prayerRow
              required property var modelData
              readonly property var detail: modelData.detail
              readonly property bool expanded: !!detail && root.openTableDetail === modelData.id
              readonly property bool passed: ExtraSchedule.rowPassed(modelData, root.widget.now, root.current)
              readonly property bool caution: modelData.kind === "caution"
              readonly property bool activeCaution: caution && modelData.at <= root.widget.now && !passed
              readonly property bool upcoming: !!root.next && modelData.at === root.next.entry.at &&
                modelData.id === root.next.entry.id
              readonly property bool current: !!root.current && modelData.at === root.current.at &&
                modelData.id === root.current.id
              readonly property color detailSurface: Util.alpha(root.ink, 0.115)
              readonly property color warningInk: Commons.Color.urgent
              readonly property color fadedWarning: Util.alpha(warningInk, 0.65)
              readonly property color rowInk: passed ? root.faded : caution ? warningInk
                : upcoming ? root.accent : modelData.kind === "marker" ? root.muted : root.ink
              readonly property string name: modelData.kind === "prayer" || modelData.id === "sunrise"
                ? root.widget.prayerName(modelData) : root.strings.t("extra." + modelData.id)
              readonly property string meaning: modelData.id === "sunrise" ? ""
                : root.strings.t("meaning." + modelData.id)
              readonly property string time: (detail ? root.widget.extraTiming(detail)
                : root.widget.clockTime(modelData.time)) || root.strings.t("timeUnavailable")
              readonly property alias disclosure: rowButton
              Layout.fillWidth: true
              spacing: 0

              Rectangle {
                Layout.fillWidth: true
                implicitHeight: Math.max(Style.space(32), entry.implicitHeight + Style.space(6))
                color: prayerRow.expanded ? prayerRow.detailSurface
                  : rowHover.hovered ? Util.alpha(root.ink, 0.075)
                  : prayerRow.upcoming ? Util.alpha(root.accent, 0.12)
                  : prayerRow.activeCaution ? Util.alpha(prayerRow.warningInk, 0.10) : "transparent"

                Behavior on color { ColorAnimation { duration: Style.duration(120) } }

                HoverHandler {
                  id: rowHover
                  cursorShape: prayerRow.detail ? Qt.PointingHandCursor : Qt.ArrowCursor
                }

                Rectangle {
                  anchors.bottom: parent.bottom
                  width: parent.width
                  height: 1
                  color: root.divider
                  visible: !prayerRow.expanded && prayerRow.modelData.id !== root.tableRows[root.tableRows.length - 1]?.id
                }

                Controls.AbstractButton {
                  id: rowButton
                  anchors.fill: parent
                  visible: !!prayerRow.detail
                  focusPolicy: Qt.TabFocus
                  hoverEnabled: true
                  Keys.onReturnPressed: clicked()
                  Keys.onEnterPressed: clicked()
                  onClicked: {
                    if (!prayerRow.expanded) extraPanel.selectedId = ""
                    root.openTableDetail = prayerRow.expanded ? "" : prayerRow.modelData.id
                  }
                  Accessible.role: Accessible.Button
                  Accessible.name: root.strings.t("extraDetails").arg(prayerRow.name)
                  Accessible.description: root.strings.t("extraTooltip").arg(prayerRow.meaning).arg(prayerRow.time)
                  Accessible.onPressAction: clicked()

                  background: Rectangle {
                    color: "transparent"
                    border.width: rowButton.visualFocus ? 1 : 0
                    border.color: root.accent
                  }
                }

                RowLayout {
                  id: entry
                  anchors.fill: parent
                  anchors.margins: Style.space(3)
                  anchors.leftMargin: Style.space(9)
                  anchors.rightMargin: Style.space(7)
                  spacing: Style.space(8)

                  PrayerGlyph {
                    Layout.preferredWidth: Style.space(17)
                    Layout.fillHeight: true
                    text: root.widget.prayerIcon(prayerRow.caution ? "caution" : prayerRow.modelData.id)
                    color: prayerRow.caution && prayerRow.passed ? prayerRow.fadedWarning : prayerRow.rowInk
                    Accessible.ignored: true
                  }

                  ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    PanelText {
                      Layout.fillWidth: true
                      text: prayerRow.name
                      elide: Text.ElideRight
                      color: prayerRow.rowInk
                      font.bold: prayerRow.upcoming || prayerRow.current
                    }

                    PanelText {
                      visible: prayerRow.meaning !== ""
                      Layout.fillWidth: true
                      text: prayerRow.meaning
                      font.pixelSize: Style.font.caption
                      elide: Text.ElideRight
                      color: prayerRow.passed ? root.faded : root.muted
                    }
                  }

                  RowLayout {
                    spacing: 0

                    PanelText {
                      text: prayerRow.time
                      color: prayerRow.rowInk
                      font.pixelSize: prayerRow.caution || prayerRow.modelData.relative ? Style.font.bodySmall : Style.font.body
                      font.bold: prayerRow.upcoming
                    }

                    Item {
                      implicitWidth: prayerRow.detail && (rowHover.hovered || rowButton.visualFocus) ? Style.space(16) : 0
                      implicitHeight: chevron.implicitHeight
                      clip: true

                      Behavior on implicitWidth {
                        NumberAnimation {
                          duration: Style.duration(110)
                          easing.type: Easing.Bezier
                          easing.bezierCurve: Style.easeOut
                        }
                      }

                      PrayerGlyph {
                        id: chevron
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.widget.prayerIcon(prayerRow.expanded ? "collapse" : "expand")
                        color: prayerRow.rowInk
                        Accessible.ignored: true
                      }
                    }
                  }
                }
              }

              Loader {
                active: prayerRow.expanded
                visible: active
                Layout.fillWidth: true
                sourceComponent: Rectangle {
                  implicitHeight: rowDetail.implicitHeight + Style.space(15)
                  color: prayerRow.detailSurface

                  PrayerExtraDetail {
                    id: rowDetail
                    anchors.fill: parent
                    anchors.leftMargin: Style.space(34)
                    anchors.rightMargin: Style.space(9)
                    anchors.topMargin: Style.space(4)
                    anchors.bottomMargin: Style.space(11)
                    widget: root.widget
                    item: prayerRow.detail
                    caution: prayerRow.caution
                    NumberAnimation on opacity {
                      from: 0
                      to: 1
                      duration: Style.duration(155)
                    }
                  }

                  Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: 1
                    color: root.divider
                  }
                }
              }
            }
          }
        }
      }

      RowLayout {
        Layout.fillWidth: true
        spacing: Style.space(8)

        PanelText {
          visible: root.profile !== null
          Layout.fillWidth: true
          font.pixelSize: Style.font.bodySmall
          color: root.muted
          text: root.profile ? root.strings.t("methodAndAsr")
            .arg(root.strings.t("method." + root.profile.method))
            .arg(root.strings.t("asr." + root.profile.asr)) : ""
          elide: Text.ElideRight
        }

        PrayerIconButton {
          visible: root.selectedDay !== null
          glyph: root.widget.prayerIcon("extras")
          tooltipText: root.strings.t("extras")
          foreground: root.ink
          horizontalPadding: Style.space(7)
          verticalPadding: Style.space(4)
          selected: root.widget.showExtras
          hasCursor: root.footerFocus === -1
          enabled: !root.widget.savingSettings
          onClicked: root.widget.saveSetting("showExtras", !root.widget.showExtras)
          Accessible.role: Accessible.CheckBox
          Accessible.name: tooltipText
          Accessible.checked: selected
          Accessible.onPressAction: if (enabled) clicked()
        }
      }

      PrayerExtras {
        id: extraPanel
        visible: root.selectedDay !== null && root.widget.showExtras
        Layout.fillWidth: true
        widget: root.widget
        day: root.selectedDay
        onSelectedIdChanged: if (selectedId) root.openTableDetail = ""
        onExitRequested: root.forceActiveFocus()
      }

      PanelText {
        visible: root.widget.autoLocation
        Layout.fillWidth: true
        color: root.muted
        font.pixelSize: Style.font.bodySmall
        wrapMode: Text.WordWrap
        text: {
          if (root.widget.detectionFailed)
            return root.strings.t(root.widget.detectedProfile ? "autoStale"
              : root.widget.hasLocation ? "autoFallback" : "autoUnavailable")
          return root.strings.t(root.widget.detectedProfile ? "autoDetected" : "autoPending")
        }
      }
    }
  }
}
