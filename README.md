# Mavi Saat

**Flying Employee**, Gök Adaları’ndan Külova’ya uzanan Türkçe bir 3B uçuş oyunu. Mavi Hat Havacılık için posta taşı, helikopterle kurtarmaya çık ve jetle konvoylara eşlik et.

![Gök Adaları ve Külova](docs/screenshots/kulova.png)

## İndir

| Platform | Sürüm | İndirme |
| --- | --- | --- |
| Windows x64 | 6.1.1 | [Windows EXE](https://github.com/aicommands79-debug/flying-employee/releases/download/v6.1.1/Mavi-Saat-6.1.1-windows.exe) |
| Android arm64 | 6.1.1 | [Android APK](https://github.com/aicommands79-debug/flying-employee/releases/download/v6.1.1/Mavi-Saat-6.1.1-android.apk) |
| WebGL 2 | 6.1.0 | [Web ZIP](https://github.com/aicommands79-debug/flying-employee/releases/download/v6.1.0/Mavi-Saat-6.1.0-web.zip) |

Windows EXE doğrudan çalıştırılır. EXE’nin dijital imzası yoktur. Android APK test anahtarıyla imzalıdır ve Android 7.0 veya üzeri arm64 cihazlar içindir. Web ZIP’ini HTTPS veya localhost üzerinden sunun. [Tüm sürümler](https://github.com/aicommands79-debug/flying-employee/releases) · [6.1.1 SHA-256](https://github.com/aicommands79-debug/flying-employee/releases/download/v6.1.1/Mavi-Saat-6.1.1-SHA256SUMS.txt)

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

**Kontroller** panelini ana menüden, duraklatma ekranından veya şirket telefonundan aç. Seçimler anında uygulanır ve kaydedilir. **Bu sekmeyi sıfırla** düğmesi seçili sekmenin varsayılanlarını geri getirir.

- **Klavye ve fare** — 35 eylem için üç atama yuvası. Yürüyüş ve uçuş yönleri ayrı atanır. Aynı anda kullanılabilen iki eylem çakışırsa menü değişimi onaylamanı ister.
- **Gamepad** — Eylem başına iki düğme ya da eksen ataması. Hareket ve kamera için ayrı ölü bölgeler, kamera hassasiyeti, üç tepki eğrisi ve bağlı kumandayı gösteren canlı çubuk testi.
- **Uçuş ve kamera** — Yatay/dikey hassasiyet, ters eksenler, gaz adımı ve fare hassasiyeti. İtki, fren, koşma, kalkan ve jet hava freni basılı tutularak veya tek basışla açılıp kapatılabilir.
- **Dokunmatik** — Joystick tarafı, joystick ve düğme boyutu, opaklık, ölü bölge, tepki eğrisi ve kamera hassasiyeti. Yedi oyun durumu için düğme sırası önizlemeyle düzenlenebilir.

![Tuş atama paneli](docs/screenshots/control-bindings.png)

Varsayılan klavye ve fare kontrolleri aşağıdadır.

| Durum | Klavye ve fare |
| --- | --- |
| Uçak ve jet | `W/S` irtifa, `A/D` dönüş, `Space` itki, `Shift` yavaşla, `K` veya sol tık ateş, `X` jet hava freni |
| Helikopter | `W/S` ileri/geri, `A/D` dönüş, `R` veya `Space` yüksel, `C` alçal, `Z` sabit uçuş |
| Yaya | `WASD` yürü, fare veya `Q/R` kamera, `Shift` koş, `E` etkileşim ya da in/bin, `F` görev, `Tab` telefon |

Dokunmatikte joystick hareketi yönetir. Düğmeler kullandığın araca ve göreve göre değişir. `Esc`, bilgisayarda menülerden geri dönmek için kullanılabilir.

## Kaynaktan çalıştırma

Depodaki `project.godot` dosyasını Godot 4.7.2’nin standart sürümünde aç ve `F5` tuşuna bas. Paket üretmek için ilgili Godot export şablonunu kur. Android ayrıca JDK 17 ve Android SDK ister. `build` ve `build/web` klasörlerini önceden oluştur.

```sh
godot --headless --path . --export-release "Windows Desktop" build/Mavi-Saat.exe
godot --headless --path . --export-debug Android build/Mavi-Saat-Android.apk
godot --headless --path . --export-release Web build/web/index.html
```

Ayarlar ve rekorlar `user://mavi_saat.cfg`, şirket ilerlemesi `user://mavi_saat_company.cfg` içinde tutulur. 6.1.0’dan gelen ayarlar ve rekorlar korunur. Yeni kontrol ayarları varsayılanlarla başlar.

## Doğrulama

Windows paketi, 21 görevlik sefer, bot yarışı ve sonsuz uçuş testleri geçti. Kontrol testinde yeniden atama, çakışma, varsayılanlara dönüş ve kayıt sonrası yeniden açılış doğrulandı. Dokunmatik düzen Android emülatöründe, gamepad düğme ve eksenleri simüle edilmiş girişle sınandı.

## English summary

Mavi Saat is a Turkish-language 3D flight adventure built with Godot 4.7.2. Fly courier and rescue missions across sky islands and the Külova basin, race bots, or try endless flight. Version 6.1.1 adds keyboard, mouse and gamepad remapping, flight and camera tuning, and editable touch layouts.

## Lisans

Oyun kodu, sahneler, sesler ve görseller için açık kaynak lisansı verilmemiştir. Tüm hakları saklıdır. Godot Engine ve üçüncü taraf bileşenleri için [THIRD_PARTY_NOTICES.txt](THIRD_PARTY_NOTICES.txt) dosyasına bakın.
