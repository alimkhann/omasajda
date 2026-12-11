pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Dialogs
import QtQuick.Layouts
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "ReminderLogic.js" as Reminders

ColumnLayout {
  id: root

  required property var widget
  readonly property var strings: widget.strings
  readonly property var settings: Reminders.options(widget.setting("reminders", {}))
  readonly property color ink: Commons.Color.popups.text
  readonly property string soundFile: settings.sound === "adhan" ? (settings.adhanFiles[adhanPrayer] || "") : settings.custom
  readonly property bool audioActive: widget.soundPlaybackActive === true || playbackRequest.running
  readonly property var selectedSound: Reminders.soundFor({ kind: "prayer", id: adhanPrayer }, settings, widget.tradition)
  readonly property string reminderScript: decodeURIComponent(Qt.resolvedUrl("remind.mjs").toString().replace(/^file:\/\//, ""))
  property string adhanPrayer: "fajr"
  property bool advanced: false
  property string feedback: ""
  property string queuedStop: ""
  property int draftVolume: -1
  readonly property int appVolume: draftVolume < 0 ? settings.volume : draftVolume

  spacing: Style.space(7)
  onVisibleChanged: {
    if (visible) widget.refreshSoundPlayback()
    else if (widget.settingsOpen) stopAudio("manual")
  }

  function save(changes) {
    if (!widget.savingSettings) widget.saveSetting("reminders", Object.assign({}, settings, changes))
  }

  function setVolume(value) {
    draftVolume = Reminders.volumePercent(value)
    if (volume.pressed) {
      volumeLive.restart()
    } else {
      commitVolume()
      volumeLive.restart()
    }
  }

  function commitVolume() {
    if (draftVolume < 0 || volume.pressed) return
    if (widget.savingSettings) {
      volumeSave.restart()
      return
    }
    if (draftVolume !== settings.volume) save({ volume: draftVolume })
    else draftVolume = -1
  }

  function saveAudio(file, prayer) {
    stopAudio()
    if (prayer) {
      const files = Object.assign({}, settings.adhanFiles)
      if (file) files[prayer] = file
      else delete files[prayer]
      save({ adhanFiles: files })
    } else {
      save({ custom: file })
    }
  }

  function stopAudio(scope) {
    const next = scope || "all"
    if (playbackRequest.running) {
      if (queuedStop !== "all") queuedStop = next
      return
    }
    widget.stopSoundPlayback(next)
  }

  function audition(testToast) {
    if (!testToast && audioActive) {
      stopAudio()
      return
    }
    if (playbackRequest.running) return
    feedback = ""
    playbackRequest.testToast = testToast
    const payload = testToast
      ? { title: strings.t("reminderTestTitle"), body: strings.t("reminderTestBody"), sound: selectedSound, volume: root.appVolume }
      : { sound: selectedSound, fullAdhan: settings.sound === "adhan", volume: root.appVolume }
    playbackRequest.command = ["node", reminderScript, testToast ? "test" : "preview", JSON.stringify(payload)]
    playbackRequest.running = true
  }

  Timer {
    id: volumeSave
    interval: 100
    onTriggered: root.commitVolume()
  }

  Timer {
    id: volumeLive
    interval: 150
    onTriggered: {
      if (!root.widget.soundPlaybackActive && !playbackRequest.running) return
      if (volumeCommand.running || playbackRequest.running) {
        restart()
        return
      }
      volumeCommand.command = ["node", root.reminderScript, "volume", JSON.stringify({ volume: root.appVolume })]
      volumeCommand.running = true
    }
  }

  Process { id: volumeCommand }

  onSettingsChanged: if (draftVolume === settings.volume) draftVolume = -1

  Connections {
    target: root.widget
    function onSettingsFailedChanged() {
      if (root.widget.settingsFailed && !volumeSave.running) root.draftVolume = -1
    }
  }

  component ReminderToggle: Controls.AbstractButton {
    id: control

    required property string settingKey
    Layout.fillWidth: true
    Layout.minimumHeight: Style.space(32)
    enabled: !root.widget.savingSettings
    hoverEnabled: true
    focusPolicy: Qt.TabFocus
    padding: Style.space(4)
    checked: root.settings[settingKey]
    onClicked: {
      const change = {}
      change[settingKey] = !checked
      root.save(change)
    }
    background: Rectangle {
      radius: Style.cornerRadius
      color: control.down ? Util.alpha(root.ink, 0.14)
        : (control.hovered || control.visualFocus) ? Util.alpha(root.ink, 0.07) : "transparent"
      border.width: control.visualFocus ? 1 : 0
      border.color: Commons.Color.accent
    }
    contentItem: RowLayout {
      spacing: Style.space(8)
      Text {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        text: control.text
        textFormat: Text.PlainText
        color: root.ink
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
        font.bold: control.settingKey === "enabled"
        wrapMode: Text.Wrap
      }
      ToggleSwitch {
        checked: control.checked
        foreground: root.ink
        accent: Commons.Color.accent
        interactive: false
      }
    }
    HoverHandler { cursorShape: Qt.PointingHandCursor }
    Accessible.role: Accessible.CheckBox
    Accessible.name: text
    Accessible.checked: checked
    Accessible.onPressAction: if (enabled) clicked()
  }

  component Rule: Rectangle {
    Layout.fillWidth: true
    implicitHeight: Style.space(1)
    color: Util.alpha(root.ink, 0.17)
  }

  component Note: Text {
    Layout.fillWidth: true
    textFormat: Text.PlainText
    color: Util.alpha(root.ink, 0.72)
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
    wrapMode: Text.WordWrap
  }

  component Action: PrayerIconButton {
    focusable: true
    buttonSize: Style.space(27)
    foreground: root.ink
    opacity: enabled ? 1 : 0.52
    Accessible.role: Accessible.Button
    Accessible.name: tooltipText
    Accessible.onPressAction: if (enabled) clicked()
  }

  ReminderToggle {
    settingKey: "enabled"
    text: root.strings.t("remindersEnabled")
  }

  Rule {}

  Note {
    text: root.strings.t("reminderSound")
    color: root.ink
  }

  RowLayout {
    Layout.fillWidth: true
    spacing: Style.space(5)

    PrayerDropdown {
      Layout.fillWidth: true
      enabled: !root.widget.savingSettings
      label: root.strings.t("reminderSound")
      showLabel: false
      rowHeight: Style.space(32)
      options: Reminders.soundModes.map(mode => ({ value: mode, label: root.strings.t("reminderSound." + mode) }))
      value: root.settings.sound
      onChanged: selected => {
        root.stopAudio()
        root.feedback = ""
        root.save({ sound: selected })
        value = Qt.binding(() => root.settings.sound)
      }
    }

    PrayerButton {
      id: previewButton
      objectName: "reminder-play-stop"
      // Measure both labels without moving the sound picker at play/stop.
      Layout.preferredWidth: Math.max(Style.space(64),
        Math.ceil(Math.max(playLabel.advanceWidth, stopLabel.advanceWidth)) + Style.space(26))
      Layout.preferredHeight: Style.space(32)
      text: root.audioActive ? stopLabel.text : playLabel.text

      TextMetrics {
        id: playLabel
        font.family: previewButton.fontFamily
        font.pixelSize: previewButton.fontSize
        text: root.strings.t("reminderPlaySound")
      }

      TextMetrics {
        id: stopLabel
        font: playLabel.font
        text: root.strings.t("reminderStopSound")
      }
      iconText: root.audioActive ? String.fromCodePoint(0xF04DB) : root.widget.prayerIcon("play")
      foreground: root.ink
      bordered: root.audioActive
      focusable: true
      horizontalPadding: Style.space(5)
      verticalPadding: Style.space(3)
      fontSize: Style.font.bodySmall
      enabled: root.audioActive || (!root.widget.savingSettings && root.settings.sound !== "none")
      onClicked: if (enabled) root.audition(false)
      Accessible.role: Accessible.Button
      Accessible.name: text
      Accessible.onPressAction: if (enabled) clicked()
    }
  }

  RowLayout {
    visible: root.settings.sound === "adhan" || root.settings.sound === "custom"
    Layout.fillWidth: true
    spacing: Style.space(4)

    PrayerDropdown {
      visible: root.settings.sound === "adhan"
      Layout.preferredWidth: Style.space(107)
      Layout.minimumWidth: 0
      label: root.strings.t("prayerHeading")
      showLabel: false
      rowHeight: Style.space(32)
      options: Reminders.dailyPrayers.map(id => ({ value: id, label: root.strings.t("prayer." + id) }))
      value: root.adhanPrayer
      onChanged: selected => {
        root.stopAudio()
        root.adhanPrayer = selected
      }
    }

    Note {
      Layout.minimumWidth: 0
      wrapMode: Text.NoWrap
      elide: Text.ElideRight
      text: root.soundFile ? Reminders.fileName(root.soundFile)
        : root.settings.sound === "adhan" && root.widget.tradition !== "jafari"
          ? root.strings.t("reminderDefaultAdhan") : root.strings.t("reminderSound.system")
    }

    Action {
      objectName: "reminder-choose-audio"
      glyph: root.widget.prayerIcon("folder")
      tooltipText: root.settings.sound === "adhan"
        ? root.strings.t("reminderChooseAdhan").arg(root.strings.t("prayer." + root.adhanPrayer))
        : root.strings.t("reminderChooseSound")
      enabled: !root.widget.savingSettings
      onClicked: {
        root.stopAudio()
        audioPicker.prayer = root.settings.sound === "adhan" ? root.adhanPrayer : ""
        audioPicker.open()
      }
    }

    Action {
      visible: root.soundFile !== ""
      glyph: root.widget.prayerIcon("remove")
      tooltipText: root.strings.t("reminderResetSound")
      enabled: !root.widget.savingSettings
      onClicked: root.saveAudio("", root.settings.sound === "adhan" ? root.adhanPrayer : "")
    }
  }

  Note {
    visible: root.settings.sound === "adhan"
    Layout.topMargin: -Style.space(2)
    text: root.strings.t(root.widget.tradition === "jafari" ? "reminderAdhanHelpJafari" : "reminderAdhanOther")
  }

  RowLayout {
    Layout.fillWidth: true
    spacing: Style.space(7)

    Item {
      implicitWidth: Style.space(27)
      implicitHeight: Style.space(27)

      PrayerGlyph {
        anchors.centerIn: parent
        text: String.fromCodePoint(root.appVolume === 0 ? 0xF0581 : 0xF057E)
        color: root.ink
      }

      HoverHandler { id: volumeIconHover }

      Controls.ToolTip {
        id: volumeTooltip
        visible: volumeIconHover.hovered
        text: root.strings.t("reminderVolumeHelp")
        delay: 400
        padding: Style.space(6)
        background: BorderSurface {
          radius: Style.cornerRadius
          color: Commons.Color.tooltip.background
          border.color: Commons.Color.tooltip.border
          border.width: 1
        }
        contentItem: Text {
          text: volumeTooltip.text
          color: Commons.Color.tooltip.text
          font.family: Style.font.family
          font.pixelSize: Style.font.bodySmall
        }
      }
    }

    Controls.Slider {
      id: volume
      objectName: "reminder-volume"
      Layout.fillWidth: true
      Layout.minimumWidth: Style.space(36)
      implicitHeight: Style.space(28)
      from: 0
      to: 100
      stepSize: 1
      value: root.appVolume
      focusPolicy: Qt.StrongFocus
      onMoved: root.setVolume(value)
      onPressedChanged: if (!pressed) root.commitVolume()
      Keys.onPressed: event => {
        if (event.key !== Qt.Key_Home && event.key !== Qt.Key_End) return
        root.setVolume(event.key === Qt.Key_Home ? from : to)
        event.accepted = true
      }
      Keys.onShortcutOverride: event => {
        if ([Qt.Key_Left, Qt.Key_Right, Qt.Key_Up, Qt.Key_Down, Qt.Key_Home, Qt.Key_End].includes(event.key))
          event.accepted = true
      }
      Accessible.name: root.strings.t("reminderVolume")
      Accessible.description: root.strings.t("reminderVolumeHelp")
      background: Rectangle {
        x: volume.leftPadding
        y: volume.topPadding + volume.availableHeight / 2 - height / 2
        width: volume.availableWidth
        height: Style.space(3)
        radius: height / 2
        color: Util.alpha(root.ink, 0.20)
        Rectangle {
          height: parent.height
          width: volume.visualPosition * parent.width
          radius: height / 2
          color: Commons.Color.accent
        }
      }
      handle: Rectangle {
        x: volume.leftPadding + volume.visualPosition * (volume.availableWidth - width)
        y: volume.topPadding + volume.availableHeight / 2 - height / 2
        implicitWidth: Style.space(12)
        implicitHeight: width
        radius: width / 2
        color: volume.pressed ? Commons.Color.accent : root.ink
        border.width: volume.visualFocus ? Style.space(2) : 0
        border.color: Commons.Color.accent
      }
    }

    Note {
      Layout.preferredWidth: Style.space(40)
      horizontalAlignment: Text.AlignRight
      Layout.fillWidth: false
      text: root.strings.t("reminderVolumePercent").arg(root.appVolume)
    }

    Action {
      objectName: "reminder-volume-reset"
      glyph: String.fromCodePoint(0xF0709)
      tooltipText: root.strings.t("reminderVolumeResetHelp")
      opacity: root.appVolume === 100 ? 0.56 : 1
      onClicked: root.setVolume(100)
    }
  }

  Rule {}

  RowLayout {
    Layout.fillWidth: true
    spacing: Style.space(4)

    Controls.AbstractButton {
      id: moreOptions
      objectName: "reminder-more-options"
      visible: root.settings.enabled
      text: root.strings.t("reminderOptions")
      hoverEnabled: true
      focusPolicy: Qt.TabFocus
      padding: Style.space(6)
      implicitWidth: contentItem.implicitWidth + leftPadding + rightPadding
      implicitHeight: Style.space(30)
      Keys.onReturnPressed: clicked()
      Keys.onEnterPressed: clicked()
      onClicked: root.advanced = !root.advanced
      background: Rectangle {
        radius: Style.cornerRadius
        color: moreOptions.down ? Util.alpha(root.ink, 0.15)
          : moreOptions.hovered ? Util.alpha(root.ink, 0.08) : "transparent"
        border.width: moreOptions.visualFocus ? 1 : 0
        border.color: Commons.Color.accent
        Behavior on color { ColorAnimation { duration: Style.duration(100) } }
      }
      contentItem: RowLayout {
        spacing: Style.space(5)
        Text {
          text: moreOptions.text
          textFormat: Text.PlainText
          color: root.ink
          font.family: Style.font.family
          font.pixelSize: Style.font.bodySmall
        }
        PrayerGlyph {
          text: root.widget.prayerIcon(root.advanced ? "collapse" : "expand")
          color: root.ink
          font.pixelSize: Style.font.iconSmall
        }
      }
      HoverHandler { cursorShape: Qt.PointingHandCursor }
      Accessible.role: Accessible.Button
      Accessible.name: text
      Accessible.expandable: true
      Accessible.expanded: root.advanced
      Accessible.onPressAction: clicked()
    }

    Item { Layout.fillWidth: true }

    Controls.AbstractButton {
      id: testButton
      objectName: "reminder-test-notification"
      text: root.strings.t("reminderTestShort")
      hoverEnabled: true
      focusPolicy: Qt.TabFocus
      implicitWidth: contentItem.implicitWidth + leftPadding + rightPadding
      implicitHeight: Style.space(30)
      padding: Style.space(7)
      enabled: !playbackRequest.running
      opacity: enabled ? 1 : 0.55
      Keys.onReturnPressed: if (enabled) clicked()
      Keys.onEnterPressed: if (enabled) clicked()
      onClicked: root.audition(true)
      background: Rectangle {
        radius: Style.cornerRadius
        color: testButton.down ? Util.alpha(root.ink, 0.15)
          : testButton.hovered ? Util.alpha(root.ink, 0.08) : "transparent"
        border.width: 1
        border.color: testButton.visualFocus ? Commons.Color.accent : Util.alpha(root.ink, 0.33)
        Behavior on color { ColorAnimation { duration: Style.duration(100) } }
      }
      contentItem: RowLayout {
        spacing: Style.space(6)
        Text {
          text: testButton.text
          textFormat: Text.PlainText
          color: root.ink
          font.family: Style.font.family
          font.pixelSize: Style.font.bodySmall
        }
        PrayerGlyph {
          text: root.widget.prayerIcon("bell")
          color: root.ink
          font.pixelSize: Style.font.iconSmall
        }
      }
      HoverHandler { cursorShape: testButton.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor }
      Accessible.name: root.strings.t("reminderTestNotification")
      Accessible.role: Accessible.Button
      Accessible.onPressAction: if (enabled) clicked()
    }
  }

  ColumnLayout {
    visible: root.advanced && root.settings.enabled
    Layout.fillWidth: true
    spacing: 0

    ReminderToggle { settingKey: "cautions"; text: root.strings.t("remindCautions") }
    ReminderToggle { settingKey: "markers"; text: root.strings.t("remindMarkers") }
    ReminderToggle {
      settingKey: "throughDnd"
      text: root.strings.t("remindWhileSilenced")
      Accessible.description: root.strings.t("remindWhileSilencedHelp")
    }
  }

  Note {
    visible: root.feedback !== ""
    text: root.feedback ? root.strings.t(root.feedback) : ""
    color: Commons.Color.urgent
  }

  FileDialog {
    id: audioPicker

    property string prayer: ""
    title: root.strings.t("reminderChooseSound")
    nameFilters: [root.strings.t("reminderAudioFiles") + " (*.ogg *.oga *.opus *.wav *.flac *.mp3)"]
    onAccepted: root.saveAudio(selectedFile.toString(), prayer)
  }

  Process {
    id: playbackRequest
    property bool testToast: false
    onExited: code => {
      root.feedback = code === 0 ? "" : testToast && code === 1
        ? "reminderNotificationFailed" : "reminderSoundFailed"
      Qt.callLater(function() {
        if (root.queuedStop) {
          const scope = root.queuedStop
          root.queuedStop = ""
          root.stopAudio(scope)
        } else {
          root.widget.refreshSoundPlayback()
        }
      })
    }
  }
}
