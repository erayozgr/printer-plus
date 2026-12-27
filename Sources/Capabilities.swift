import Foundation

struct Capabilities {
  var color: [Int] = []
  var gray: [Int] = []
  var papers: [String] = []

  func resolutions(_ grayscale: Bool) -> [Int] { grayscale ? gray : color }

  func normalize(_ input: Settings) -> Settings {
    var value = input
    if resolutions(value.gray).isEmpty { value.gray.toggle() }
    let choices = resolutions(value.gray)
    if !choices.contains(value.dpi) {
      value.dpi = choices.contains(300) ? 300 : choices.first ?? 300
    }
    if !papers.contains(value.paper) { value.paper = papers.first ?? "A4" }
    return value
  }

  static func parse(_ data: Data, product: Int32) throws -> Self {
    let unsupported = Failure(
      localized(
        "This device did not report a compatible HP LEDM scan area or JPEG mode.",
        "Bu cihaz uyumlu bir HP LEDM tarama alanı veya JPEG modu bildirmedi."))
    guard data.count <= 1024 * 1024 else { throw unsupported }
    let delegate = CapabilityReader()
    let parser = XMLParser(data: data)
    parser.shouldProcessNamespaces = true
    parser.shouldResolveExternalEntities = false
    parser.delegate = delegate
    guard parser.parse(), delegate.root == "ScanCaps" else { throw unsupported }
    var result = Capabilities()
    for mode in ["Color8", "Gray8"] where delegate.jpeg.contains(mode) {
      var choices = delegate.dpi[mode, default: []]
      // The K110 accepts 150 dpi even though its firmware omits it.
      if product == 0x9a11 && mode == "Color8" && choices.contains(300) { choices.insert(150) }
      if mode == "Color8" {
        result.color = choices.sorted()
      } else {
        result.gray = choices.sorted()
      }
    }
    result.papers = ["A4", "Letter", "10 × 15 cm"].filter {
      let (w, h) = Settings(paper: $0).size
      return w >= delegate.minW && h >= delegate.minH && w <= delegate.maxW && h <= delegate.maxH
    }
    guard !result.papers.isEmpty, !result.color.isEmpty || !result.gray.isEmpty else {
      throw unsupported
    }
    return result
  }
}

private final class CapabilityReader: NSObject, XMLParserDelegate {
  var root = "", minW = 0, minH = 0, maxW = 0, maxH = 0
  var jpeg = Set<String>(), dpi = [String: Set<Int>]()
  private var path = [String](), text = "", color = "", hasJPEG = false
  private var x = 0, y = 0, modes = Set<String>()

  func parser(
    _ parser: XMLParser, didStartElement name: String, namespaceURI: String?,
    qualifiedName: String?, attributes: [String: String]
  ) {
    if path.isEmpty { root = name }
    path.append(name)
    text = ""
    if name == "ColorEntry" {
      color = ""
      hasJPEG = false
    }
    if name == "Resolution" {
      x = 0
      y = 0
      modes.removeAll()
    }
  }
  func parser(_ parser: XMLParser, foundCharacters string: String) { text += string }
  func parser(
    _ parser: XMLParser, didEndElement name: String, namespaceURI: String?, qualifiedName: String?
  ) {
    defer { path.removeLast() }
    let v = text.trimmingCharacters(in: .whitespacesAndNewlines)
    if path.contains("ColorEntry") {
      if name == "ColorType" { color = v }
      if name == "Format", v.lowercased() == "jpeg" { hasJPEG = true }
      if name == "ColorEntry", hasJPEG { jpeg.insert(color) }
    }
    guard path.contains("Platen") else { return }
    switch name {
    case "MinWidth": minW = Int(v) ?? 0
    case "MinHeight": minH = Int(v) ?? 0
    case "MaxWidth": maxW = Int(v) ?? 0
    case "MaxHeight": maxH = Int(v) ?? 0
    case "XResolution": x = Int(v) ?? 0
    case "YResolution": y = Int(v) ?? 0
    case "ColorType": modes.insert(v)
    case "Resolution" where x == y && (50...600).contains(x):
      for mode in modes { dpi[mode, default: []].insert(x) }
    default: break
    }
  }
}
