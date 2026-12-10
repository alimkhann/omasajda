pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "View.js" as Schedule

FocusScope {
  id: root

  required property var widget
  readonly property alias initialFocus: cityInput
  readonly property var strings: widget.strings
  readonly property var saved: widget.savedProfile
  readonly property color ink: Commons.Color.popups.text
  readonly property string method: saved.method || "mwl"
  readonly property string asr: saved.asr || (method === "muftiyat" ? "hanafi" : "standard")
  readonly property string locationStatus: {
    if (!widget.autoLocation) return ""
    if (widget.detectionFailed)
      return widget.detectedProfile ? "autoStale" : widget.hasLocation ? "autoFallback" : "autoUnavailable"
    return widget.detectedProfile ? "autoDetected" : "autoPending"
  }
  property var results: []
  property string searchStatus: ""
  property string searchQuery: ""
  property bool savingCity: false

  implicitHeight: layout.implicitHeight
  Keys.onEscapePressed: widget.settingsOpen = false

  function search() {
    const query = cityInput.text.trim()
    if (query.length < 2 || geocoder.running) return
    searchQuery = query
    results = []
    searchStatus = ""
    geocoder.command = ["curl", "-fsS", "--proto", "=https", "--max-time", "6",
      "--max-filesize", "24576", "--get", "--data-urlencode", "name=" + query,
      "--data", "count=6", "https://geocoding-api.open-meteo.com/v1/search"]
    geocoder.awaitingExit = true
    geocoder.running = true
  }

  function saveCity(profile) {
    if (widget.savingSettings) return
    savingCity = true
    widget.saveProfile(Object.assign({}, profile, { autoLocation: false }))
  }

  Connections {
    target: root.widget

    function onSettingsSaved() {
      if (!root.savingCity) return
      root.savingCity = false
      cityInput.clear()
      root.results = []
      root.searchStatus = ""
      back.forceActiveFocus()
    }

    function onSettingsFailedChanged() {
      if (root.widget.settingsFailed) root.savingCity = false
    }
  }

  component Caption: Text {
    textFormat: Text.PlainText
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
    color: Util.alpha(root.ink, 0.72)
    wrapMode: Text.WordWrap
  }

  component SectionHeading: RowLayout {
    id: section

    property string title
    property alias detail: contextLabel.text

    spacing: Style.space(8)

    Caption {
      text: section.title
      color: root.ink
      font.bold: true
    }

    Rectangle {
      Layout.fillWidth: true
      implicitHeight: Style.space(1)
      color: Util.alpha(root.ink, 0.16)
    }

    Caption {
      id: contextLabel
      visible: text !== ""
      Layout.maximumWidth: root.width * 0.55
      maximumLineCount: 1
      elide: Text.ElideRight
    }
  }

  component IconControl: PrayerIconButton {
    focusable: true
    horizontalPadding: Style.space(5)
    foreground: root.ink
  }

  Process {
    id: geocoder
    property bool awaitingExit: false
    onRunningChanged: {
      if (!running && awaitingExit) {
        awaitingExit = false
        root.searchStatus = "searchFailed"
      }
    }
    stdout: StdioCollector { id: response }
    onExited: function(code) {
      awaitingExit = false
      if (root.searchQuery !== cityInput.text.trim()) return
      const cities = code === 0 ? Schedule.cityResults(response.text) : null
      root.results = cities || []
      root.searchStatus = cities ? (cities.length ? "" : "noCities") : "searchFailed"
    }
  }

  Flickable {
    anchors.fill: parent
    contentWidth: width
    contentHeight: layout.implicitHeight
    boundsBehavior: Flickable.StopAtBounds
    interactive: contentHeight > height
    clip: true

    ColumnLayout {
      id: layout
      width: parent.width
      spacing: Style.space(12)

      RowLayout {
        Layout.fillWidth: true
        spacing: Style.space(6)

        IconControl {
          id: back
          glyph: root.widget.prayerIcon(Commons.I18n.rightToLeft ? "forward" : "back")
          tooltipText: root.strings.t("backToTimetable")
          onClicked: root.widget.settingsOpen = false
          Accessible.role: Accessible.Button
          Accessible.name: tooltipText
          Accessible.onPressAction: clicked()
        }

        Caption {
          Layout.fillWidth: true
          text: root.strings.t("settings")
          color: root.ink
          font.bold: true
          font.pixelSize: Style.font.heading
        }

        IconControl {
          id: repository
          glyph: String.fromCodePoint(0xF02A4)
          property real labelWidth: hot || activeFocus ? starMetrics.advanceWidth + Style.space(6) : 0
          Layout.preferredWidth: buttonSize + labelWidth
          clip: true
          onClicked: Qt.openUrlExternally("https://github.com/alimkhann/omasajda")
          Accessible.role: Accessible.Link
          Accessible.name: root.strings.t("starOnGithub")
          Accessible.onPressAction: clicked()

          Behavior on labelWidth {
            NumberAnimation { duration: Style.duration(140); easing.type: Easing.OutCubic }
          }

          TextMetrics {
            id: starMetrics
            text: starHint.text
            font: starHint.font
          }

          Caption {
            id: starHint
            anchors.left: parent.left
            anchors.leftMargin: Style.space(6)
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(0, repository.labelWidth - Style.space(6))
            visible: width > 0
            wrapMode: Text.NoWrap
            elide: Text.ElideRight
            text: root.strings.t("starOnGithub")
            color: root.ink
          }
        }

        IconControl {
          glyph: String.fromCodePoint(0xF1361)
          tooltipText: root.strings.t("marketplace")
          onClicked: Qt.openUrlExternally("https://plugins.omarchy.org/plugin.html?id=io.github.alimkhann.omasajda")
          Accessible.role: Accessible.Link
          Accessible.name: tooltipText
          Accessible.onPressAction: clicked()
        }
      }

      ColumnLayout {
        Layout.fillWidth: true
        spacing: Style.space(6)

        SectionHeading {
          Layout.fillWidth: true
          title: root.strings.t("locationHeading")
          detail: root.widget.activeProfile.name || ""
        }

        RowLayout {
          Layout.fillWidth: true
          spacing: Style.space(5)

          TextField {
            id: cityInput
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            focus: true
            foreground: root.ink
            maximumLength: 64
            placeholderText: root.strings.t("searchPlaceholder")
            Accessible.name: placeholderText
            onAccepted: root.search()
            onTextEdited: {
              root.results = []
              root.searchStatus = ""
            }
          }

          IconControl {
            buttonSize: cityInput.implicitHeight
            glyph: root.widget.prayerIcon("search")
            tooltipText: root.strings.t("search")
            bordered: true
            enabled: cityInput.text.trim().length >= 2 && !geocoder.running
            opacity: enabled ? 1 : 0.55
            onClicked: root.search()
            Accessible.role: Accessible.Button
            Accessible.name: tooltipText
            Accessible.onPressAction: if (enabled) clicked()
          }

          IconControl {
            buttonSize: cityInput.implicitHeight
            glyph: root.widget.prayerIcon("location")
            tooltipText: root.strings.t("autoHelp")
            bordered: true
            selected: root.widget.autoLocation
            enabled: !root.widget.savingSettings
            onClicked: root.widget.saveProfile({ autoLocation: !selected })
            Accessible.role: Accessible.CheckBox
            Accessible.name: root.strings.t("autoLocation")
            Accessible.description: tooltipText
            Accessible.checked: selected
            Accessible.onPressAction: if (enabled) clicked()
          }
        }

        Caption {
          Layout.fillWidth: true
          visible: geocoder.running || root.results.length === 0
          text: root.strings.t(geocoder.running ? "searching"
            : root.searchStatus || root.locationStatus || "searchProvider")
        }

        Repeater {
          model: root.results

          delegate: Button {
            required property var modelData
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            text: modelData.label
            foreground: root.ink
            focusable: true
            leftAlign: true
            bordered: true
            enabled: !root.widget.savingSettings
            onClicked: root.saveCity(modelData.profile)
            Accessible.role: Accessible.Button
            Accessible.name: text
            Accessible.onPressAction: if (enabled) clicked()
          }
        }
      }

      SectionHeading {
        Layout.fillWidth: true
        title: root.strings.t("prayerHeading")
      }

      RowLayout {
        visible: !!root.saved.name && !root.widget.autoLocation
        Layout.fillWidth: true
        enabled: !root.widget.savingSettings
        spacing: Style.space(10)

        Dropdown {
          Layout.fillWidth: true
          Layout.minimumWidth: 0
          label: root.strings.t("calculationMethod")
          value: root.method
          options: ["muftiyat", "mwl", "isna", "karachi"].map(id => ({
            value: id, label: root.strings.t("method." + id)
          }))
          onChanged: selected => {
            root.widget.saveProfile({ method: selected, asr: selected === "muftiyat" ? "hanafi" : root.asr })
            value = Qt.binding(() => root.method)
          }
        }

        Dropdown {
          Layout.preferredWidth: Style.space(115)
          Layout.minimumWidth: 0
          enabled: root.method !== "muftiyat"
          label: root.strings.t("asrConvention")
          value: root.asr
          options: (root.method === "muftiyat" ? ["hanafi"] : ["standard", "hanafi"]).map(id => ({
            value: id, label: root.strings.t("asr." + id)
          }))
          onChanged: selected => {
            root.widget.saveProfile({ asr: selected })
            value = Qt.binding(() => root.asr)
          }
        }
      }

      Dropdown {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        enabled: !root.widget.savingSettings
        label: root.strings.t("extrasTradition")
        value: root.widget.tradition
        options: root.widget.traditions.map(tradition => ({
          value: tradition, label: root.strings.t("tradition." + tradition)
        }))
        onChanged: selected => {
          root.widget.saveSetting("extrasTradition", selected)
          value = Qt.binding(() => root.widget.tradition)
        }
      }

      Toggle {
        visible: root.widget.tradition !== "jafari"
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        enabled: !root.widget.savingSettings
        label: root.strings.t("yearRoundTarawih")
        description: root.strings.t("yearRoundHelp")
        foreground: root.ink
        checked: root.widget.yearRoundTarawih
        onClicked: root.widget.saveSetting("yearRoundTarawih", !checked)
        Accessible.role: Accessible.CheckBox
        Accessible.name: label
        Accessible.checked: checked
        Accessible.onPressAction: root.widget.saveSetting("yearRoundTarawih", !checked)
      }

      SectionHeading {
        Layout.fillWidth: true
        title: root.strings.t("displayHeading")
      }

      Dropdown {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        enabled: !root.widget.savingSettings
        label: root.strings.t("barDisplay")
        value: root.widget.barDisplay
        options: root.widget.displayModes.map(mode => ({
          value: mode,
          label: mode === "icons"
            ? root.strings.t("displayIconOption").arg(root.widget.prayerIcon("maghrib"))
            : root.strings.t("display." + mode)
        }))
        onChanged: selected => {
          root.widget.saveSetting("display", selected)
          value = Qt.binding(() => root.widget.barDisplay)
        }
      }

      RowLayout {
        Layout.fillWidth: true
        enabled: !root.widget.savingSettings
        spacing: Style.space(10)

        Dropdown {
          Layout.fillWidth: true
          Layout.preferredWidth: Style.space(115)
          Layout.minimumWidth: 0
          label: root.strings.t("timeFormat")
          value: root.widget.timeFormat
          options: ["24h", "12h"].map(id => ({ value: id, label: root.strings.t("timeFormat." + id) }))
          onChanged: selected => {
            root.widget.saveSetting("timeFormat", selected)
            value = Qt.binding(() => root.widget.timeFormat)
          }
        }

        Dropdown {
          Layout.fillWidth: true
          Layout.preferredWidth: Style.space(180)
          Layout.minimumWidth: 0
          label: root.strings.t("dateFormat")
          value: root.widget.dateFormat
          options: ["short", "long", "iso", "locale", "hijri"].map(id => ({
            value: id, label: root.strings.t("dateFormat." + id)
          }))
          onChanged: selected => {
            root.widget.saveSetting("dateFormat", selected)
            value = Qt.binding(() => root.widget.dateFormat)
          }
        }
      }

      Caption {
        visible: root.widget.settingsFailed
        Layout.fillWidth: true
        text: root.strings.t("saveFailed")
      }
    }
  }
}
