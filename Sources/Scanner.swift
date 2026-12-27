import Foundation

struct Failure: LocalizedError {
  let errorDescription: String?
  init(_ message: String) { errorDescription = message }
}

struct Settings {
  var dpi = 300
  var gray = false
  var paper = "A4"
  var size: (Int, Int) {
    switch paper {
    case "Letter": return (2550, 3300)
    case "10 × 15 cm": return (1181, 1772)
    default: return (2480, 3508)
    }
  }
  // Coordinates on this generation of HP flatbeds are in 1/300 inch.
  var xml: String {
    """
    <?xml version="1.0" encoding="UTF-8"?>
    <ScanSettings xmlns="http://www.hp.com/schemas/imaging/con/cnx/scan/2008/08/19">
    <XResolution>\(dpi)</XResolution><YResolution>\(dpi)</YResolution>
    <XStart>0</XStart><Width>\(size.0)</Width><YStart>0</YStart><Height>\(size.1)</Height>
    <Format>Jpeg</Format><CompressionQFactor>15</CompressionQFactor>
    <ColorSpace>\(gray ? "Gray" : "Color")</ColorSpace><BitDepth>8</BitDepth>
    <InputSource>Platen</InputSource><InputSourceType>Platen</InputSourceType>
    <GrayRendering>NTSC</GrayRendering><ToneMap><Gamma>0</Gamma><Brightness>0</Brightness>
    <Contrast>0</Contrast><Highlite>0</Highlite><Shadow>0</Shadow></ToneMap>
    <ContentType>Photo</ContentType></ScanSettings>
    """.replacingOccurrences(of: "\n", with: "")
  }
}

func checkUSB(_ code: Int32, _ step: String) throws {
  if code != 0 {
    throw Failure(
      "\(step) (USB \(String(format:"%08X", UInt32(bitPattern:code)))). "
        + localized(
          "Close other scanning apps and reconnect the USB cable.",
          "Diğer tarama uygulamalarını kapatıp USB kablosunu yeniden bağlayın.")
    )
  }
}

final class LEDM {
  var read: () throws -> Data
  var write: (Data) throws -> Void
  private var buffer = Data()
  private let limit = 96 * 1024 * 1024
  init(read: @escaping () throws -> Data, write: @escaping (Data) throws -> Void) {
    self.read = read
    self.write = write
  }
  static func usb() -> LEDM {
    LEDM(
      read: {
        var n: UInt32 = 16384
        var block = Data(count: Int(n))
        let code = block.withUnsafeMutableBytes { scanner_read($0.baseAddress, &n) }
        try checkUSB(
          code, localized("Could not read data from the printer", "Yazıcıdan veri alınamadı"))
        return block.prefix(Int(n))
      },
      write: { data in
        try checkUSB(
          data.withUnsafeBytes { scanner_send($0.baseAddress, UInt32(data.count)) },
          localized("Could not send the command", "Komut gönderilemedi"))
      })
  }
  private func fill() throws {
    for _ in 0..<5 {
      let data = try read()
      if !data.isEmpty {
        buffer.append(data)
        return
      }
    }
    throw Failure(localized("The printer returned an empty response.", "Yazıcı boş yanıt verdi."))
  }
  private func line() throws -> String {
    while true {
      if let end = buffer.firstIndex(of: 10) {
        let result = String(decoding: buffer[..<end], as: UTF8.self)
        buffer.removeSubrange(...end)
        return result.trimmingCharacters(in: .whitespacesAndNewlines)
      }
      guard buffer.count < 65536 else {
        throw Failure(localized("Invalid USB response.", "Geçersiz USB yanıtı."))
      }
      try fill()
    }
  }
  private func take(_ count: Int) throws -> Data {
    while buffer.count < count { try fill() }
    defer { buffer.removeFirst(count) }
    return Data(buffer.prefix(count))
  }
  func request(_ path: String, body: String? = nil) throws -> (String?, Data) {
    guard path.hasPrefix("/"), !path.contains("\r"), !path.contains("\n") else {
      throw Failure(localized("Invalid scan address.", "Geçersiz tarama adresi."))
    }
    var header =
      "\(body == nil ? "GET" : "POST") \(path) HTTP/1.1\r\nHost: localhost\r\nUser-Agent: PrinterPlus\r\nAccept: */*\r\nCookie: AccessCounter=new\r\nX-Requested-With: XMLHttpRequest\r\n"
    if let body {
      header += "Content-Type: text/xml; charset=UTF-8\r\nContent-Length: \(body.utf8.count)\r\n"
    }
    try write(Data((header + "\r\n").utf8))
    if let body { try write(Data(body.utf8)) }
    var status = try line()
    while status.isEmpty { status = try line() }
    guard status.hasPrefix("HTTP/"),
      let code = Int(status.split(separator: " ").dropFirst().first ?? "")
    else {
      throw Failure(
        localized("Could not read the response from the HP device.", "HP yanıtı okunamadı."))
    }
    var fields = [String: String]()
    for _ in 0..<128 {
      let item = try line()
      if item.isEmpty { break }
      if let i = item.firstIndex(of: ":") {
        fields[item[..<i].lowercased()] = item[item.index(after: i)...].trimmingCharacters(
          in: .whitespaces)
      }
    }
    guard (200...299).contains(code) else {
      throw Failure(
        localized(
          "The HP device rejected \(path) (HTTP \(code)). Check that the printer is ready.",
          "HP, \(path) isteğini reddetti (HTTP \(code)). Yazıcının hazır olduğunu kontrol edin."))
    }
    var result = Data()
    if fields["transfer-encoding"]?.lowercased().contains("chunked") == true {
      while true {
        let length = try line().prefix(while: { $0 != ";" })
        guard let n = Int(length, radix: 16), n >= 0, n <= limit - result.count else {
          throw Failure(localized("Invalid data size.", "Geçersiz veri boyutu."))
        }
        if n == 0 {
          while !(try line()).isEmpty {}
          break
        }
        result.append(try take(n))
        guard try line().isEmpty else {
          throw Failure(localized("Incomplete image data.", "Eksik görüntü verisi."))
        }
      }
    } else if let n = Int(fields["content-length"] ?? ""), (0...limit).contains(n) {
      result = try take(n)
    } else if code != 201 && code != 204 {
      throw Failure(
        localized(
          "The printer did not report the data length.", "Yazıcı veri uzunluğunu bildirmedi."))
    }
    return (fields["location"], result)
  }
  func scan(_ settings: Settings, update: (String) -> Void) throws -> Data {
    func path(_ value: String) -> String {
      if let url = URLComponents(string: value), url.host != nil {
        return url.percentEncodedPath + (url.percentEncodedQuery.map { "?" + $0 } ?? "")
      }
      return value.hasPrefix("/") ? value : "/" + value
    }
    let status = String(decoding: try request("/Scan/Status").1, as: UTF8.self)
    if status.contains("BusyWithScanJob") {
      throw Failure(
        localized(
          "The scanner is busy. Wait a moment and try again.",
          "Tarayıcı meşgul. Biraz bekleyip tekrar deneyin."))
    }
    guard let location = try request("/Scan/Jobs", body: settings.xml).0 else {
      throw Failure(
        localized("The HP device could not start the scan.", "HP tarama işini başlatamadı."))
    }
    update(localized("Preparing scanner…", "Tarayıcı hazırlanıyor…"))
    let deadline = Date().addingTimeInterval(90)
    while Date() < deadline {
      let state = String(decoding: try request(path(location)).1, as: UTF8.self)
      if state.contains("Canceled") || state.contains(">Aborted<") {
        throw Failure(localized("The printer stopped the scan.", "Yazıcı taramayı durdurdu."))
      }
      if state.contains("ReadyToUpload"), let start = state.range(of: "BinaryURL>"),
        let end = state[start.upperBound...].firstIndex(of: "<")
      {
        let url = String(state[start.upperBound..<end]).trimmingCharacters(
          in: .whitespacesAndNewlines
        ).replacingOccurrences(of: "&amp;", with: "&")
        update(localized("Scanning document…", "Belge taranıyor…"))
        let image = try request(path(url)).1
        guard image.starts(with: [255, 216]),
          image.range(of: Data([255, 217]), options: .backwards) != nil
        else {
          throw Failure(
            localized(
              "The image is incomplete. Please scan again.",
              "Görüntü eksik alındı. Lütfen yeniden tarayın."))
        }
        return image
      }
      Thread.sleep(forTimeInterval: 0.45)
    }
    throw Failure(
      localized(
        "The scanner timed out. Turn the printer off and back on.",
        "Tarayıcı zamanında hazır olmadı. Yazıcıyı kapatıp açın."))
  }
}
