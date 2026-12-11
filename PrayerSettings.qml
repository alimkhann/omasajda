pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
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
  readonly property string method: widget.activeProfile.method || "mwl"
  readonly property string asr: method === "muftiyat" ? "hanafi" : method === "jafari" ? "standard" : (widget.activeProfile.asr || "standard")
  readonly property bool fixedAsr: method === "muftiyat" || method === "jafari"
  property string section: "prayer"
  property string prayerDetail: ""
  // Disclosures can unload their controls without discarding a session's edits.
  property var localDrafts: ({})
  property string localSaveInFlight: ""
  property string localSaveAcknowledged: ""
  property bool draftChangedDuringSave: false
  readonly property bool localDatesOpen: prayerDetail === "ramadan"
  readonly property bool mosqueTimesOpen: prayerDetail === "mosque"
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

  implicitHeight: deck.implicitHeight
  onSectionChanged: {
    body.contentY = 0
    root.prayerDetail = ""
  }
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

  function revealInBody(item) {
    const y = item.mapToItem(body.contentItem, 0, 0).y
    const padding = Style.space(5)
    if (body.contentHeight <= body.height) return
    if (y < body.contentY) {
      body.contentY = Math.max(0, y - padding)
    } else if (y + item.height > body.contentY + body.height) {
      body.contentY = Math.min(body.contentHeight - body.height, y + item.height - body.height + padding)
    }
  }

  function localDraft(name, savedValue) {
    return localDrafts[name] ?? savedValue
  }

  function editLocalDraft(name, value, savedValue) {
    const form = name.startsWith("ramadan") ? "ramadan" : "mosque"
    if (localSaveAcknowledged === form) localSaveAcknowledged = ""
    if (localSaveInFlight === form) draftChangedDuringSave = true
    const next = Object.assign({}, localDrafts)
    if (value === savedValue) delete next[name]
    else next[name] = value
    localDrafts = next
  }

  function saveLocalForm(form, action) {
    if (widget.savingSettings) return
    localSaveInFlight = form
    localSaveAcknowledged = ""
    draftChangedDuringSave = false
    action()
  }

  function localDate(value) {
    if (!/^\d{4}-\d{2}-\d{2}$/.test(value)) return NaN
    const date = Date.parse(value + "T00:00:00Z")
    return Number.isFinite(date) && new Date(date).toISOString().slice(0, 10) === value ? date : NaN
  }

  function displayCivilDate(iso) {
    const instant = localDate(iso)
    if (!Number.isFinite(instant)) return ""
    const civil = new Date(instant)
    // Recreate the date as a wall date before localizing. Formatting UTC
    // midnight directly would display the previous day west of Greenwich.
    const wallDate = new Date(civil.getUTCFullYear(), civil.getUTCMonth(), civil.getUTCDate(), 12)
    return wallDate.toLocaleDateString(Qt.locale(Commons.I18n.formatLocale || "en-US"), "d MMM yyyy")
  }

  function validMosqueTime(value, minDelay) {
    if (value === "" || /^(?:[01]\d|2[0-3]):[0-5]\d$/.test(value)) return true
    if (!/^\+(?:0|[1-9]\d{0,2})$/.test(value)) return false
    const delay = Number(value)
    return delay >= minDelay && delay <= 180
  }

  Connections {
    target: root.widget

    function onOpenedChanged() {
      if (root.widget.opened) return
      root.localDrafts = ({})
      root.localSaveInFlight = ""
      root.localSaveAcknowledged = ""
    }

    function onSettingsSaved() {
      if (root.localSaveInFlight) {
        if (!root.draftChangedDuringSave) root.localSaveAcknowledged = root.localSaveInFlight
        root.localSaveInFlight = ""
      }
      if (!root.savingCity) return
      root.savingCity = false
      cityInput.clear()
      root.results = []
      root.searchStatus = ""
      root.forceActiveFocus(Qt.OtherFocusReason)
    }

    function onSettingsFailedChanged() {
      if (!root.widget.settingsFailed) return
      root.savingCity = false
      root.localSaveInFlight = ""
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
      font.pixelSize: Style.font.body
      font.bold: true
    }

    Rectangle {
      Layout.fillWidth: true
      implicitHeight: Style.space(1)
      color: Util.alpha(root.ink, 0.13)
    }

    Caption {
      id: contextLabel
      visible: text !== ""
      Layout.maximumWidth: root.width * 0.55
      maximumLineCount: 1
      elide: Text.ElideRight
    }
  }

  // Use native TabFocus rather than PrayerButton's click-to-focus behavior.
  // An expanded form owns its chevron, not an inescapable hover/focus fill.
  component SettingsAction: Controls.AbstractButton {
    id: action
    readonly property bool pointerOver: pointer.hovered
    readonly property bool keyboardFocus: visualFocus
    property bool primary: false
    property string glyph: ""
    property bool bold: primary
    property bool revealOnFocus: true
    property bool underlined: false
    property bool quiet: false
    property int labelAlignment: Text.AlignLeft
    property real minimumControlHeight: Style.space(32)
    focusPolicy: Qt.TabFocus
    hoverEnabled: true
    implicitWidth: contentItem.implicitWidth + leftPadding + rightPadding
    implicitHeight: Math.max(minimumControlHeight, contentItem.implicitHeight + topPadding + bottomPadding)
    leftPadding: Style.space(primary ? 9 : 3)
    rightPadding: leftPadding
    topPadding: Style.space(4)
    bottomPadding: topPadding
    Keys.onReturnPressed: if (enabled) clicked()
    Keys.onEnterPressed: if (enabled) clicked()
    onVisualFocusChanged: if (visualFocus && revealOnFocus) root.revealInBody(action)

    background: Rectangle {
      radius: Style.cornerRadius
      border.width: action.keyboardFocus || (action.primary && action.enabled) ? 1 : 0
      border.color: action.keyboardFocus ? Commons.Color.accent : Util.alpha(root.ink, 0.52)
      color: !action.enabled ? "transparent"
        : action.down ? Util.alpha(root.ink, 0.19)
        : action.pointerOver ? Util.alpha(root.ink, 0.10)
        : (action.primary ? Util.alpha(root.ink, 0.055) : "transparent")
      Behavior on color { ColorAnimation { duration: Style.duration(90) } }
    }

    contentItem: RowLayout {
      spacing: Style.space(7)
      Caption {
        visible: action.glyph !== ""
        text: action.glyph
        color: root.ink
      }
      Caption {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        color: Util.alpha(root.ink, !action.enabled ? 0.44 : (action.quiet && !action.pointerOver && !action.keyboardFocus ? 0.76 : 1))
        font.bold: action.bold
        font.underline: action.underlined
        horizontalAlignment: action.labelAlignment
        text: action.text
        wrapMode: Text.NoWrap
        elide: Text.ElideRight
      }
    }
    HoverHandler {
      id: pointer
      cursorShape: action.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
    }
    Accessible.role: Accessible.Button
    Accessible.name: text
    Accessible.onPressAction: if (enabled) clicked()
  }

  component Disclosure: SettingsAction {
    property bool expanded: false
    Layout.fillWidth: true
    glyph: root.widget.prayerIcon(expanded ? "collapse" : "expand")
    Accessible.expandable: true
    Accessible.expanded: expanded
  }

  component FormSubmit: SettingsAction {
    Layout.alignment: Qt.AlignLeft
    Layout.topMargin: Style.space(3)
    primary: true
  }

  component FormReceipt: Caption {
    required property string form
    Layout.fillWidth: true
    Layout.topMargin: Style.space(3)
    horizontalAlignment: Text.AlignRight
    text: root.localSaveInFlight === form ? root.strings.t("settingsLocalSaving")
      : root.localSaveAcknowledged === form ? root.strings.t("settingsLocalSaved") : ""
  }

  component IconControl: PrayerIconButton {
    focusable: true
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

  ColumnLayout {
    id: deck
    anchors.fill: parent
    spacing: Style.space(8)

    RowLayout {
      Layout.fillWidth: true
      spacing: Style.space(6)

      PrayerBackButton {
        widget: root.widget
        tooltipText: root.strings.t("backToTimetable")
        onClicked: root.widget.settingsOpen = false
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
        property real labelWidth: hot || visualFocus ? starMetrics.advanceWidth + Style.space(6) : 0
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

    Item {
      Layout.fillWidth: true
      implicitHeight: Style.space(36)

      Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: Style.space(1)
        color: Util.alpha(root.ink, 0.17)
      }

      RowLayout {
        anchors.fill: parent
        spacing: Style.space(4)

        Repeater {
          model: [
            { id: "prayer", label: "settingsPrayerLocation" },
            { id: "display", label: "displayHeading" },
            { id: "reminders", label: "remindersHeading" }
          ]

          delegate: SettingsAction {
            id: tab
            required property var modelData
            readonly property bool selectedTab: root.section === modelData.id
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: fullTabText.advanceWidth + Style.space(10)
            Layout.minimumWidth: 0
            text: modelData.id === "prayer" && width < fullTabText.advanceWidth + leftPadding + rightPadding
              ? root.strings.t("settingsPrayerShort") : fullTabText.text
            bold: selectedTab
            quiet: !selectedTab
            revealOnFocus: false
            labelAlignment: Text.AlignHCenter
            onClicked: root.section = modelData.id
            Accessible.role: Accessible.PageTab
            Accessible.name: fullTabText.text
            Accessible.selected: selectedTab

            TextMetrics {
              id: fullTabText
              text: root.strings.t(tab.modelData.label)
              font.family: Style.font.family
              font.pixelSize: Style.font.bodySmall
              font.bold: true
            }

            Rectangle {
              visible: tab.selectedTab
              anchors.left: parent.left
              anchors.right: parent.right
              anchors.bottom: parent.bottom
              anchors.leftMargin: Style.space(5)
              anchors.rightMargin: Style.space(5)
              height: Style.space(2)
              color: Commons.Color.accent
            }
          }
        }
      }
    }

    PrayerButton {
      visible: root.section !== "reminders" && reminderControls.audioActive
      Layout.alignment: Qt.AlignRight
      text: root.strings.t("reminderStopSound")
      iconText: String.fromCodePoint(0xF04DB)
      foreground: root.ink
      focusable: true
      bordered: true
      fontSize: Style.font.bodySmall
      horizontalPadding: Style.space(6)
      verticalPadding: Style.space(4)
      onClicked: reminderControls.stopAudio()
      Accessible.role: Accessible.Button
      Accessible.name: text
      Accessible.onPressAction: clicked()
    }

    Flickable {
      id: body
      objectName: "settings-viewport"
      readonly property bool constrained: contentHeight > height + 1
      Layout.fillWidth: true
      Layout.fillHeight: true
      Layout.minimumHeight: 0
      // The bar's KeyboardPanel fits the intrinsic size to the actual screen.
      // Only the resulting shortage (not an arbitrary second cap) enables scroll.
      implicitHeight: contentHeight
      contentWidth: width
      contentHeight: layout.implicitHeight
      boundsBehavior: Flickable.StopAtBounds
      interactive: constrained
      clip: constrained
      onConstrainedChanged: if (!constrained) contentY = 0

      Controls.ScrollBar.vertical: Controls.ScrollBar {
        id: bodyScroll
        objectName: "settings-safety-scrollbar"
        // Paint in the card's padding so showing the safety bar never
        // reflows form fields or changes the alignment of rows.
        parent: root
        x: deck.x + body.x + body.width + Style.space(2)
        y: deck.y + body.y
        width: Style.space(6)
        height: body.height
        visible: body.constrained
        policy: body.constrained ? Controls.ScrollBar.AlwaysOn : Controls.ScrollBar.AlwaysOff
        contentItem: Rectangle {
          implicitWidth: Style.space(3)
          radius: Style.space(2)
          color: Util.alpha(root.ink, bodyScroll.pressed ? 0.74 : 0.45)
        }
      }

      ColumnLayout {
        id: layout
        objectName: "settings-body"
        width: body.width
        spacing: Style.space(8)

        ColumnLayout {
          visible: root.section === "prayer"
          Layout.fillWidth: true
          spacing: Style.space(7)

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

              delegate: PrayerButton {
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
            title: root.strings.t("settingsPrayerCalculation")
          }

          RowLayout {
            visible: root.widget.hasLocation
            Layout.fillWidth: true
            enabled: !root.widget.savingSettings
            spacing: Style.space(7)

            PrayerDropdown {
              id: calculationDropdown
              Layout.fillWidth: true
              Layout.minimumWidth: 0
              label: root.strings.t("calculationMethod")
              value: root.method
              options: ["muftiyat", "mwl", "isna", "karachi", "jafari"].map(id => ({
                value: id, label: root.strings.t("method." + id)
              }))
              onChanged: selected => {
                root.widget.saveCalculation(selected, root.asr)
                value = Qt.binding(() => root.method)
              }
            }

            PrayerDropdown {
              objectName: "settings-asr-picker"
              visible: !root.fixedAsr
              Layout.preferredWidth: Style.space(115)
              Layout.minimumWidth: 0
              label: root.strings.t("asrConvention")
              value: root.asr
              options: ["standard", "hanafi"].map(id => ({
                value: id, label: root.strings.t("asr." + id)
              }))
              onChanged: selected => {
                root.widget.saveCalculation(root.method, selected)
                value = Qt.binding(() => root.asr)
              }
            }
            ColumnLayout {
              objectName: "settings-asr-fixed"
              visible: root.fixedAsr
              Layout.preferredWidth: Style.space(115)
              Layout.minimumWidth: 0
              Layout.alignment: Qt.AlignTop
              spacing: Style.spacing.labelGap
              Accessible.role: Accessible.StaticText
              Accessible.name: root.strings.t("asrConvention") + ": " + asrFixedValue.text
              Accessible.description: root.strings.t("asrFixedByMethod")

              Caption {
                Layout.fillWidth: true
                font.pixelSize: Style.font.caption
                font.bold: true
                text: root.strings.t("asrConvention")
                wrapMode: Text.NoWrap
                elide: Text.ElideRight
                Accessible.ignored: true
              }

              Caption {
                id: asrFixedValue
                Layout.fillWidth: true
                Layout.preferredHeight: calculationDropdown.rowHeight
                font.pixelSize: Style.font.body
                verticalAlignment: Text.AlignVCenter
                text: root.strings.t("asr." + root.asr)
                Accessible.ignored: true
              }
            }
          }

          PrayerDropdown {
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

          Caption {
            visible: root.widget.hasLocation && (root.widget.tradition === "jafari") !== (root.method === "jafari")
            Layout.fillWidth: true
            text: root.strings.t(root.widget.tradition === "jafari" ? "jafariMethodHint" : "jafariSchoolHint")
          }

          SectionHeading {
            Layout.fillWidth: true
            title: root.strings.t("prayerLocalObservance")
          }

          Disclosure {
            objectName: "settings-ramadan-disclosure"
            text: root.strings.t("localRamadanDates")
            expanded: root.localDatesOpen
            onClicked: root.prayerDetail = root.localDatesOpen ? "" : "ramadan"
          }

          Loader {
            active: root.localDatesOpen
            visible: active
            Layout.fillWidth: true
            Layout.leftMargin: Style.space(5)
            Layout.rightMargin: Style.space(5)
            sourceComponent: ColumnLayout {
              id: localDatesForm
              spacing: Style.space(6)
              readonly property var observance: root.widget.timetable?.localObservance?.ramadan
              readonly property var automatic: observance?.automatic
              readonly property var observed: observance?.observed
              readonly property string startDate: ramadanStart.text.trim()
              readonly property string eidDate: ramadanEid.text.trim()
              readonly property double startMs: root.localDate(startDate)
              readonly property double eidMs: root.localDate(eidDate)
              readonly property double durationDays: (eidMs - startMs) / 86400000
              readonly property bool valid: (!startDate || Number.isFinite(startMs)) &&
                (!eidDate || Number.isFinite(eidMs)) && (!startDate || !eidDate || durationDays === 29 || durationDays === 30)

              RowLayout {
                visible: !!localDatesForm.automatic
                Layout.fillWidth: true
                spacing: Style.space(8)

                ColumnLayout {
                  Layout.fillWidth: true
                  Layout.preferredWidth: 1
                  spacing: Style.space(2)
                  Caption { text: root.strings.t("ramadanAutomaticFirstFast") }
                  Caption {
                    objectName: "settings-automatic-first-fast"
                    Layout.fillWidth: true
                    color: root.ink
                    font.pixelSize: Style.font.body
                    text: localDatesForm.automatic ? root.displayCivilDate(localDatesForm.automatic.firstFast) : ""
                  }
                }

                ColumnLayout {
                  Layout.fillWidth: true
                  Layout.preferredWidth: 1
                  spacing: Style.space(2)
                  Caption { text: root.strings.t("ramadanAutomaticEid") }
                  Caption {
                    objectName: "settings-automatic-eid"
                    Layout.fillWidth: true
                    color: root.ink
                    font.pixelSize: Style.font.body
                    text: localDatesForm.automatic ? root.displayCivilDate(localDatesForm.automatic.eid) : ""
                  }
                }
              }

              RowLayout {
                visible: !!localDatesForm.automatic
                Layout.fillWidth: true
                spacing: Style.space(4)

                Caption { text: root.strings.t("ramadanAutomaticSource") }

                SettingsAction {
                  objectName: "settings-calendar-source"
                  visible: !!localDatesForm.automatic?.sourceUrl
                  text: root.strings.t("ramadanAutomaticMuftiyat")
                  minimumControlHeight: Style.space(25)
                  underlined: true
                  quiet: true
                  Accessible.role: Accessible.Link
                  Accessible.description: root.strings.t("ramadanCalendarLinkHint")
                  onClicked: Qt.openUrlExternally(localDatesForm.automatic.sourceUrl)
                }
                Caption {
                  visible: !localDatesForm.automatic?.sourceUrl
                  Layout.fillWidth: true
                  text: root.strings.t("ramadanAutomaticEstimate")
                }
              }

              Caption {
                visible: !localDatesForm.automatic
                Layout.fillWidth: true
                text: root.strings.t(root.widget.hasLocation ? "ramadanCalendarUnavailable" : "ramadanCalendarLocation")
              }

              Caption {
                visible: !!localDatesForm.observed
                Layout.fillWidth: true
                text: localDatesForm.observed
                  ? root.strings.t(localDatesForm.observed.manualBoundaries === 2 ? "ramadanUsingManual" : "ramadanUsingMixed")
                    .arg(root.displayCivilDate(localDatesForm.observed.firstFast)).arg(root.displayCivilDate(localDatesForm.observed.eid)) : ""
              }

              Caption {
                visible: !localDatesForm.observed
                Layout.fillWidth: true
                text: root.strings.t("ramadanDatesHelp")
              }

              RowLayout {
                Layout.fillWidth: true
                spacing: Style.space(8)

                ColumnLayout {
                  Layout.fillWidth: true
                  Caption { text: root.strings.t("ramadanLocalFirstFast") }
                  TextField {
                    id: ramadanStart
                    onActiveFocusChanged: if (activeFocus) root.revealInBody(ramadanStart)
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    placeholderText: "YYYY-MM-DD"
                    maximumLength: 10
                    text: root.localDraft("ramadanStart", root.saved.ramadanStart || "")
                    onTextEdited: root.editLocalDraft("ramadanStart", text, root.saved.ramadanStart || "")
                    Accessible.name: root.strings.t("ramadanFirstFast")
                  }
                }

                ColumnLayout {
                  Layout.fillWidth: true
                  Caption { text: root.strings.t("ramadanLocalEid") }
                  TextField {
                    id: ramadanEid
                    onActiveFocusChanged: if (activeFocus) root.revealInBody(ramadanEid)
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    placeholderText: "YYYY-MM-DD"
                    maximumLength: 10
                    text: root.localDraft("ramadanEid", root.saved.ramadanEid || "")
                    onTextEdited: root.editLocalDraft("ramadanEid", text, root.saved.ramadanEid || "")
                    Accessible.name: root.strings.t("ramadanFirstEid")
                  }
                }
              }

              Caption {
                visible: !localDatesForm.valid
                Layout.fillWidth: true
                text: root.strings.t("ramadanDatesInvalid")
              }

              RowLayout {
                Layout.fillWidth: true
                spacing: Style.space(10)

                FormSubmit {
                  id: saveRamadan
                  objectName: "settings-save-dates"
                  text: root.strings.t("saveRamadanDates")
                  enabled: localDatesForm.valid && !root.widget.savingSettings &&
                    (localDatesForm.startDate !== (root.saved.ramadanStart || "") ||
                     localDatesForm.eidDate !== (root.saved.ramadanEid || ""))
                  onClicked: root.saveLocalForm("ramadan", () => root.widget.saveProfile({
                    ramadanStart: localDatesForm.startDate, ramadanEid: localDatesForm.eidDate
                  }))
                }

                SettingsAction {
                  objectName: "settings-reset-ramadan"
                  visible: !!localDatesForm.startDate || !!localDatesForm.eidDate
                  text: root.strings.t("ramadanUseAutomatic")
                  Accessible.description: root.strings.t("ramadanUseAutomaticHint")
                  Layout.topMargin: Style.space(3)
                  onClicked: {
                    const keyboard = keyboardFocus
                    root.editLocalDraft("ramadanStart", "", root.saved.ramadanStart || "")
                    root.editLocalDraft("ramadanEid", "", root.saved.ramadanEid || "")
                    if (keyboard) {
                      if (saveRamadan.enabled) saveRamadan.forceActiveFocus(Qt.TabFocusReason)
                      else ramadanStart.forceActiveFocus(Qt.TabFocusReason)
                    }
                  }
                }

                FormReceipt { form: "ramadan" }
              }
            }
          }

          Disclosure {
            objectName: "settings-mosque-disclosure"
            visible: root.widget.hasLocation
            text: root.strings.t("mosqueTimes")
            expanded: root.mosqueTimesOpen
            onClicked: root.prayerDetail = root.mosqueTimesOpen ? "" : "mosque"
          }

          Loader {
            active: root.mosqueTimesOpen && root.widget.hasLocation
            visible: active
            Layout.fillWidth: true
            Layout.leftMargin: Style.space(5)
            Layout.rightMargin: Style.space(5)
            sourceComponent: ColumnLayout {
              id: mosqueForm
              spacing: Style.space(6)
              readonly property string savedJummah: root.widget.useSavedMosqueTimes ? root.saved.mosqueJummah || "" : ""
              readonly property string savedTarawih: root.widget.useSavedMosqueTimes ? root.saved.mosqueTarawih || "" : ""
              readonly property bool tarawihAllowed: root.widget.tradition !== "jafari"
              readonly property string jummah: jummahInput.text.trim()
              readonly property string tarawih: tarawihAllowed ? tarawihInput.text.trim() : savedTarawih
              readonly property bool valid: root.validMosqueTime(jummah, 0) && root.validMosqueTime(tarawih, 1)

              Caption {
                Layout.fillWidth: true
                text: root.strings.t("mosqueTimesHelp")
              }

              RowLayout {
                Layout.fillWidth: true
                spacing: Style.space(8)

                ColumnLayout {
                  Layout.fillWidth: true
                  Caption { text: root.strings.t("extra.jummah") }
                  TextField {
                    id: jummahInput
                    onActiveFocusChanged: if (activeFocus) root.revealInBody(jummahInput)
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    objectName: "settings-mosque-friday"
                    placeholderText: root.strings.t("mosqueFridayExample")
                    maximumLength: 5
                    text: root.localDraft("mosqueJummah", mosqueForm.savedJummah)
                    onTextEdited: root.editLocalDraft("mosqueJummah", text, mosqueForm.savedJummah)
                    Accessible.name: root.strings.t("extra.jummah")
                    Accessible.description: root.strings.t("mosqueFridayRuleHelp")
                  }
                }

                ColumnLayout {
                  visible: mosqueForm.tarawihAllowed
                  Layout.fillWidth: true
                  Caption { text: root.strings.t("extra.tarawih") }
                  TextField {
                    id: tarawihInput
                    onActiveFocusChanged: if (activeFocus) root.revealInBody(tarawihInput)
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    objectName: "settings-mosque-tarawih"
                    placeholderText: root.strings.t("mosqueTarawihExample")
                    maximumLength: 5
                    text: root.localDraft("mosqueTarawih", mosqueForm.savedTarawih)
                    onTextEdited: root.editLocalDraft("mosqueTarawih", text, mosqueForm.savedTarawih)
                    Accessible.name: root.strings.t("extra.tarawih")
                    Accessible.description: root.strings.t("mosqueTarawihRuleHelp")
                  }
                }
              }

              Caption {
                visible: !mosqueForm.valid
                Layout.fillWidth: true
                text: root.strings.t("mosqueTimesInvalid")
              }

              RowLayout {
                Layout.fillWidth: true
                spacing: Style.space(10)
                FormSubmit {
                  objectName: "settings-save-mosque"
                  text: root.strings.t("saveMosqueTimes")
                  enabled: mosqueForm.valid && !root.widget.savingSettings &&
                    (mosqueForm.jummah !== mosqueForm.savedJummah || mosqueForm.tarawih !== mosqueForm.savedTarawih)
                  onClicked: root.saveLocalForm("mosque", () => root.widget.saveMosqueTimes(mosqueForm.jummah, mosqueForm.tarawih))
                }
                FormReceipt { form: "mosque" }
              }
            }
          }

        }

        ColumnLayout {
          visible: root.section === "display"
          Layout.fillWidth: true
          spacing: Style.space(8)

          PrayerDropdown {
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
            spacing: Style.space(7)

            PrayerDropdown {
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

            PrayerDropdown {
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

          SectionHeading {
            Layout.fillWidth: true
            title: root.strings.t("settingsTimetableDisplay")
          }

          SettingsAction {
            id: cautionToggle
            objectName: "settings-table-cautions"
            readonly property bool showingCautions: root.widget.showTableCautions
            Layout.fillWidth: true
            enabled: !root.widget.savingSettings
            text: root.strings.t("tableCautionTimes")
            onClicked: root.widget.saveSetting("showTableCautions", !showingCautions)
            Accessible.role: Accessible.CheckBox
            Accessible.checkable: true
            Accessible.checked: showingCautions
            Accessible.description: root.strings.t("tableCautionHelp")

            contentItem: RowLayout {
              spacing: Style.space(8)

              Caption {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                color: root.ink
                text: cautionToggle.text
                Accessible.ignored: true
              }

              ToggleSwitch {
                checked: cautionToggle.showingCautions
                interactive: false
                foreground: root.ink
                accent: Commons.Color.accent
                trackHeight: Style.space(16)
                Accessible.ignored: true
              }
            }

            Controls.ToolTip {
              id: cautionTooltip
              objectName: "settings-table-cautions-tooltip"
              visible: cautionToggle.pointerOver && !cautionToggle.down
              delay: 400
              padding: Style.space(7)
              width: Math.min(root.width, cautionTooltipLabel.implicitWidth + padding * 2)
              background: BorderSurface {
                color: Commons.Color.tooltip.background
                border.color: Commons.Color.tooltip.border
                border.width: 1
              }
              contentItem: Text {
                id: cautionTooltipLabel
                text: root.strings.t("tableCautionHelp")
                color: Commons.Color.tooltip.text
                font.family: Style.font.family
                font.pixelSize: Style.font.bodySmall
                wrapMode: Text.WordWrap
              }
            }
          }
        }

        ReminderSettings {
          id: reminderControls
          visible: root.section === "reminders"
          Layout.fillWidth: true
          widget: root.widget
        }

        Caption {
          visible: root.widget.settingsFailed
          Layout.fillWidth: true
          text: root.strings.t("saveFailed")
        }
      }
    }
  }
}
