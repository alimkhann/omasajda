pragma ComponentBehavior: Bound

import QtQuick
import qs.Ui

Button {
  id: root

  TapHandler {
    acceptedButtons: Qt.LeftButton
    onTapped: Qt.callLater(function() {
      if (root.activeFocus) root.focus = false
    })
  }
}
