import Foundation

@main struct ProtocolTests {
  static func main() throws {
    for (identifier, expected) in [
      ("en_TR", true), ("tr_TR", true), ("tr_DE", false), ("en_US", false), ("fr_FR", false),
      ("und", false),
    ] {
      precondition(AppLanguage.isTurkish(Locale(identifier: identifier)) == expected, identifier)
    }
    print("Region selection passed", Locale.current.identifier, localized("Scan", "Tara"))
    let profile = """
      <ScanCaps xmlns="urn:hp"><ColorEntries>
      <ColorEntry><ColorType>Gray8</ColorType><Formats><Format>Jpeg</Format></Formats></ColorEntry>
      <ColorEntry><ColorType>Color8</ColorType><Formats><Format>Raw</Format></Formats></ColorEntry>
      </ColorEntries><Platen><InputSourceCaps><MaxWidth>2500</MaxWidth><MaxHeight>3508</MaxHeight>
      <SupportedResolutions><Resolution><XResolution>200</XResolution><YResolution>200</YResolution>
      <ColorTypes><ColorType>Gray8</ColorType><ColorType>Color8</ColorType></ColorTypes>
      </Resolution></SupportedResolutions></InputSourceCaps></Platen></ScanCaps>
      """
    let caps = try Capabilities.parse(Data(profile.utf8), product: 1234)
    let selected = caps.normalize(Settings(paper: "Letter"))
    precondition(selected.gray && selected.dpi == 200 && selected.paper == "A4")
    precondition(caps.color.isEmpty && !caps.papers.contains("Letter"))
    for invalid in [
      "<ScanCaps/>", profile.replacingOccurrences(of: "Platen", with: "Adf"),
      profile.replacingOccurrences(of: "Jpeg", with: "Raw"),
      profile.replacingOccurrences(of: "3508", with: "300"),
    ] {
      precondition((try? Capabilities.parse(Data(invalid.utf8), product: 1234)) == nil)
    }
    print("Model, tarama alanı, renk modu ve çözünürlük filtreleri doğrulandı.")
    let responses = [
      "HTTP/1.1 200 OK\r\nContent-Length: 4\r\n\r\nIdle",
      "HTTP/1.1 201 Created\r\nLocation: http://localhost/Jobs/JobList/1\r\n\r\n",
      "HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\n",
    ]
    let xml = "<PageState>ReadyToUpload</PageState><BinaryURL>/file</BinaryURL>"
    var stream = Data(
      (responses.joined() + String(xml.utf8.count, radix: 16) + "\r\n" + xml + "\r\n0\r\n\r\n"
        + responses[2] + "2\r\n").utf8)
    stream += Data([255, 216])
    stream += Data("\r\n2\r\n".utf8)
    stream += Data([255, 217])
    stream += Data("\r\n0\r\n\r\n".utf8)
    var writes = [String]()
    let device = LEDM(
      read: {
        let part = stream.prefix(3)
        stream.removeFirst(part.count)
        return Data(part)
      }, write: { writes.append(String(decoding: $0, as: UTF8.self)) })
    let image = try device.scan(Settings()) { _ in }
    precondition(image == Data([255, 216, 255, 217]))
    precondition(writes.last!.hasPrefix("GET /file "))
    precondition(writes[3].hasPrefix("GET /Jobs/JobList/1 "))
    print("Parçalı USB yanıtları doğrulandı.")
  }
}
