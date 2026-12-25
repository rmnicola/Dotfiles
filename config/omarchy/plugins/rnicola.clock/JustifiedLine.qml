import QtQuick

// Characters spread so that the first and the last touch the edges of `span`.
Row {
  id: root

  property string text
  property real size
  property real span
  property string family
  property int weight: Font.Normal
  property color color
  readonly property real ink: {
    var sum = 0
    for (var i = 0; i < glyphs.count; i++) {
      var glyph = glyphs.itemAt(i)
      if (glyph) sum += glyph.width
    }
    return sum
  }

  spacing: text.length > 1 ? (span - ink) / (text.length - 1) : 0

  Repeater {
    id: glyphs
    model: root.text.split("")

    InkGlyph {
      required property string modelData
      text: modelData
      size: root.size
      family: root.family
      weight: root.weight
      color: root.color
    }
  }
}
