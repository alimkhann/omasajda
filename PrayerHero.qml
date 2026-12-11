pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import qs.Commons
import qs.Commons as Commons

FocusScope {
  id: root

  required property var widget
  signal exitRequested()
  readonly property var current: widget.current
  readonly property var next: widget.next
  readonly property var strings: widget.strings
  readonly property color ink: Commons.Color.popups.text
  readonly property color muted: Util.alpha(ink, 0.75)
  readonly property color accent: Style.selectedStateColor(ink, Commons.Color.accent)
  readonly property bool canToggle: !!next && !!widget.nextTimeLabel(next.entry)
  readonly property bool compact: width < Style.space(288)
  readonly property string timingEvent: next ? next.entry.id + ":" + next.entry.at : ""
  property bool showScheduledTime: false

  implicitHeight: tiles.implicitHeight + Style.space(16)
  visible: !!(current || next)
  Keys.onEscapePressed: exitRequested()
  onTimingEventChanged: {
    showScheduledTime = false
    manualTimingHold.stop()
    if (timingCycle.running) timingCycle.restart()
  }

  function focusNext() {
    if (!canToggle) return false
    nextControl.forceActiveFocus(Qt.TabFocusReason)
    return true
  }

  function toggleTiming() {
    if (!canToggle) return false
    showScheduledTime = !showScheduledTime
    if (next.tomorrow) manualTimingHold.restart()
    return true
  }

  Timer {
    id: manualTimingHold
    interval: 20_000
  }

  Timer {
    id: timingCycle
    interval: 5_000
    running: root.visible && root.widget.opened && root.canToggle && root.next.tomorrow && !manualTimingHold.running
    repeat: true
    onTriggered: {
      root.showScheduledTime = !root.showScheduledTime
      if (Style.duration(1) > 0) timingFade.restart()
    }
  }

  component HeroText: Text {
    textFormat: Text.PlainText
    color: root.ink
    font.family: Style.font.family
    elide: Text.ElideRight
  }

  Rectangle {
    anchors.fill: parent
    radius: Style.cornerRadius
    color: Util.alpha(root.accent, 0.09)
  }

  PrayerPulse {
    id: currentCue
    anchors.fill: parent
    radius: Style.cornerRadius
    color: root.accent
    emphasized: true
  }

  Connections {
    target: root.widget
    function onBoundaryStarted(events) {
      if (root.visible && root.widget.opened && events.some(event => event.kind === "prayer"))
        currentCue.play()
    }
  }

  RowLayout {
    id: tiles
    anchors.fill: parent
    anchors.margins: Style.space(8)
    spacing: Style.space(8)

    ColumnLayout {
      visible: !!root.current
      Layout.fillWidth: true
      Layout.preferredWidth: Style.space(132)
      Layout.minimumWidth: 0
      Layout.leftMargin: Style.space(root.compact ? 3 : 8)
      spacing: Style.space(4)

      HeroText {
        Layout.fillWidth: true
        text: root.strings.t(root.compact ? "heroCurrentShort" : "currentPrayer")
        color: root.muted
        font.pixelSize: Style.font.bodySmall
      }

      RowLayout {
        Layout.fillWidth: true
        spacing: Style.space(6)

        PrayerGlyph {
          Layout.preferredWidth: Style.space(22)
          Layout.preferredHeight: Style.space(24)
          text: root.current ? root.widget.prayerIcon(root.current.id) : ""
          color: root.accent
          font.family: Style.font.family
          font.pixelSize: Style.font.iconLarge
        }

        HeroText {
          Layout.fillWidth: true
          text: root.current ? root.widget.prayerName(root.current) : ""
          font.pixelSize: root.compact ? Style.font.title : Style.font.display
          fontSizeMode: Text.HorizontalFit
          minimumPixelSize: Style.font.body
          font.bold: true
        }
      }

      HeroText {
        visible: text !== ""
        Layout.fillWidth: true
        font.pixelSize: Style.font.caption
        color: root.muted
        text: {
          const companions = root.widget.view.currentCompanions || []
          if (!companions.length || !root.current) return ""
          if (root.current.id === "dhuhr") return root.strings.t("asrCanFollow")
          if (root.current.id === "maghrib") return root.strings.t("ishaCanFollow")
          return root.strings.t("alsoOpen").arg(root.widget.prayerName(companions[0]))
        }
      }
    }

    Controls.AbstractButton {
      id: nextControl

      readonly property var entry: root.next ? root.next.entry : null
      readonly property string nextLabel: root.strings.t(root.next?.tomorrow
        ? (root.compact ? "heroTomorrowShort" : "nextTomorrow")
        : (root.compact ? "heroNextShort" : "next"))
      readonly property string prayerLabel: entry ? root.widget.prayerName(entry) : ""
      readonly property int companionCount: root.widget.nextCompanions.length
      readonly property string timing: {
        if (!entry) return ""
        if (!root.showScheduledTime || !root.canToggle) return root.strings.t("inDuration").arg(root.widget.countdown)
        const time = root.widget.nextTimeLabel(entry)
        return entry.relative ? time : root.strings.t("heroAtTime").arg(time)
      }
      readonly property string actionLabel: root.strings.t(root.showScheduledTime ? "showCountdown" : "showScheduledTime")
      readonly property string companions: {
        const entries = root.widget.nextCompanions
        if (!entries || !entries.length) return ""
        return root.strings.t("nextWithPins").arg(entries.map(entry => root.widget.prayerName(entry)).join(", "))
      }
      readonly property string tooltip: companions ? actionLabel + "\n" + companions : actionLabel

      visible: !!root.next
      enabled: root.canToggle
      Layout.fillWidth: true
      Layout.preferredWidth: Style.space(164)
      Layout.minimumWidth: 0
      padding: Style.space(root.compact ? 6 : 8)
      implicitHeight: nextContent.implicitHeight + topPadding + bottomPadding
      focusPolicy: Qt.TabFocus
      hoverEnabled: true
      onClicked: root.toggleTiming()
      Keys.onReturnPressed: clicked()
      Keys.onEnterPressed: clicked()
      Accessible.role: Accessible.Button
      Accessible.name: root.strings.t("extraTooltip").arg(prayerLabel).arg(timing)
      Accessible.description: tooltip
      Accessible.onPressAction: if (enabled) clicked()

      HoverHandler {
        enabled: nextControl.enabled
        cursorShape: Qt.PointingHandCursor
      }

      Controls.ToolTip {
        id: helpTip
        visible: nextControl.hovered && nextControl.enabled && !nextControl.pressed
        delay: 500
        text: nextControl.tooltip
        width: Math.min(implicitWidth, root.width)
        margins: Style.space(6)
        padding: Style.space(6)

        contentItem: HeroText {
          text: helpTip.text
          font.pixelSize: Style.font.bodySmall
          color: Commons.Color.tooltip.text
          wrapMode: Text.WordWrap
          elide: Text.ElideNone
        }

        background: Rectangle {
          color: Commons.Color.tooltip.background
          border.color: Commons.Color.tooltip.border
        }
      }

      background: Rectangle {
        radius: Style.cornerRadius
        color: nextControl.pressed ? Util.alpha(root.accent, 0.19)
          : nextControl.hovered ? Util.alpha(root.accent, 0.145) : Util.alpha(root.ink, 0.06)
        border.color: nextControl.visualFocus ? root.accent : "transparent"
        Behavior on color {
          enabled: !nextControl.visualFocus
          ColorAnimation { duration: Style.duration(100) }
        }
      }

      contentItem: ColumnLayout {
        id: nextContent
        spacing: Style.space(3)

        HeroText {
          Layout.fillWidth: true
          text: nextControl.nextLabel
          color: root.muted
          font.pixelSize: Style.font.bodySmall
        }

        RowLayout {
          Layout.fillWidth: true
          spacing: Style.space(5)

          PrayerGlyph {
            Layout.preferredWidth: Style.space(18)
            Layout.preferredHeight: Style.space(20)
            text: nextControl.entry ? root.widget.prayerIcon(nextControl.entry.id) : ""
            color: root.accent
            font.family: Style.font.family
            font.pixelSize: Style.font.icon
          }

          HeroText {
            Layout.fillWidth: true
            text: nextControl.prayerLabel
            font.pixelSize: Style.font.heading
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: Style.font.body
            font.bold: true
          }

          HeroText {
            visible: nextControl.companionCount > 0
            text: "+" + Commons.I18n.formatNumber(nextControl.companionCount)
            color: root.accent
            font.pixelSize: Style.font.bodySmall
          }
        }

        RowLayout {
          Layout.fillWidth: true
          spacing: Style.space(4)

          HeroText {
            id: timingText
            Layout.fillWidth: true
            text: nextControl.timing
            color: root.accent
            font.pixelSize: Style.font.bodySmall
            font.bold: true
          }

          NumberAnimation {
            id: timingFade
            target: timingText
            property: "opacity"
            from: 0.65
            to: 1
            duration: Style.duration(145)
            easing.type: Easing.OutCubic
          }

          PrayerGlyph {
            visible: root.canToggle
            Layout.preferredWidth: Style.space(12)
            Layout.preferredHeight: Style.space(12)
            text: "⇄"
            color: root.muted
            font.family: Style.font.family
            font.pixelSize: Style.font.iconSmall
          }
        }
      }
    }
  }
}
