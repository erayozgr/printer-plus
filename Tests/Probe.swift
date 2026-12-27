import Foundation
import ImageIO
import PDFKit

@main struct Probe {
  static func main() {
    do {
      print("USB:", scanner_id())
      try checkUSB(scanner_open(scanner_id()), "Bağlantı")
      defer { scanner_close() }
      let usb = LEDM.usb()
      var name = [CChar](repeating: 0, count: 256)
      let product = scanner_info(scanner_id(), &name, 256)
      let caps = try Capabilities.parse(usb.request("/Scan/ScanCaps").1, product: product)
      print(String(cString: name), product, caps)
      let settings = caps.normalize(Settings())
      if CommandLine.arguments.contains("scan") {
        let data = try usb.scan(settings) { print($0) }
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
          let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
        else { throw Failure("JPEG") }
        print("JPEG", image.width, image.height, data.count)
        let tmp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: tmp) }
        let p = Page(image: image, dpi: settings.dpi)
        let rotated = Page(image: image, dpi: settings.dpi, turns: 1)
        try Page.export([p, rotated], format: "PDF", url: tmp)
        guard let pdf = PDFDocument(url: tmp), pdf.pageCount == 2 else { throw Failure("PDF") }
        print(
          "PDF", pdf.pageCount, pdf.page(at: 0)!.bounds(for: .mediaBox),
          pdf.page(at: 1)!.bounds(for: .mediaBox))
        for format in ["JPEG", "PNG"] {
          try Page.export([rotated], format: format, url: tmp)
          guard let file = CGImageSourceCreateWithURL(tmp as CFURL, nil),
            let check = CGImageSourceCreateImageAtIndex(file, 0, nil), check.width == image.height,
            check.height == image.width
          else { throw Failure(format) }
          print(format, check.width, check.height)
        }
      }
    } catch {
      print(error.localizedDescription)
      exit(1)
    }
  }
}
