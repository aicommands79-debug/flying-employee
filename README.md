# Mavi Saat

**Flying Employee**, Gök Adaları’ndan Külova’ya uzanan Türkçe bir 3B uçuş oyunu. Mavi Hat Havacılık için posta taşı, helikopterle kurtarmaya çık ve jetle konvoylara eşlik et.

![Gök Adaları ve Külova](docs/screenshots/kulova.png)

## İndir

| Platform | Mavi Saat 6.1.0 |
| --- | --- |
| Windows x64 | [Windows ZIP](https://github.com/aicommands79-debug/flying-employee/releases/download/v6.1.0/Mavi-Saat-6.1.0-windows.zip) |
| Android arm64 | [Android APK](https://github.com/aicommands79-debug/flying-employee/releases/download/v6.1.0/Mavi-Saat-6.1.0-android.apk) |
| WebGL 2 | [Web ZIP](https://github.com/aicommands79-debug/flying-employee/releases/download/v6.1.0/Mavi-Saat-6.1.0-web.zip) |

Windows ZIP’ini çıkarıp içindeki EXE’yi açın. EXE’nin dijital imzası yoktur. Android APK test anahtarıyla imzalıdır ve Android 7.0 veya üzeri arm64 cihazlar içindir. Web ZIP’ini HTTPS veya localhost üzerinden sunun. [Tüm sürümler](https://github.com/aicommands79-debug/flying-employee/releases) · [SHA-256](https://github.com/aicommands79-debug/flying-employee/releases/download/v6.1.0/Mavi-Saat-6.1.0-SHA256SUMS.txt)

## Oyun modları

- **Hikâye** — 21 bölüm ve 22 ara sahne. Şirket telefonundan görev al, uçak veya helikopter kullan, hava düellolarına gir ve iniş alanlarını yaya keşfet. Görev kazancıyla filonu geliştir.
- **Botlarla Yarış** — Üç parkurda iki rakip pilotla yarış. En iyi süren her parkur için kaydedilir.
- **Sonsuz Uçuş** — Üretilen yeni sektörlerde kapılardan geç ve mesafe rekorunu geliştir.

## Grafik ayarları

**Grafik** panelini ana menüden, duraklatma ekranından veya şirket telefonundan aç. 3B çözünürlük, gölgeler, atmosfer, kare hızı ve FPS göstergesi değişiklikleri anında uygulanır ve kaydedilir.

Android’de **Otomatik**, Windows’ta **Yüksek**, Web’de **Orta** varsayılandır. Otomatik ayar, cihazın belleği ve çekirdek sayısıyla Düşük ya da Orta’yı seçer. İlk dört saniyelik oynanış ölçümü kare başına 22 ms’yi aşarsa Orta’dan Düşük’e iner.

![Android grafik paneli](docs/screenshots/graphics-android.png)

Dört sahnenin üç kalite ön ayarındaki görüntüleri yan yana gösterilir. [Grafik karşılaştırması](docs/screenshots/graphics-comparison.jpg)

## Kontroller

| Durum | Klavye ve fare |
| --- | --- |
| Uçak ve jet | `W/S` irtifa, `A/D` dönüş, `Space` itki, `Shift` yavaşla, `K` veya sol tık ateş, `X` jet hava freni |
| Helikopter | `W/S` ileri/geri, `A/D` dönüş, `R` veya `Space` yüksel, `C` alçal, `Z` sabit uçuş |
| Yaya | `WASD` yürü, fare veya `Q/R` kamera, `Shift` koş, `E` etkileşim ya da in/bin, `F` görev, `Tab` telefon |

Dokunmatikte sol joystick hareketi yönetir. Sağdaki düğmeler kullandığın araca ve göreve göre değişir. Kontrol şemasını **Kontroller** menüsünden değiştirebilirsin.

## Kaynaktan çalıştırma

Depodaki `project.godot` dosyasını Godot 4.7.2’nin standart sürümünde aç ve `F5` tuşuna bas. Paket üretmek için ilgili Godot export şablonunu kur. Android ayrıca JDK 17 ve Android SDK ister. `build` ve `build/web` klasörlerini önceden oluştur.

```sh
godot --headless --path . --export-release "Windows Desktop" build/Mavi-Saat.exe
godot --headless --path . --export-debug Android build/Mavi-Saat-Android.apk
godot --headless --path . --export-release Web build/web/index.html
```

Ayarlar ve rekorlar `user://mavi_saat.cfg`, şirket ilerlemesi `user://mavi_saat_company.cfg` içinde tutulur. 6.0 kayıt dosyasıyla açılış ve ayar geçişi test edildi.

## Doğrulama

Windows paketi, 21 görevlik sefer, bot yarışı ve sonsuz uçuş testleri geçti. Android emülatöründe kalite geçişi, yeniden açıldığında ayarın korunması ve varsayılanlara dönüş doğrulandı. Chrome’da WebGL 2 ve grafik ayarının sayfa yenilendikten sonra korunması doğrulandı. Fiziksel Android cihazdaki performans henüz ölçülmedi.

## English summary

Mavi Saat is a Turkish-language 3D flight adventure built with Godot 4.7.2. Fly courier and rescue missions across sky islands and the Külova basin, race bots, or try endless flight. Version 6.1 adds configurable graphics, an adaptive Android preset, and a live FPS display.

## Lisans

Oyun kodu, sahneler, sesler ve görseller için açık kaynak lisansı verilmemiştir. Tüm hakları saklıdır. Godot Engine ve üçüncü taraf bileşenleri için [THIRD_PARTY_NOTICES.txt](THIRD_PARTY_NOTICES.txt) dosyasına bakın.
