pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import "ReminderLogic.js" as Reminders

Item {
  id: root

  required property var widget
  readonly property string locationKey: widget.scheduleReadyLocation
  readonly property double currentMoment: widget.now
  readonly property var settings: Reminders.options(widget.setting("reminders", {}))
  readonly property bool enabledReminders: settings.enabled
  property double lastMoment: NaN
  property string lastLocation: ""
  property var pending: []

  visible: false

  onCurrentMomentChanged: Qt.callLater(check)
  onLocationKeyChanged: Qt.callLater(check)
  onEnabledRemindersChanged: {
    lastMoment = currentMoment
    if (!enabledReminders) pending = []
  }
  Component.onCompleted: check()

  function check() {
    const previous = lastMoment
    lastMoment = currentMoment
    if (!locationKey || locationKey !== lastLocation) {
      lastLocation = locationKey
      pending = []
      return
    }

    const due = Reminders.eventsDue(widget.reminderEvents, previous, currentMoment, settings)
    if (!due.length) return
    pending = pending.concat(due)
    deliver()
  }

  function deliver() {
    if (dispatch.running || !pending.length || !enabledReminders) return
    const ready = pending
    pending = []
    const events = ready.map(event => {
      const category = event.kind === "marker" ? "Marker" : event.kind === "caution" ? "Caution" : "Prayer"
      const name = widget.strings.t((event.kind === "prayer" || event.id === "sunrise" ? "prayer." : "extra.") + event.id)
      const title = widget.strings.t(category === "Marker" || event.kind === "extra"
        ? "reminderMarkerReached" : "reminder" + category + "Started").arg(name)
      const time = event.time ? widget.clockTime(event.time) : ""
      return {
        id: event.id, at: event.at, kind: event.kind, title: title,
        body: time && category !== "Caution" ? widget.strings.t("heroAtTime").arg(time)
          : widget.strings.t("reminder" + category + "Body"),
      }
    })
    const script = decodeURIComponent(Qt.resolvedUrl("remind.mjs").toString().replace(/^file:\/\//, ""))
    dispatch.command = ["node", script, "deliver", JSON.stringify({
      location: locationKey, settings: settings, tradition: widget.tradition, events: events,
    })]
    dispatch.running = true
  }

  function stopManual() {
    if (stopAudio.running) return
    const script = decodeURIComponent(Qt.resolvedUrl("remind.mjs").toString().replace(/^file:\/\//, ""))
    stopAudio.command = ["node", script, "stop", '{"scope":"manual"}']
    stopAudio.running = true
  }
  Connections {
    target: root.widget
    function onSettingsOpenChanged() { if (!root.widget.settingsOpen) root.stopManual() }
    function onOpenedChanged() { if (!root.widget.opened) root.stopManual() }
  }
  Process { id: stopAudio }
  Process {
    id: dispatch
    onExited: {
      Qt.callLater(root.deliver)
      root.widget.refreshSoundPlayback()
    }
  }
}
