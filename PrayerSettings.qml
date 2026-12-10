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
      done.forceActiveFocus()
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
      spacing: Style.space(11)

      RowLayout {
        Layout.fillWidth: true

        Caption {
          Layout.fillWidth: true
          text: root.strings.t("settings")
          color: root.ink
          font.bold: true
          font.pixelSize: Style.font.heading
        }

        Button {
          id: done
          text: root.strings.t("done")
          focusable: true
          foreground: root.ink
          onClicked: root.widget.settingsOpen = false
        }
      }

      Caption {
        visible: !!root.saved.name
        Layout.fillWidth: true
        text: root.strings.t("savedCity").arg(root.saved.name || "")
        maximumLineCount: 2
        elide: Text.ElideRight
      }

      RowLayout {
        Layout.fillWidth: true
        spacing: Style.space(6)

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

        Button {
          text: root.strings.t("search")
          foreground: root.ink
          bordered: true
          focusable: true
          enabled: cityInput.text.trim().length >= 2 && !geocoder.running
          opacity: enabled ? 1 : 0.55
          onClicked: root.search()
        }
      }

      Caption {
        Layout.fillWidth: true
        visible: geocoder.running || root.results.length === 0
        text: root.strings.t(geocoder.running ? "searching" : root.searchStatus || "searchProvider")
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
          Accessible.onPressAction: root.saveCity(modelData.profile)
        }
      }

      Toggle {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        label: root.strings.t("autoLocation")
        description: root.strings.t("autoHelp")
        foreground: root.ink
        checked: root.widget.autoLocation
        enabled: !root.widget.savingSettings
        onClicked: root.widget.saveProfile({ autoLocation: !checked })
        Accessible.role: Accessible.CheckBox
        Accessible.name: label
        Accessible.checked: checked
        Accessible.onPressAction: root.widget.saveProfile({ autoLocation: !checked })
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

      Caption {
        visible: root.widget.settingsFailed
        Layout.fillWidth: true
        text: root.strings.t("saveFailed")
      }
    }
  }
}
