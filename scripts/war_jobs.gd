extends RefCounted

# Each stop is also the title drawn over its physical prop.
static func _step(kind: String, at: String, label: String, to := "", count := 1) -> Dictionary:
	return {"kind": kind, "at": at, "label": label, "to": to, "count": count}


static func _job(chapter: int, title: String, contact: String, vehicle: String, message: String, outcome: String, steps: Array) -> Dictionary:
	var route: Array[String] = []
	for stop: Dictionary in steps:
		for key: String in [stop.at, stop.to]:
			if not key.is_empty() and not route.has(key):
				route.append(key)
	var realm := "sky" if chapter <= 3 else ("ground" if chapter <= 18 else "embers")
	var act := "Gök postası" if realm == "sky" else ("Yeryüzü" if realm == "ground" else "Küller üstünde")
	var actions := PackedStringArray()
	for stop: Dictionary in steps:
		actions.append(str(stop.label))
	return {"id": "hat-%02d" % chapter, "chapter": chapter, "realm": realm, "type": "campaign",
		"title": title, "contact": contact, "vehicle": vehicle, "zone": "%s · %s" % [act, title],
		"route": route, "range": 350, "reward": 280 + chapter * 90, "reputation": 1, "min_rep": 0,
		"summary": message.get_slice(". ", 0).trim_suffix(".") + ".", "body": message,
		"objective": " → ".join(actions), "steps": steps, "outcome": outcome, "choices": []}


static func contracts() -> Array[Dictionary]:
	return [
		_job(1, "Pazar Torbası", "selin", "", "Liman postacısı bugün izinli. Şu sarı torbada üç sokak dolusu mektup var. Rüzgâr Pisti’ndeki nöbetçi masasına bırak, torba boş dönünce akşama çay demleriz.",
			"Bir çocuk torbadan kendi çizdiği gökyüzü haritasını çıkarıp postacıya hediye etti.", [
			_step("load", "liman", "Sarı posta torbasını al"), _step("deliver", "ruzgar_pisti", "Pazar postasını dağıt")]),
		_job(2, "Su Saati", "mert", "", "Kıyı pompasının süzgeci değişecek. Atölye kasasını üs hangarından al. Kırılgan gösterge camını sarsmadan limandaki ustaya teslim et.",
			"Limandaki su saati yeniden dönmeye başladı. Kasanın iç kapağında eski bir Külova mührü var.", [
			_step("load", "base", "Filtre kasasını mühürle"), _step("deliver", "liman", "Su saatinin parçalarını bırak")]),
		_job(3, "İğnenin Ezgisi", "selin", "", "Pirinç şerit ustası, gözlemevindeki çocuk korosuna yeni bir müzik rulosu yaptı. Limanda paketi al. Teslim fişini ruloyla birlikte iade etmeyi unutma.",
			"Rulo çalarken Selin yayını kesti. «Bu şarkının ikinci sesini duyuyor musun? Aşağıdan geliyor. Külova hâlâ hayatta. Hemen aşağı iniyoruz.»", [
			_step("load", "liman", "Müzik rulosunu al"), _step("deliver", "gozlemevi", "Ruloyu çocuk korosuna bırak")]),
		_job(4, "Kör İniş", "selin", "", "Bulut tabanının altında Külova var. Şehirler nükleer patlamalarda yandıktan sonra göç gemilerini ben kaldırdım. Geride kimse kalmadığını sanıyordum. Anteni bul ve yanıt veren sığınağı kaydet.",
			"Eski anten iki kez yanıt verdi. Suna’nın sesi yükseldi. «Göğü gerçekten görebiliyor musunuz?»", [
			_step("gate", "ruzgar", "Bulut kırığındaki ışığı geç"), _step("scan", "sinyal", "Sığınağın çağrısını dinle"), _step("visit", "base", "Suna’yla yeryüzünde buluş")]),
		_job(5, "Son Tramvay", "narin", "turna", "Son tramvay Bakır Garı’nda mahsur kaldı. Bir kadın elindeki sarı bileti sallıyor. Turna’yı durağın üzerinde sabitle, iki yolcuyu vinçle al ve Külova’ya götür.",
			"Suna biletleri saklamanı istedi. Her teslim kağıdına artık bir yolcunun adı yazılacak.", [
			_step("hoist", "iskele", "Makinisti vinçle al"), _step("hoist", "iskele", "Sarı biletli yolcuyu al"), _step("deliver", "base", "Yolcuları Suna’ya ulaştır")]),
		_job(6, "Çift Gölge", "narin", "simsek", "İskele Birliği’nin tahliye uçağını iki Kadran avcısı çeviriyor. Şimşek’i al. Narin’in beyaz uçağına ulaş, iki avcıyı göğünden sök ve ona Kavak Şeridi’ne kadar eşlik et.",
			"Narin pistin üzerinde ilk kez telsizden güldü. «O iki gölge gitti. Artık kendi gölgemi görüyorum.»", [
			_step("duel", "ruzgar", "Kadran avcılarını uzaklaştır", "", 2), _step("escort", "ruzgar", "Narin’e Kavak Şeridi’ne eşlik et", "ruzgar_pisti")]),
		_job(7, "Perde Sesi", "mert", "", "Sığınak tiyatrosunun eski hoparlörleri rayların altına kadar ses taşıyor. Mert’in ses makarasını antende doğru tona getir. Gar sahnesinde yayını elle başlat.",
			"Perde açılınca alkış yerine kayıp yakını arayanların sesleri duyuldu. İlk cevap, bir duvarın arkasındaki kreşten geldi.", [
			_step("sync", "sinyal", "Perde frekansını ayarla"), _step("visit", "iskele", "Gar sahnesinde yayını aç")]),
		_job(8, "Çanboynuz", "narin", "turna", "Eski biyolojik cephede boynuzları çan gibi öten devler büyüdü. Bir yavru Fosil Ovası’nda sürüden ayrıldı. Sesini kaydet, ardından Turna’nın çağrı lambasıyla onu yerleşimden uzaklaştır.",
			"Yavru Kehribar Çanağı’na ulaşıp başını eğdi. Kaydettiğin ses, müzik rulosundaki ikinci sese benziyor.", [
			_step("scan", "enkaz", "Yavrunun çan sesini kaydet"), _step("lure", "enkaz", "Çanboynuz’u Kehribar’a çağır", "ruzgar")]),
		_job(9, "Gece Nöbeti", "selin", "", "Külova hemşirelerinin lambaları bitmek üzere. Barajdan el fenerlerini al. Karartma koridorunun mavi halkasından geçip kasayı sığınağa indir.",
			"İlk doğum gece yarısı gerçekleşti. Nöbet defterine çocuğun gölgesini çizen hemşire senden bir pul istedi.", [
			_step("load", "liman", "Hemşirelerin fenerlerini al"), _step("gate", "ruzgar_pisti", "Karartma koridorunu geç"), _step("deliver", "base", "Nöbet çantasını teslim et")]),
		_job(10, "Savak Bekçileri", "mert", "", "Kadran’ın güvenlik dronları Turna Barajı’nın tahliye kapısını tutuyor. Sete in, kapının çevresini temizle ve su nöbetini kasabanın kontrolüne ver.",
			"Savak açıldı. Rayların üzerindeki su çekilirken iki köyün birbirine yürüyerek ulaşabildiği ortaya çıktı.", [
			_step("guard", "liman", "Savak masasını güvene al", "", 2), _step("sync", "liman", "Eski su saatini eşleştir")]),
		_job(11, "Yitik İsimler", "selin", "", "Camova’daki arşivde göçe kabul edilmeyen ailelerin defteri var. Yaya olarak arşivciden al. Suna’nın elindeki sarı biletlerle Külova’da karşılaştır.",
			"Defterde Selin’in ilk geminin kapasitesini aşarak otuz yedi kişiyi daha kurtardığı yazıyor. Son sayfada kendi kızının bilet numarası var.", [
			_step("visit", "gozlemevi", "Arşivciden defteri al"), _step("visit", "base", "Sarı biletleri isimlerle eşleştir")]),
		_job(12, "Cam Güneş", "mert", "simsek", "Kadran’ın insansız nükleer taşıyıcısı eski savaş emrini tekrar ediyor. Şimşek’le refakatçisini uzaklaştır. Arşivdeki yolcu çağrısını taşıyıcıya dinlet, onu boş tuz düzlüğüne kadar takip et.",
			"Cam Güneş boş düzlükte sessizce durdu. Çocuk korosunun sesi ilk kez bir bombanın uçuş günlüğüne girdi.", [
			_step("duel", "sinyal", "Taşıyıcının refakatçisini uzaklaştır"), _step("scan", "sinyal", "Yolcu çağrısını aktar"), _step("escort", "sinyal", "Cam Güneş’i boş düzlüğe izle", "ruzgar")]),
		_job(13, "Tuz Yolu", "narin", "turna", "Çanboynuz sürüsü kirlenmiş havuzların kıyısında. Yavrunun sesini kullanarak onu Turna Barajı’na çağır. Su noktasında sürünün uzak cevabını dinle.",
			"Baraj kıyısında yavru ilk kez annesini gördü. İki boynuz aynı anda öttüğünde gökteki karanlık bir şey cevap verdi.", [
			_step("lure", "ruzgar", "Yavruya temiz su yolunu göster", "liman"), _step("scan", "liman", "Sürünün cevabını dinle")]),
		_job(14, "Çatılarda Üç Fener", "narin", "turna", "Kavisli çatılardaki üç işaret akıntıda birbirinden koptu. Turna’yla her fenerin üzerinde sabit kal, evleri su alan üç kişiyi sırayla vinçle kurtar.",
			"Üç fener şimdi aynı pencerenin önünde yanıyor. Suna boşalan çatıları haritadan tek tek sildi.", [
			_step("hoist", "liman", "İlk çatıdaki fenerciyi al"), _step("hoist", "ruzgar_pisti", "İkinci çatıdaki ustayı al"), _step("hoist", "iskele", "Üçüncü çatıdaki çocuğu al"), _step("deliver", "base", "Aileleri Suna’ya teslim et")]),
		_job(15, "Kızıl Makas", "narin", "simsek", "Kadran avcıları iki ayrı koldan Bakır Garı’na geliyor. Camova’daki öncüyle çarpış, ardından istasyon üzerinde kalan kanadı dağıt. Narin ray makasını açık tutacak.",
			"Kadran’ın son avcısı sisin içinde kayboldu. Gar saatinin akrebi on üç yıldır ilk kez yeniden hareket etti.", [
			_step("duel", "gozlemevi", "Camova’daki öncüyü durdur"), _step("duel", "iskele", "Garın üzerindeki kanadı dağıt", "", 2)]),
		_job(16, "Rayların Hafızası", "mert", "", "Eski trenin her vagonu başka bir mahallenin adını taşıyor. Garın sahra makasını yerinde aç. Uçağına dön, yolcu trenine sığınak kavşağına kadar havadan yol göster.",
			"Tren Külova’ya vardığında sarı biletli kadın otuz yıldır görmediği kardeşinin adını bir vagonun üzerinde okudu.", [
			_step("visit", "iskele", "Sahra makasını elle aç"), _step("rail", "iskele", "Yolcu trenine refakat et", "base")]),
		_job(17, "Yukarı Bakan Kapı", "mert", "", "Rasathanenin göğe bakan aynalarını uyandır. Eski iki istasyon da aynı tonu duyunca bulut asansörünün ışıkları açılacak. Geçidi boş bir uçuşla sına.",
			"Rayın iki yanında mavi ışıklar yandı. Selin konvoyun son arabasına kendi posta armasını astı.", [
			_step("sync", "gozlemevi", "Birinci aynayı eşleştir"), _step("sync", "sinyal", "İkinci aynayı eşleştir"), _step("gate", "ruzgar_pisti", "Asansör koridorunu sına")]),
		_job(18, "Son Kafile", "selin", "simsek", "Sığınağın kapıları son kez açık. Üç nakliye uçağını Kavak Şeridi’ne götür. Peşlerindeki avcıları dağıt ve en yavaş gemiyle birlikte bulut kapısının ışığına tırman.",
			"Son gemi de bulutları aştı. Yukarıdan is kokusu geliyor. Gök adalarının fenerleri yanmıyor; adaların kendisi yanıyor.", [
			_step("convoy", "base", "Kafileyi Kavak Şeridi’ne götür", "ruzgar_pisti", 3), _step("duel", "ruzgar_pisti", "Kafilenin peşindeki avcıları durdur", "", 2), _step("ascent", "ruzgar_pisti", "Son nakliyeyle göğe tırman", "gozlemevi", 3)]),
		_job(19, "Yanmış İskele", "narin", "simsek", "Gök adalarının üstünde güneş yerine yabancı gemiler duruyor. Direniş kendilerine Sönük Koro diyen saldırganların iki keşif gemisini işaretledi. Kafileye güvenli bir iniş alanı aç.",
			"Direniş, iskelede bulabildiği son beyaz çarşafı piste serdi. Nakliyelerin üçü de indi.", [
			_step("duel", "iskele", "Sönük Koro keşif kolunu durdur", "", 2), _step("escort", "iskele", "Son nakliyeyi Üs Hangarı’na götür", "base")]),
		_job(20, "Külün İçinde", "mert", "turna", "Rüzgâr Pisti’nde eski komşuların hâlâ direniyor. İşaretçiyi vinçle çek, üsse bırak ve iskele sığınağının kapısındaki Koro dronlarını yaya olarak uzaklaştır.",
			"İşaretçi avucuna çatlamış bir posta pulu bıraktı. «Selin seni bekliyor. Her teslimde olduğu gibi.»", [
			_step("hoist", "ruzgar_pisti", "Direniş işaretçisini vinçle al"), _step("deliver", "base", "Yaralıyı direnişe bırak"), _step("guard", "iskele", "Sığınak kapısını geri al", "", 3)]),
		_job(21, "Posta Defteri", "selin", "", "Kurumuş mürekkepli defter Doğu İskelesi’nde. Onu alıp ilk uçuşunun ilan edildiği hangara götür. Selin kapıda seni bekliyor.",
			"Selin son teslimi imzaladı. Defteri, isimlerin üzerine kül düşmesin diye iki eliyle kapattı. Mavi Hat’ın bir sonraki sayfasını artık sen açacaksın.", [
			_step("visit", "iskele", "Son posta defterini al"), _step("farewell", "base", "Selin’le son kez konuş")]),
	]
