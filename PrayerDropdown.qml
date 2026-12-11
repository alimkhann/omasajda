pragma ComponentBehavior: Bound

import QtQuick
import qs.Ui

Dropdown {
  id: root

  property bool pointerOpened: false

  onPopupOpenChanged: if (!popupOpen) pointerOpened = false

  MouseArea {
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    height: root.rowHeight
    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor

    onClicked: {
      if (root.popupOpen) {
        root.close()
      } else {
        root.pointerOpened = true
        root.open()
      }
    }
  }
}
