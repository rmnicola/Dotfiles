import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "rnicola.aircon"

  property bool popupOpen: false
  property var devices: []
  property string selectedId: ""
  property string errorText: ""
  property bool loaded: false

  readonly property var selected: {
    for (var i = 0; i < devices.length; i++) {
      if (devices[i] && devices[i].id === selectedId) return devices[i]
    }
    return devices.length > 0 ? devices[0] : null
  }
  readonly property int onCount: {
    var count = 0
    for (var i = 0; i < devices.length; i++) if (devices[i] && devices[i].on) count++
    return count
  }

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  function close() { popupOpen = false }

  function helperPath() {
    return Quickshell.env("HOME") + "/.local/bin/rnicola-aircon"
  }

  function refresh(force) {
    if (statusProc.running) return
    statusProc.command = force
      ? [helperPath(), "status", "--refresh"]
      : [helperPath(), "status"]
    statusProc.running = true
  }

  function control(args) {
    if (controlProc.running || !selected) return
    controlProc.command = [helperPath(), "control", selected.id].concat(args)
    controlProc.running = true
  }

  function applyStatus(raw) {
    var text = String(raw || "").trim()
    if (!text) {
      errorText = strings.t("aircon.noToken")
      return
    }
    var data
    try {
      data = JSON.parse(text)
    } catch (e) {
      errorText = text
      return
    }
    if (data && data.ok === false) {
      errorText = String(data.message || data.error || "")
      return
    }
    if (data && Array.isArray(data.devices)) {
      devices = data.devices
      loaded = true
      errorText = ""
      var keep = false
      for (var i = 0; i < devices.length; i++) {
        if (devices[i] && devices[i].id === selectedId) keep = true
      }
      if (!keep) {
        selectedId = ""
        for (var j = 0; j < devices.length; j++) {
          if (devices[j] && devices[j].on) { selectedId = devices[j].id; break }
        }
        if (!selectedId && devices.length > 0) selectedId = devices[0].id
      }
    } else {
      errorText = text
    }
  }

  function tempLabel(value) {
    return value === null || value === undefined ? "–" : Commons.I18n.formatNumber(value)
  }

  visible: true
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  Component.onCompleted: refresh(false)

  Timer {
    interval: 60000
    running: true
    triggeredOnStart: true
    repeat: true
    onTriggered: root.refresh(false)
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
      onStreamFinished: root.applyStatus(text)
    }
  }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "\u{F001B}"
    slotSize: Style.bar.statusSlot
    active: root.onCount > 0
    tooltipText: root.loaded
      ? strings.t("aircon.deviceOf").arg(String(root.onCount)).arg(String(root.devices.length))
      : strings.t("aircon.tooltip")

    onPressed: function(mouseButton) {
      if (mouseButton === Qt.RightButton) root.refresh(true)
      else {
        root.popupOpen = !root.popupOpen
        if (root.popupOpen) root.refresh(false)
      }
    }
  }

  PopupCard {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    contentWidth: popup.fittedContentWidth(Style.space(320))
    contentHeight: popup.fittedContentHeight(column.implicitHeight)

    Column {
      id: column
      anchors.fill: parent
      spacing: Style.space(10)

      Row {
        width: parent.width
        spacing: Style.space(8)

        Text {
          textFormat: Text.PlainText
          anchors.verticalCenter: parent.verticalCenter
          width: parent.width - refreshButton.width - Style.space(8)
          text: strings.t("aircon.title")
          color: Commons.Color.popups.text
          font.family: Style.font.family
          font.pixelSize: Style.font.subtitle
          font.bold: true
          elide: Text.ElideRight
        }

        Button {
          id: refreshButton
          anchors.verticalCenter: parent.verticalCenter
          text: strings.t("aircon.refresh")
          foreground: Commons.Color.popups.text
          onClicked: root.refresh(true)
        }
      }

      Text {
        textFormat: Text.PlainText
        width: parent.width
        visible: !root.loaded && root.errorText === ""
        text: strings.t("aircon.loading")
        color: Commons.Color.popups.text
        font.family: Style.font.family
        font.pixelSize: Style.font.body
      }

      Text {
        textFormat: Text.PlainText
        width: parent.width
        visible: root.errorText !== ""
        text: root.errorText
        color: Commons.Color.popups.text
        font.family: Style.font.family
        font.pixelSize: Style.font.body
        wrapMode: Text.Wrap
      }

      Text {
        textFormat: Text.PlainText
        width: parent.width
        visible: root.loaded && root.devices.length === 0
        text: strings.t("aircon.noDevices")
        color: Commons.Color.popups.text
        font.family: Style.font.family
        font.pixelSize: Style.font.body
      }

      Column {
        width: parent.width
        spacing: Style.space(4)
        visible: root.devices.length > 0

        Repeater {
          model: root.devices

          Rectangle {
            required property var modelData
            width: parent.width
            height: Style.space(34)
            radius: Style.cornerRadius
            color: modelData.id === root.selectedId
              ? Commons.Color.popups.selectedBackground
              : "transparent"

            Text {
              textFormat: Text.PlainText
              anchors.left: parent.left
              anchors.leftMargin: Style.spacing.controlPaddingX
              anchors.verticalCenter: parent.verticalCenter
              width: parent.width - Style.space(120)
              text: String(modelData.name || modelData.id || "")
              color: Commons.Color.popups.text
              font.family: Style.font.family
              font.pixelSize: Style.font.body
              elide: Text.ElideRight
            }

            Text {
              textFormat: Text.PlainText
              anchors.right: parent.right
              anchors.rightMargin: Style.spacing.controlPaddingX
              anchors.verticalCenter: parent.verticalCenter
              text: modelData.on
                ? strings.t("aircon.on") + " · " + root.tempLabel(modelData.targetTemp) + "°"
                : strings.t("aircon.off")
              color: Commons.Color.popups.text
              font.family: Style.font.family
              font.pixelSize: Style.font.bodySmall
            }

            MouseArea {
              anchors.fill: parent
              cursorShape: Qt.PointingHandCursor
              onClicked: root.selectedId = modelData.id
            }
          }
        }
      }

      Column {
        width: parent.width
        spacing: Style.space(8)
        visible: root.selected !== null

        Button {
          width: parent.width
          text: root.selected && root.selected.on ? strings.t("aircon.turnOff") : strings.t("aircon.turnOn")
          foreground: Commons.Color.popups.text
          enabled: root.selected !== null && !controlProc.running
          onClicked: root.control(["power", root.selected && root.selected.on ? "off" : "on"])
        }

        Row {
          width: parent.width
          spacing: Style.space(8)

          Text {
            textFormat: Text.PlainText
            anchors.verticalCenter: parent.verticalCenter
            text: strings.t("aircon.temperature")
            color: Commons.Color.popups.text
            font.family: Style.font.family
            font.pixelSize: Style.font.body
          }

          Button {
            anchors.verticalCenter: parent.verticalCenter
            text: "−"
            foreground: Commons.Color.popups.text
            enabled: root.selected !== null && !controlProc.running
            onClicked: root.control(["temp", "-1"])
          }

          Text {
            textFormat: Text.PlainText
            anchors.verticalCenter: parent.verticalCenter
            text: root.selected
              ? root.tempLabel(root.selected.targetTemp) + "°" + String(root.selected.unit || "C")
                + " (" + strings.t("aircon.current") + " " + root.tempLabel(root.selected.currentTemp) + "°)"
              : "–"
            color: Commons.Color.popups.text
            font.family: Style.font.family
            font.pixelSize: Style.font.body
          }

          Button {
            anchors.verticalCenter: parent.verticalCenter
            text: "+"
            foreground: Commons.Color.popups.text
            enabled: root.selected !== null && !controlProc.running
            onClicked: root.control(["temp", "+1"])
          }
        }

        Row {
          width: parent.width
          spacing: Style.space(8)

          Text {
            textFormat: Text.PlainText
            anchors.verticalCenter: parent.verticalCenter
            text: strings.t("aircon.louver")
            color: Commons.Color.popups.text
            font.family: Style.font.family
            font.pixelSize: Style.font.body
          }

          Button {
            anchors.verticalCenter: parent.verticalCenter
            text: strings.t("aircon.louverUp")
            foreground: Commons.Color.popups.text
            enabled: root.selected !== null && !controlProc.running
            onClicked: root.control(["louver", "up"])
          }

          Button {
            anchors.verticalCenter: parent.verticalCenter
            text: strings.t("aircon.louverDown")
            foreground: Commons.Color.popups.text
            enabled: root.selected !== null && !controlProc.running
            onClicked: root.control(["louver", "down"])
          }

          Button {
            anchors.verticalCenter: parent.verticalCenter
            text: root.selected && root.selected.swingUpDown
              ? strings.t("aircon.swingOn") : strings.t("aircon.swingOff")
            foreground: Commons.Color.popups.text
            enabled: root.selected !== null && !controlProc.running
            onClicked: root.control(["swing", root.selected && root.selected.swingUpDown ? "off" : "on"])
          }
        }
      }
    }
  }
}
