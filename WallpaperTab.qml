import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons

// Wallpaper milik tema aktif, daftar yang sama dengan "omarchy theme bg next"
Item {
  id: root
  property bool active: false
  property color fg: Commons.Color.popups.text
  property var files: []
  property string current: ""

  onActiveChanged: if (active) lister.running = true

  // Baris pertama: wallpaper sekarang; sisanya: semua pilihan
  Process {
    id: lister
    command: ["bash", "-c", 's="$HOME/.local/state/omarchy/current"; readlink "$s/background" || echo; find -L "$HOME/.config/omarchy/backgrounds/$(cat "$s/theme.name")/" "$s/theme/backgrounds/" -maxdepth 1 -type f \\( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.webp" \\) 2>/dev/null | sort']
    stdout: StdioCollector {
      onStreamFinished: {
        var lines = text.split("\n")
        root.current = lines.shift()
        root.files = lines.filter(Boolean)
      }
    }
  }

  ThemedText { anchors.centerIn: parent; visible: root.files.length === 0; text: "Tema ini belum punya wallpaper"; color: Qt.alpha(root.fg, 0.55) }

  GridView {
    id: grid
    anchors.fill: parent
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    cellWidth: Math.floor(width / 3)
    cellHeight: Math.round(cellWidth * 0.6)
    model: root.files
    delegate: Item {
      id: cell
      required property string modelData
      width: grid.cellWidth
      height: grid.cellHeight
      activeFocusOnTab: true
      Accessible.role: Accessible.Button
      Accessible.name: modelData.split("/").pop()
      function pick() {
        root.current = modelData
        Quickshell.execDetached(["omarchy-theme-bg-set", modelData])
      }
      Keys.onReturnPressed: pick()
      Keys.onSpacePressed: pick()
      HoverHandler { cursorShape: Qt.PointingHandCursor }
      TapHandler { onTapped: cell.pick() }
      Image {
        anchors { fill: parent; margins: Style.space(4) }
        source: "file://" + cell.modelData.split("/").map(encodeURIComponent).join("/")
        sourceSize.width: 320
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        clip: true
      }
      Rectangle {
        anchors { fill: parent; margins: Style.space(2) }
        color: "transparent"
        border.width: 2
        border.color: cell.modelData === root.current || cell.activeFocus ? Commons.Color.accent : "transparent"
      }
    }
  }
}
