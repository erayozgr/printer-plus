# Printer Plus

USB üzerinden HP tarayıcılarla belge taramak için Türkçe macOS uygulaması. Taramaları çok sayfalı PDF, JPEG veya PNG olarak kaydedebilir, önizlemede sayfaları döndürebilir ve silebilirsiniz. Ek sürücü veya internet bağlantısı gerekmez.

**HP Deskjet Ink Advantage 2060 K110 ile test edilmiştir.** Diğer HP modellerinde destek deneyseldir.

[Mac için indir](https://github.com/erayozgr/printer-plus/releases/latest) · [Uyumluluk bildir](https://github.com/erayozgr/printer-plus/issues/new)

## Uyumluluk

| Cihaz veya özellik | Durum |
| --- | --- |
| HP Deskjet Ink Advantage 2060 K110 (03f0:9a11) | USB üzerinden A4, 150 ve 300 dpi ile test edildi |
| Diğer HP modelleri | LEDM üzerinden düz yataklı JPEG tarama sunan cihazlar otomatik algılanır. Model bazında doğrulanmadı |
| macOS | 14 ve üzeri hedeflenir. Test ortamı macOS 27.3, Apple Silicon |
| Intel Mac | Evrensel pakete dahildir. Fiziksel Intel Mac üzerinde test edilmedi |
| Diğer markalar, yalnızca eSCL kullanan cihazlar, Wi-Fi, otomatik belge besleyici ve yazdırma | Desteklenmez |

Uygulama HP USB tarama arabirimini (ff/cc/00) arar. Cihazın LEDM üzerinden bildirdiği renk modlarını, çözünürlükleri ve cam boyutunu kontrol eder. 600 dpi’ye kadar kare piksel çözünürlükleri ve cama sığan A4, Letter veya 10 × 15 cm seçenekleri gösterilir. Bağlı cihazın uygun bir JPEG modu sunması gerekir. Aynı anda tek HP tarayıcı bağlayın.

## Kurulum

1. GitHub deposunun **Releases** bölümünden `Printer-Plus-1.1-universal.zip` dosyasını indirin. **Source code** arşivi derlenmiş uygulamayı içermez. Hazır paket için Xcode gerekmez.
2. ZIP dosyasını açın ve **Printer Plus.app** dosyasını **Uygulamalar** klasörüne taşıyın.
3. Uygulamayı açın. Bu sürüm yerel imzalıdır. Apple Developer ID imzası ve noter onayı yoktur. macOS açılışı engelleyebilir. [Apple’ın uygulama güvenliği açıklamasını](https://support.apple.com/tr-tr/102445) inceleyin. Kaynağından emin değilseniz uygulamayı açmayın. Alternatif olarak aşağıdaki adımlarla kaynak koddan derleyebilirsiniz.

İsteğe bağlı bütünlük kontrolü için aynı sürümün `.sha256` dosyasını da indirip iki dosyanın bulunduğu klasörde `shasum -a 256 -c Printer-Plus-1.1-universal.zip.sha256` çalıştırın. Bu kontrol geliştiricinin kimliğini doğrulamaz.

## Kullanım

1. Yazıcıyı USB ile bağlayıp açın. Printer Plus.app dosyasını çalıştırın.
2. Belgeyi taranacak yüzü cama bakacak şekilde işaretli köşeye yerleştirin. A4 belgelerde 300 dpi önerilir.
3. **Tara** (⌘R) düğmesine basın. Önizlemede gerekirse sayfayı döndürün.
4. Çok sayfalı belgelerde PDF seçin, belgeyi değiştirip **Sayfa ekle** düğmesine basın. JPEG ve PNG tek sayfalıdır.
5. **Kaydet** (⌘S) ile konumu seçin. Kapatmadan önce kaydedin. Uygulama taramaları otomatik kaydetmez.

Bağlantı hatasında tarayıcıyı kullanan diğer uygulamaları kapatın ve USB kablosunu tekrar bağlayın. Yarıda kalan bir taramadan sonra cihaz meşgul kalırsa yazıcıyı yeniden başlatın.

## Gizlilik ve hata bildirimi

Taramalar Mac üzerinde işlenir. Uygulama ağ bağlantısı kurmaz. Hata bildirimine model, macOS sürümü ve hata kodunu ekleyin. Seri numarası, belge görüntüsü ve ham USB günlüklerini paylaşmayın.

## Geliştirme

Xcode ile proje klasöründe `./build.sh` çalıştırın. macOS 14 ve üzeri hedeflenir. Derleme yerel işlemci mimarisinde yapılır ve uygulama yerel olarak imzalanır.

Intel ve Apple Silicon için `./release.sh` çalıştırın. Betik USB yanıt testini çalıştırır, iki mimariyi ve arşivden çıkan uygulamanın yerel imzasını doğrular. ZIP ve SHA-256 dosyalarını `dist/` altında üretir.

Protokol bilgisi için [HPLIP 3.26.4](https://deb.debian.org/debian/pool/main/h/hplip/) paketindeki data/models/models.dat, io/hpmud/musb.c ve scan/sane/bb_ledm.c incelendi. Uygulama bu pakete bağlı değildir.

Derlemeden sonra bağlantısız test için aşağıdaki komutları çalıştırın.

```sh
swiftc -import-objc-header Sources/USB.h Sources/Scanner.swift Sources/Capabilities.swift Tests/Protocol.swift .build/USB.o -framework IOKit -o .build/protocol
.build/protocol
```

Gerçek cihaz testi için aşağıdaki komutları kullanın. Son komut cihazın desteklediği varsayılan ayarlarla tarama yapar ve geçici dosyada PDF, JPEG ve PNG çıktılarını sınar.

```sh
swiftc -import-objc-header Sources/USB.h Sources/Scanner.swift Sources/Capabilities.swift Sources/Page.swift Tests/Probe.swift .build/USB.o -framework IOKit -o .build/probe
.build/probe
.build/probe scan
```
