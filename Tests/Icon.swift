import AppKit

let folder = ".build/Scanner.iconset"
try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
for size in [16, 32, 128, 256, 512] {
  for scale in [1, 2] {
    let n = size * scale
    let rep = NSBitmapImageRep(
      bitmapDataPlanes: nil, pixelsWide: n, pixelsHigh: n, bitsPerSample: 8, samplesPerPixel: 4,
      hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    NSGraphicsContext.current!.cgContext.scaleBy(x: CGFloat(n) / 1024, y: CGFloat(n) / 1024)
    func box(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ r: CGFloat, _ c: NSColor, _ end: NSColor) {
      NSGradient(starting: c, ending: end)!.draw(
        in: NSBezierPath(
          roundedRect: NSRect(x: x, y: y, width: w, height: h), xRadius: r, yRadius: r), angle: 90)
    }
    let navy = NSColor(red: 0.03, green: 0.18, blue: 0.56, alpha: 1)
    let sky = NSColor(red: 0.18, green: 0.72, blue: 1, alpha: 1)
    box(100, 100, 824, 824, 186, navy, sky)
    box(225, 285, 574, 212, 60, navy, navy)
    box(215, 312, 594, 191, 56, .lightGray, .white)
    box(275, 404, 474, 58, 25, navy, navy)
    box(319, 427, 386, 325, 30, NSColor(white: 0.84, alpha: 1), .white)
    for y in [561, 621, 681] { box(369, y, y == 561 ? 160 : 276, 19, 9, .systemBlue, .systemBlue) }
    box(262, 492, 500, 23, 11, .cyan, .cyan)
    box(693, 347, 51, 22, 11, .systemGreen, .systemGreen)
    NSGraphicsContext.current = nil
    try rep.representation(using: .png, properties: [:])!.write(
      to: URL(fileURLWithPath: "\(folder)/icon_\(size)x\(size)\(scale==2 ? "@2x":"").png"))
  }
}
