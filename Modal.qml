import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Dialog di tengah layar, bergaya sama dengan Clean My Omarchy
PanelWindow {
  id: modal
  property bool open: false
  property string icon: ""
  property string title: ""
  property string subtitle: ""
  property color fg: Commons.Color.popups.text
  property Item initialFocus: null
  default property alias content: body.data
  signal dismissed()

  visible: open
  anchors { top: true; bottom: true; left: true; right: true }
  color: "transparent"
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.namespace: "omarchy-clock-modal"
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
  onVisibleChanged: if (visible) Qt.callLater(function() { (modal.initialFocus || card).forceActiveFocus() })

  Rectangle {
    anchors.fill: parent
    color: Qt.rgba(0, 0, 0, 0.55)
    MouseArea { anchors.fill: parent; onClicked: modal.dismissed() }
  }

  BorderSurface {
    id: card
    anchors.centerIn: parent
    width: Math.min(Style.space(480), modal.width - Style.space(32))
    height: Math.min(page.implicitHeight + Style.space(40), modal.height - Style.space(32))
    radius: Style.cornerRadius
    color: Commons.Color.popups.background
    borderSpec: Border.surfaceSpec("popups", "border", Commons.Color.popups.border, 0)
    Keys.onEscapePressed: modal.dismissed()
    // Klik di kartu tidak boleh menutup modal
    MouseArea { anchors.fill: parent; onClicked: card.forceActiveFocus() }

    Flickable {
      anchors { fill: parent; margins: Style.space(20) }
      clip: true
      boundsBehavior: Flickable.StopAtBounds
      contentHeight: page.implicitHeight
      interactive: contentHeight > height

      Column {
        id: page
        width: parent.width
        spacing: Style.space(16)

        Item {
          width: parent.width
          height: Style.space(44)
          Text {
            id: glyph
            anchors.verticalCenter: parent.verticalCenter
            text: modal.icon
            color: Commons.Color.accent
            font.family: Style.font.family
            font.pixelSize: Style.space(30)
          }
          Column {
            anchors { left: glyph.right; leftMargin: Style.space(12); right: closeButton.left; verticalCenter: parent.verticalCenter }
            Text { textFormat: Text.PlainText; text: modal.title; color: modal.fg; font.family: "Gabarito"; font.bold: true; font.pixelSize: Style.font.subtitle }
            Text { textFormat: Text.PlainText; text: modal.subtitle; color: Qt.alpha(modal.fg, 0.6); font.family: "Gabarito"; font.pixelSize: Style.font.bodySmall }
          }
          Button {
            id: closeButton
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            iconText: "󰅖"
            tooltipText: "Tutup (Esc)"
            focusable: true
            foreground: modal.fg
            onClicked: modal.dismissed()
          }
        }

        Column {
          id: body
          width: parent.width
          spacing: Style.space(12)
        }
      }
    }
  }
}
