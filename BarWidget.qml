pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui as Ui
import "View.js" as Schedule
import "Extras.js" as ExtraSchedule
import "PrayerEvents.js" as PrayerEvents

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
  signal boundaryStarted(var events)
  property double lastClockTick: NaN
  property var recentBarStarts: []
  property bool popoutSwitchClosing: false
  property bool soundPlaybackActive: false
  property string soundPlaybackScope: ""
  property string pendingSoundStop: ""
  readonly property string soundHelper: decodeURIComponent(Qt.resolvedUrl("remind.mjs").toString()
    .replace(/^(file|qs):\/\//, ""))
  readonly property bool opened: controller.open
  readonly property var savedProfile: Schedule.savedCity(root.setting("profile", {}))
  readonly property bool autoLocation: typeof savedProfile.autoLocation === "boolean"
    ? savedProfile.autoLocation : root.setting("autoLocation", false) === true
  readonly property var activeProfile: {
    if (!autoLocation || !detectedProfile) return savedProfile
    return Object.assign({}, detectedProfile, {
      method: savedProfile.autoMethod || detectedProfile.method,
      asr: savedProfile.autoAsr || detectedProfile.asr
    })
  }
  readonly property bool hasLocation: typeof activeProfile.name === "string" && activeProfile.name.trim() !== ""
  readonly property string mosqueLocation: JSON.stringify([activeProfile.name, activeProfile.timeZone])
  readonly property bool useSavedMosqueTimes: !savedProfile.mosqueLocation || savedProfile.mosqueLocation === mosqueLocation
  readonly property string profileJson: JSON.stringify(Object.assign({}, activeProfile, {
    tradition: tradition, ramadanStart: savedProfile.ramadanStart || "", ramadanEid: savedProfile.ramadanEid || "",
    mosqueJummah: useSavedMosqueTimes ? savedProfile.mosqueJummah || "" : "",
    mosqueTarawih: useSavedMosqueTimes ? savedProfile.mosqueTarawih || "" : ""
  }))
  readonly property string scheduleReadyLocation: timetable ? profileJson : ""
  readonly property var reminderEvents: timetable
    ? PrayerEvents.startsFrom(timetable.days, day => ExtraSchedule.timetableRows(day, tradition, pinnedExtras)) : []
  readonly property string appVersion: {
    try { return JSON.parse(manifestFile.text()).version || "" }
    catch (error) { return "" }
  }
  readonly property bool savingSettings: pendingSetting !== null
  readonly property string schedulePath: decodeURIComponent(Qt.resolvedUrl("schedule.mjs").toString()
    .replace(/^(file|qs):\/\//, ""))
  property var detectedProfile: null
  property bool detectionFailed: false
  readonly property double now: clock.date.getTime()
  readonly property var pinnedSchedule: timetable && pinnedExtras.length
    ? timetable.days.map(day => ExtraSchedule.pinnedRows(day, tradition, pinnedExtras)) : []
  readonly property var mosqueSchedule: timetable
    ? timetable.days.map(day => ExtraSchedule.mosqueCountdownRows(day, tradition)) : []
  readonly property var view: Schedule.viewAt(timetable, now, pinnedSchedule, mosqueSchedule)
  readonly property var current: view.current
  readonly property var next: view.next
  readonly property var nextCompanions: view.nextCompanions
  readonly property var barNext: view.barNext
  readonly property var upcomingMosque: view.nextMosque || null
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
    if (activeProfile.method === "jafari") return "jafari"
    return activeProfile.asr === "hanafi" || activeProfile.method === "muftiyat" ? "hanafi" : "common"
  }
  readonly property bool showExtras: root.setting("showExtras", false) === true
  readonly property bool showTableCautions: root.setting("showTableCautions", true) !== false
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
    jummah: 0xF1827,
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
    bell: 0xF009A,
    play: 0xF040A,
    sound: 0xF057E,
    folder: 0xF0770,
    guide: 0xF05DA,
    add: 0xF0415,
    remove: 0xF0374
  })
  readonly property string countdown: next ? formatDuration(next.entry.at - now) : ""
  readonly property bool loading: hasLocation && (process.running || (!timetable && !failed))
  readonly property alias strings: translations

  implicitWidth: vertical ? button.implicitWidth
    : button.implicitWidth + (soundBarStop.visible ? soundBarStop.implicitWidth : 0)
  implicitHeight: vertical ? button.implicitHeight + (soundBarStop.visible ? soundBarStop.implicitHeight : 0)
    : button.implicitHeight

  function refreshSoundPlayback() {
    if (soundStatus.running) return
    soundStatus.command = ["node", root.soundHelper, "status", "{}"]
    soundStatus.running = true
  }

  function stopSoundPlayback(scope) {
    const target = scope || "all"
    if (pendingSoundStop !== "all") pendingSoundStop = target
    dispatchSoundStop()
  }

  function dispatchSoundStop() {
    if (!pendingSoundStop || soundStop.running) return
    const target = pendingSoundStop
    pendingSoundStop = ""
    soundStop.command = ["node", root.soundHelper, "stop", JSON.stringify(target === "all" ? {} : { scope: target })]
    soundStop.running = true
  }

  function prayerName(entry) {
    return translations.t((entry.kind === "extra" || entry.kind === "mosque" ? "extra." : "prayer.") + entry.id)
  }

  function eventName(event) {
    return event.kind === "prayer" || event.id === "sunrise"
      ? prayerName(event) : translations.t("extra." + event.id)
  }

  function prayerIcon(id) {
    return prayerIcons[id] ? String.fromCodePoint(prayerIcons[id]) : ""
  }

  function barPrayerLabel(entry, narrow) {
    if (!narrow && barDisplay === "full") return prayerName(entry)
    return translations.t((entry.kind === "extra" || entry.kind === "mosque" ? "extraShort." : "prayerShort.") + entry.id)
  }

  function mosqueTone(cue, background, fallback) {
    if (!cue) return fallback
    const urgency = PrayerEvents.mosqueUrgency(cue.entry.at - now)
    if (urgency === "urgent") return Commons.Color.urgent
    if (urgency === "soon") {
      const brightness = 0.2126 * background.r + 0.7152 * background.g + 0.0722 * background.b
      return brightness < 0.5 ? "#e8b94b" : "#875600"
    }
    return fallback
  }

  function mosqueTitle(cue) {
    return cue.reference === "isha" ? translations.t("mosqueAfterIsha") : prayerName(cue.entry)
  }

  function mosqueTimeLabel(cue) {
    return translations.t(cue.reference === "isha" ? "mosqueIshaIn" : "inDuration")
      .arg(formatDuration(cue.entry.at - now))
  }

  function nextTimeLabel(entry) {
    return entry.relative ? translations.t(entry.relative) : clockTime(entry.time)
  }

  function extraTiming(item) {
    if (item.mosque && item.start) return clockTime(item.start.time)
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

  function saveCalculation(method, asr) {
    const selectedAsr = method === "muftiyat" ? "hanafi" : method === "jafari" ? "standard" : asr
    saveProfile(autoLocation && detectedProfile ? { autoMethod: method, autoAsr: selectedAsr }
      : { method: method, asr: selectedAsr })
  }

  function saveMosqueTimes(jummah, tarawih) {
    saveProfile({ mosqueJummah: jummah, mosqueTarawih: tarawih, mosqueLocation: mosqueLocation })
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
    const starts = PrayerEvents.recentStarts(reminderEvents, lastClockTick, now)
    lastClockTick = now
    if (starts.length) {
      boundaryStarted(starts)
      const barStarts = starts.filter(event => event.kind !== "marker")
      if (barStarts.length) {
        recentBarStarts = barStarts
        cueExpiry.restart()
      }
    }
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

  Component.onCompleted: {
    lastClockTick = now
    refresh()
    Qt.callLater(refreshSoundPlayback)
  }

  Ui.PanelController { id: controller }

  FileView {
    id: manifestFile
    path: Qt.resolvedUrl("manifest.json")
    blockLoading: true
  }

  Timer {
    id: cueExpiry
    interval: 12_000
    onTriggered: root.recentBarStarts = []
  }

  Timer {
    interval: 600
    running: root.opened || root.soundPlaybackActive
    triggeredOnStart: true
    repeat: true
    onTriggered: root.refreshSoundPlayback()
  }

  Process {
    id: soundStatus
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          const state = JSON.parse(text)
          root.soundPlaybackActive = state.active === true
          root.soundPlaybackScope = root.soundPlaybackActive ? (state.scope || "") : ""
        } catch (error) {}
      }
    }
  }

  Process {
    id: soundStop
    onExited: {
      root.refreshSoundPlayback()
      Qt.callLater(root.dispatchSoundStop)
    }
  }

  ReminderService { widget: root }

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
    objectName: "omasajda-bar-button"
    anchors.left: parent.left
    anchors.top: parent.top
    anchors.right: !root.vertical && soundBarStop.visible ? soundBarStop.left : parent.right
    anchors.bottom: root.vertical && soundBarStop.visible ? soundBarStop.top : parent.bottom
    bar: root.bar
    readonly property bool useIcons: root.barDisplay === "icons"
    readonly property var mosqueCue: {
      const cue = root.upcomingMosque
      return cue && (!cue.reference || !root.barNext || root.barNext.at >= cue.entry.at) ? cue : null
    }
    readonly property var upcomingEntry: mosqueCue
      ? (mosqueCue.reference === "isha" ? { id: "isha", kind: "prayer", at: mosqueCue.entry.at } : mosqueCue.entry)
      : root.barNext
    readonly property var leadingPrayer: root.current || upcomingEntry
    readonly property color upcomingInk: root.mosqueTone(mosqueCue, Commons.Color.bar.background, foreground)
    readonly property color countdownInk: root.mosqueTone(mosqueCue, Commons.Color.bar.background, Util.alpha(foreground, 0.78))
    readonly property bool caution: root.solarRestriction !== null
    readonly property bool showFollowingPrayer: !caution && !root.vertical && !!(root.current && upcomingEntry)
    readonly property bool showCompanions: !caution && !root.vertical && !!upcomingEntry &&
      (mosqueCue ? mosqueCue.reference === "isha" : root.nextCompanions.length > 0)
    readonly property string statusText: {
      if (caution) return translations.t("solarAlert")
        .arg(translations.t("extra." + root.solarRestriction.id)).arg(root.restrictionCountdown)
        + ". " + translations.t("solarScope")
      if (!root.next && !mosqueCue) return root.current ? translations.t("barCurrent").arg(root.prayerName(root.current))
        : translations.t("title")
      const nextLabel = mosqueCue
        ? translations.t("extraTooltip").arg(root.mosqueTitle(mosqueCue)).arg(root.mosqueTimeLabel(mosqueCue))
        : translations.t("barUpcoming").arg(root.prayerName(root.next.entry)).arg(root.countdown)
      const status = root.current
        ? translations.t("barCurrentAndUpcoming").arg(root.prayerName(root.current)).arg(nextLabel)
        : nextLabel
      if (mosqueCue || !root.nextCompanions.length) return status
      const companions = root.nextCompanions.map(entry => entry.relative
        ? translations.t("extraTooltip").arg(root.prayerName(entry)).arg(root.nextTimeLabel(entry))
        : root.prayerName(entry))
      return status + " · " + translations.t("nextWithPins").arg(companions.join(", "))
    }
    labelVisible: false
    hasVisualContent: true
    fixedWidth: root.vertical ? button.barSize : Math.max(Style.bar.iconSlot, label.implicitWidth + Style.space(10))
    fixedHeight: root.vertical ? Style.bar.iconSlot : button.barSize
    tooltipText: root.opened ? "" : !root.recentBarStarts.length ? statusText
      : translations.t("eventJustStarted").arg(root.recentBarStarts.map(event => root.eventName(event)).join(", ")) + "\n" + statusText
    pressFeedbackButtons: Qt.LeftButton
    Accessible.role: Accessible.Button
    Accessible.name: statusText

    PrayerPulse {
      id: barCue
      objectName: "omasajda-bar-boundary-wash"
      anchors.fill: parent
      visible: !Style.reduceMotion && opacity > 0
      radius: Style.cornerRadius
      emphasized: true
      color: button.caution ? Commons.Color.urgent
        : Style.selectedStateColor(button.foreground, Commons.Color.accent)
    }

    Rectangle {
      objectName: "omasajda-bar-open-surface"
      anchors.fill: parent
      radius: Style.cornerRadius
      color: root.opened ? Style.selectedStateColor(button.foreground, Commons.Color.accent) : button.foreground
      opacity: root.opened ? 0.16 : button.tooltipHovered ? 0.075 : 0
      Behavior on opacity {
        NumberAnimation {
          duration: Style.duration(120)
          easing.type: Easing.Bezier
          easing.bezierCurve: Style.easeOut
        }
      }
      Behavior on color { ColorAnimation { duration: Style.duration(115) } }
    }

    // A one-shot mark for a boundary, not a running countdown/progress meter.
    Item {
      id: boundaryTrack
      objectName: "omasajda-bar-boundary-track"
      anchors.horizontalCenter: parent.horizontalCenter
      anchors.bottom: parent.bottom
      anchors.bottomMargin: Style.space(2)
      width: Math.max(0, Math.min(button.width - Style.space(10), label.width + Style.space(2)))
      height: Style.space(2)
      visible: root.recentBarStarts.length > 0
      // Keep a resting cue (also used when animations are disabled).
      property real reveal: 1

      Rectangle {
        objectName: "omasajda-bar-boundary-mark"
        anchors.left: Commons.I18n.rightToLeft ? undefined : parent.left
        anchors.right: Commons.I18n.rightToLeft ? parent.right : undefined
        width: parent.width * (Style.reduceMotion ? 1 : boundaryTrack.reveal)
        height: parent.height
        radius: height / 2
        color: barCue.color
        opacity: Style.reduceMotion ? 0.55 : Math.min(1, 0.55 + barCue.opacity * 1.5)
      }

      NumberAnimation {
        id: drawBoundary
        target: boundaryTrack
        property: "reveal"
        from: 0.22
        to: 1
        duration: Style.duration(220)
        easing.type: Easing.Bezier
        easing.bezierCurve: Style.easeOut
      }
    }

    Connections {
      target: root
      function onBoundaryStarted(events) {
        if (!Style.reduceMotion && events.some(event => event.kind !== "marker")) {
          drawBoundary.restart()
          barCue.play()
        }
      }
    }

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
        color: root.current ? button.foreground : button.upcomingInk
      }

      BarLabel {
        visible: !button.caution && !button.useIcons && !!button.leadingPrayer
        text: button.leadingPrayer ? root.barPrayerLabel(button.leadingPrayer, root.vertical) : ""
        color: root.current ? button.foreground : button.upcomingInk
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
        text: button.upcomingEntry ? root.barPrayerLabel(button.upcomingEntry) : ""
        color: button.upcomingInk
      }

      BarGlyph {
        visible: button.showFollowingPrayer && button.useIcons
        text: button.upcomingEntry ? root.prayerIcon(button.upcomingEntry.id) : ""
        color: button.upcomingInk
      }

      BarLabel {
        visible: button.showCompanions
        text: "+"
        color: Util.alpha(button.foreground, 0.78)
      }

      BarLabel {
        visible: !button.caution && !root.vertical && !!button.upcomingEntry
        text: {
          const duration = button.upcomingEntry ? root.formatDuration(button.upcomingEntry.at - root.now, true) : ""
          return root.current ? duration : translations.t("barIn").arg(duration)
        }
        color: button.countdownInk
      }
    }
    Accessible.onPressAction: root.opened ? root.close() : root.open()
    onPressed: function(mouseButton) {
      if (mouseButton === Qt.LeftButton) root.opened ? root.close() : root.open()
    }
  }

  Ui.WidgetButton {
    id: soundBarStop
    objectName: "omasajda-bar-stop"
    visible: root.soundPlaybackActive
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    bar: root.bar
    fixedWidth: root.vertical ? button.barSize : Style.bar.iconSlot
    fixedHeight: root.vertical ? Style.bar.iconSlot : button.barSize
    labelVisible: false
    hasVisualContent: true
    tooltipText: translations.t("reminderStopSound")
    pressFeedbackButtons: Qt.LeftButton
    Accessible.role: Accessible.Button
    Accessible.name: tooltipText
    Accessible.onPressAction: root.stopSoundPlayback()
    onPressed: function(mouseButton) {
      if (mouseButton === Qt.LeftButton) root.stopSoundPlayback()
    }

    Rectangle {
      anchors.fill: parent
      radius: Style.cornerRadius
      color: Util.alpha(soundBarStop.foreground, soundBarStop.tooltipHovered ? 0.13 : 0.055)
      Behavior on color { ColorAnimation { duration: Style.duration(110) } }
    }

    Rectangle {
      anchors.centerIn: parent
      width: Style.space(8)
      height: width
      radius: Style.space(1)
      color: soundBarStop.foreground
      scale: soundBarStop.pressScale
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
