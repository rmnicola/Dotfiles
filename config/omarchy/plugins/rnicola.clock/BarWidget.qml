import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Ui
import "../tmn73.calendar" as Calendar
import "../tmn73.calendar/Model.js" as Model
import "../tmn73.calendar/QuickAddParser.js" as QuickAddParser

// The clock of this vertical bar, on top of the tmn73.calendar plugin
// (https://github.com/tmn73/omarchy-calendar): the panel, the events, the
// clicks and the reminders are all its own, and only the vertical label is
// drawn here. That plugin has to be in the plugins folder, not enabled, so it
// keeps updating with `omarchy plugin update tmn73.calendar`.
Calendar.BarWidget {
  id: root
  moduleName: "rnicola.clock"

  // The plugin's own small vertical label is the only Column in its button.
  // If an update of the plugin ever shows two clocks here, it moved.
  function hidePluginLabel() {
    for (var i = 0; i < children.length; i++) {
      var inner = children[i] === stack ? [] : children[i].children
      for (var j = 0; j < inner.length; j++)
        if (inner[j] instanceof Column) inner[j].opacity = 0
    }
  }
  Component.onCompleted: {
    hidePluginLabel()
    addressNewEvents()
  }

  // Without write access the panel's "Novo…" opens a filled-in event in Google
  // Calendar, in whichever account the browser signed into first. This points
  // the link at the account that `rn-agenda-contas --padrao` chose. The
  // plugin's script is one object shared by every bar, so it is wrapped once
  // and later clocks only refresh the account.
  function addressNewEvents() {
    var plain = QuickAddParser.googleTemplateUrl
    if (plain.addressed) return
    var addressed = function(parsed) {
      var event = { googleAccount: addressed.account }
      return Model.withGoogleAccount(plain(parsed), event, /^([^?#]*)(?:\?([^#]*))?(#.*)?$/)
    }
    addressed.addressed = true
    addressed.account = ""
    QuickAddParser.googleTemplateUrl = addressed
  }

  FileView {
    path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/omarchy/calendar-default-account"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: {
      root.addressNewEvents()
      QuickAddParser.googleTemplateUrl.account = text().trim()
    }
  }

  // The faces a right click walks through. The one showing is kept in
  // shell.json as "face".
  readonly property var faces: ["time", "seconds", "dots", "weekday", "leaf"]
  readonly property string face: faces.indexOf(setting("face", "dots")) >= 0 ? setting("face", "dots") : "dots"

  function nextFace() {
    var entry = { id: root.moduleName }
    for (var key in root.settings) if (key !== "id") entry[key] = root.settings[key]
    entry.face = faces[(faces.indexOf(face) + 1) % faces.length]
    // Applied here first, so the click shows at once.
    root.settings = entry
    if (root.bar && root.bar.shell && typeof root.bar.shell.updateEntryInline === "function")
      root.bar.shell.updateEntryInline(root.moduleName, entry)
  }

  // Only the face with seconds pays for a tick a second.
  SystemClock {
    id: ticker
    enabled: root.face === "seconds"
    precision: SystemClock.Seconds
  }
  readonly property date now: face === "seconds" ? ticker.date : displayDate
  readonly property var names: Qt.locale("pt_BR")
  readonly property string weekday: names.toString(now, "ddd").slice(0, 3).toUpperCase()
  readonly property string month: names.toString(now, "MMM").slice(0, 3).toUpperCase()

  // The bar's open-panel mark would run through the digits.
  readonly property bool hidesPanelIndicator: true

  readonly property bool eventNear: barState.phase !== "idle"

  // The design is 18 units wide, in the middle of a bar of 26.
  readonly property real unit: barSize / 26
  // One pixel of the screen, so the week marks keep sharp edges.
  readonly property real pixel: 1 / windowScale
  function snap(x) { return Math.floor(x / pixel + 0.01) * pixel }
  readonly property real span: Math.round(18 * unit / pixel) * pixel
  readonly property color ink: bar ? bar.barForeground : Color.foreground
  readonly property string family: "Adwaita Sans"

  implicitHeight: vertical ? stack.implicitHeight + Style.space(12) : barSize

  // The panel saves its settings under its module name, which has to be the
  // id this widget has in shell.json.
  function namePanel() {
    var target = panel()
    if (target) target.moduleName = root.moduleName
  }
  onOpenedChanged: if (opened) namePanel()

  // Omarchy's own calls to the stock clock.
  ShellIpc {
    target: "omarchy.clock"

    function refresh(): void { root.broadcast("refresh") }
    function resync(): void { root.broadcast("refresh") }
    function cycleFormat(): void { root.nextFace() }
    function toggleWeekStart(): void { root.namePanel(); root.toggleWeekStart() }
    function open(): void { root.open() }
    function close(): void { root.close() }
    function show(): void { root.open() }
    function hide(): void { root.close() }
    function toggle(): void { root.togglePanel() }
  }

  component Line: JustifiedLine {
    span: root.span
    family: root.family
    color: root.ink
  }
  component SmallLine: Line {
    size: 6.6 * root.unit
    weight: Font.Medium
    opacity: 0.8
  }
  component Gap: Item {
    property real size
    width: 1
    height: size * root.unit
  }

  // The week as seven marks, today the tall one. It starts on the day the
  // panel's grid starts on. Marks and gaps are whole pixels, all alike, and
  // come to the width of the time.
  component WeekDots: Row {
    id: week
    readonly property int step: Math.max(1, Math.round(root.span / root.pixel / 13))
    readonly property int firstDay: root.setting("weekStartDay", "sunday") === "monday" ? 1 : 0
    readonly property int today: (root.now.getDay() - firstDay + 7) % 7
    x: root.snap((parent.width - width) / 2)
    spacing: step * root.pixel

    Repeater {
      model: 7

      Rectangle {
        required property int index
        readonly property bool isToday: index === week.today
        anchors.bottom: parent.bottom
        width: week.step * root.pixel
        height: (isToday ? 5 : 2) * week.step * root.pixel
        radius: 0
        color: root.ink
        opacity: isToday ? 1 : 0.6
      }
    }
  }

  // One width for every line, the time held together, the rest by face.
  Column {
    id: stack
    visible: root.vertical
    x: root.snap((root.width - width) / 2)
    y: root.snap((root.height - height) / 2)

    WeekDots { visible: root.face === "dots" }
    SmallLine { visible: root.face === "weekday"; text: root.weekday }
    Gap { visible: root.face === "dots" || root.face === "weekday"; size: 6.5 }

    Line { text: Qt.formatTime(root.now, "HH"); size: 16.2 * root.unit; weight: Font.Bold }
    Gap { size: 3 }
    Line { text: Qt.formatTime(root.now, "mm"); size: 16.2 * root.unit; opacity: 0.8 }

    Gap { visible: root.face !== "time"; size: 7 }
    SmallLine { visible: root.face === "dots" || root.face === "weekday"; text: Qt.formatDate(root.now, "dd/MM") }
    Line {
      visible: root.face === "seconds"
      anchors.horizontalCenter: parent.horizontalCenter
      text: Qt.formatTime(root.now, "ss")
      size: 9 * root.unit
      span: 10.5 * root.unit
      weight: Font.Medium
      opacity: 0.6
    }

    // The date as a desk calendar's leaf: weekday, day, month.
    Rectangle {
      visible: root.face === "leaf"
      width: root.span
      height: 8.6 * root.unit
      radius: 2.2 * root.unit
      color: root.ink

      Line {
        anchors.centerIn: parent
        text: root.weekday
        size: 6.6 * root.unit
        span: 13 * root.unit
        weight: Font.Bold
        color: root.ink.hslLightness > 0.5 ? "#000000" : "#ffffff"
      }
    }
    Gap { visible: root.face === "leaf"; size: 4 }
    Line { visible: root.face === "leaf"; text: Qt.formatDate(root.now, "dd"); size: 16.2 * root.unit; weight: Font.Light; opacity: 0.9 }
    Gap { visible: root.face === "leaf"; size: 4 }
    SmallLine { visible: root.face === "leaf"; text: root.month }

    // An event is near: a ring until it starts, filled while it is on.
    Item {
      visible: root.eventNear
      width: root.span
      height: Style.space(14)

      Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        width: Style.space(6)
        height: width
        radius: width / 2
        color: root.urgent ? border.color : "transparent"
        border.width: 1
        border.color: root.ink
      }
    }
  }

  // Over the plugin's button, which would walk its own formats.
  MouseArea {
    anchors.fill: parent
    enabled: root.vertical
    acceptedButtons: Qt.RightButton
    onClicked: root.nextFace()
  }
}
