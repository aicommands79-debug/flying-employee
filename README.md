# Mavi Saat

**Flying Employee** — Gökyüzü Postası'nın 3D uçuş ve şirket macerası.

[![Release](https://img.shields.io/github/v/release/aicommands79-debug/flying-employee?display_name=release&label=s%C3%BCr%C3%BCm)](https://github.com/aicommands79-debug/flying-employee/releases)
[![Godot](https://img.shields.io/badge/Godot-4.7.2-478CBF?logo=godotengine&logoColor=white)](https://godotengine.org/)
[![Platform](https://img.shields.io/badge/platform-Windows%20%7C%20Android-2ea44f)](#indir)

![Mavi Saat ana ekranı](docs/screenshots/title.png)

**Mavi Saat**, yüzen adaların üzerinde geçen Türkçe bir 3D uçuş oyunudur. Gökyüzü Postası'nda çalışan bir pilot olarak şirket görevlerine çık, adalar arasında yarış, sonsuz uçuşta sınırlarını zorla. Klavye/fare ve dokunmatik ekran desteklenir; kontrol şemasını oyun içinden istediğin an değiştirebilirsin.

<details>
<summary><strong>English summary</strong></summary>

Mavi Saat (repository: Flying Employee) is a Turkish-language 3D flight adventure built with Godot 4.7. Fly over floating islands, take on courier and rescue missions for Gökyüzü Postası, race against bots, or survive the endless flight mode. Keyboard/mouse and touch controls are supported, and the control scheme can be switched at any time from the Controls screen.

</details>

## Özellikler

- **Üç oyun modu:** Hikâye (şirket görevleri), Botlarla Yarış (3 parkur) ve Sonsuz Uçuş.
- **Şirket macerası:** Üs, hangar, telefon/mesajlar, sözleşmeler, çanta ve envanter, itibar, uçak satın alma.
- **Farklı hava araçları:** Uçak, jet ve helikopter; her birinin kendine özgü kontrol ve görevleri.
- **Görev çeşitliliği:** Kargo teslimatı, kurtarma, yangın müdahalesi, gizli teslimat ve jet eskortu.
- **Yarış modu:** 3 parkur, 2 rakip pilot, parkur başına ayrı en iyi süre kaydı.
- **Sonsuz Uçuş:** Kapılardan geç, gövde bütünlüğünü koru, rekorunu geliştir.
- **Çift kontrol şeması:** Klavye/fare veya dokunmatik; ilk açılışta seçilir, sonradan değiştirilebilir.
- **Türkçe arayüz ve 1280×720 çözünürlük.**

## İndir

| Platform | Dosya | Not |
| --- | --- | --- |
| **Windows** | [Mavi-Saat-5.1.0-windows.exe](https://github.com/aicommands79-debug/flying-employee/releases/download/v5.1.0/Mavi-Saat-5.1.0-windows.exe) | Tek dosya, kurulum gerekmez |
| **Android** | [Mavi-Saat-5.1.0-android.apk](https://github.com/aicommands79-debug/flying-employee/releases/download/v5.1.0/Mavi-Saat-5.1.0-android.apk) | arm64-v8a, debug imzalı test APK |

Tüm sürümler: [github.com/aicommands79-debug/flying-employee/releases](https://github.com/aicommands79-debug/flying-employee/releases)

> **Android notu:** APK, debug anahtarıyla imzalanmıştır; telefonlara kurulabilir ancak Play Store'a yüklenemez. Yalnızca `arm64-v8a` cihazlar içindir. Kurmak için bilinmeyen kaynaklardan uygulama yükleme iznini açmanız gerekir.
>
> **Windows notu:** EXE imzasızdır; Windows SmartScreen ilk çalıştırmada uyarı gösterebilir. “Daha fazla bilgi” → “Yine de çalıştır” ile açabilirsiniz.

## Ekran görüntüleri

| Yarış — dokunmatik | Şirket uçuşu — dokunmatik |
| --- | --- |
| ![Yarış modu](docs/screenshots/race-touch.png) | ![Şirket uçuşu](docs/screenshots/company-flight-touch.png) |
| **Kontrol seçimi** | **Çanta ve envanter** |
| ![Kontrol seçimi](docs/screenshots/control-prompt.png) | ![Çanta](docs/screenshots/inventory.png) |

## Kontroller

### Bilgisayar — yarış ve sonsuz uçuş

| Tuş | İşlev |
| --- | --- |
| `W` / `S` veya `↑` / `↓` | İrtifa |
| `A` / `D` veya `←` / `→` | Dönüş |
| `Space` | İtki |
| `Shift` | Fren / yavaşla |
| `R` | Yeniden başlat |
| `Esc` | Duraklat |
| `M` | Sesi aç/kapat |
| `F11` | Tam ekran |

### Bilgisayar — şirket modu, yaya

| Tuş | İşlev |
| --- | --- |
| `WASD` | Yürü |
| Fare / `Q` / `R` | Kamerayı çevir |
| `Shift` | Koş |
| `E` | Etkileşim / araca bin / in |
| `F` | Görev / eylem |
| `Tab` | Telefon |
| Sol tık / sağ tık | Saldır / savun |
| `1` / `2` / `3` | Silah kuşan |
| `G` / `H` | Alet / yiyecek |

### Bilgisayar — şirket uçağı, jet ve helikopter

| Araç | Tuşlar |
| --- | --- |
| Uçak / jet | `W`/`S` irtifa, `A`/`D` dönüş, `Space` itki, `Shift` yavaşla, `E` in/bin, `F` görev, fare tekerleği veya `+`/`-` gaz |
| Jet ek | `X` hava freni |
| Helikopter | `W`/`S` ileri/geri, `A`/`D` dönüş, `R` veya `Space` yüksel, `C` alçal, `Shift` hassas uçuş, `Z` hover, `E` in/bin, `F` görev |

### Dokunmatik

- **Sol joystick:** Yön ve hareket.
- **Sağdaki bağlama duyarlı düğmeler:**
  - Yarış: **İtki**, **Fren**, **Duraklat**
  - Yaya: **Etkileşim**, **Görev**, **Saldır**, **Savun**, **Alet**, **Erzak**, **Silah 1/2/3**
  - Uçak/jet: **İtki**, **Fren**, **Gaz +/−**, **İn**, **Görev**
  - Helikopter: **Yukarı**, **Aşağı**, **Hover**, **Fren**, **İn**, **Görev**
- **Kamera:** Yaya modda ekranı sürükleyerek çevir.
- **Kontrol değiştirme:** Başlık ekranındaki veya duraklatma menüsündeki **Kontroller** bölümü.

## Oyun modları

- **Hikâye:** Gökyüzü Postası'nın üssünde başla; telefon mesajlarını oku, sözleşme seç, çantandaki ekipmanı yönet, uçak satın al ve görevleri tamamla.
- **Botlarla Yarış:** Üç parkurda iki rakip pilotla yarış. Her parkurun en iyi süresi ayrı saklanır.
- **Sonsuz Uçuş:** Kapıları geçerek ilerle; gövde bütünlüğü tükenirse uçuş sona erer. En iyi mesafen kaydedilir.

## Kaynaktan çalıştırma

Gereksinimler:

- [Godot Engine 4.7.2](https://godotengine.org/download) (standart sürüm)
- Windows ve Android dışa aktarma şablonları (build almak için)
- Android build için JDK 17 ve Android SDK

Çalıştırma:

1. Godot 4.7.2'yi aç.
2. **Import** ile bu depodaki `project.godot` dosyasını seç.
3. Projeyi aç ve `F5` ile çalıştır.

Komut satırından:

```bash
godot --path .
```

## Build alma

`export_presets.cfg` içindeki çıktı yolları `build/` klasörüne ayarlıdır. `build/` git tarafından yok sayılır.

```bash
# Windows (release)
godot --headless --path . --export-release "Windows Desktop" build/Mavi-Saat.exe

# Android (debug APK)
godot --headless --path . --export-debug "Android" build/Mavi-Saat-Android.apk
```

Android preset'i şu anda:

- Paket adı: `com.gokyuzupostasi.mavisaat`
- Mimari: `arm64-v8a`
- Yön: yatay
- Min SDK: 24, hedef SDK: 36
- İmza: debug anahtarı

Kendi yayınınız için paket adını ve keystore ayarlarını değiştirin.

## Kayıt dosyası

Oyun ilerlemesi, parkur rekorları, ses ayarı ve kontrol şeması şurada saklanır:

```text
user://mavi_saat.cfg
```

- **Windows:** `%APPDATA%\Godot\app_userdata\Mavi Saat\mavi_saat.cfg`
- **Android:** uygulamanın özel veri klasörü

Sıfırdan başlamak için bu dosyayı silmek yeterlidir; ilk açılış kontrol seçimi ekranı yeniden görünür.

## Sistem gereksinimleri

| | Minimum |
| --- | --- |
| **Windows** | Windows 10/11 64-bit, OpenGL 3.3 uyumlu GPU, 4 GB RAM, ~150 MB disk |
| **Android** | Android 7.0 (API 24) veya üzeri, arm64 cihaz, OpenGL ES 3.0, ~100 MB boş alan |

Oyun 1280×720 referans çözünürlükte çalışır ve ekranı oranını koruyarak ölçekler. Android'de yatay kullanım gerekir.

## Bilinen sınırlamalar

- Android APK debug imzalıdır ve yalnızca `arm64-v8a` içindir; Play Store sürümü değildir.
- Windows EXE imzasız olduğu için SmartScreen uyarısı gösterebilir.
- Oyun ve arayüz şu anda yalnızca Türkçedir.
- Çok oyunculu çevrim içi mod yoktur; yarış rakipleri yerel yapay zekâdır.
- Dokunmatik kontroller yatay ekran için tasarlanmıştır.

## Lisans

Bu depodaki oyun kodu, sahneler, sesler ve görseller için açık kaynak lisansı verilmemiştir; **tüm hakları saklıdır**. İzinsiz yeniden dağıtım veya ticari kullanım için GitHub üzerinden iletişime geçin.

Godot Engine ve oyunla birlikte gelen üçüncü taraf bileşenler kendi lisansları altındadır. Ayrıntılar için [THIRD_PARTY_NOTICES.txt](THIRD_PARTY_NOTICES.txt) dosyasına bakın.

## Teşekkürler

- [Godot Engine](https://godotengine.org/) 4.7.2
- Oyunun tasarımı, kodu ve içeriği: [aicommands79-debug](https://github.com/aicommands79-debug)
