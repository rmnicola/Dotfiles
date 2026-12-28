import QtQuick

// One character in a box as wide as its ink and as tall as a digit, so the
// characters of a line sit on one baseline whatever their own height.
Item {
  id: root

  property string text
  property real size
  property string family
  property int weight: Font.Normal
  property color color
  readonly property int px: Math.max(1, Math.round(size))

  width: metrics.tightBoundingRect.width / 1000 * px
  height: digit.tightBoundingRect.height / 1000 * px

  // Measured large, because the bounds are whole pixels.
  TextMetrics {
    id: metrics
    font.family: root.family
    font.weight: root.weight
    font.pixelSize: 1000
    text: root.text
  }

  TextMetrics {
    id: digit
    font: metrics.font
    text: "1"
  }

  Text {
    textFormat: Text.PlainText
    x: -metrics.tightBoundingRect.x / 1000 * root.px
    y: root.height - baselineOffset
    text: root.text
    color: root.color
    font.family: root.family
    font.weight: root.weight
    font.pixelSize: root.px
    // The other renderers bend the bold shapes of a variable font such as
    // Adwaita Sans, and fringe them with color. Native text must not be scaled.
    renderType: Text.NativeRendering
  }
}
