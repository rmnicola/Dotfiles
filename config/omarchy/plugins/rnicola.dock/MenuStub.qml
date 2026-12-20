import QtQuick

// The shell grants the app-library capability to plugins that declare the
// "menu" kind. This plugin's UI is the service (Dock.qml); this stub just
// satisfies the menu entry point so the cloned dock can read the app list.
Item {
  visible: false
  implicitWidth: 0
  implicitHeight: 0
}
