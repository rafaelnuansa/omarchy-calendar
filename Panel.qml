import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model

// Popup kalender dengan tiga mode tata letak dan halaman pengaturan.
// BarWidget.qml memegang label bar dan menyerahkan tombolnya sebagai anchor.
Panel {
  id: root
  moduleName: "rafael.clock"
  ipcTarget: "omarchy.clock"
  manageIpc: false

  property var anchorItem: null
  // Bar mengenali panel lewat widget di slot-nya, bukan panel ini
  property var hostWidget: null
  readonly property var barIdentity: hostWidget || root

  property date today: new Date()
  readonly property string todayKey: Model.keyForDate(today)
  property int viewYear: today.getFullYear()
  property int viewMonth: today.getMonth()
  property real wheelAccumulator: 0
  property string dialog: ""   // "", "settings", "note"

  // Popup ditutup dulu supaya modal tidak tertimpa, lalu dibuka lagi
  function openDialog(name) {
    if (name === "note") {
      var soon = new Date(Date.now() + 5 * 60000)
      var late = soon.getDate() !== new Date().getDate()
      noteField.text = ""
      root.noteIcon = root.noteIcons[0].glyph
      remind.checked = false
      hourSpin.value = late ? 23 : soon.getHours()
      minuteSpin.value = late ? 59 : soon.getMinutes()
      root.formError = ""
    }
    root.controller.hide()
    root.dialog = name
  }
  function closeDialog() { root.dialog = ""; root.controller.show() }
  function saveNote() {
    var time = remind.checked ? hourSpin.pad(hourSpin.value) + ":" + minuteSpin.pad(minuteSpin.value) : ""
    if (root.addEntry(time, noteField.text)) root.closeDialog()
  }
  property string tab: "calendar"
  readonly property var tabInfo: ({
    calendar: { icon: "󰃭", title: "Kalender" },
    media: { icon: "󰎈", title: "Media" },
    notes: { icon: "󰎞", title: "Catatan" },
    weather: { icon: "󰖕", title: "Cuaca" },
    wallpaper: { icon: "󰸉", title: "Wallpaper" }
  })
  readonly property var tabs: Model.normalizeTabs(setting("tabs", null))
  readonly property var visibleTabs: tabs.filter(function(t) { return t.on }).map(function(t) { return t.id })
  // Tab yang disembunyikan jatuh ke tab pertama yang tampil
  readonly property string activeTab: visibleTabs.indexOf(tab) >= 0 ? tab : visibleTabs[0]
  function setTabShown(index, on) {
    var next = tabs.map(function(t, i) { return { id: t.id, on: i === index ? on : t.on } })
    persistSettings({ tabs: Model.normalizeTabs(next) })
  }

  // ---- Catatan & pengingat
  property string selectedKey: todayKey
  property string formError: ""
  property string noteIcon: noteIcons[0].glyph
  readonly property var noteIcons: [
    { glyph: "󰎞", name: "Catatan" }, { glyph: "󰃖", name: "Kerja" }, { glyph: "󰑴", name: "Belajar" },
    { glyph: "󰭹", name: "Rapat" }, { glyph: "󰏲", name: "Telepon" }, { glyph: "󰃫", name: "Ulang tahun" },
    { glyph: "󰅶", name: "Istirahat" }, { glyph: "󰩰", name: "Makan" }, { glyph: "󰖏", name: "Olahraga" },
    { glyph: "󰄋", name: "Perjalanan" }, { glyph: "󰄐", name: "Belanja" }, { glyph: "󰆬", name: "Tagihan" },
    { glyph: "󰋠", name: "Kesehatan" }, { glyph: "󰋑", name: "Pribadi" }, { glyph: "󰓎", name: "Penting" }
  ]
  readonly property var store: hostWidget ? hostWidget.reminders : null
  readonly property var entries: store ? store.entries : []
  readonly property var markedDays: entries.reduce(function(map, e) { map[e.date] = true; return map }, {})
  readonly property var dayEntries: entries
    .filter(function(e) { return e.date === root.selectedKey })
    .sort(function(a, b) { return a.time.localeCompare(b.time) })

  function addEntry(timeText, noteText) {
    var time = Model.normalizeTime(timeText)
    var text = noteText.trim()
    if (time === null) root.formError = "Jam harus HH:mm, contoh 14:30"
    else if (!text) root.formError = "Isi catatannya dulu"
    else if (time && Model.dueEntries([{ date: root.selectedKey, time: time }], new Date()).length) root.formError = "Waktu itu sudah lewat"
    else if (!store || !store.add(root.selectedKey, time, text, root.noteIcon)) root.formError = "Gagal menyimpan: file pengingat rusak"
    else { root.formError = ""; return true }
    return false
  }

  // ---- Media
  readonly property var players: Mpris.players ? Mpris.players.values : []
  readonly property var player: players.find(function(p) { return p.isPlaying })
    || players.find(function(p) { return !!p.trackTitle }) || null

  // ---- Notifikasi: dibaca dari file milik layanan notifikasi
  readonly property var notices: {
    var all = parseList(liveFile.text()).reverse().concat(parseList(historyFile.text()))
    var seen = {}
    return all.filter(function(n) { if (seen[n.key]) return false; return seen[n.key] = true }).slice(0, 5)
  }
  function parseList(text) { return Model.parseEntries(text) || [] }
  readonly property string noticeDir: Quickshell.env("HOME") + "/.local/state/omarchy/notifications/"
  FileView { id: liveFile; path: root.noticeDir + "live.json"; watchChanges: true; printErrors: false; onFileChanged: reload() }
  FileView { id: historyFile; path: root.noticeDir + "history.json"; watchChanges: true; printErrors: false; onFileChanged: reload() }

  readonly property string layoutMode: {
    var value = String(setting("layout", "full"))
    return ["full", "compact", "wide"].indexOf(value) >= 0 ? value : "full"
  }
  readonly property bool compact: layoutMode === "compact"
  readonly property bool wide: layoutMode === "wide"

  readonly property var labelLocale: Qt.locale(Commons.I18n.formatLocale)
  readonly property int weekStart: Model.normalizedWeekStart(setting("weekStartDay", null), labelLocale.firstDayOfWeek)
  readonly property var weekdays: Model.weekdayOrder(weekStart)
  readonly property var weeks: Model.monthGrid(viewYear, viewMonth, weekStart, todayKey)
  readonly property var parts: Model.formatParts(setting("format", "dddd HH:mm"))

  readonly property color fg: Commons.Color.popups.text
  readonly property color dim: Qt.alpha(fg, 0.55)
  readonly property color accent: Commons.Color.accent
  readonly property string textFont: "Gabarito"

  readonly property int cellWidth: Style.space(compact ? 34 : 42)
  readonly property int cellHeight: Style.space(compact ? 30 : 36)
  readonly property int weekColumnWidth: compact ? 0 : Style.space(30)
  readonly property int gridWidth: weekColumnWidth + cellWidth * 7
  readonly property int heroWidth: Style.space(170)
  readonly property int calendarWidth: wide ? heroWidth + Style.space(20) + gridWidth : Math.max(gridWidth, Style.space(280))
  readonly property int noticeWidth: Style.space(260)
  readonly property int panelWidth: calendarWidth + Style.space(20) + noticeWidth + Style.space(36)

  function open() {
    root.dialog = ""
    refresh()
    root.selectedKey = root.todayKey
    root.tab = root.visibleTabs[0]
    root.formError = ""
    liveFile.reload()
    historyFile.reload()
    if (root.store) root.store.read()
    root.controller.show()
  }
  function close() { root.dialog = ""; root.controller.hide() }
  function toggle() { root.opened ? root.close() : root.open() }
  function switchPanel(direction) {
    if (root.bar && typeof root.bar.switchPanelFrom === "function")
      return root.bar.switchPanelFrom(root.barIdentity, direction)
    return false
  }
  function refresh() { root.today = new Date(); root.goToToday() }
  function resync() { clock.resync() }
  function goToToday() {
    root.viewYear = today.getFullYear()
    root.viewMonth = today.getMonth()
  }
  function moveMonth(delta) {
    var next = Model.stepMonth(viewYear, viewMonth, delta)
    root.viewYear = next.year
    root.viewMonth = next.month
  }

  // Diterapkan lokal dulu; hostWidget ikut diperbarui agar tidak menimpa balik
  function persistSettings(values) {
    var entry = { id: root.moduleName }
    for (var existing in root.settings) if (existing !== "id") entry[existing] = root.settings[existing]
    for (var key in values) entry[key] = values[key]
    root.settings = entry
    if (root.hostWidget && "settings" in root.hostWidget) root.hostWidget.settings = entry
    if (root.bar && root.bar.shell && typeof root.bar.shell.updateEntryInline === "function")
      root.bar.shell.updateEntryInline(root.moduleName, entry)
  }
  function setFormat(part, value) {
    var next = { day: parts.day, date: parts.date, time: parts.time }
    next[part] = value
    persistSettings({ format: Model.buildFormat(next.day, next.date, next.time) })
  }
  function toggleWeekStart() {
    persistSettings({ weekStartDay: Model.weekStartSettingName(Model.toggledWeekStart(root.weekStart)) })
  }

  function sample(format) { return root.today.toLocaleDateString(root.labelLocale, format) }

  WallClock {
    id: clock
    onDateChanged: {
      if (Model.keyForDate(clock.date) === String(root.todayKey)) return
      var follow = root.viewYear === root.today.getFullYear() && root.viewMonth === root.today.getMonth()
      root.today = clock.date
      if (follow) root.goToToday()
    }
  }

  component Label: Text {
    textFormat: Text.PlainText
    color: root.fg
    font.family: root.textFont
    font.weight: Font.Medium
    font.pixelSize: Style.font.body
  }

  component MockBar: Rectangle { height: Style.space(5); radius: 2; color: Qt.alpha(root.fg, 0.3) }

  // Miniatur popup untuk satu tata letak
  component LayoutMock: Rectangle {
    id: mock
    property string mode
    property string title
    readonly property bool selected: root.layoutMode === mode
    height: Style.space(150)
    radius: Style.cornerRadius
    color: Qt.alpha(root.accent, selected ? 0.14 : (hover.hovered ? 0.07 : 0))
    border.width: 1
    border.color: selected || activeFocus ? root.accent : Qt.alpha(root.fg, 0.2)
    activeFocusOnTab: true
    Accessible.role: Accessible.RadioButton
    Accessible.name: title
    Accessible.checked: selected
    function pick() { root.persistSettings({ layout: mode }) }
    Keys.onSpacePressed: pick()
    Keys.onReturnPressed: pick()
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: mock.pick() }

    Column {
      anchors { left: parent.left; right: parent.right; top: parent.top; margins: Style.space(8) }
      spacing: Style.space(5)
      MockBar { width: parent.width * 0.5 }
      Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: Style.space(4)
        Rectangle {
          visible: mock.mode === "wide"
          width: Style.space(22); height: dots.height
          radius: 2
          color: Qt.alpha(root.accent, 0.5)
        }
        Grid {
          id: dots
          columns: mock.mode === "compact" ? 7 : 8
          spacing: Style.space(2)
          Repeater {
            model: dots.columns * 5
            Rectangle {
              required property int index
              width: Style.space(mock.mode === "wide" ? 4 : 6); height: width; radius: width / 2
              color: index === 17 ? root.accent : Qt.alpha(root.fg, dots.columns === 8 && index % 8 === 0 ? 0.15 : 0.45)
            }
          }
        }
      }
      MockBar { visible: mock.mode === "full"; width: parent.width; color: Qt.alpha(root.accent, 0.6) }
      // Catatan, media, notifikasi
      MockBar { width: parent.width * 0.8 }
      Rectangle { width: parent.width; height: Style.space(14); radius: 2; color: Qt.alpha(root.fg, 0.15) }
      MockBar { width: parent.width }
    }

    Label {
      anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter; bottomMargin: Style.space(5) }
      text: mock.title
      font.pixelSize: Style.font.caption
      color: mock.selected ? root.accent : root.dim
    }
  }

  component Choice: Dropdown {
    width: parent ? parent.width : 0
    foreground: root.fg
    fontFamily: root.textFont
  }

  KeyboardPanel {
    id: panel
    anchorItem: root.anchorItem
    owner: root.barIdentity
    bar: root.bar
    open: root.opened
    centerOnBar: false
    focusTarget: panel.loadedContent
    contentWidth: panel.fittedContentWidth(root.panelWidth)
    contentHeight: panel.fittedContentHeight(panel.loadedContentHeight)

    content: PanelKeyCatcher {
      id: catcher
      implicitHeight: page.implicitHeight
      anchors.fill: parent
      onMoveRequested: function(dx, dy) { root.moveMonth(dx !== 0 ? dx : dy * 12) }
      onActivateRequested: root.goToToday()
      onCloseRequested: root.close()
      onTabRequested: function(direction) { root.switchPanel(direction) }

      Flickable {
        anchors.fill: parent
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        contentHeight: page.implicitHeight
        interactive: contentHeight > height

        Column {
          id: page
          width: parent.width
          spacing: Style.space(12)

          // Tab + tombol pengaturan
          Item {
            width: parent.width
            height: Style.space(38)
            Rectangle {
              anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
              height: 1
              color: Qt.alpha(root.fg, 0.12)
            }
            Row {
              anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
              spacing: Style.space(4)
              Repeater {
                model: root.visibleTabs
                Item {
                  id: tabItem
                  required property string modelData
                  readonly property bool current: root.activeTab === modelData
                  width: tabLabel.implicitWidth + Style.space(22)
                  height: parent.height
                  activeFocusOnTab: true
                  Accessible.role: Accessible.PageTab
                  Accessible.name: root.tabInfo[modelData].title
                  Accessible.selected: current
                  Keys.onReturnPressed: root.tab = modelData
                  Keys.onSpacePressed: root.tab = modelData
                  HoverHandler { id: tabHover; cursorShape: Qt.PointingHandCursor }
                  TapHandler { onTapped: root.tab = tabItem.modelData }
                  Label {
                    id: tabLabel
                    anchors.centerIn: parent
                    text: root.tabInfo[tabItem.modelData].icon + "  " + root.tabInfo[tabItem.modelData].title
                    color: tabItem.current ? root.accent : (tabHover.hovered || tabItem.activeFocus ? root.fg : root.dim)
                  }
                  Rectangle {
                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                    height: Style.space(2)
                    color: tabItem.current || tabItem.activeFocus ? root.accent : "transparent"
                  }
                }
              }
            }
            PanelActionButton {
              anchors { right: parent.right; verticalCenter: parent.verticalCenter }
              iconText: "󰒓"
              tooltipText: "Pengaturan"
              foreground: root.fg
              onClicked: root.openDialog("settings")
            }
          }

          // Kiri: kalender dan catatan. Kanan: notifikasi
          Item {
          width: parent.width
          height: calendarRow.implicitHeight
          MediaTab {
            anchors.fill: parent
            visible: root.activeTab === "media"
            player: root.player
            active: visible && root.opened
            fg: root.fg
          }
          NotesTab {
            anchors.fill: parent
            visible: root.activeTab === "notes"
            entries: root.entries
            todayKey: root.todayKey
            labelLocale: root.labelLocale
            fg: root.fg
            onAddRequested: { root.selectedKey = root.todayKey; root.openDialog("note") }
            onRemoved: function(id) { root.store.remove(id) }
            onPicked: function(date) {
              root.selectedKey = date
              root.viewYear = Number(date.slice(0, 4))
              root.viewMonth = Number(date.slice(5, 7)) - 1
              if (root.visibleTabs.indexOf("calendar") >= 0) root.tab = "calendar"
            }
          }
          WeatherTab {
            anchors.fill: parent
            visible: root.activeTab === "weather"
            active: visible && root.opened
            labelLocale: root.labelLocale
            fg: root.fg
          }
          WallpaperTab {
            anchors.fill: parent
            visible: root.activeTab === "wallpaper"
            active: visible && root.opened
            fg: root.fg
          }
          Row {
            id: calendarRow
            // opacity, bukan visible, supaya tingginya tetap terukur
            opacity: root.activeTab === "calendar" ? 1 : 0
            enabled: root.activeTab === "calendar"
            width: parent.width
            spacing: Style.space(20)
            Column {
              width: parent.width - root.noticeWidth - parent.spacing
              spacing: Style.space(12)
              Item {
                width: parent.width
                height: Style.space(32)

                Label {
                  anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                  text: new Date(root.viewYear, root.viewMonth, 1, 12).toLocaleDateString(root.labelLocale, "MMMM yyyy")
                  font.pixelSize: Style.font.subtitle
                  font.weight: Font.DemiBold
                  font.capitalization: Font.Capitalize
                }

                Row {
                  anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                  spacing: Style.space(2)
                  PanelActionButton {
                    iconText: Commons.I18n.rightToLeft ? "󰅂" : "󰅁"
                    tooltipText: "Bulan sebelumnya"
                    foreground: root.fg
                    onClicked: root.moveMonth(-1)
                  }
                  PanelActionButton {
                    iconText: "󰃭"
                    tooltipText: "Hari ini"
                    foreground: root.fg
                    onClicked: root.goToToday()
                  }
                  PanelActionButton {
                    iconText: Commons.I18n.rightToLeft ? "󰅁" : "󰅂"
                    tooltipText: "Bulan berikutnya"
                    foreground: root.fg
                    onClicked: root.moveMonth(1)
                  }
                }
              }

              // Kalender
              Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Style.space(20)

                // Kartu hari ini: di samping pada mode lebar
                Loader {
                  active: root.wide
                  visible: active
                  sourceComponent: Rectangle {
                    width: root.heroWidth
                    height: grid.height
                    radius: Style.cornerRadius
                    color: Qt.alpha(root.accent, 0.12)
                    Column {
                      anchors.centerIn: parent
                      Label { anchors.horizontalCenter: parent.horizontalCenter; text: root.sample("dddd"); color: root.accent; font.pixelSize: Style.font.subtitle }
                      Label { anchors.horizontalCenter: parent.horizontalCenter; text: root.sample("d"); font.pixelSize: Style.space(76); font.weight: Font.DemiBold }
                      Label { anchors.horizontalCenter: parent.horizontalCenter; text: root.sample("MMMM yyyy"); color: root.dim }
                    }
                  }
                }

                Column {
                  id: grid
                  spacing: Style.space(2)

                  WheelHandler {
                    onWheel: function(event) {
                      var wheel = Util.wheelSteps(root.wheelAccumulator, event.angleDelta.y)
                      root.wheelAccumulator = wheel.remainder
                      if (wheel.steps !== 0) root.moveMonth(-wheel.steps)
                    }
                  }

                  Row {
                    Item { width: root.weekColumnWidth; height: 1 }
                    Repeater {
                      model: root.weekdays
                      Label {
                        required property var modelData
                        width: root.cellWidth
                        height: Style.space(22)
                        horizontalAlignment: Text.AlignHCenter
                        text: root.labelLocale.dayName(modelData, Locale.ShortFormat)
                        color: root.dim
                        font.pixelSize: Style.font.caption
                      }
                    }
                  }

                  Repeater {
                    model: root.weeks
                    Row {
                      id: weekRow
                      required property var modelData
                      Label {
                        visible: !root.compact
                        width: root.weekColumnWidth
                        height: root.cellHeight
                        verticalAlignment: Text.AlignVCenter
                        text: Commons.I18n.formatNumber(weekRow.modelData.week)
                        color: Qt.alpha(root.fg, 0.3)
                        font.pixelSize: Style.font.caption
                      }
                      Repeater {
                        model: weekRow.modelData.days
                        Item {
                          id: cell
                          required property var modelData
                          width: root.cellWidth
                          height: root.cellHeight
                          Rectangle {
                            anchors.centerIn: parent
                            width: Math.min(parent.width, parent.height) - Style.space(2)
                            height: width
                            radius: Style.cornerRadius > 0 ? width / 2 : 0
                            color: cell.modelData.today ? root.accent : "transparent"
                            border.width: cell.modelData.key === root.selectedKey ? 1 : 0
                            border.color: root.accent
                          }
                          Rectangle {
                            visible: root.markedDays[cell.modelData.key] === true
                            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
                            width: Style.space(4); height: width; radius: width / 2
                            color: root.fg
                          }
                          TapHandler { onTapped: { root.selectedKey = cell.modelData.key; root.formError = "" } }
                          HoverHandler { cursorShape: Qt.PointingHandCursor }
                          Label {
                            anchors.centerIn: parent
                            text: Commons.I18n.formatNumber(cell.modelData.day)
                            color: cell.modelData.today
                              ? Commons.Color.popups.background
                              : Qt.alpha(root.fg, !cell.modelData.inMonth ? 0.25 : (cell.modelData.weekend ? 0.6 : 1))
                            font.weight: cell.modelData.today ? Font.Bold : Font.Medium
                          }
                        }
                      }
                    }
                  }
                }
              }

              // Progres tahun, hanya di mode lengkap
              Column {
                visible: root.layoutMode === "full"
                width: parent.width
                spacing: Style.space(6)
                Label {
                  text: "Tahun " + root.today.getFullYear() + " sudah berjalan " + Model.yearProgressPercent(root.today.getFullYear(), root.today.getMonth(), root.today.getDate()) + "%"
                  color: root.dim
                  font.pixelSize: Style.font.bodySmall
                }
                Rectangle {
                  width: parent.width
                  height: Style.space(5)
                  radius: height / 2
                  color: Qt.alpha(root.fg, 0.1)
                  Rectangle {
                    width: parent.width * Model.yearProgress(root.today.getFullYear(), root.today.getMonth(), root.today.getDate())
                    height: parent.height
                    radius: height / 2
                    color: root.accent
                  }
                }
              }

              // Catatan & pengingat pada tanggal terpilih
              Column {
                width: parent.width
                spacing: Style.space(6)

                PanelSeparator { width: parent.width; foreground: root.fg }
                Label {
                  text: "Catatan · " + new Date(root.selectedKey + "T12:00").toLocaleDateString(root.labelLocale, "dddd, d MMMM")
                  color: root.dim
                  font.pixelSize: Style.font.bodySmall
                }
                Repeater {
                  model: root.dayEntries
                  Item {
                    required property var modelData
                    width: parent.width
                    height: Math.max(entryText.implicitHeight, removeButton.height)
                    Label {
                      id: entryText
                      anchors { left: parent.left; right: removeButton.left; verticalCenter: parent.verticalCenter }
                      text: (modelData.icon || "󰎞") + "  " + (modelData.time ? "󰂚 " + modelData.time + "  " : "") + modelData.text
                      color: modelData.done ? root.dim : root.fg
                      wrapMode: Text.Wrap
                    }
                    PanelActionButton {
                      id: removeButton
                      anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                      iconText: "󰅖"
                      tooltipText: "Hapus"
                      foreground: root.fg
                      onClicked: root.store.remove(modelData.id)
                    }
                  }
                }
                Button {
                  text: "󰐕  Tambah catatan"
                  bordered: true
                  focusable: true
                  foreground: root.fg
                  fontFamily: root.textFont
                  onClicked: root.openDialog("note")
                }
              }
            }
              // Notifikasi terbaru
              Column {
                width: root.noticeWidth
                spacing: Style.space(8)

                Label { text: "Notifikasi"; color: root.dim; font.pixelSize: Style.font.bodySmall }
                Label { visible: root.notices.length === 0; text: "Belum ada notifikasi"; color: root.dim }
                Repeater {
                  model: root.notices
                  Column {
                    required property var modelData
                    width: parent.width
                    Label {
                      width: parent.width
                      elide: Text.ElideRight
                      text: Qt.formatTime(new Date(modelData.ts * 1000), "HH:mm") + "  " + modelData.summary
                    }
                    Label {
                      visible: text !== ""
                      width: parent.width
                      elide: Text.ElideRight
                      maximumLineCount: 2
                      wrapMode: Text.Wrap
                      text: modelData.body || ""
                      color: root.dim
                      font.pixelSize: Style.font.bodySmall
                    }
                  }
                }
              }
          }
          }
        }
      }
    }
  }

  Modal {
    open: root.dialog === "settings"
    icon: "󰒓"
    title: "Pengaturan Kalender"
    subtitle: "Tata letak, format jam, dan awal minggu"
    fg: root.fg
    onDismissed: root.closeDialog()

    // Pengaturan
    Column {
      width: parent.width
      spacing: Style.space(10)

    Label { text: "Tab (urutkan dan tampilkan)"; color: root.dim; font.pixelSize: Style.font.bodySmall }
    Column {
      width: parent.width
      spacing: Style.space(4)
      Repeater {
        model: root.tabs
        Rectangle {
          id: tabRow
          required property var modelData
          required property int index
          width: parent.width
          height: Style.space(40)
          radius: Style.cornerRadius
          color: Qt.alpha(root.fg, 0.05)
          Label {
            anchors { left: parent.left; leftMargin: Style.space(10); verticalCenter: parent.verticalCenter }
            text: root.tabInfo[tabRow.modelData.id].icon + "  " + root.tabInfo[tabRow.modelData.id].title
            color: tabRow.modelData.on ? root.fg : root.dim
          }
          Row {
            anchors { right: parent.right; rightMargin: Style.space(6); verticalCenter: parent.verticalCenter }
            spacing: Style.space(4)
            Button {
              iconText: "󰅃"; tooltipText: "Naikkan"; focusable: true; foreground: root.fg
              enabled: tabRow.index > 0; opacity: enabled ? 1 : 0.3
              onClicked: root.persistSettings({ tabs: Model.moveTab(root.tabs, tabRow.index, -1) })
            }
            Button {
              iconText: "󰅀"; tooltipText: "Turunkan"; focusable: true; foreground: root.fg
              enabled: tabRow.index < root.tabs.length - 1; opacity: enabled ? 1 : 0.3
              onClicked: root.persistSettings({ tabs: Model.moveTab(root.tabs, tabRow.index, 1) })
            }
            ToggleSwitch {
              anchors.verticalCenter: parent.verticalCenter
              checked: tabRow.modelData.on
              foreground: root.fg
              activeFocusOnTab: true
              Accessible.name: "Tampilkan " + root.tabInfo[tabRow.modelData.id].title
              Keys.onSpacePressed: root.setTabShown(tabRow.index, !checked)
              onToggled: root.setTabShown(tabRow.index, !checked)
            }
          }
        }
      }
    }
      Label { text: "Tata letak popup"; color: root.dim; font.pixelSize: Style.font.bodySmall }
      Row {
        width: parent.width
        spacing: Style.space(6)
        Repeater {
          model: [{ mode: "full", title: "Lengkap" }, { mode: "compact", title: "Ringkas" }, { mode: "wide", title: "Berdampingan" }]
          LayoutMock {
            required property var modelData
            width: (parent.width - Style.space(12)) / 3
            mode: modelData.mode
            title: modelData.title
          }
        }
      }
      Choice {
        label: "Hari di bar"
        value: root.parts.day
        options: [{ value: "dddd", label: root.sample("dddd") }, { value: "ddd", label: root.sample("ddd") }, { value: "", label: "Sembunyikan" }]
        onChanged: function(value) { root.setFormat("day", value) }
      }
      Choice {
        label: "Tanggal di bar"
        value: root.parts.date
        options: [{ value: "", label: "Sembunyikan" }, { value: "d MMM", label: root.sample("d MMM") }, { value: "d MMMM", label: root.sample("d MMMM") }]
        onChanged: function(value) { root.setFormat("date", value) }
      }
      Choice {
        label: "Jam di bar"
        value: root.parts.time
        options: [{ value: "HH:mm", label: "24 jam" }, { value: "HH:mm:ss", label: "24 jam + detik" }, { value: "h:mm AP", label: "12 jam" }, { value: "h:mm:ss AP", label: "12 jam + detik" }]
        onChanged: function(value) { root.setFormat("time", value) }
      }
      Choice {
        label: "Awal minggu"
        value: root.weekStart === 0 ? "0" : "1"
        options: [{ value: "1", label: root.labelLocale.dayName(1, Locale.LongFormat) }, { value: "0", label: root.labelLocale.dayName(0, Locale.LongFormat) }]
        onChanged: function(value) { if (Number(value) !== root.weekStart) root.toggleWeekStart() }
      }
    }
  }

  Modal {
    open: root.dialog === "note"
    icon: "󰎞"
    title: "Tambah Catatan"
    subtitle: new Date(root.selectedKey + "T12:00").toLocaleDateString(root.labelLocale, "dddd, d MMMM yyyy")
    fg: root.fg
    initialFocus: noteField
    onDismissed: root.closeDialog()

    TextField {
      id: noteField
      width: parent.width
      foreground: root.fg
      placeholderText: "Tulis catatan / pengingat…"
      Accessible.name: "Isi catatan"
      onAccepted: root.saveNote()
      Keys.onEscapePressed: root.closeDialog()
    }
    Label { text: "Ikon"; color: root.dim; font.pixelSize: Style.font.bodySmall }
    Grid {
      id: iconGrid
      width: parent.width
      columns: 5
      spacing: Style.space(6)
      Repeater {
        model: root.noteIcons
        Rectangle {
          id: choice
          required property var modelData
          readonly property bool picked: root.noteIcon === modelData.glyph
          width: (iconGrid.width - iconGrid.spacing * 4) / 5
          height: Style.space(52)
          radius: Style.cornerRadius
          color: picked ? Qt.alpha(root.accent, 0.18) : Qt.alpha(root.fg, choiceHover.hovered ? 0.1 : 0.05)
          border.width: 1
          border.color: picked || activeFocus ? root.accent : "transparent"
          activeFocusOnTab: true
          Accessible.role: Accessible.RadioButton
          Accessible.name: modelData.name
          Accessible.checked: picked
          function pick() { root.noteIcon = modelData.glyph }
          Keys.onSpacePressed: pick()
          Keys.onReturnPressed: pick()
          HoverHandler { id: choiceHover; cursorShape: Qt.PointingHandCursor }
          TapHandler { onTapped: choice.pick() }
          Column {
            anchors.centerIn: parent
            spacing: Style.space(2)
            Label {
              anchors.horizontalCenter: parent.horizontalCenter
              text: choice.modelData.glyph
              color: choice.picked ? root.accent : root.fg
              font.family: Style.font.family
              font.pixelSize: Style.space(20)
            }
            Label {
              anchors.horizontalCenter: parent.horizontalCenter
              text: choice.modelData.name
              color: root.dim
              font.pixelSize: Style.font.caption
            }
          }
        }
      }
    }
    Item {
      width: parent.width
      height: remind.height
      Label { anchors.verticalCenter: parent.verticalCenter; text: "󰂚  Ingatkan saya" }
      ToggleSwitch {
        id: remind
        anchors.right: parent.right
        foreground: root.fg
        activeFocusOnTab: true
        Keys.onSpacePressed: checked = !checked
        onToggled: checked = !checked
      }
    }
    Row {
      visible: remind.checked
      anchors.horizontalCenter: parent.horizontalCenter
      spacing: Style.space(8)
      TimeSpin { id: hourSpin; name: "Jam"; count: 24; fg: root.fg }
      Label { anchors.verticalCenter: parent.verticalCenter; text: ":"; font.pixelSize: Style.space(32) }
      TimeSpin { id: minuteSpin; name: "Menit"; count: 60; fg: root.fg }
    }
    Label { visible: root.formError !== ""; text: root.formError; color: root.accent }
    Row {
      anchors.right: parent.right
      spacing: Style.space(8)
      Button { text: "Batal"; bordered: true; focusable: true; foreground: root.fg; fontFamily: root.textFont; onClicked: root.closeDialog() }
      Button { text: "󰆓  Simpan"; bordered: true; selected: true; focusable: true; foreground: root.fg; fontFamily: root.textFont; onClicked: root.saveNote() }
    }
  }
}
