import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Modes.js" as Modes

BarWidget {
  id: root
  moduleName: "rnicola.aircon"

  property bool popupOpen: false
  property var devices: []
  property string errorText: ""
  property bool loaded: false

  // What the user asked for and the cloud has not confirmed yet, by device id.
  // It is laid over `devices`, so controls answer at once.
  property var wanted: ({})
  // Commands still to send: [{ id, action, value }].
  property var queue: []
  property bool confirming: false

  property string helper: Quickshell.env("HOME") + "/.local/bin/rn-aircon"
  readonly property var shownDevices: devices.map(function(device) {
    return Object.assign({}, device, wanted[device.id] || {})
  })
  readonly property int onCount: shownDevices.filter(function(device) { return device.on && !device.error }).length

  // en.json is the fallback for every language; it is in Portuguese on purpose,
  // so the plugin reads the same under an English system.
  Commons.Translations { id: catalog; directory: Qt.resolvedUrl("i18n") }

  function close() { popupOpen = false }

  function refresh(force) {
    if (statusProc.running) return
    statusProc.command = force ? [helper, "status", "--refresh"] : [helper, "status"]
    statusProc.running = true
  }

  function request(id, action, value, shown) {
    var next = Object.assign({}, wanted)
    next[id] = Object.assign({}, next[id] || {}, shown)
    wanted = next
    // Only the latest value of a control matters.
    queue = queue.filter(function(item) { return item.id !== id || item.action !== action })
      .concat([{ id: id, action: action, value: value }])
    errorText = ""
    confirming = false
    settle.stop()
    // Repeated clicks on − and +, or through the modes, go out as one
    // command, so passing by a mode never starts it.
    if (action === "temp" || action === "mode") debounce.restart()
    else if (!debounce.running) sendNext()
  }

  function sendNext() {
    if (controlProc.running) return
    if (queue.length === 0) {
      settle.restart()
      return
    }
    var item = queue[0]
    queue = queue.slice(1)
    controlProc.command = [helper, "control", item.id, item.action, item.value]
    controlProc.running = true
  }

  function parse(raw) {
    try {
      return JSON.parse(String(raw || ""))
    } catch (e) {
      return { ok: false, message: catalog.t("aircon.failed") }
    }
  }

  function conflictText(unit, mode, wanted) {
    return catalog.t("aircon.conflict").arg(unit).arg(catalog.t(Modes.names[mode] || "aircon.on"))
      .arg(catalog.t(Modes.names[wanted] || "aircon.on"))
  }

  // A unit starts in the mode it was left in, and takes no other while off.
  function power(id, on) {
    var device = shownDevices.find(function(item) { return item.id === id })
    var other = on && device ? Modes.blocker(shownDevices, id, device.mode) : null
    if (other) errorText = conflictText(other.name, other.mode, device.mode)
    else request(id, "power", on ? "on" : "off", { on: on })
  }

  function messageOf(data) {
    if (data.error === "MODE_CONFLICT") return conflictText(data.unit, data.mode, data.wanted)
    return data.error === "CONFIG" ? catalog.t("aircon.noToken")
      : String(data.message || data.error || catalog.t("aircon.failed")).slice(0, 200)
  }

  function applyStatus(raw) {
    var data = parse(raw)
    if (!Array.isArray(data.devices)) {
      errorText = messageOf(data)
    } else {
      devices = data.devices
      // A failed command's message stays until the next one.
      if (!loaded || !confirming) errorText = ""
      loaded = true
    }
    if (confirming) {
      confirming = false
      wanted = ({})
    }
  }

  function applyControl(raw) {
    var data = parse(raw)
    if (data.ok !== true) errorText = messageOf(data)
  }

  visible: true
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  Timer {
    interval: 60000
    running: true
    triggeredOnStart: true
    repeat: true
    onTriggered: root.refresh(false)
  }

  Timer {
    id: debounce
    interval: 900
    onTriggered: root.sendNext()
  }

  // The cloud reports the old state for a moment after a command.
  Timer {
    id: settle
    interval: 3000
    onTriggered: {
      if (statusProc.running) {
        restart()
        return
      }
      root.confirming = true
      root.refresh(true)
    }
  }

  Process {
    id: statusProc
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.applyStatus(text)
    }
  }

  Process {
    id: controlProc
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.applyControl(text)
    }
    onExited: if (!debounce.running) Qt.callLater(root.sendNext)
  }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    iconComponent: Component {
      AirconIcon {
        color: button.foreground
        blowing: root.onCount > 0
      }
    }
    slotSize: Style.bar.statusSlot
    tooltipText: root.loaded
      ? catalog.t("aircon.deviceOf").arg(String(root.onCount)).arg(String(root.devices.length))
      : catalog.t("aircon.title")

    onPressed: function(mouseButton) {
      if (mouseButton === Qt.RightButton) {
        root.refresh(true)
        return
      }
      root.popupOpen = !root.popupOpen
      if (root.popupOpen) root.refresh(true)
    }
  }

  PopupCard {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    contentWidth: popup.fittedContentWidth(Style.space(320))
    contentHeight: popup.fittedContentHeight(panel.implicitHeight)

    AirconPanel {
      id: panel
      width: parent.width
      strings: catalog
      devices: root.shownDevices
      loaded: root.loaded
      errorText: root.errorText
      onPowerRequested: function(id, on) { root.power(id, on) }
      onTemperatureRequested: function(id, value) { root.request(id, "temp", String(value), { targetTemp: value }) }
      onSwingRequested: function(id, on) { root.request(id, "swing", on ? "on" : "off", { swingUpDown: on }) }
      onFanRequested: function(id, speed) { root.request(id, "fan", speed.toLowerCase(), { windStrength: speed }) }
      onModeRequested: function(id, mode) { root.request(id, "mode", mode.toLowerCase(), { mode: mode }) }
    }
  }
}
