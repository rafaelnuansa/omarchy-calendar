import QtQuick
import Quickshell
import Quickshell.Io
import "Model.js" as Model

// Catatan & pengingat, disimpan di satu file JSON. Ada satu instance per
// monitor, jadi file selalu dibaca ulang sebelum diubah.
Item {
  id: root
  property var entries: []

  FileView {
    id: file
    path: Quickshell.env("HOME") + "/.local/state/omarchy/clock-reminders.json"
    blockLoading: true
    blockWrites: true
    printErrors: false
  }

  // null = file rusak; jangan ditimpa
  function read() {
    file.reload()
    file.waitForJob()
    var list = Model.parseEntries(file.text())
    if (list) root.entries = list
    return list
  }
  function write(list) {
    file.setText(JSON.stringify(list) + "\n")
    root.entries = list
  }
  function add(date, time, text, icon) {
    var list = read()
    if (!list) return false
    var id = Date.now().toString(36) + Math.random().toString(36).slice(2, 6)
    write(list.concat([{ id: id, date: date, time: time, text: text, icon: icon, done: false }]))
    check()
    return true
  }
  function remove(id) {
    var list = read()
    if (list) write(list.filter(function(e) { return e.id !== id }))
  }

  // Kirim notifikasi yang sudah jatuh tempo, termasuk yang terlewat saat mati.
  // mkdir bersifat atomik, jadi hanya satu monitor yang mengirim.
  function check() {
    var list = read()
    if (!list) return
    var due = Model.dueEntries(list, new Date())
    if (due.length === 0) return
    due.forEach(function(e) {
      Quickshell.execDetached(["bash", "-c",
        'mkdir "${XDG_RUNTIME_DIR:-/tmp}/clock-fired-$1" 2>/dev/null && exec omarchy-notification-send -g "$3" --sticky Pengingat "$2"',
        "bash", e.id, e.time + " · " + e.text, e.icon || "󰢌"])
      e.done = true
    })
    write(list)
  }

  Component.onCompleted: check()
}
