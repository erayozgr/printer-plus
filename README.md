# Printer Plus

[English](#english) · [Türkçe](#türkçe) · [Download for Mac / Mac için indir](https://github.com/erayozgr/printer-plus/releases/latest)

## English

Scan documents over USB with compatible HP flatbed scanners on macOS. Preview, rotate or delete pages, then save a multi-page PDF or a single JPEG or PNG. No additional drivers or internet connection are required.

**Tested with the HP Deskjet Ink Advantage 2060 K110** (USB 03f0:9a11) at 150 and 300 dpi on A4 paper. Other HP models have experimental support.

### Install

1. Download **[Printer-Plus-1.2-universal.zip](https://github.com/erayozgr/printer-plus/releases/download/v1.2/Printer-Plus-1.2-universal.zip)**. The source archives do not include a compiled app.
2. Unzip the file and move **Printer Plus.app** to **Applications**. Quit any older version before replacing it.
3. Connect one scanner via USB, turn it on and open Printer Plus.

The app has an ad hoc signature and has not been signed with an Apple Developer ID or notarized. macOS may block it. Read [Apple’s guidance](https://support.apple.com/en-us/102445) before opening downloaded software. You can also build from source.

**Language** — Printer Plus reads the macOS Region setting at launch. Türkiye selects Turkish. All other regions use English. To change the region, go to **System Settings → General → Language & Region → Region**, then reopen the app. System dialogs may follow your macOS language. No location permission is required.

### Scan a document

1. Place the document face down at the marked corner of the glass. For A4 documents, start at 300 dpi.
2. Choose a file type and click **Scan** (⌘R). Check the preview and rotate the page if needed.
3. For a multi-page PDF, replace the sheet and click **Add page** for each additional page.
4. Click **Save** (⌘S) before closing. Scans are not saved automatically.

### Compatibility and privacy

- Targets macOS 14 or later. Tested on Apple Silicon with macOS 27.3. The universal package includes Intel support, which has not been tested on Intel hardware.
- Requires an HP USB interface (ff/cc/00) reporting LEDM flatbed JPEG capabilities. Available color modes, resolutions up to 600 dpi and paper sizes (A4, Letter, 10 × 15 cm) depend on the scanner.
- Printing, Wi-Fi, document feeders, eSCL-only devices and other brands are unsupported.
- If the scanner is busy, close other scanning apps and reconnect the cable. Restart the printer if the problem persists.
- Scans stay on your Mac. The app makes no network requests. To [report compatibility](https://github.com/erayozgr/printer-plus/issues/new), include the model, macOS version and error code. Omit scans, serial numbers and raw USB logs.

### Build and verify

With Xcode installed, run `./build.sh` for the current Mac or `./release.sh` for both architectures. The release script runs offline tests, checks both architectures and verifies the extracted app signature. The ZIP and SHA-256 file are written to `dist/`. See [shared commands](#commands) below. The checksum verifies file integrity only.

---

## Türkçe

macOS’ta uyumlu HP tarayıcılarla USB üzerinden belge tarayın. Önizlemede sayfaları döndürüp silebilir, çok sayfalı PDF veya tek sayfalık JPEG ve PNG dosyaları kaydedebilirsiniz. Ek sürücü veya internet bağlantısı gerekmez.

**HP Deskjet Ink Advantage 2060 K110 ile test edilmiştir.** A4 tarama testleri USB (03f0:9a11) üzerinden 150 ve 300 dpi ile yapıldı. Diğer HP modellerinde destek deneyseldir.

### Kurulum

1. **[Printer-Plus-1.2-universal.zip](https://github.com/erayozgr/printer-plus/releases/download/v1.2/Printer-Plus-1.2-universal.zip)** dosyasını indirin. Kaynak kod arşivleri derlenmiş uygulamayı içermez.
2. ZIP’i açıp **Printer Plus.app** dosyasını **Uygulamalar** klasörüne taşıyın. Eski sürümü değiştirmeden önce kapatın.
3. Tek bir tarayıcıyı USB ile bağlayın, cihazı açın ve Printer Plus’ı çalıştırın.

Uygulama yerel imzalıdır. Apple Developer ID imzası ve noter onayı olmadığından macOS açılışı engelleyebilir. İndirilen yazılımları açmadan önce [Apple’ın açıklamasını](https://support.apple.com/tr-tr/102445) inceleyin. İsterseniz kaynak koddan derleyebilirsiniz.

**Dil** — Printer Plus açılırken macOS bölge ayarına bakar. Türkiye seçiliyse Türkçe, diğer bölgelerde İngilizce açılır. Bölgeyi **Sistem Ayarları → Genel → Dil ve Bölge → Bölge** bölümünden değiştirdikten sonra uygulamayı yeniden açın. Sistem pencereleri macOS dilini kullanabilir. Konum izni gerekmez.

### Belge tarama

1. Belgeyi taranacak yüzü cama bakacak şekilde işaretli köşeye yerleştirin. A4 belgeler için 300 dpi ile başlayın.
2. Dosya türünü seçip **Tara** (⌘R) düğmesine basın. Önizlemede gerekirse sayfayı döndürün.
3. Çok sayfalı PDF oluşturmak için her yeni belgeyi cama koyup **Sayfa ekle** düğmesine basın.
4. Kapatmadan önce **Kaydet** (⌘S) düğmesine basın. Taramalar otomatik kaydedilmez.

### Uyumluluk ve gizlilik

- macOS 14 ve üzeri hedeflenir. Testler Apple Silicon üzerinde macOS 27.3 ile yapıldı. Evrensel paketteki Intel sürümü fiziksel Intel Mac’te test edilmedi.
- HP USB arabirimi (ff/cc/00) üzerinden LEDM ile düz yataklı JPEG tarama desteği gerekir. Renk modları, 600 dpi’ye kadar çözünürlükler ve kağıt boyutları (A4, Letter, 10 × 15 cm) cihaza göre değişir.
- Yazdırma, Wi-Fi, otomatik belge besleyici, yalnızca eSCL kullanan cihazlar ve diğer markalar desteklenmez.
- Cihaz meşgulse diğer tarama uygulamalarını kapatıp kabloyu yeniden bağlayın. Sorun sürerse yazıcıyı yeniden başlatın.
- Taramalar Mac’te kalır. Uygulama ağ bağlantısı kurmaz. [Uyumluluk bildirimine](https://github.com/erayozgr/printer-plus/issues/new) model, macOS sürümü ve hata kodunu ekleyin. Belge görüntüsü, seri numarası veya ham USB günlüğü paylaşmayın.

### Derleme ve doğrulama

Xcode yüklüyken mevcut Mac için `./build.sh`, iki mimari için `./release.sh` çalıştırın. Yayın betiği çevrimdışı testleri çalıştırır, iki mimariyi ve arşivden çıkan uygulamanın imzasını doğrular. ZIP ve SHA-256 dosyaları `dist/` altında oluşturulur. Sağlama toplamı yalnızca dosya bütünlüğünü doğrular.

<a id="commands"></a>

## Commands / Komutlar

Download both release files into the same folder. İki sürüm dosyasını aynı klasöre indirin.

```sh
shasum -a 256 -c Printer-Plus-1.2-universal.zip.sha256
```

Hardware test after building. The last command starts a scan and tests temporary PDF, JPEG and PNG files. Derleme sonrası cihaz testi için son komut tarama başlatır ve geçici PDF, JPEG ve PNG dosyalarını sınar.

```sh
./build.sh
swiftc -import-objc-header Sources/USB.h Sources/Language.swift Sources/Scanner.swift Sources/Capabilities.swift Sources/Page.swift Tests/Probe.swift .build/USB.o -framework IOKit -o .build/probe
.build/probe
.build/probe scan
```

Protocol reference / Protokol kaynağı — [HPLIP 3.26.4](https://deb.debian.org/debian/pool/main/h/hplip/) (`data/models/models.dat`, `io/hpmud/musb.c`, `scan/sane/bb_ledm.c`).
