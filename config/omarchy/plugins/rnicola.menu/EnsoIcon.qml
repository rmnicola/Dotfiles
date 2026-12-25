import QtQuick
import QtQuick.Shapes
import qs.Commons

// An ensō, the circle drawn in one stroke: heavy where the brush lands, thin
// where it lifts.
Item {
  id: icon
  property color color: "white"

  implicitWidth: Style.bar.iconSize
  implicitHeight: Style.bar.iconSize

  // Worked out on a 24 unit square.
  readonly property string stroke: {
    var outer = [], inner = [], steps = 60
    function point(radius, angle) {
      return (12 + radius * Math.cos(angle)).toFixed(3) + " " + (12 + radius * Math.sin(angle)).toFixed(3)
    }
    for (var i = 0; i <= steps; i++) {
      var t = i / steps
      var angle = (125 + 318 * t) * Math.PI / 180
      var weight = (3.9 - 2.7 * t) * Math.min(1, 0.45 + t * 6)
      var middle = 9.6 - 0.5 * t
      outer.push(point(middle + weight / 2, angle))
      inner.unshift(point(middle - weight / 2, angle))
    }
    return "M" + outer.join("L") + "L" + inner.join("L") + "Z"
  }

  Shape {
    width: 24
    height: 24
    scale: icon.width / 24
    transformOrigin: Item.TopLeft
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
      strokeWidth: -1
      fillColor: icon.color
      PathSvg { path: icon.stroke }
    }
  }
}
