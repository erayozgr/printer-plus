import AppKit
import ImageIO
import UniformTypeIdentifiers

struct Page {
  let image: CGImage
  let dpi: Int
  var turns = 0
  var size: CGSize {
    let scale = 72.0 / Double(dpi)
    return CGSize(
      width: Double(turns % 2 == 0 ? image.width : image.height) * scale,
      height: Double(turns % 2 == 0 ? image.height : image.width) * scale)
  }
  func draw(_ ctx: CGContext, in size: CGSize) {
    ctx.saveGState()
    ctx.translateBy(x: size.width / 2, y: size.height / 2)
    ctx.rotate(by: -CGFloat(turns) * CGFloat.pi / 2)
    let w = turns % 2 == 0 ? size.width : size.height
    let h = turns % 2 == 0 ? size.height : size.width
    ctx.draw(image, in: CGRect(x: -w / 2, y: -h / 2, width: w, height: h))
    ctx.restoreGState()
  }
  static func export(_ pages: [Page], format: String, url: URL) throws {
    let error = Failure(
      localized(
        "Could not create the file. Try another location.",
        "Dosya oluşturulamadı. Başka bir konum deneyin."))
    let output = NSMutableData()
    guard let page = pages.first else { throw error }
    if format == "PDF" {
      guard let consumer = CGDataConsumer(data: output),
        let ctx = CGContext(consumer: consumer, mediaBox: nil, nil)
      else { throw error }
      for p in pages {
        var box = CGRect(origin: .zero, size: p.size)
        ctx.beginPage(mediaBox: &box)
        p.draw(ctx, in: p.size)
        ctx.endPage()
      }
      ctx.closePDF()
    } else {
      guard pages.count == 1,
        let dest = CGImageDestinationCreateWithData(
          output, (format == "PNG" ? UTType.png : .jpeg).identifier as CFString, 1, nil)
      else { throw error }
      var image = page.image
      if page.turns != 0 {
        let w = page.turns % 2 == 0 ? image.width : image.height
        let h = page.turns % 2 == 0 ? image.height : image.width
        guard
          let ctx = CGContext(
            data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
          )
        else { throw error }
        page.draw(ctx, in: CGSize(width: w, height: h))
        guard let rotated = ctx.makeImage() else { throw error }
        image = rotated
      }
      CGImageDestinationAddImage(
        dest, image,
        [
          kCGImagePropertyDPIWidth: page.dpi, kCGImagePropertyDPIHeight: page.dpi,
          kCGImageDestinationLossyCompressionQuality: 0.95,
        ] as CFDictionary)
      guard CGImageDestinationFinalize(dest) else { throw error }
    }
    try (output as Data).write(to: url, options: .atomic)
  }
}
