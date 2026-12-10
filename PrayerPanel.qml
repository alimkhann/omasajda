pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Commons as Commons
import qs.Ui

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
  readonly property color ink: Commons.Color.popups.text
  readonly property color muted: Util.alpha(ink, 0.72)
  readonly property color accent: Style.selectedStateColor(ink, Commons.Color.accent)

  implicitHeight: editing ? (settingsLoader.item ? settingsLoader.item.implicitHeight : 0) : stack.implicitHeight
  blocked: editing || extraPanel.activeFocus
  onEditingChanged: Qt.callLater(function() { root.initialFocus.forceActiveFocus() })
  onCloseRequested: widget.close()
  onTabRequested: direction => {
    if (direction > 0 && extraPanel.visible) extraPanel.focusFirst()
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
  }

  HoverHandler { id: panelHover }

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
      }

      RowLayout {
        visible: root.widget.solarRestriction !== null
        Layout.fillWidth: true
        spacing: Style.space(6)

        PanelText {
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

      Rectangle {
        visible: !!(root.current || root.next)
        Layout.fillWidth: true
        implicitHeight: hero.implicitHeight + Style.space(22)
        radius: Style.cornerRadius
        color: Util.alpha(root.accent, 0.11)

        GridLayout {
          id: hero
          anchors.fill: parent
          anchors.margins: Style.space(11)
          columns: 2
          rowSpacing: Style.space(5)
          columnSpacing: Style.space(8)

          PanelText {
            Layout.fillWidth: true
            text: root.strings.t(root.current ? "currentPrayer"
              : root.next && root.next.tomorrow ? "nextTomorrow" : "next")
            font.pixelSize: Style.font.bodySmall
            color: root.muted
            elide: Text.ElideRight
          }

          PanelText {
            Layout.alignment: Qt.AlignRight
            text: root.next ? root.strings.t(root.current ? "nextIn" : "inDuration").arg(root.widget.countdown) : ""
            font.pixelSize: Style.font.bodySmall
            font.bold: true
            color: root.accent
          }

          PanelText {
            Layout.fillWidth: true
            text: root.current ? root.widget.prayerName(root.current)
              : root.next ? root.widget.prayerName(root.next.entry) : ""
            elide: Text.ElideRight
            font.pixelSize: Style.font.display
            font.bold: true
          }

          PanelText {
            Layout.alignment: Qt.AlignRight
            text: !root.next ? "" : root.current
              ? root.strings.t("prayerAt").arg(root.widget.prayerName(root.next.entry)).arg(root.next.entry.time)
              : root.next.entry.time
            font.pixelSize: root.current ? Style.font.title : Style.font.display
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

        ButtonGroup {
          focusable: false
          foreground: root.ink
          fontSize: Style.font.bodySmall
          options: [
            { value: "today", label: root.strings.t("today") },
            { value: "tomorrow", label: root.strings.t("tomorrow") }
          ]
          value: root.widget.showTomorrow ? "tomorrow" : "today"
          onChanged: value => root.widget.showTomorrow = value === "tomorrow"
        }

        PanelText {
          Layout.fillWidth: true
          horizontalAlignment: Text.AlignRight
          color: root.muted
          font.pixelSize: Style.font.bodySmall
          text: root.selectedDay
            ? new Date(root.selectedDay.date + "T12:00:00").toLocaleDateString(Qt.locale(Commons.I18n.formatLocale), "ddd, d MMM")
            : ""
          elide: Text.ElideRight
        }
      }

      ColumnLayout {
        Layout.fillWidth: true
        visible: root.selectedDay !== null
        spacing: Style.space(2)

        Repeater {
          model: root.selectedDay ? root.selectedDay.entries : []

          delegate: Rectangle {
            id: prayerRow
            required property var modelData
            readonly property bool upcoming: !!root.next && modelData.at === root.next.entry.at &&
              modelData.id === root.next.entry.id
            readonly property color rowColor: upcoming ? root.accent
              : modelData.id === "sunrise" ? root.muted : root.ink
            Layout.fillWidth: true
            implicitHeight: Math.max(Style.space(25), entry.implicitHeight + Style.space(6))
            radius: Style.cornerRadius
            color: upcoming ? Util.alpha(root.accent, 0.09) : "transparent"

            RowLayout {
              id: entry
              anchors.fill: parent
              anchors.leftMargin: Style.space(9)
              anchors.rightMargin: Style.space(9)
              spacing: Style.space(9)

              PanelText {
                Layout.preferredWidth: Style.space(19)
                horizontalAlignment: Text.AlignHCenter
                text: root.widget.prayerIcon(prayerRow.modelData.id)
                color: prayerRow.upcoming ? root.accent : root.muted
                Accessible.ignored: true
              }

              PanelText {
                Layout.fillWidth: true
                text: root.widget.prayerName(prayerRow.modelData)
                elide: Text.ElideRight
                color: prayerRow.rowColor
                font.bold: prayerRow.upcoming
              }

              PanelText {
                text: prayerRow.modelData.time || root.strings.t("timeUnavailable")
                color: prayerRow.rowColor
                font.bold: prayerRow.upcoming
              }
            }
          }
        }
      }

      PrayerExtras {
        id: extraPanel
        visible: root.selectedDay !== null && root.widget.showExtras
        Layout.fillWidth: true
        widget: root.widget
        day: root.selectedDay
        onExitRequested: root.forceActiveFocus()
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

        Button {
          visible: root.selectedDay !== null
          text: root.strings.t("extras")
          fontSize: Style.font.bodySmall
          foreground: root.ink
          bordered: true
          selected: root.widget.showExtras
          opacity: selected || hasCursor || panelHover.hovered ? 1 : 0
          hasCursor: root.footerFocus === -1
          enabled: !root.widget.savingSettings
          onClicked: root.widget.saveSetting("showExtras", !root.widget.showExtras)
          Accessible.role: Accessible.CheckBox
          Accessible.name: text
          Accessible.checked: selected
          Accessible.onPressAction: root.widget.saveSetting("showExtras", !root.widget.showExtras)
        }

        Button {
          text: root.strings.t("settings")
          fontSize: Style.font.bodySmall
          foreground: root.ink
          bordered: true
          hasCursor: root.footerFocus === 1
          onClicked: root.widget.settingsOpen = true
          Accessible.role: Accessible.Button
          Accessible.name: text
          Accessible.onPressAction: root.widget.settingsOpen = true
        }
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
