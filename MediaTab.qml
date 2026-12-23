import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model

// Tab media: pemutar + lirik dari lrclib.net. Judul dan artis hanya dikirim
// ke sana selama tab ini terbuka.
Item {
  id: root
  property var player: null
  property bool active: false
  property color fg: Commons.Color.popups.text
  readonly property color dim: Qt.alpha(fg, 0.55)

  readonly property string query: player ? Model.lyricsQuery(player.trackTitle, player.trackArtist) : ""
  readonly property real length: player && player.lengthSupported ? player.length : 0
  property string fetched: ""
  property var lines: []
  property string note: ""
  readonly property bool synced: lines.length > 0 && lines[0].t >= 0
  readonly property int current: synced && player ? Model.lyricIndex(lines, player.position) : -1

  onQueryChanged: fetchSoon.restart()
  onActiveChanged: if (active) { fetchSoon.restart(); fetchArt() }

  // Pemutar sering mengirim judul lebih dulu dari artis dan durasi
  Timer { id: fetchSoon; interval: 600; onTriggered: root.fetch() }
  Timer {
    interval: 300; repeat: true
    running: root.active && root.player !== null && root.player.isPlaying
    onTriggered: root.player.positionChanged()
  }

  // Satu permintaan saja: yang lama dihentikan dulu, onExited memulai yang baru
  function fetch() {
    if (!active || query === fetched) return
    lines = []
    if (lyrics.running) {
      fetched = ""
      note = ""
      lyrics.running = false
      return
    }
    fetched = query
    note = query ? "Mencari lirik…" : ""
    if (!query) return
    lyrics.command = ["curl", "-fsS", "--proto", "=https", "--max-time", "10", "--max-filesize", "2000000",
      "-G", "--data-urlencode", "q=" + query, "https://lrclib.net/api/search"]
    lyrics.running = true
  }
  Process {
    id: lyrics
    stdout: StdioCollector { id: lyricsOut }
    onExited: function(code) {
      if (root.query !== root.fetched) { fetchSoon.restart(); return }
      if (code !== 0) {
        root.note = "Gagal mengambil lirik"
        root.fetched = ""   // coba lagi saat tab dibuka ulang
        return
      }
      root.lines = Model.pickLyrics(lyricsOut.text, root.length)
      root.note = root.lines.length ? "" : "Lirik tidak ditemukan"
    }
  }

  readonly property string artUrl: player ? String(player.trackArtUrl) : ""
  property string artFetched: ""
  property string cover: ""
  onArtUrlChanged: fetchArt()
  function fetchArt() {
    if (!active || artUrl === artFetched) return
    cover = ""
    if (artwork.running) {
      artFetched = ""
      artwork.running = false
      return
    }
    artFetched = artUrl
    if (!artUrl) return
    artwork.command = ["timeout", "15", "bash", Qt.resolvedUrl("art.sh").toString().replace("file://", ""), artUrl]
    artwork.running = true
  }
  Process {
    id: artwork
    stdout: StdioCollector { id: artOut }
    onExited: function(code) {
      if (root.artUrl !== root.artFetched) root.fetchArt()
      else if (code === 0) root.cover = artOut.text
    }
  }

  function clock(seconds) {
    var s = Math.max(0, Math.floor(seconds))
    return Math.floor(s / 60) + ":" + (s % 60 < 10 ? "0" : "") + (s % 60)
  }

  component Label: Text {
    textFormat: Text.PlainText
    color: root.fg
    font.family: "Gabarito"
    font.weight: Font.Medium
    font.pixelSize: Style.font.body
    elide: Text.ElideRight
  }

  // Belum ada media
  Column {
    visible: root.player === null
    anchors.centerIn: parent
    spacing: Style.space(10)

    Rectangle {
      anchors.horizontalCenter: parent.horizontalCenter
      width: Style.space(140); height: width; radius: width / 2
      color: Qt.alpha(Commons.Color.accent, 0.06)
      Rectangle {
        anchors.centerIn: parent
        width: Style.space(100); height: width; radius: width / 2
        color: Qt.alpha(Commons.Color.accent, 0.12)
        Label { anchors.centerIn: parent; text: "󰎈"; color: Commons.Color.accent; font.pixelSize: Style.space(46) }
      }
    }
    Row {
      anchors.horizontalCenter: parent.horizontalCenter
      height: Style.space(28)
      spacing: Style.space(4)
      Repeater {
        model: [8, 16, 11, 24, 14, 28, 18, 26, 12, 20, 9]
        Rectangle {
          required property int modelData
          anchors.verticalCenter: parent.verticalCenter
          width: Style.space(4); height: Style.space(modelData); radius: width / 2
          color: Qt.alpha(root.fg, 0.16)
        }
      }
    }
    Label { anchors.horizontalCenter: parent.horizontalCenter; text: "Belum ada yang diputar"; font.pixelSize: Style.font.subtitle; font.weight: Font.DemiBold }
    Label { anchors.horizontalCenter: parent.horizontalCenter; text: "Putar lagu atau video, liriknya akan muncul di sini"; color: root.dim; font.pixelSize: Style.font.bodySmall }
  }

  Column {
    id: side
    visible: root.player !== null
    width: Style.space(240)
    anchors.verticalCenter: parent.verticalCenter
    spacing: Style.space(10)

    Column {
      width: parent.width
      spacing: Style.space(8)
      Rectangle {
        id: art
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.max(Style.space(80), Math.min(parent.width, root.height - Style.space(130))); height: width
        radius: Style.cornerRadius
        color: Qt.alpha(root.fg, 0.1)
        clip: true
        Label { anchors.centerIn: parent; text: "󰎈"; font.pixelSize: Style.space(32) }
        Image {
          anchors.fill: parent
          source: root.cover
          sourceSize: Qt.size(320, 320)
          fillMode: Image.PreserveAspectCrop
          asynchronous: true
        }
      }
      Column {
        width: parent.width
        spacing: Style.space(4)
        Label { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.player ? (root.player.trackTitle || root.player.identity) : ""; font.pixelSize: Style.font.subtitle; font.weight: Font.DemiBold }
        Label { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.player ? root.player.trackArtist : ""; color: root.dim }
        Row {
          anchors.horizontalCenter: parent.horizontalCenter
          PanelActionButton {
            iconText: "󰒮"; tooltipText: "Sebelumnya"; foreground: root.fg
            enabled: root.player !== null && root.player.canGoPrevious
            onClicked: root.player.previous()
          }
          PanelActionButton {
            iconText: root.player && root.player.isPlaying ? "󰏤" : "󰐊"
            tooltipText: "Putar / jeda"; foreground: root.fg
            enabled: root.player !== null && root.player.canTogglePlaying
            onClicked: root.player.togglePlaying()
          }
          PanelActionButton {
            iconText: "󰒭"; tooltipText: "Berikutnya"; foreground: root.fg
            enabled: root.player !== null && root.player.canGoNext
            onClicked: root.player.next()
          }
        }
      }
    }

    Column {
      visible: root.length > 0
      width: parent.width
      spacing: Style.space(3)
      Rectangle {
        width: parent.width; height: Style.space(5); radius: height / 2
        color: Qt.alpha(root.fg, 0.12)
        Rectangle {
          width: root.length ? parent.width * Math.min(1, root.player.position / root.length) : 0
          height: parent.height; radius: height / 2
          color: Commons.Color.accent
        }
      }
      Item {
        width: parent.width; height: elapsed.height
        Label { id: elapsed; text: root.player ? root.clock(root.player.position) : ""; color: root.dim; font.pixelSize: Style.font.caption }
        Label { anchors.right: parent.right; text: root.clock(root.length); color: root.dim; font.pixelSize: Style.font.caption }
      }
    }
  }

  Item {
    visible: root.player !== null
    anchors { left: side.right; leftMargin: Style.space(20); right: parent.right; top: parent.top; bottom: parent.bottom }
    Label { anchors.centerIn: parent; visible: root.note !== ""; text: root.note; color: root.dim }
    ListView {
      visible: root.lines.length > 0
      anchors.fill: parent
      clip: true
      spacing: Style.space(8)
      boundsBehavior: Flickable.StopAtBounds
      model: root.lines
      currentIndex: root.current
      highlightRangeMode: root.synced ? ListView.ApplyRange : ListView.NoHighlightRange
      preferredHighlightBegin: height * 0.4
      preferredHighlightEnd: height * 0.6
      highlightMoveDuration: 250
      delegate: Label {
        required property var modelData
        required property int index
        width: ListView.view.width
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        text: modelData.text || "♪"
        color: !root.synced ? root.fg : (index === root.current ? Commons.Color.accent : root.dim)
        font.pixelSize: index === root.current ? Style.font.subtitle : Style.font.body
      }
    }
  }
}
