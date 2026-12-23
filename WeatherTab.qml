import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import "Model.js" as Model

// Cuaca dari wttr.in, lokasi sama dengan widget cuaca Omarchy
Item {
  id: root
  property bool active: false
  property var labelLocale: Qt.locale()
  property color fg: Commons.Color.popups.text
  readonly property color dim: Qt.alpha(fg, 0.55)
  property var report: null
  property double fetchedAt: 0
  property string note: ""

  onActiveChanged: if (active && !proc.running && Date.now() - fetchedAt > 15 * 60000) {
    note = "Mengambil cuaca…"
    proc.running = true
  }

  Process {
    id: proc
    command: ["bash", "-c", 'p=$(omarchy-weather-location) && [ -n "$p" ] && curl -fsS --proto =https --max-time 15 --max-filesize 1000000 "https://wttr.in/$(jq -rn --arg p "$p" \'$p|@uri\')?format=j1"']
    stdout: StdioCollector {
      onStreamFinished: {
        var parsed = Model.parseWeather(text)
        if (parsed) { root.report = parsed; root.fetchedAt = Date.now(); root.note = "" }
        else root.note = "Cuaca tidak tersedia"
      }
    }
  }

  ThemedText { anchors.centerIn: parent; visible: root.report === null; text: root.note; color: root.dim }

  Column {
    visible: root.report !== null
    anchors.centerIn: parent
    width: parent.width
    spacing: Style.space(14)

    Row {
      anchors.horizontalCenter: parent.horizontalCenter
      spacing: Style.space(20)
      ThemedText { anchors.verticalCenter: parent.verticalCenter; text: root.report ? root.report.glyph : ""; color: Commons.Color.accent; font.family: Style.font.family; font.pixelSize: Style.space(64) }
      Column {
        ThemedText { color: root.fg; text: root.report ? root.report.temp + "°C" : ""; font.pixelSize: Style.space(44); font.weight: Font.DemiBold }
        ThemedText { color: root.fg; text: root.report ? root.report.desc : "" }
        ThemedText { color: root.dim; text: root.report ? root.report.place : "" }
      }
    }
    ThemedText {
      anchors.horizontalCenter: parent.horizontalCenter
      text: root.report ? "Terasa " + root.report.feels + "°  ·  Lembap " + root.report.humidity + "%  ·  Angin " + root.report.wind + " km/j" : ""
      color: root.dim
    }
    Row {
      anchors.horizontalCenter: parent.horizontalCenter
      spacing: Style.space(8)
      Repeater {
        model: root.report ? root.report.days : []
        Rectangle {
          required property var modelData
          width: Style.space(120); height: day.implicitHeight + Style.space(16)
          radius: Style.cornerRadius
          color: Qt.alpha(root.fg, 0.06)
          Column {
            id: day
            anchors.centerIn: parent
            ThemedText { anchors.horizontalCenter: parent.horizontalCenter; color: root.dim; text: new Date(modelData.date + "T12:00").toLocaleDateString(root.labelLocale, "ddd d") }
            ThemedText { anchors.horizontalCenter: parent.horizontalCenter; color: Commons.Color.accent; text: modelData.glyph; font.family: Style.font.family; font.pixelSize: Style.space(28) }
            ThemedText { anchors.horizontalCenter: parent.horizontalCenter; color: root.fg; text: modelData.max + "° / " + modelData.min + "°" }
          }
        }
      }
    }
  }
}
