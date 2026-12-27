import Combine
import SwiftUI
import UniformTypeIdentifiers

@main
struct PrinterPlus: App {
  var body: some Scene {
    Window("Printer Plus", id: "scanner") { ScannerView().frame(minWidth: 815, minHeight: 635) }
      .defaultSize(width: 980, height: 675)
      .windowStyle(.hiddenTitleBar)
  }
}

struct ScannerView: View {
  @State private var deviceID: UInt64 = 0
  @State private var model = localized("HP USB scanner", "HP USB tarayıcı")
  @State private var problem: String?
  @State private var caps: Capabilities?
  private var connected: Bool { caps != nil }
  private var resolutions: [Int] { caps?.resolutions(settings.gray) ?? [settings.dpi] }
  private var papers: [String] { caps?.papers ?? [settings.paper] }
  @State private var settings = Settings()
  @State private var pages = [Page]()
  @State private var index = 0
  @State private var format = "PDF"
  @State private var progress = ""
  @State private var error: String?
  @State private var saved = false
  @State private var confirm = false
  private var busy: Bool { !progress.isEmpty }
  private let timer = Timer.publish(every: 2, on: .main, in: .common).autoconnect()
  private var blue: Color { Color(red: 0.09, green: 0.4, blue: 0.91) }

  var body: some View {
    HStack(spacing: 0) {
      VStack(alignment: .leading, spacing: 20) {
        Label("Printer Plus", systemImage: "scanner.fill").font(.title2.bold()).foregroundStyle(
          blue)
        VStack(alignment: .leading, spacing: 8) {
          Text(model).font(.headline).lineLimit(2)
          HStack {
            Circle().fill(connected ? Color.green : Color.orange).frame(width: 8, height: 8)
            Text(
              connected
                ? localized("Connected via USB", "USB ile bağlı")
                : deviceID == 0
                  ? localized("Waiting for USB connection", "USB bağlantısı bekleniyor")
                  : localized("Scanner not ready", "Tarayıcı hazır değil")
            ).foregroundStyle(.secondary)
            Spacer()
          }
        }.padding(14).background(.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 12))
        VStack(alignment: .leading, spacing: 17) {
          field(localized("Color mode", "Renk modu")) {
            Picker("", selection: $settings.gray) {
              Text(localized("Color", "Renkli")).tag(false).disabled(caps?.color.isEmpty == true)
              Text(localized("Grayscale", "Gri tonlama")).tag(true).disabled(
                caps?.gray.isEmpty == true)
            }.pickerStyle(.segmented)
          }
          field(localized("Resolution", "Çözünürlük")) {
            Picker("", selection: $settings.dpi) {
              ForEach(resolutions, id: \.self) { Text("\($0) dpi").tag($0) }
            }
          }
          field(localized("Paper size", "Kağıt boyutu")) {
            Picker("", selection: $settings.paper) {
              ForEach(papers, id: \.self) { Text($0).tag($0) }
            }
          }
          field(localized("File type", "Dosya türü")) {
            Picker("", selection: $format) {
              ForEach(["PDF", "JPEG", "PNG"], id: \.self) { Text($0).tag($0) }
            }.pickerStyle(.segmented).disabled(pages.count > 1)
          }
        }.labelsHidden().controlSize(.large).disabled(busy)
        Spacer(minLength: 0)
        if problem != nil && !pages.isEmpty {
          Button(localized("Retry connection", "Bağlantıyı yeniden dene")) { discover(force: true) }
            .disabled(busy)
        }
        Text(
          localized(
            "Tested with the HP Deskjet Ink Advantage 2060 K110.",
            "HP Deskjet Ink Advantage 2060 K110 ile test edilmiştir.")
        ).font(.caption)
          .foregroundStyle(.secondary)
        Button(action: scan) {
          Label(
            pages.isEmpty ? localized("Scan", "Tara") : localized("Add page", "Sayfa ekle"),
            systemImage: pages.isEmpty ? "scanner" : "plus"
          )
          .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
        }.controlSize(.large).buttonStyle(.borderedProminent).tint(blue)
          .keyboardShortcut("r").disabled(!connected || busy || (!pages.isEmpty && format != "PDF"))
      }.padding(24).padding(.top, 22).frame(width: 300)
      Divider()
      VStack(spacing: 0) {
        HStack(spacing: 16) {
          Text(localized("Preview", "Önizleme")).font(.headline)
          Spacer()
          Button {
            pages[index].turns = (pages[index].turns + 1) % 4
            saved = false
          } label: {
            Image(systemName: "rotate.right")
          }.help(localized("Rotate clockwise", "Sağa döndür"))
          Button {
            confirm = true
          } label: {
            Image(systemName: "trash")
          }.help(localized("Delete page", "Sayfayı sil"))
          Button(action: save) {
            Label(localized("Save", "Kaydet"), systemImage: "square.and.arrow.down")
          }
          .buttonStyle(.bordered).keyboardShortcut("s")
        }.buttonStyle(.plain).disabled(pages.isEmpty || busy).padding(20)
        Divider()
        ZStack {
          Color(nsColor: .underPageBackgroundColor)
          if busy {
            VStack(spacing: 18) {
              ProgressView()
              Text(progress).font(.headline)
            }
          } else if let problem {
            VStack(spacing: 14) {
              Text(problem).multilineTextAlignment(.center).frame(maxWidth: 340)
              Button(localized("Try again", "Yeniden dene")) { discover(force: true) }
            }
          } else if pages.isEmpty {
            VStack(spacing: 14) {
              ZStack {
                Circle().fill(blue.opacity(0.09)).frame(width: 126, height: 126)
                Image(systemName: connected ? "doc.viewfinder" : "scanner").font(
                  .system(size: 58, weight: .light)
                ).foregroundStyle(blue)
              }.padding(.bottom, 8)
              Text(
                connected
                  ? localized("Ready to scan", "Taramaya hazır")
                  : localized("Connect your scanner", "Tarayıcıyı bağlayın")
              ).font(.title2.bold())
              Text(
                connected
                  ? localized(
                    "Place your document face down at the marked corner of the glass, then click Scan.",
                    "Belgeyi camın işaretli köşesine yüzü aşağı gelecek şekilde yerleştirin ve Tara’ya basın."
                  )
                  : localized(
                    "Turn on your HP LEDM scanner and connect it to your Mac via USB.",
                    "HP LEDM uyumlu tarayıcınızı açın ve USB ile Mac’e bağlayın.")
              )
              .foregroundStyle(.secondary).multilineTextAlignment(.center).lineSpacing(4).frame(
                maxWidth: 310)
            }
          } else {
            let page = pages[index]
            Canvas { ctx, size in
              let scale = min(size.width / page.size.width, size.height / page.size.height)
              ctx.translateBy(x: size.width / 2, y: size.height / 2)
              ctx.rotate(by: .degrees(Double(page.turns) * 90))
              let w = CGFloat(page.image.width) * 72 / CGFloat(page.dpi) * scale
              let h = CGFloat(page.image.height) * 72 / CGFloat(page.dpi) * scale
              ctx.draw(
                Image(decorative: page.image, scale: 1),
                in: CGRect(x: -w / 2, y: -h / 2, width: w, height: h))
            }.padding(24).shadow(color: .black.opacity(0.16), radius: 6, y: 3)
          }
        }
        Divider()
        HStack {
          Text(
            saved
              ? localized("Saved", "Kaydedildi")
              : (pages.isEmpty
                ? localized("Flatbed scanner", "Düz yataklı tarayıcı")
                : "\(pages[index].dpi) dpi · \(format)")
          ).foregroundStyle(.secondary)
          Spacer()
          if !pages.isEmpty {
            Button {
              index -= 1
            } label: {
              Image(systemName: "chevron.left").accessibilityLabel(
                localized("Previous page", "Önceki sayfa"))
            }.disabled(index == 0)
            Text("\(index+1) / \(pages.count)").monospacedDigit()
            Button {
              index += 1
            } label: {
              Image(systemName: "chevron.right").accessibilityLabel(
                localized("Next page", "Sonraki sayfa"))
            }.disabled(index + 1 == pages.count)
            Spacer()
            Button(localized("New document", "Yeni belge")) {
              if saved { reset() } else { clearAll = true }
            }.disabled(busy)
          }
        }.padding(.horizontal, 20).frame(height: 52)
      }
    }.onAppear { discover() }
      .onReceive(timer) { _ in discover() }
      .onChange(of: settings.gray) { if let caps { settings = caps.normalize(settings) } }
      .onChange(of: format) { saved = false }
      .alert(
        "Printer Plus", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })
      ) {
        Button(localized("OK", "Tamam")) {}
      } message: {
        Text(error ?? "")
      }
      .alert(localized("Delete this page?", "Bu sayfa silinsin mi?"), isPresented: $confirm) {
        Button(localized("Delete", "Sil"), role: .destructive) {
          pages.remove(at: index)
          index = max(0, index - 1)
          saved = false
        }
        Button(localized("Cancel", "Vazgeç"), role: .cancel) {}
      }
      .alert(
        localized("Discard unsaved pages?", "Kaydedilmemiş sayfalar silinsin mi?"),
        isPresented: $clearAll
      ) {
        Button(localized("New document", "Yeni belge"), role: .destructive) { reset() }
        Button(localized("Cancel", "Vazgeç"), role: .cancel) {}
      }
  }
  @State private var clearAll = false
  func reset() {
    pages = []
    index = 0
    saved = false
  }
  func field<V: View>(_ title: String, @ViewBuilder content: () -> V) -> some View {
    VStack(alignment: .leading, spacing: 7) {
      Text(title).fontWeight(.medium)
      content().frame(maxWidth: .infinity)
    }
  }
  func discover(force: Bool = false) {
    guard !busy else { return }
    let id = scanner_id()
    guard force || deviceID != id else { return }
    deviceID = id
    caps = nil
    problem = nil
    model = localized("HP USB scanner", "HP USB tarayıcı")
    guard id != 0 else { return }
    guard id != UInt64.max else {
      problem = localized(
        "Multiple HP scanners detected. Keep only the scanner you want to use connected.",
        "Birden fazla HP tarayıcı bulundu. Yalnızca kullanacağınız cihazı bağlı bırakın.")
      return
    }
    var buffer = [CChar](repeating: 0, count: 256)
    let product = scanner_info(id, &buffer, 256)
    let label = String(cString: buffer)
    if !label.isEmpty { model = label.lowercased().hasPrefix("hp") ? label : "HP " + label }
    progress = localized("Reading scanner settings…", "Tarama ayarları okunuyor…")
    DispatchQueue.global(qos: .userInitiated).async {
      let result = Result { () throws -> Capabilities in
        try checkUSB(
          scanner_open(id),
          localized("Could not open the USB connection", "USB bağlantısı açılamadı"))
        defer { scanner_close() }
        let data = try LEDM.usb().request("/Scan/ScanCaps").1
        return try Capabilities.parse(data, product: product)
      }
      DispatchQueue.main.async {
        progress = ""
        guard scanner_id() == id else {
          discover()
          return
        }
        switch result {
        case .success(let capabilities):
          settings = capabilities.normalize(settings)
          caps = capabilities
        case .failure(let failure): problem = failure.localizedDescription
        }
      }
    }
  }
  func scan() {
    guard let caps, caps.resolutions(settings.gray).contains(settings.dpi),
      caps.papers.contains(settings.paper), !busy
    else { return }
    let id = deviceID
    let options = settings
    progress = localized("Connecting to the printer…", "Yazıcıya bağlanılıyor…")
    DispatchQueue.global(qos: .userInitiated).async {
      do {
        try checkUSB(
          scanner_open(id),
          localized("Could not open the scanner interface", "Tarama arabirimi açılamadı"))
        defer { scanner_close() }
        let data = try LEDM.usb().scan(options) { message in
          DispatchQueue.main.async { progress = message }
        }
        guard let src = CGImageSourceCreateWithData(data as CFData, nil),
          let image = CGImageSourceCreateImageAtIndex(src, 0, nil)
        else {
          throw Failure(
            localized("Could not open the scanned image.", "Tarama görüntüsü açılamadı."))
        }
        DispatchQueue.main.async {
          pages.append(Page(image: image, dpi: options.dpi))
          index = pages.count - 1
          saved = false
          progress = ""
        }
      } catch {
        DispatchQueue.main.async {
          self.error = error.localizedDescription
          progress = ""
        }
      }
    }
  }
  func save() {
    let panel = NSSavePanel()
    panel.title = localized("Save scan", "Taramayı kaydet")
    panel.prompt = localized("Save", "Kaydet")
    panel.allowedContentTypes = [format == "PDF" ? .pdf : format == "PNG" ? .png : .jpeg]
    let date = DateFormatter()
    date.dateFormat = "yyyy-MM-dd HH.mm.ss"
    panel.nameFieldStringValue = localized("Scan ", "Tarama ") + date.string(from: Date())
    guard panel.runModal() == .OK, let url = panel.url else { return }
    let document = pages
    let type = format
    progress = localized("Saving…", "Kaydediliyor…")
    DispatchQueue.global(qos: .userInitiated).async {
      do {
        try Page.export(document, format: type, url: url)
        DispatchQueue.main.async {
          progress = ""
          saved = true
        }
      } catch {
        DispatchQueue.main.async {
          self.error = error.localizedDescription
          progress = ""
        }
      }
    }
  }
}
