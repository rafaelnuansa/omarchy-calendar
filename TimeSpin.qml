import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Satu kolom time picker: klik panah, scroll, atau tombol atas/bawah
Column {
  id: root
  property int value: 0
  property int count: 24
  property string name: ""
  property color fg: Commons.Color.popups.text
  property real wheelAccumulator: 0

  function step(delta) { value = (value + delta + count) % count }
  function pad(n) { return (n < 10 ? "0" : "") + n }

  spacing: Style.space(2)

  PanelActionButton {
    anchors.horizontalCenter: parent.horizontalCenter
    iconText: "󰅃"; tooltipText: root.name + " +1"; foreground: root.fg
    onClicked: root.step(1)
  }
  Rectangle {
    width: Style.space(84); height: Style.space(64)
    radius: Style.cornerRadius
    color: Qt.alpha(root.fg, 0.07)
    border.width: 1
    border.color: activeFocus ? Commons.Color.accent : "transparent"
    activeFocusOnTab: true
    Accessible.role: Accessible.SpinBox
    Accessible.name: root.name + " " + root.value
    Keys.onUpPressed: root.step(1)
    Keys.onDownPressed: root.step(-1)
    TapHandler { onTapped: parent.forceActiveFocus() }
    WheelHandler {
      onWheel: function(event) {
        var wheel = Util.wheelSteps(root.wheelAccumulator, event.angleDelta.y)
        root.wheelAccumulator = wheel.remainder
        if (wheel.steps !== 0) root.step(wheel.steps)
      }
    }
    Text {
      anchors.centerIn: parent
      text: root.pad(root.value)
      color: root.fg
      font.family: "Gabarito"
      font.weight: Font.DemiBold
      font.pixelSize: Style.space(34)
    }
  }
  PanelActionButton {
    anchors.horizontalCenter: parent.horizontalCenter
    iconText: "󰅀"; tooltipText: root.name + " -1"; foreground: root.fg
    onClicked: root.step(-1)
  }
}
