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
  readonly property Item initialFocus: guideLoader.item ? guideLoader.item.initialFocus
    : editing && settingsLoader.item ? settingsLoader.item.initialFocus : root
  property int footerFocus: 0
  property string openTableDetail: ""
  property string guideId: ""
  readonly property var tableRows: ExtraSchedule.displayTimetableRows(selectedDay, widget.tradition,
    widget.pinnedExtras, widget.showTableCautions)
  readonly property color ink: Commons.Color.popups.text
  readonly property color muted: Util.alpha(ink, 0.72)
  readonly property color faded: Util.alpha(ink, 0.58)
  readonly property color accent: Style.selectedStateColor(ink, Commons.Color.accent)
  readonly property color divider: Util.alpha(ink, 0.11)

  implicitHeight: guideLoader.item ? guideLoader.item.implicitHeight
    : editing ? (settingsLoader.item ? settingsLoader.item.implicitHeight : 0) : stack.implicitHeight
  blocked: editing || guideId !== "" || extraPanel.activeFocus || table.activeFocus || hero.activeFocus ||
    guideButton.activeFocus || extrasButton.activeFocus
  onSelectedDayChanged: openTableDetail = ""
  onTableRowsChanged: if (openTableDetail && !tableRows.some(row => row.id === openTableDetail)) openTableDetail = ""
  onEditingChanged: Qt.callLater(function() { root.initialFocus.forceActiveFocus() })
  onGuideIdChanged: Qt.callLater(function() { root.initialFocus.forceActiveFocus() })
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
  onTextKey: (key, modifiers) => {
    if (modifiers !== Qt.NoModifier) return
    if (key === "g") root.guideId = "daily"
    else if (key === "c" && root.selectedDay && !root.widget.savingSettings)
      root.widget.saveSetting("showTableCautions", !root.widget.showTableCautions)
  }

  component PanelText: Text {
    textFormat: Text.PlainText
    color: root.ink
    font.family: Style.font.family
    font.pixelSize: Style.font.body
  }

  Connections {
    target: root.widget
    function onOpenedChanged() {
      if (root.widget.opened) return
      root.guideId = ""
      root.openTableDetail = ""
      extraPanel.selectedId = ""
      root.footerFocus = 0
    }
  }

  Loader {
    id: guideLoader
    anchors.fill: parent
    active: root.guideId !== ""
    sourceComponent: PrayerGuide {
      widget: root.widget
      guideId: root.guideId
      timetableRows: root.tableRows
      onExitRequested: root.guideId = ""
    }
  }

  Loader {
    id: settingsLoader
    anchors.fill: parent
    active: root.editing
    sourceComponent: PrayerSettings { widget: root.widget }
  }

  Flickable {
    id: timetableScroll
    anchors.fill: parent
    visible: !root.editing && root.guideId === ""
    contentWidth: width
    contentHeight: stack.implicitHeight
    boundsBehavior: Flickable.StopAtBounds
    interactive: contentHeight > height
    clip: true

    ColumnLayout {
      id: stack
      width: timetableScroll.width
      spacing: Style.space(11)

      RowLayout {
        Layout.fillWidth: true
        spacing: Style.space(5)

        PrayerWordmark {
          Layout.alignment: Qt.AlignVCenter
          Layout.minimumWidth: 0
          clip: true
          version: root.widget.appVersion
        }

        Item { Layout.fillWidth: true }

        RowLayout {
          spacing: Style.space(1)

          PrayerButton {
            visible: root.widget.soundPlaybackActive
            text: root.width < Style.space(300) ? "" : tooltipText
            tooltipText: root.strings.t("reminderStopSound")
            iconText: String.fromCodePoint(0xF04DB)
            foreground: root.ink
            horizontalPadding: Style.space(5)
            verticalPadding: Style.space(3)
            focusable: true
            Accessible.role: Accessible.Button
            Accessible.name: tooltipText
            Accessible.onPressAction: clicked()
            onClicked: root.widget.stopSoundPlayback()
          }

          PrayerIconButton {
            glyph: root.widget.prayerIcon("settings")
            tooltipText: root.strings.t("settings")
            foreground: root.ink
            hasCursor: root.footerFocus === 1
            onClicked: root.widget.settingsOpen = true
            Accessible.role: Accessible.Button
            Accessible.name: tooltipText
            Accessible.onPressAction: clicked()
          }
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

      Rectangle {
        id: mosqueStrip
        readonly property var cue: root.widget.upcomingMosque
        readonly property color countdownInk: root.widget.mosqueTone(cue, Commons.Color.popups.background, root.ink)
        visible: !!cue
        Layout.fillWidth: true
        implicitHeight: mosqueContent.implicitHeight + Style.space(12)
        radius: Style.cornerRadius
        color: Util.alpha(root.ink, 0.065)

        RowLayout {
          id: mosqueContent
          anchors.fill: parent
          anchors.margins: Style.space(6)
          anchors.leftMargin: Style.space(10)
          anchors.rightMargin: Style.space(10)
          spacing: Style.space(8)

          PrayerGlyph {
            text: mosqueStrip.cue ? root.widget.prayerIcon(mosqueStrip.cue.entry.id) : ""
            color: mosqueStrip.countdownInk
            Accessible.ignored: true
          }

          PanelText {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: mosqueStrip.cue ? root.widget.mosqueTitle(mosqueStrip.cue) : ""
            font.pixelSize: Style.font.bodySmall
          }

          PanelText {
            text: mosqueStrip.cue ? root.widget.mosqueTimeLabel(mosqueStrip.cue) : ""
            color: mosqueStrip.countdownInk
            font.pixelSize: Style.font.bodySmall
            font.bold: true
          }
        }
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

        PrayerButton {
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
              objectName: "omasajda-day-" + modelData
              readonly property bool selectedDay: root.widget.showTomorrow === (modelData === "tomorrow")
              Layout.minimumWidth: 0
              implicitWidth: dayLabel.implicitWidth + Style.space(18)
              implicitHeight: Style.space(29)
              hoverEnabled: true
              focusPolicy: Qt.NoFocus
              onClicked: {
                if (selectedDay) return
                root.widget.showTomorrow = modelData === "tomorrow"
                if (hovered && Style.duration(1) > 0) dayFade.restart()
              }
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
                scale: dayButton.pressed && dayButton.hovered ? 0.96 : 1
                Behavior on scale {
                  NumberAnimation {
                    duration: Style.duration(105)
                    easing.type: Easing.Bezier
                    easing.bezierCurve: Style.easeOut
                  }
                }

                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: root.strings.t(dayButton.modelData)
                elide: Text.ElideRight
                font.pixelSize: Style.font.bodySmall
                font.bold: true
                color: dayButton.selectedDay ? root.ink : root.muted
              }
            }
          }
        }

        PanelText {
          objectName: "omasajda-timetable-date"
          Layout.fillWidth: true
          Layout.minimumWidth: 0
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

        NumberAnimation {
          id: dayFade
          target: table
          property: "opacity"
          from: 0.80
          to: 1
          duration: Style.duration(130)
          easing.type: Easing.OutCubic
        }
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
              readonly property bool mosque: modelData.kind === "mosque"
              readonly property bool activeCaution: caution && modelData.at <= root.widget.now && !passed
              readonly property bool upcoming: !!root.next && modelData.at === root.next.entry.at &&
                modelData.id === root.next.entry.id
              readonly property bool current: !!root.current && modelData.at === root.current.at &&
                modelData.id === root.current.id
              readonly property color detailSurface: Util.alpha(root.ink, 0.115)
              readonly property color warningInk: Commons.Color.urgent
              readonly property color fadedWarning: Util.alpha(warningInk, 0.65)
              property color rowInk: passed ? root.faded : caution ? warningInk
                : current ? root.accent : modelData.kind === "marker" ? root.muted : root.ink
              Behavior on rowInk {
                ColorAnimation {
                  duration: Style.duration(165)
                  easing.type: Easing.OutCubic
                }
              }

              readonly property string name: modelData.kind === "prayer" || modelData.id === "sunrise"
                ? root.widget.prayerName(modelData) : root.strings.t("extra." + modelData.id)
              readonly property string meaning: modelData.timingNote ? root.strings.t(modelData.timingNote)
                : modelData.id === "sunrise" ? "" : root.strings.t("meaning." + modelData.id)
              readonly property bool usesLocalTime: mosque && !Number.isFinite(modelData.at) && !modelData.relative
              readonly property string time: usesLocalTime ? root.strings.t("mosqueTimeUnknown")
                : (detail ? root.widget.extraTiming(detail) : root.widget.clockTime(modelData.time)) ||
                  root.strings.t("timeUnavailable")
              readonly property alias disclosure: rowButton
              Layout.fillWidth: true
              spacing: 0

              Rectangle {
                Layout.fillWidth: true
                implicitHeight: Math.max(Style.space(34), entry.implicitHeight + Style.space(8))
                color: prayerRow.expanded ? prayerRow.detailSurface
                  : rowHover.hovered ? Util.alpha(root.ink, 0.075)
                  : prayerRow.current ? Util.alpha(root.accent, 0.12)
                  : prayerRow.activeCaution ? Util.alpha(prayerRow.warningInk, 0.10) : "transparent"

                Behavior on color { ColorAnimation { duration: Style.duration(120) } }

                HoverHandler {
                  id: rowHover
                  cursorShape: prayerRow.detail ? Qt.PointingHandCursor : Qt.ArrowCursor
                }

                PrayerPulse {
                  id: rowCue
                  anchors.fill: parent
                  color: prayerRow.caution ? prayerRow.warningInk : root.accent
                }

                Connections {
                  target: root.widget
                  function onBoundaryStarted(events) {
                    if (root.widget.opened && !root.editing && root.guideId === "" &&
                      events.some(event => event.id === prayerRow.modelData.id && event.at === prayerRow.modelData.at))
                      rowCue.play()
                  }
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
                  Accessible.description: root.strings.t("extraTooltip").arg(prayerRow.meaning)
                    .arg(prayerRow.usesLocalTime ? root.strings.t("mosqueTimeSettingsHint") : prayerRow.time)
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
                  objectName: "omasajda-timetable-row-content"
                  anchors.margins: Style.space(4)
                  anchors.leftMargin: Style.space(9)
                  anchors.rightMargin: Style.space(9)
                  spacing: Style.space(9)

                  PrayerGlyph {
                    Layout.preferredWidth: Style.space(17)
                    Layout.fillHeight: true
                    text: root.widget.prayerIcon(prayerRow.caution ? "caution" : prayerRow.modelData.id)
                    color: prayerRow.caution && prayerRow.passed ? prayerRow.fadedWarning : prayerRow.rowInk
                    Accessible.ignored: true
                  }

                  ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Style.space(1)
                    PanelText {
                      Layout.fillWidth: true
                      text: prayerRow.name
                      elide: Text.ElideRight
                      color: prayerRow.rowInk
                      font.bold: prayerRow.current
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

                    ColumnLayout {
                      objectName: "omasajda-timetable-time"
                      spacing: Style.space(1)

                      PanelText {
                        Layout.alignment: Qt.AlignRight
                        text: prayerRow.time
                        color: prayerRow.usesLocalTime ? (prayerRow.passed ? root.faded : root.muted) : prayerRow.rowInk
                        font.pixelSize: prayerRow.usesLocalTime ? Style.font.caption
                          : prayerRow.caution || prayerRow.modelData.relative ? Style.font.bodySmall : Style.font.body
                        font.bold: prayerRow.current
                      }

                      PanelText {
                        visible: prayerRow.current || prayerRow.upcoming
                        Layout.alignment: Qt.AlignRight
                        text: root.strings.t(prayerRow.current ? "rowNow" : "rowNext")
                        font.pixelSize: Style.font.caption
                        color: prayerRow.current ? root.accent : root.muted
                      }
                    }

                    Item {
                      id: disclosureSlot
                      objectName: "omasajda-timetable-chevron"
                      readonly property bool revealed: prayerRow.expanded || rowButton.visualFocus
                      readonly property bool delayedHover: !!prayerRow.detail && rowHover.hovered &&
                        root.widget.opened && !root.editing && root.guideId === ""
                      property bool hoverMatured: false
                      property real pointerVisibility: hoverMatured ? 1 : 0
                      readonly property real reveal: !prayerRow.detail ? 0 : revealed ? 1 : pointerVisibility
                      Layout.minimumWidth: 0
                      Layout.preferredWidth: Math.round(Style.space(14) * reveal)
                      Layout.fillHeight: true
                      opacity: reveal
                      clip: true
                      Accessible.ignored: true

                      onDelayedHoverChanged: {
                        if (delayedHover) hoverDelay.restart()
                        else {
                          hoverDelay.stop()
                          hoverMatured = false
                        }
                      }

                      Timer {
                        id: hoverDelay
                        interval: 500
                        onTriggered: if (disclosureSlot.delayedHover) disclosureSlot.hoverMatured = true
                      }

                      Behavior on pointerVisibility {
                        NumberAnimation {
                          duration: Style.duration(rowHover.hovered ? 130 : 115)
                          easing.type: Easing.OutCubic
                        }
                      }

                      PrayerGlyph {
                        anchors.right: parent.right
                        anchors.rightMargin: Style.space(1)
                        anchors.verticalCenter: parent.verticalCenter
                        width: Style.space(8)
                        height: parent.height
                        font.pixelSize: Style.font.caption
                        text: root.widget.prayerIcon(prayerRow.expanded ? "collapse" : "expand")
                        color: prayerRow.rowInk
                      }
                    }
                  }
                }

                Controls.ToolTip {
                  visible: prayerRow.usesLocalTime && rowHover.hovered && !rowButton.pressed && !prayerRow.expanded
                  delay: 850
                  text: root.strings.t("mosqueTimeSettingsHint")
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
                    pinnable: !prayerRow.caution && !prayerRow.mosque
                    onGuideRequested: id => root.guideId = id
                    NumberAnimation on opacity {
                      from: 0
                      to: 1
                      duration: rowHover.hovered ? Style.duration(145) : 0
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
          objectName: "omasajda-timetable-context"
          visible: root.profile !== null
          Layout.fillWidth: true
          Layout.minimumWidth: 0
          horizontalAlignment: Text.AlignLeft
          wrapMode: Text.Wrap
          font.pixelSize: Style.font.caption
          color: root.muted
          text: {
            if (!root.profile) return ""
            const fields = [root.profile.name, root.strings.t("method." + root.profile.method),
              root.strings.t("tradition." + root.widget.tradition)]
            const paragraphDirection = Commons.I18n.rightToLeft ? "\u200F" : "\u200E"
            // Keep each name readable without reordering adjacent mixed-script fields.
            return paragraphDirection + root.strings.t("timetableContext").replace(/%([123])/g,
              (_, index) => "\u2068" + fields[Number(index) - 1] + "\u2069")
          }
        }

        RowLayout {
          spacing: Style.space(2)

          PrayerIconButton {
            id: guideButton
            objectName: "omasajda-timetable-guide"
            glyph: root.widget.prayerIcon("guide")
            tooltipText: root.strings.t("dailyGuides")
            foreground: root.ink
            focusable: true
            onClicked: root.guideId = "daily"
            Keys.onEscapePressed: root.forceActiveFocus()
            Accessible.role: Accessible.Button
            Accessible.name: tooltipText
            Accessible.onPressAction: clicked()
          }

          PrayerIconButton {
            id: extrasButton
            objectName: "omasajda-timetable-extras"
            visible: root.selectedDay !== null
            glyph: root.widget.prayerIcon("extras")
            tooltipText: root.strings.t("extras")
            foreground: root.ink
            focusable: true
            selected: root.widget.showExtras
            hasCursor: root.footerFocus === -1
            enabled: !root.widget.savingSettings
            onClicked: root.widget.saveSetting("showExtras", !root.widget.showExtras)
            Keys.onEscapePressed: root.forceActiveFocus()
            Accessible.role: Accessible.CheckBox
            Accessible.name: tooltipText
            Accessible.checkable: true
            Accessible.checked: selected
            Accessible.onPressAction: if (enabled) clicked()
          }
        }
      }

      PrayerExtras {
        id: extraPanel
        visible: root.selectedDay !== null && root.widget.showExtras
        Layout.fillWidth: true
        widget: root.widget
        day: root.selectedDay
        onGuideRequested: id => root.guideId = id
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
