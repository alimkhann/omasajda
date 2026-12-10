pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui as Ui
import "View.js" as Schedule
import "Extras.js" as ExtraSchedule

Ui.BarWidget {
  id: root
  moduleName: "io.github.alimkhann.omasajda"

  property var timetable: null
  property string requestProfile: ""
  property bool failed: false
  property bool showTomorrow: false
  property bool settingsOpen: false
  property bool settingsFailed: false
  property var pendingSetting: null
  signal settingsSaved()
  property bool popoutSwitchClosing: false
  readonly property bool opened: controller.open
  readonly property var savedProfile: Schedule.savedCity(root.setting("profile", {}))
  readonly property bool autoLocation: typeof savedProfile.autoLocation === "boolean"
    ? savedProfile.autoLocation : root.setting("autoLocation", false) === true
  readonly property var activeProfile: autoLocation && detectedProfile ? detectedProfile : savedProfile
  readonly property bool hasLocation: typeof activeProfile.name === "string" && activeProfile.name.trim() !== ""
  readonly property string profileJson: JSON.stringify(activeProfile)
  readonly property bool savingSettings: pendingSetting !== null
  readonly property string schedulePath: decodeURIComponent(Qt.resolvedUrl("schedule.mjs").toString()
    .replace(/^(file|qs):\/\//, ""))
  property var detectedProfile: null
  property bool detectionFailed: false
  readonly property double now: clock.date.getTime()
  readonly property var pinnedSchedule: timetable && pinnedExtras.length
    ? timetable.days.map(day => ExtraSchedule.pinnedRows(day, tradition, pinnedExtras)) : []
  readonly property var view: Schedule.viewAt(timetable, now, pinnedSchedule)
  readonly property var current: view.current
  readonly property var next: view.next
  readonly property var nextCompanions: view.nextCompanions
  readonly property var barNext: view.barNext
  readonly property var displayModes: ["full", "short", "icons"]
  readonly property string barDisplay: {
    const mode = root.setting("display", "short")
    return displayModes.includes(mode) ? mode : "short"
  }
  readonly property string timeFormat: root.setting("timeFormat", "24h") === "12h" ? "12h" : "24h"
  readonly property string dateFormat: {
    const mode = root.setting("dateFormat", "short")
    return ["short", "long", "iso", "locale", "hijri"].includes(mode) ? mode : "short"
  }
  readonly property var traditions: ExtraSchedule.supportedTraditions()
  readonly property string tradition: {
    const value = root.setting("extrasTradition", "")
    if (traditions.includes(value)) return value
    return activeProfile.asr === "hanafi" || activeProfile.method === "muftiyat" ? "hanafi" : "common"
  }
  readonly property bool showExtras: root.setting("showExtras", false) === true
  readonly property bool yearRoundTarawih: root.setting("yearRoundTarawih", false) === true
  readonly property var pinnedExtras: {
    const ids = root.setting("pinnedExtras", [])
    return Array.isArray(ids) ? ids : []
  }
  readonly property var solarRestriction: ExtraSchedule.activeRestriction(timetable, now, tradition)
  readonly property string restrictionCountdown: solarRestriction ? formatDuration(solarRestriction.end.at - now) : ""
  readonly property var prayerIcons: ({
    fajr: 0xF059C,
    sunrise: 0xF0150,
    dhuhr: 0xF0599,
    asr: 0xF1A78,
    maghrib: 0xF059B,
    isha: 0xF0594,
    ishraq: 0xF05A8,
    duha: 0xF0AE2,
    awwabin: 0xF05E2,
    tahajjud: 0xF1A4D,
    witr: 0xF09A4,
    tarawih: 0xF1827,
    maghribNafila: 0xF05E2,
    ghufayla: 0xF17D0,
    ishaNafila: 0xF04D2,
    layl: 0xF0979,
    jafariWitr: 0xF09A4,
    ramadanNafila: 0xF0AE3,
    imsak: 0xF0151,
    midnight: 0xF1456,
    caution: 0xF073A,
    setup: 0xF1827,
    expand: 0xF0140,
    collapse: 0xF0143,
    search: 0xF0349,
    location: 0xF01A4,
    back: 0xF0141,
    forward: 0xF0142,
    extras: 0xF11D9,
    settings: 0xF08BB,
    guide: 0xF05DA,
    add: 0xF0415,
    remove: 0xF0374
  })
  readonly property string countdown: next ? formatDuration(next.entry.at - now) : ""
  readonly property string compactCountdown: next ? formatDuration(next.entry.at - now, true) : ""
  readonly property bool loading: hasLocation && (process.running || (!timetable && !failed))
  readonly property alias strings: translations

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  function prayerName(entry) {
    return translations.t((entry.kind === "extra" ? "extra." : "prayer.") + entry.id)
  }

  function prayerIcon(id) {
    return prayerIcons[id] ? String.fromCodePoint(prayerIcons[id]) : ""
  }

  function barPrayerLabel(entry, narrow) {
    if (!narrow && barDisplay === "full") return prayerName(entry)
    return translations.t((entry.kind === "extra" ? "extraShort." : "prayerShort.") + entry.id)
  }

  function nextTimeLabel(entry) {
    return entry.relative ? translations.t(entry.relative) : clockTime(entry.time)
  }

  function extraTiming(item) {
    if (item.start && item.end) {
      const locale = Qt.locale(Commons.I18n.formatLocale)
      const range = Schedule.clockRange(item.start.time, item.end.time, timeFormat, locale.amText, locale.pmText)
      return translations.t("extraRange").arg(range[0]).arg(range[1])
    }
    const relative = ExtraSchedule.timingLabel(item.id)
    if (relative) return translations.t(relative)
    if (!item.start) return ""
    const time = clockTime(item.start.time)
    if (item.id === "tahajjud" || item.id === "layl") return translations.t("extraFrom").arg(time)
    return time
  }

  function clockTime(time) {
    const locale = Qt.locale(Commons.I18n.formatLocale)
    return Schedule.clockLabel(time, timeFormat, locale.amText, locale.pmText)
  }

  function dateLabel(day) {
    if (!day) return ""
    if (dateFormat === "iso") return day.date
    if (dateFormat === "hijri" && day.hijriDate) return day.hijriDate
    const date = new Date(day.date + "T12:00:00")
    const locale = Qt.locale(Commons.I18n.formatLocale)
    if (dateFormat === "locale") return date.toLocaleDateString(locale, Locale.ShortFormat)
    return date.toLocaleDateString(locale, dateFormat === "long" ? "ddd, d MMMM yyyy" : "ddd, d MMM")
  }

  function toggleExtraPin(id) {
    saveSetting("pinnedExtras", pinnedExtras.includes(id)
      ? pinnedExtras.filter(value => value !== id)
      : pinnedExtras.concat(id))
  }

  function formatDuration(milliseconds, compact) {
    const minutes = Math.ceil(milliseconds / 60000)
    const hours = Math.floor(minutes / 60)
    const remainder = minutes % 60
    if (!hours) return translations.t("durationMinutes").arg(Commons.I18n.formatNumber(minutes))
    if (!remainder) return translations.t("durationHours").arg(Commons.I18n.formatNumber(hours))
    return translations.t(compact ? "durationCompact" : "durationHoursMinutes")
      .arg(Commons.I18n.formatNumber(hours)).arg(Commons.I18n.formatNumber(remainder))
  }

  function refresh() {
    if (!hasLocation || process.running) return
    requestProfile = profileJson
    process.command = ["node", schedulePath, requestProfile]
    process.running = true
    deadline.restart()
  }

  function saveProfile(changes) {
    saveSetting("profile", Object.assign({}, savedProfile, { autoLocation: autoLocation }, changes))
  }

  function saveSetting(key, value) {
    if (savingSettings) return
    settingsFailed = false
    pendingSetting = { key: key, value: JSON.stringify(value) }
    settingsDeadline.restart()
    if (key === "profile" && value.name) {
      profileValidation.command = ["node", schedulePath, pendingSetting.value, "--validate"]
      profileValidation.running = true
    } else {
      writeSettings()
    }
  }

  function writeSettings() {
    if (!pendingSetting) return
    settingWrite.command = ["omarchy", "bar", "set", moduleName, pendingSetting.key, pendingSetting.value, "--json"]
    settingWrite.running = true
  }

  function finishSettings(success) {
    if (!pendingSetting) return
    pendingSetting = null
    settingsDeadline.stop()
    settingsFailed = !success
    if (success) settingsSaved()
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

  Timer {
    id: settingsDeadline
    interval: 5000
    onTriggered: {
      root.finishSettings(false)
      profileValidation.running = false
      settingWrite.running = false
    }
  }

  Process {
    id: profileValidation
    onExited: function(code) {
      if (code === 0) root.writeSettings()
      else root.finishSettings(false)
    }
  }

  Process {
    id: settingWrite
    onExited: code => root.finishSettings(code === 0)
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
    readonly property bool useIcons: root.barDisplay === "icons"
    readonly property var leadingPrayer: root.current || root.barNext
    readonly property bool caution: root.solarRestriction !== null
    readonly property bool showFollowingPrayer: !caution && !root.vertical && !!(root.current && root.barNext)
    readonly property bool showCompanions: !caution && !root.vertical && !!root.barNext &&
      root.nextCompanions.length > 0
    readonly property string statusText: {
      if (caution) return translations.t("solarAlert")
        .arg(translations.t("extra." + root.solarRestriction.id)).arg(root.restrictionCountdown)
        + ". " + translations.t("solarScope")
      if (!root.next) return root.current ? translations.t("barCurrent").arg(root.prayerName(root.current))
        : translations.t("title")
      const nextLabel = translations.t("barUpcoming").arg(root.prayerName(root.next.entry)).arg(root.countdown)
      const status = root.current
        ? translations.t("barCurrentAndUpcoming").arg(root.prayerName(root.current)).arg(nextLabel)
        : nextLabel
      if (!root.nextCompanions.length) return status
      const companions = root.nextCompanions.map(entry => entry.relative
        ? translations.t("extraTooltip").arg(root.prayerName(entry)).arg(root.nextTimeLabel(entry))
        : root.prayerName(entry))
      return status + " · " + translations.t("nextWithPins").arg(companions.join(", "))
    }
    labelVisible: false
    hasVisualContent: true
    fixedWidth: root.vertical ? button.barSize : Math.max(Style.bar.iconSlot, label.implicitWidth + Style.space(10))
    fixedHeight: root.vertical ? Style.bar.iconSlot : button.barSize
    tooltipText: root.opened ? "" : statusText
    pressFeedbackButtons: Qt.LeftButton
    Accessible.role: Accessible.Button
    Accessible.name: statusText

    component BarLabel: Text {
      textFormat: Text.PlainText
      renderType: Text.NativeRendering
      anchors.verticalCenter: parent.verticalCenter
      font.family: button.fontFamily
      font.pixelSize: button.fontSize
      color: button.foreground
    }

    component BarGlyph: PrayerGlyph {
      anchors.verticalCenter: parent.verticalCenter
      font.family: button.fontFamily
      color: button.foreground
    }

    Row {
      id: label
      anchors.centerIn: parent
      scale: button.pressScale
      spacing: Style.space(4)
      layoutDirection: Commons.I18n.rightToLeft ? Qt.RightToLeft : Qt.LeftToRight

      BarGlyph {
        visible: button.caution
        text: root.prayerIcon("caution")
        color: Commons.Color.urgent
      }

      BarLabel {
        visible: button.caution && !root.vertical
        text: root.restrictionCountdown
        color: Commons.Color.urgent
        font.bold: true
      }

      BarGlyph {
        visible: !button.caution && !button.leadingPrayer
        text: root.prayerIcon("setup")
      }

      BarGlyph {
        visible: !button.caution && button.useIcons && !!button.leadingPrayer
        text: button.leadingPrayer ? root.prayerIcon(button.leadingPrayer.id) : ""
      }

      BarLabel {
        visible: !button.caution && !button.useIcons && !!button.leadingPrayer
        text: button.leadingPrayer ? root.barPrayerLabel(button.leadingPrayer, root.vertical) : ""
        font.bold: !!root.current
        font.pixelSize: root.vertical ? Style.font.bodySmall : button.fontSize
      }

      BarLabel {
        visible: button.showFollowingPrayer
        text: Commons.I18n.rightToLeft ? "←" : "→"
        color: Util.alpha(button.foreground, 0.78)
      }

      BarLabel {
        visible: button.showFollowingPrayer && !button.useIcons
        text: root.barNext ? root.barPrayerLabel(root.barNext) : ""
      }

      BarGlyph {
        visible: button.showFollowingPrayer && button.useIcons
        text: root.barNext ? root.prayerIcon(root.barNext.id) : ""
      }

      BarLabel {
        visible: button.showCompanions
        text: "+"
        color: Util.alpha(button.foreground, 0.78)
      }

      BarLabel {
        visible: !button.caution && !root.vertical && root.barNext !== null
        text: root.current ? root.compactCountdown : translations.t("barIn").arg(root.compactCountdown)
        color: Util.alpha(button.foreground, 0.78)
      }
    }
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
    contentWidth: popup.fittedContentWidth(Style.space(350))
    contentHeight: popup.fittedContentHeight(popup.loadedContentHeight)

    content: PrayerPanel { widget: root }
  }
}
