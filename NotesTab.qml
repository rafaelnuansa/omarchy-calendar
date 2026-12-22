import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Semua catatan & pengingat: yang akan datang di atas, yang lewat di bawah
Item {
  id: root
  property var entries: []
  property string todayKey: ""
  property var labelLocale: Qt.locale()
  property color fg: Commons.Color.popups.text
  signal picked(string date)
  signal removed(string id)
  signal addRequested()

  readonly property var sorted: {
    var key = function(e) { return e.date + " " + e.time }
    var later = entries.filter(function(e) { return e.date >= root.todayKey })
      .sort(function(a, b) { return key(a).localeCompare(key(b)) })
    var past = entries.filter(function(e) { return e.date < root.todayKey })
      .sort(function(a, b) { return key(b).localeCompare(key(a)) })
    return later.concat(past)
  }

  Button {
    id: add
    anchors { top: parent.top; right: parent.right }
    text: "󰐕  Tambah catatan"
    bordered: true
    focusable: true
    foreground: root.fg
    fontFamily: "Gabarito"
    onClicked: root.addRequested()
  }
  ThemedText { anchors.centerIn: parent; visible: root.sorted.length === 0; text: "Belum ada catatan"; color: Qt.alpha(root.fg, 0.55) }

  ListView {
    anchors { top: add.bottom; topMargin: Style.space(8); left: parent.left; right: parent.right; bottom: parent.bottom }
    clip: true
    spacing: Style.space(4)
    boundsBehavior: Flickable.StopAtBounds
    model: root.sorted
    delegate: Rectangle {
      id: row
      required property var modelData
      width: ListView.view.width
      height: texts.implicitHeight + Style.space(12)
      radius: Style.cornerRadius
      color: Qt.alpha(root.fg, hover.hovered ? 0.1 : 0.05)
      opacity: modelData.date < root.todayKey || modelData.done ? 0.55 : 1
      HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
      TapHandler { onTapped: root.picked(row.modelData.date) }
      Column {
        id: texts
        anchors { left: parent.left; right: remove.left; leftMargin: Style.space(10); verticalCenter: parent.verticalCenter }
        ThemedText { width: parent.width; color: root.fg; text: (row.modelData.icon || "󰎞") + "  " + row.modelData.text }
        ThemedText {
          text: new Date(row.modelData.date + "T12:00").toLocaleDateString(root.labelLocale, "dddd, d MMMM yyyy") + (row.modelData.time ? " · " + row.modelData.time : "")
          color: Qt.alpha(root.fg, 0.55)
          font.pixelSize: Style.font.bodySmall
        }
      }
      PanelActionButton {
        id: remove
        anchors { right: parent.right; rightMargin: Style.space(6); verticalCenter: parent.verticalCenter }
        iconText: "󰅖"; tooltipText: "Hapus"; foreground: root.fg
        onClicked: root.removed(row.modelData.id)
      }
    }
  }
}
