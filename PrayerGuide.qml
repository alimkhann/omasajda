pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Guides.js" as Guides

FocusScope {
  id: root

  required property var widget
  required property string guideId
  property var timetableRows: []
  signal exitRequested()

  readonly property Item initialFocus: root
  readonly property var dailyPrayers: Guides.dailyPrayerIds()
  readonly property bool dailyIndex: guideId === "daily" && selectedGuide === ""
  readonly property var indexSections: Guides.guideIndex(timetableRows, widget.tradition)
  readonly property string activeId: guideId === "daily" ? selectedGuide : guideId
  readonly property var article: activeId === "" ? null : Guides.guideFor(activeId, widget.tradition)
  readonly property color ink: Commons.Color.popups.text
  readonly property color muted: Util.alpha(ink, 0.73)
  property string selectedGuide: ""
  property bool sourcesOpen: false
  property Item indexTrigger: null
  property bool returnKeyboardFocus: false

  implicitHeight: heading.implicitHeight + column.spacing + (dailyIndex ? indexReader.implicitHeight : reader.implicitHeight)

  Commons.Translations {
    id: copy
    directory: Qt.resolvedUrl("guide-i18n")
  }

  function title(id) {
    return widget.strings.t((dailyPrayers.includes(id) || id === "sunrise" ? "prayer." : "extra.") + id)
  }

  function context(id) {
    return id === "sunrise" ? copy.t("sunriseContext") : widget.strings.t("meaning." + id)
  }

  function revealEntry(item) {
    const top = item.mapToItem(indexReader.contentItem, 0, 0).y
    const bottom = top + item.height
    if (top < indexReader.contentY) indexReader.contentY = Math.max(0, top)
    else if (bottom > indexReader.contentY + indexReader.height)
      indexReader.contentY = Math.max(0, Math.min(bottom - indexReader.height, indexReader.contentHeight - indexReader.height))
  }

  function openArticle(id, entry, keyboard) {
    indexTrigger = entry
    returnKeyboardFocus = keyboard
    selectedGuide = id
    root.forceActiveFocus(Qt.OtherFocusReason)
  }

  function leave() {
    if (guideId === "daily" && selectedGuide !== "") {
      selectedGuide = ""
      root.forceActiveFocus(Qt.OtherFocusReason)
      Qt.callLater(function() {
        if (!root.dailyIndex) return
        if (root.returnKeyboardFocus && root.indexTrigger) root.indexTrigger.forceActiveFocus(Qt.TabFocusReason)
      })
      return
    }
    exitRequested()
  }

  onGuideIdChanged: {
    selectedGuide = ""
    if (indexReader) indexReader.contentY = 0
    indexTrigger = null
    returnKeyboardFocus = false
  }
  onActiveIdChanged: {
    sourcesOpen = false
    if (reader) reader.contentY = 0
  }
  Keys.onEscapePressed: event => {
    if (root.sourcesOpen) {
      root.sourcesOpen = false
      sources.forceActiveFocus(Qt.TabFocusReason)
    } else {
      root.leave()
    }
    event.accepted = true
  }

  component GuideText: Text {
    textFormat: Text.PlainText
    font.family: Style.font.family
    font.pixelSize: Style.font.body
    color: root.ink
    wrapMode: Text.Wrap
  }

  component GuideSection: ColumnLayout {
    id: section

    required property string label
    required property string detail
    spacing: Style.space(5)

    GuideText {
      Layout.fillWidth: true
      font.bold: true
      text: section.label
      Accessible.role: Accessible.Heading
      Accessible.name: text
    }

    GuideText {
      Layout.fillWidth: true
      lineHeight: 1.15
      text: section.detail
    }
  }

  // Keep independent scroll positions: Back from an article returns to the
  // same index row without briefly showing the top of the list.
  component GuideReader: Flickable {
    id: scrollArea
    default property alias guideContent: innerBody.data

    Layout.fillWidth: true
    Layout.fillHeight: true
    Layout.minimumHeight: 0
    implicitHeight: guideBody.implicitHeight
    clip: true
    contentWidth: width
    contentHeight: guideBody.implicitHeight
    interactive: contentHeight > height
    boundsBehavior: Flickable.StopAtBounds
    readonly property int sideGutter: Style.space(8)

    Controls.ScrollBar.vertical: Controls.ScrollBar {
      id: scroll
      policy: scrollArea.contentHeight > scrollArea.height + 1 ? Controls.ScrollBar.AlwaysOn : Controls.ScrollBar.AlwaysOff
      width: Style.space(7)
      contentItem: Rectangle {
        implicitWidth: Style.space(3)
        radius: Style.space(2)
        color: Util.alpha(root.ink, scroll.pressed ? 0.74 : 0.45)
      }
    }

    property ColumnLayout guideBody: ColumnLayout {
      id: innerBody
      parent: scrollArea.contentItem
      x: scrollArea.sideGutter
      width: Math.max(0, scrollArea.width - 2 * scrollArea.sideGutter)
      spacing: Style.space(14)
    }
  }

  component GuideEntry: Controls.AbstractButton {
    id: entry
    required property string guideKey
    readonly property var guide: Guides.guideFor(guideKey, root.widget.tradition)
    readonly property string summary: root.context(guideKey)
    readonly property string amount: guide?.rakats ? copy.t("rakats").arg(Commons.I18n.formatNumber(guide.rakats)) : ""
    readonly property color entryInk: guide?.kind === "caution" ? Commons.Color.urgent : root.ink
    Layout.fillWidth: true
    Layout.minimumWidth: 0
    implicitHeight: Math.max(Style.space(38), contentItem.implicitHeight + topPadding + bottomPadding)
    leftPadding: Style.space(7)
    rightPadding: leftPadding
    topPadding: Style.space(5)
    bottomPadding: topPadding
    focusPolicy: Qt.TabFocus
    hoverEnabled: true
    text: root.title(guideKey)
    Keys.onReturnPressed: clicked()
    Keys.onEnterPressed: clicked()
    onClicked: root.openArticle(guideKey, entry, visualFocus)
    onVisualFocusChanged: if (visualFocus && root.dailyIndex) root.revealEntry(entry)
    Accessible.role: Accessible.Button
    Accessible.name: text
    Accessible.description: amount ? root.widget.strings.t("extraTooltip").arg(summary).arg(amount) : summary
    Accessible.onPressAction: clicked()
    HoverHandler { cursorShape: Qt.PointingHandCursor }

    background: Rectangle {
      radius: Style.cornerRadius
      color: entry.down ? Style.pressedFillFor(root.ink, Commons.Color.accent)
        : entry.hovered || entry.visualFocus ? Style.hoverFillFor(root.ink, Commons.Color.accent) : "transparent"
      border.width: entry.visualFocus ? 1 : 0
      border.color: Style.selectedStateColor(root.ink, Commons.Color.accent)
    }

    contentItem: RowLayout {
      spacing: Style.space(7)

      PrayerGlyph {
        Layout.preferredWidth: Style.space(18)
        Layout.preferredHeight: Style.space(21)
        text: root.widget.prayerIcon(entry.guide?.kind === "caution" ? "caution" : entry.guideKey)
        color: entry.entryInk
      }

      ColumnLayout {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        spacing: Style.space(1)

        GuideText {
          Layout.fillWidth: true
          Layout.minimumWidth: 0
          text: entry.text
          font.bold: true
          Accessible.ignored: true
        }

        GuideText {
          Layout.fillWidth: true
          Layout.minimumWidth: 0
          text: entry.summary
          color: root.muted
          font.pixelSize: Style.font.caption
          Accessible.ignored: true
        }
      }

      GuideText {
        visible: entry.amount !== "" && entry.width >= Style.space(242)
        text: entry.amount
        color: root.muted
        font.pixelSize: Style.font.bodySmall
        Accessible.ignored: true
      }

      PrayerGlyph {
        Layout.preferredWidth: Style.space(12)
        text: root.widget.prayerIcon(Commons.I18n.rightToLeft ? "back" : "forward")
        color: root.muted
        font.pixelSize: Style.font.iconSmall
      }
    }
  }

  ColumnLayout {
    id: column
    anchors.fill: parent
    spacing: Style.space(12)

    RowLayout {
      id: heading
      Layout.fillWidth: true
      spacing: Style.space(6)

      PrayerBackButton {
        widget: root.widget
        tooltipText: root.dailyIndex || root.guideId !== "daily"
          ? root.widget.strings.t("backToTimetable") : copy.t("back")
        onClicked: root.leave()
      }

      ColumnLayout {
        Layout.fillWidth: true
        spacing: Style.space(2)

        GuideText {
          Layout.fillWidth: true
          text: root.dailyIndex ? copy.t("daily") : root.article ? root.title(root.activeId) : copy.t("daily")
          font.pixelSize: Style.font.heading
          font.bold: true
          Accessible.role: Accessible.Heading
          Accessible.name: text
        }

        RowLayout {
          Layout.fillWidth: true
          spacing: Style.space(10)

          GuideText {
            Layout.fillWidth: true
            text: root.widget.strings.t("tradition." + (root.article?.tradition || root.widget.tradition))
            font.pixelSize: Style.font.bodySmall
            color: root.muted
          }

          GuideText {
            visible: !!root.article?.rakats
            text: visible ? copy.t("rakats").arg(Commons.I18n.formatNumber(root.article.rakats)) : ""
            font.pixelSize: Style.font.bodySmall
            color: root.muted
          }
        }
      }
    }

    GuideReader {
      id: indexReader
      objectName: "omasajda-guide-index-scroller"
      visible: root.dailyIndex

      ColumnLayout {
        Layout.fillWidth: true
        spacing: Style.space(13)

        Repeater {
          model: root.indexSections

          delegate: ColumnLayout {
            id: group
            required property var modelData
            Layout.fillWidth: true
            spacing: Style.space(4)

            GuideText {
              Layout.fillWidth: true
              Layout.leftMargin: Style.space(4)
              text: copy.t(group.modelData.key)
              color: root.muted
              font.pixelSize: Style.font.bodySmall
              font.bold: true
              Accessible.role: Accessible.Heading
              Accessible.name: text
            }

            Rectangle {
              Layout.fillWidth: true
              Layout.minimumWidth: 0
              implicitHeight: groupRows.implicitHeight + Style.space(6)
              color: Util.alpha(root.ink, 0.03)
              border.color: Util.alpha(root.ink, 0.10)
              radius: Style.cornerRadius

              ColumnLayout {
                id: groupRows
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Style.space(3)
                spacing: 0

                Repeater {
                  model: group.modelData.ids
                  delegate: GuideEntry {
                    required property string modelData
                    guideKey: modelData
                  }
                }
              }
            }
          }
        }
      }
    }

    GuideReader {
      id: reader
      objectName: "omasajda-guide-article-scroller"
      visible: !root.dailyIndex

      GuideText {
        Layout.fillWidth: true
        visible: !root.dailyIndex && !root.article
        text: copy.t("unavailable")
        color: root.muted
      }

      GuideSection {
        Layout.fillWidth: true
        visible: !!root.article
        label: copy.t("meaning")
        detail: root.article?.meaning ?? ""
      }

      GuideSection {
        Layout.fillWidth: true
        visible: !!root.article
        label: copy.t(root.article?.kind === "prayer" ? "how" : "action")
        detail: root.article ? [root.article.practice, root.article.note].filter(Boolean).join("\n\n") : ""
      }

      GuideSection {
        Layout.fillWidth: true
        visible: !!root.article?.dailyCompanions
        label: copy.t(root.article?.tradition === "jafari" ? "regularNawafil"
          : root.article?.tradition === "maliki" ? "beforeAfter" : "regularSunnah")
        detail: root.article?.dailyCompanions ?? ""
      }

      GuideSection {
        Layout.fillWidth: true
        visible: !!root.article?.recitation
        label: copy.t("recitation")
        detail: root.article?.recitation ?? ""
      }

      ColumnLayout {
        Layout.fillWidth: true
        visible: !!root.article
        spacing: Style.space(5)

        Controls.AbstractButton {
          id: sources
          text: copy.t("sources")
          implicitWidth: implicitContentWidth + leftPadding + rightPadding
          implicitHeight: Math.max(Style.space(30), implicitContentHeight + topPadding + bottomPadding)
          padding: Style.space(5)
          focusPolicy: Qt.TabFocus
          Keys.onReturnPressed: clicked()
          Keys.onEnterPressed: clicked()
          onClicked: root.sourcesOpen = !root.sourcesOpen
          Accessible.role: Accessible.Button
          Accessible.name: text
          Accessible.expandable: true
          Accessible.expanded: root.sourcesOpen
          Accessible.onPressAction: clicked()

          HoverHandler {
            id: sourceHover
            cursorShape: Qt.PointingHandCursor
          }

          background: Rectangle {
            radius: Style.cornerRadius
            color: sources.down ? Style.pressedFillFor(root.ink, Commons.Color.accent)
              : sourceHover.hovered ? Style.hoverFillFor(root.ink, Commons.Color.accent) : "transparent"
            border.width: sources.visualFocus ? 1 : 0
            border.color: Style.selectedStateColor(root.ink, Commons.Color.accent)
          }

          contentItem: RowLayout {
            spacing: Style.space(3)
            PrayerGlyph {
              text: root.widget.prayerIcon(root.sourcesOpen ? "collapse" : "expand")
              color: root.muted
              Accessible.ignored: true
            }

            GuideText {
              text: sources.text
              color: root.muted
              font.pixelSize: Style.font.bodySmall
            }
          }
        }

        Repeater {
          model: root.sourcesOpen ? root.article?.references ?? [] : []

          delegate: PrayerButton {
            required property var modelData
            Layout.fillWidth: true
            text: modelData.name
            foreground: root.ink
            focusable: true
            leftAlign: true
            bordered: true
            onClicked: Qt.openUrlExternally(modelData.url)
            Accessible.role: Accessible.Link
            Accessible.name: text
            Accessible.onPressAction: clicked()
          }
        }
      }
    }
  }
}
