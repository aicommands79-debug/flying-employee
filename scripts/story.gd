extends RefCounted

const PILOTS := ["Narin", "Bora"]

const CHAPTERS := [
	{
		"eyebrow": "BÖLÜM 1 / 3 · KIYI FENERİ",
		"title": "Kıyı sustu",
		"speaker": "Narin · Kıyı postacısı",
		"body": "Ana fener söndüğünden beri aşağı adalar ışık alamıyor. Bora son ışık kapsülünü Ay Arşivi’ne yetiştirmek için posta yarışının başlatılmasını istiyor. Kıyıya bir parça ışık ayırırsan ilk işaretçileri yeniden yakabiliriz.",
		"choices": [
			{"title": "Işığı kıyıyla paylaş", "detail": "İtki %72. Topladığın kristaller kıyıdaki küçük fenerleri besler."},
			{"title": "Kapsülü yarışa sakla", "detail": "İtki %100. Bora ve Narin de yarış ayarında kalkar."},
		],
		"plans": [
			{"start_charge": 0.72, "skip_hazards": 0, "rival_scale": 0.96, "radio": "NARİN · Kıyı hattı açık"},
			{"start_charge": 1.00, "skip_hazards": 0, "rival_scale": 1.03, "radio": "BORA · Arşive kadar yarışıyoruz"},
		],
		"prompt": {
			"body": "Narin: Aşağıda bir fener hâlâ cevap veriyor. Sinyalini bağlayabilir misin?",
			"accept": "Feneri bağla", "decline": "İtkiyi koru",
		},
		"debrief_title": "Rüzgârın haberi var",
		"debrief_speaker": "Bora · Arşiv kuryesi",
		"debrief_body": "Kıyı geçildi. Rüzgâr Geçidi’nin ölçüm düğümleri donmuş. Hız hattını açabiliriz ama adalardan gelen bir çağrı daha var.",
		"debrief_aid": "Kıyıda bir ışık yeniden yandı. Onu izleyen kayıkçılar Rüzgâr Geçidi’nin ölçüm düğümlerinin sustuğunu haber verdi.",
	},
	{
		"eyebrow": "BÖLÜM 2 / 3 · RÜZGÂR GEÇİDİ",
		"title": "Geçit uyanıyor",
		"speaker": "Ada · Geçit gözcüsü",
		"body": "Eski dengeleyicilerin ikisi hâlâ çalışıyor. Kapsülden enerji verirsen ilk iki türbülans cebini dağıtırlar. Enerjiyi yedekte tutarsan geçidi kendi itkinle ve açık türbülanslarla aşacaksın.",
		"choices": [
			{"title": "Dengeleyicilere enerji ver", "detail": "İtki %56. İlk iki türbülans alanı dağılır."},
			{"title": "Açık geçitte yarış", "detail": "İtki %100. Üç türbülans alanı da etkin kalır."},
		],
		"plans": [
			{"start_charge": 0.56, "skip_hazards": 2, "rival_scale": 0.99, "radio": "ADA · Dengeleyiciler devrede"},
			{"start_charge": 1.00, "skip_hazards": 0, "rival_scale": 1.01, "radio": "ADA · Kırmızı girdaplara dikkat"},
		],
		"prompt": {
			"body": "Ada: Dış adaların rüzgâr vericisi benim frekansımı duymuyor. Kapsülden ulaşabilir misin?",
			"accept": "Vericiye ulaş", "decline": "İtkiyi koru",
		},
		"debrief_title": "Arşivin kapısı",
		"debrief_speaker": "Narin · Kıyı postacısı",
		"debrief_body": "Bora arşivin üst kubbesinden yanıt aldı. Orada ışığın kime gideceğini sen seçeceksin.",
		"debrief_aid": "Geçidin ölçüm ağı rüzgârı yeniden okuyor. Aldığımız sinyal Ay Arşivi’nin altındaki dağıtım kapısını gösterdi.",
	},
	{
		"eyebrow": "BÖLÜM 3 / 3 · AY ARŞİVİ",
		"title": "Son ışık",
		"speaker": "Bora · Arşiv kuryesi",
		"body": "Arşivin ışığını bütün küçük fenerlere bağlayabiliriz. Bir başka yol da üst kubbeyi tek güçlü kılavuz olarak yakmak. Kapsülü yere indirmeyi başarırsan bu gecenin haritasını birlikte belirleyeceğiz.",
		"choices": [
			{"title": "Fener ağını onar", "detail": "İtki %62. İlk iki türbülans dağılır. Kristaller küçük fenerleri besler."},
			{"title": "Üst kubbeyi yak", "detail": "İtki %100. Bütün türbülans alanları etkin. Üst kubbe tam güç alır."},
		],
		"plans": [
			{"start_charge": 0.62, "skip_hazards": 2, "rival_scale": 0.97, "radio": "NARİN · Fenerleri sıraya aldım"},
			{"start_charge": 1.00, "skip_hazards": 0, "rival_scale": 1.02, "radio": "BORA · Kubbenin anteni seni bekliyor"},
		],
		"prompt": {
			"body": "Narin: Kubbeye varmadan küçük fenerlerin son adreslerini yakaladım. Bunları kapsüle yazalım mı?",
			"accept": "Adresleri yaz", "decline": "İtkiyi koru",
		},
	},
]


static func opponent_names() -> PackedStringArray:
	return PackedStringArray(PILOTS)


static func briefing(chapter: int) -> Dictionary:
	var source: Dictionary = CHAPTERS[clampi(chapter, 0, CHAPTERS.size() - 1)]
	return {
		"eyebrow": source.eyebrow,
		"title": source.title,
		"speaker": source.speaker,
		"body": source.body,
		"choices": source.choices.duplicate(true),
	}


static func plan(chapter: int, choice: int) -> Dictionary:
	var source: Dictionary = CHAPTERS[clampi(chapter, 0, CHAPTERS.size() - 1)]
	return source.plans[clampi(choice, 0, 1)].duplicate()



static func radio_prompt(chapter: int, _choice: int) -> Dictionary:
	var source: Dictionary = CHAPTERS[clampi(chapter, 0, CHAPTERS.size() - 1)]
	return source.prompt.duplicate()



static func radio(chapter: int, choice: int, spark_count: int) -> String:
	if spark_count <= 0:
		return str(plan(chapter, choice).radio)
	if choice == 0:
		return "FENER KRİSTALİ ALINDI  ·  +%%40  ·  %d" % spark_count
	return "ENERJİ KRİSTALİ  ·  +%%40  ·  %d" % spark_count


static func debrief(chapter: int, choice: int, rank: int, spark_count: int, commitments: Array) -> Dictionary:
	if chapter >= CHAPTERS.size() - 1:
		return _ending(commitments)
	var restored := choice == 0 and spark_count > 0
	if not commitments.is_empty():
		var recent: Dictionary = commitments.back()
		restored = restored or bool(recent.get("relay", false))
	var source: Dictionary = CHAPTERS[clampi(chapter, 0, CHAPTERS.size() - 1)]
	var message := String(source.debrief_aid if restored else source.debrief_body)
	if rank == 1:
		message += " Bu ayağın birincisi sensin."
	return {
		"eyebrow": source.eyebrow,
		"title": source.debrief_title,
		"speaker": source.debrief_speaker,
		"body": message,
		"button": "Sonraki bölüme geç",
		"ending": "",
	}


static func _ending(commitments: Array) -> Dictionary:
	var restored := 0
	var first_places := 0
	for chapter: Dictionary in commitments:
		var relayed := bool(chapter.get("relay", false))
		var shared_crystal := int(chapter.get("choice", -1)) == 0 and int(chapter.get("sparks", 0)) > 0
		if relayed or shared_crystal:
			restored += 1
		if int(chapter.get("rank", 0)) == 1:
			first_places += 1
	var final_choice := 0
	if not commitments.is_empty():
		var finale: Dictionary = commitments.back()
		final_choice = int(finale.get("choice", 0))
	var title := "Gece nöbeti"
	var body := "Üst kubbenin ışığı limana ulaştı. Önceki uçuşlarda beslenen küçük fenerler de yanmaya devam etti. Işığın yetmediği yerlerde sen, Narin ve Bora sabaha kadar sırayla nöbet tuttunuz."
	if final_choice == 0 and restored >= 2:
		title = "Ortak ışık"
		body = "Onardığın hatlar kapsülün ışığını uzak adalara böldü. Önce kıyı, sonra geçit, en son sisin ardındaki evler yandı. Narin ve Bora dönüş rotasında ışıkları birer birer saydı."
	elif final_choice == 0:
		body = "Kapsül ışığı küçük fenerlere ayırdı. Açık kalan hatlar kıyıyı aydınlattı, öteki adalara henüz yetişemedi. Sen, Narin ve Bora geceyi eksik hatları tek tek bağlayarak geçirdiniz."
	elif first_places >= 2:
		title = "Öncü işareti"
		body = "Üst kubbe gece boyunca tek bir parlak kılavuz oldu. Ödül töreninde Bora, birincilik rotanı arşivin haritasına işledi. Bu yeni geçidin ilk posta uçuşu, senin adınla kayda geçti."
	return {
		"eyebrow": "FİNAL · AY ARŞİVİ",
		"title": title,
		"speaker": "Gökyüzü Postası · Gece kaydı",
		"body": body,
		"button": "Ana menüye dön",
		"ending": title,
	}
