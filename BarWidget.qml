pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui as Ui
import "View.js" as Schedule

Ui.BarWidget {
  id: root
  moduleName: "io.github.alimkhann.omasajda"

  property var timetable: null
  property string requestProfile: ""
  property bool failed: false
  property bool showTomorrow: false
  property bool settingsOpen: false
  property bool settingsFailed: false
  property bool popoutSwitchClosing: false
  readonly property bool opened: controller.open
  readonly property var savedProfile: root.setting("profile", {})
  readonly property bool autoLocation: typeof savedProfile.autoLocation === "boolean"
    ? savedProfile.autoLocation : root.setting("autoLocation", false) === true
  readonly property var activeProfile: autoLocation && detectedProfile ? detectedProfile : savedProfile
  readonly property bool hasLocation: typeof activeProfile.name === "string" && activeProfile.name.trim() !== ""
  readonly property string profileJson: JSON.stringify(activeProfile)
  readonly property bool savingSettings: locationSetting.running
  property var detectedProfile: null
  property bool detectionFailed: false
  readonly property double now: clock.date.getTime()
  readonly property var view: Schedule.viewAt(timetable, now)
  readonly property var next: view.next
  readonly property bool loading: hasLocation && (process.running || (!timetable && !failed))
  readonly property alias strings: translations

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  function refresh() {
    if (!hasLocation || process.running) return
    requestProfile = profileJson
    const url = Qt.resolvedUrl("schedule.mjs").toString()
    const script = decodeURIComponent(url.replace(/^(file|qs):\/\//, ""))
    process.command = ["node", script, requestProfile]
    process.running = true
    deadline.restart()
  }

  function saveProfile(changes) {
    if (locationSetting.running) return
    settingsFailed = false
    const profile = Object.assign({}, savedProfile, { autoLocation: autoLocation }, changes)
    locationSetting.command = ["omarchy", "bar", "set", moduleName, "profile", JSON.stringify(profile), "--json"]
    locationSetting.running = true
  }

  function open() {
    showTomorrow = false
    settingsOpen = !hasLocation && !autoLocation
    if (failed) refresh()
    controller.show()
  }

  function close() {
    controller.hide()
  }

  function closeForPopoutSwitch() {
    popoutSwitchClosing = true
    close()
    Qt.callLater(function() { root.popoutSwitchClosing = false })
  }

  onNowChanged: {
    if (timetable && (now < timetable.days[1].startsAt || now >= timetable.days[2].startsAt))
      refresh()
  }

  onAutoLocationChanged: {
    if (!autoLocation) {
      locationLookup.running = false
      detectedProfile = null
      detectionFailed = false
    }
  }

  onProfileJsonChanged: {
    timetable = null
    failed = false
    Qt.callLater(refresh)
  }

  Component.onCompleted: refresh()

  Ui.PanelController { id: controller }

  Commons.Translations {
    id: translations
    directory: Qt.resolvedUrl("i18n")
  }

  SystemClock {
    id: clock
    precision: SystemClock.Minutes
  }

  Timer {
    id: deadline
    interval: 3000
    onTriggered: {
      if (process.running) process.running = false
      root.failed = true
    }
  }

  Process {
    id: process
    stdout: StdioCollector { id: scheduleOutput }
    stderr: StdioCollector { id: scheduleError }
    onExited: function(code) {
      deadline.stop()
      if (root.requestProfile !== root.profileJson) {
        Qt.callLater(root.refresh)
        return
      }

      if (code === 0) {
        try {
          root.timetable = JSON.parse(scheduleOutput.text)
          root.failed = false
          return
        } catch (error) {
          console.warn("OmaSajda: " + error)
        }
      } else if (scheduleError.text) {
        console.warn("OmaSajda: " + scheduleError.text.trim())
      }
      if (root.detectedProfile) {
        root.detectedProfile = null
        root.detectionFailed = true
      } else {
        root.failed = true
      }
    }
  }

  Process {
    id: locationSetting
    onExited: function(code) {
      root.settingsFailed = code !== 0
    }
  }

  Timer {
    interval: 60 * 60 * 1000
    running: root.autoLocation
    repeat: true
    triggeredOnStart: true
    onTriggered: locationLookup.running = true
  }

  Process {
    id: locationLookup
    command: ["curl", "-fsS", "--proto", "=https", "--max-time", "4", "--max-filesize", "4096",
      "https://geo.omarchy.org/"]
    stdout: StdioCollector { id: locationOutput }
    onExited: function(code) {
      if (!root.autoLocation) return
      const detected = code === 0 ? Schedule.networkProfile(locationOutput.text) : null
      if (detected) root.detectedProfile = detected
      root.detectionFailed = !detected
    }
  }

  Ui.WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.vertical || !root.next ? "☾" : "☾ " + root.next.entry.time
    tooltipText: root.opened ? "" : translations.t("title")
    pressFeedbackButtons: Qt.LeftButton
    Accessible.role: Accessible.Button
    Accessible.name: translations.t("title")
    Accessible.onPressAction: root.opened ? root.close() : root.open()
    onPressed: function(mouseButton) {
      if (mouseButton === Qt.LeftButton) root.opened ? root.close() : root.open()
    }
  }

  Ui.KeyboardPanel {
    id: popup
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened
    focusTarget: popup.loadedContent ? popup.loadedContent.initialFocus : null
    contentWidth: popup.fittedContentWidth(Style.space(330))
    contentHeight: popup.fittedContentHeight(popup.loadedContentHeight)

    content: PrayerPanel { widget: root }
  }
}
