import QtQuick
import QtQuick.Shapes
import qs.Commons
import qs.Commons as Commons

// Wall-mounted split unit, solid so it still reads at bar size. The air below
// it is drawn only while `blowing`, so the icon also says whether any unit is on.
Item {
  id: root

  property real iconSize: Style.space(14)
  property color color: Commons.Color.foreground
  property bool blowing: true

  width: iconSize
  height: iconSize
  implicitWidth: iconSize
  implicitHeight: iconSize

  // Drawn on a 24x24 grid.
  Shape {
    width: 24
    height: 24
    scale: root.iconSize / 24
    transformOrigin: Item.TopLeft
    preferredRendererType: Shape.CurveRenderer

    // Body, with the air outlet cut out of it.
    ShapePath {
      fillColor: root.color
      strokeColor: "transparent"
      fillRule: ShapePath.OddEvenFill
      PathSvg { path: "M3 2H21A3 3 0 0 1 24 5V13H0V5A3 3 0 0 1 3 2Z M4 8.4V10.6H20V8.4Z" }
    }

    ShapePath {
      fillColor: "transparent"
      strokeColor: root.blowing ? root.color : "transparent"
      strokeWidth: 2.2
      capStyle: ShapePath.RoundCap
      PathSvg { path: "M5.5 16.5Q5.5 20 2.5 21.8M12 16.5V22M18.5 16.5Q18.5 20 21.5 21.8" }
    }
  }
}
