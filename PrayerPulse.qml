pragma ComponentBehavior: Bound

import QtQuick
import qs.Commons

Rectangle {
  id: root

  property bool emphasized: false
  visible: opacity > 0
  opacity: 0

  function play() {
    if (Style.duration(1) > 0) flash.restart()
  }

  SequentialAnimation {
    id: flash
    NumberAnimation {
      target: root
      property: "opacity"
      to: root.emphasized ? 0.30 : 0.23
      duration: Style.duration(root.emphasized ? 100 : 65)
      easing.type: Easing.OutQuad
    }
    NumberAnimation {
      target: root
      property: "opacity"
      to: 0
      duration: Style.duration(root.emphasized ? 650 : 210)
      easing.type: Easing.OutCubic
    }
  }
}
