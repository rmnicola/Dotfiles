import QtQuick
import qs.Ui

// The Omarchy menu's button with a round mark. The menu itself, and what the
// clicks do, are Omarchy's own (shell/plugins/menu/BarWidget.qml).
BarWidget {
  id: root
  moduleName: "rnicola.menu"

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    iconComponent: Component {
      EnsoIcon { color: button.foreground }
    }
    onPressed: function(mouseButton) {
      if (!root.bar) return
      if (mouseButton === Qt.RightButton) root.bar.run("xdg-terminal-exec")
      else if (!root.bar.shell || typeof root.bar.shell.toggle !== "function" || !root.bar.shell.toggle("omarchy.menu", JSON.stringify({ menu: "root" })))
        root.bar.run("omarchy-shell shell toggle omarchy.menu '{\"menu\":\"root\"}'")
    }
  }
}
