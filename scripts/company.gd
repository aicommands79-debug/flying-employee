extends RefCounted

const COMPANY_NAME := "Mavi Hat Havacılık"
const SCHEMA_VERSION := 1
const STARTER := "marti"
const OPENING_BALANCE := 320
const REPLAY_RATE := 0.45
const MAP_RANGE_SCALE := 1.32
const RANGE_UPGRADE_METERS := 185
const CAMPAIGN_END := "son-frekans"
const INCIDENT_END := "acik-sema"

const LEGACY_CONTRACTS := [
	{
		"id": "soguk-zincir", "type": "cargo", "title": "Soğuk zincir", "contact": "selin",
		"zone": "Kıyı Limanı → Üs Hangarı", "route": ["liman", "base"], "range": 510, "reward": 420, "reputation": 1, "min_rep": 0,
		"summary": "Liman deposundaki aşı dolabını üsse getir.",
		"body": "Liman sağlık ekibi taşınabilir soğutucu gönderdi. Limanda paketi alıp üs hangarına getir. Uçuş boyunca kasayı sert manevralardan koru.",
		"objective": "Limana in, dolabı teslim al ve üsse dön.",
		"config": {"cargo_mass": 0.28},
		"outcome": "Sağlık ekibi dolabı üs hangarında teslim aldı.",
		"choices": [],
	},
	{
		"id": "sessiz-kanat", "type": "pursuit", "title": "Sessiz kanat", "contact": "narin",
		"zone": "Rüzgâr Sırtı → Gözlemevi → Doğu İskelesi", "route": ["ruzgar", "gozlemevi", "iskele"],
		"range": 560, "reward": 520, "reputation": 1, "min_rep": 1,
		"summary": "Telsizi kesilen ölçüm uçağını güvenli mesafeden izle.",
		"body": "Narin uçuşta bir parazit kaydetti. Telsizi zayıf ama uçuş planı elimizde. Uçağını gözlemevinden Doğu İskelesi’ne kadar gözden kaybetme.",
		"objective": "Narin’in uçağı yaklaşınca güvenli takip mesafesini koru.",
		"config": {"duration": 53.0, "lock_time": 6.0},
		"outcome": "Narin sağ salim indi. Kaydı, kıyı fenerleriyle benzer bir frekans paraziti gösteriyor.",
		"choices": [
			{"title": "Kıyı ekibini uyar", "detail": "Kayıt ortak kanala açılır. +1 itibar.", "reward": 0, "reputation": 1,
			"aftermath": "Narin’in uyarısı kıyı ekibine ulaştı. Gece nöbetçileri ışık kodlarını paylaştı."},
			{"title": "Önce hangarda incele", "detail": "Ölçüm dosyası test ekibine gider. +100 kr.", "reward": 100, "reputation": 0,
			"aftermath": "Mert ölçüm kaydını hangarda açtı. İki ayrı vericinin aynı kodla yanıt verdiğini gördü."},
		],
	},
	{
		"id": "kayip-isaret", "type": "rescue", "title": "Kayıp işaret", "contact": "mert",
		"zone": "Sinyal Adası → Üs Hangarı", "route": ["sinyal", "base"],
		"range": 710, "reward": 630, "reputation": 2, "min_rep": 2,
		"summary": "Sinyal Adası’nda yardım çağrısı yapan istasyon bekçisini bul.",
		"body": "İstasyon bekçisi Ada’dan art arda üç kısa çağrı geldi. El feneri bulut tabanından seçilmiyor. Arama bölgesine gir, tarayıcıyı kullan ve Ada’yı üsse getir.",
		"objective": "Arama bölgesinde işaret al, güvenli alanda Ada’yı al ve üsse dön.",
		"config": {"signal_strength": 1.0},
		"outcome": "Ada üsse ulaştı. Söndürülen fenerlerin bakım defterini yanında getirdi.",
		"choices": [],
	},
	{
		"id": "iki-imza", "type": "cargo", "title": "İki imza", "contact": "selin",
		"zone": "Kıyı Limanı → Gözlemevi", "route": ["liman", "gozlemevi"],
		"range": 650, "reward": 760, "reputation": 2, "min_rep": 4,
		"summary": "Yedek vericiyi gözlemevine götür ve bakım kaydının kime açılacağını seç.",
		"body": "Bakım defterine göre iki fener birden aynı vericiyi bekliyor. Limandaki sağlam parçayı gözlemevine teslim et. Ada orada ikinci imzayı inceleyecek.",
		"objective": "Vericiyi limandan alıp gözlemevine indir.",
		"config": {"cargo_mass": 0.52},
		"outcome": "Gözlemevi çalışmaya başladı. İki fenerin de aynı gece sistemden çıkarıldığı anlaşıldı.",
		"choices": [
			{"title": "Bakım kaydını paylaş", "detail": "Adalar kendi fenerlerini onarmaya başlayabilir. +1 itibar.", "reward": 0, "reputation": 1,
			"aftermath": "Ada bakım kaydını istasyonlara gönderdi. Geçit ekibi yedek devrelerini açtı."},
			{"title": "Vericiyi tek merkezden izle", "detail": "İskele gözlemeviyle ortak bir test yürütür. +140 kr.", "reward": 140, "reputation": 0,
			"aftermath": "İskele test ekibi uçuşa hazır bir vericiyle merkezi izleme hattını açtı."},
		],
	},
	{
		"id": "acik-koridor", "type": "pursuit", "title": "Açık koridor", "contact": "narin",
		"zone": "Rüzgâr Sırtı → Doğu İskelesi → Enkaz Burnu", "route": ["ruzgar", "iskele", "enkaz"],
		"range": 790, "reward": 930, "reputation": 3, "min_rep": 6,
		"summary": "Enkaz Burnu’na uçan kılavuzun izinde emniyetli yaklaşmayı doğrula.",
		"body": "Bora, Enkaz Burnu üzerinde denenmemiş bir koridor buldu. Seni görüş alanında tutarak yolu gösterecek. İki uçak da karşı tarafa ulaşırsa kurtarma hattı açılabilir.",
		"objective": "Bora’nın uçağını gözden kaybetmeden Enkaz Burnu’na kadar izle.",
		"config": {"duration": 63.0, "lock_time": 8.0},
		"outcome": "Bora’nın rotası doğrulandı. Burnun arkasındaki sığınakta iki ayrı yardım işareti var.",
		"choices": [],
	},
	{
		"id": "son-frekans", "type": "rescue", "title": "Son frekans", "contact": "selin",
		"zone": "Enkaz Burnu → Üs Hangarı", "route": ["enkaz", "base"],
		"range": 930, "reward": 1270, "reputation": 4, "min_rep": 9,
		"summary": "Enkaz Burnu’ndaki ekibi bul ve kıyı ağının geleceğini belirle.",
		"body": "Yedek bataryası tükenen burnun ekibi üç kısa parlamayla yer gösteriyor. Ekibi hangara getir. Döndüğünde istasyonlar acil çağrı ağının kimlerce işletileceğine karar verecek.",
		"objective": "Enkaz Burnu’ndaki işareti tara, ekibi al ve üsse dön.",
		"config": {"signal_strength": 0.82},
		"outcome": "Burnun ekibi üsse sağ salim ulaştı. İstasyonlar yeni çağrı hattını kurmaya hazır.",
		"choices": [
			{"title": "Adalarla ortak ağ kur", "detail": "İstasyonlar vericileri ve nöbetleri paylaşır. +1 itibar.", "reward": 0, "reputation": 1,
			"aftermath": "Ada, kıyıdan bir deneme çağrısı yaptı. Cevap gözlemevinden ve iki küçük fenerden geldi."},
			{"title": "Merkezî kurtarma hattını aç", "detail": "Uçuş çağrılarını üs hangarı devralır. +220 kr.", "reward": 220, "reputation": 0,
			"aftermath": "Selin yeni frekansı duyurdu. Narin ilk gece nöbetinde burnun üzerinden üsse kadar uçtu."},
		],
	},
	{
		"id": "duman-hatti", "type": "fire_rescue", "title": "Duman hattı", "contact": "selin", "vehicle": "turna",
		"zone": "Enkaz Burnu → Üs Hangarı", "route": ["enkaz", "base"],
		"range": 970, "reward": 1430, "reputation": 3, "min_rep": 13,
		"summary": "Duman altında kalan Ada’yı Turna helikopterinin vinciyle kurtar.",
		"body": "Ada, burnun ormanlık yamacındaki tahliye alanından yardım istedi. Turna’yla işaretin üstünde sabitlen, vinçle Ada’yı al ve üsse döndüğünde sağlık ekibine teslim et. Şirket bu görev için Turna tahsis eder.",
		"objective": "İşaretin üzerinde sabitlen, F ile vinci çalıştır, üsse dön.",
		"config": {"winch_seconds": 2.25},
		"outcome": "Ada üsse sağ salim ulaştı. Dumanın gerisinde üç ayrı yangın odağı gördüğünü bildirdi.",
		"choices": [],
	},
	{
		"id": "uc-kivilcim", "type": "firefighting", "title": "Üç kıvılcım", "contact": "mert", "vehicle": "turna",
		"zone": "Liman Sarnıcı → Enkaz Burnu", "route": ["liman", "enkaz"],
		"range": 1040, "reward": 1660, "reputation": 3, "min_rep": 16,
		"summary": "Turna’nın kovasını sarnıçta doldur ve burundaki üç odağı söndür.",
		"body": "Mert helikoptere üç bölmeli su kovası taktı. Limandaki işaretli sarnıçtan su al. Her odak üzerinde bir bölmeyi bırak. Alevler sönünce saha ekibi gözlemevine kapalı bir rapor gönderecek.",
		"objective": "Sarnıçtan su al ve işaretli üç yangın odağını söndür.",
		"config": {"fill_seconds": 1.9, "water_capacity": 3},
		"outcome": "Üç odak da söndü. Saha raporu gözlemevine ulaştı ve mühürlendi.",
		"choices": [],
	},
	{
		"id": "muhurlu-evrak", "type": "sealed_delivery", "title": "Mühürlü evrak", "contact": "narin",
		"zone": "Yelken Gözlemevi → Doğu İskelesi", "route": ["gozlemevi", "iskele"],
		"range": 650, "reward": 1810, "reputation": 3, "min_rep": 19,
		"summary": "Gözlemevindeki mühürlü dosyayı yaya teslim al ve iskele istasyonuna götür.",
		"body": "Saha raporu gözlemevinin teslim masasında. İn, binaya gir ve dosyayı F ile al. Koruma dronları yalnız işaretli bölgede devriye geziyor. Uçağı Doğu İskelesi’ne indir ve raporu istasyonda yaya teslim et.",
		"objective": "İki istasyonda da uçağından in. Mühürlü dosyanın teslimlerini F ile yap.",
		"config": {"dossier_zone": 13.0},
		"outcome": "Mühürlü dosya Doğu İskelesi’nde teslim alındı. Rapor, açık hava koridorunun yeniden ölçülmesini istiyor.",
		"choices": [
			{"title": "Ada’ya mühürlü teslim", "detail": "Dosya ölçüm ekibine açılır. +1 itibar.", "reward": 0, "reputation": 1,
			"aftermath": "Ada yer ekibiyle koridoru yeniden işaretledi. Narin’e ölçüm uçuşunun güvenli geçiş noktalarını gönderdi."},
			{"title": "Selin’e mühürlü teslim", "detail": "Dosya uçuş merkezine açılır. +180 kr.", "reward": 180, "reputation": 0,
			"aftermath": "Selin hava arşivini güncelledi ve Narin’e merkezden yeni bir emniyet rotası verdi."},
		],
	},
	{
		"id": "acik-sema", "type": "jet_escort", "title": "Açık sema", "contact": "narin", "vehicle": "simsek",
		"zone": "Rüzgâr Sırtı → Gözlemevi → Enkaz Burnu", "route": ["ruzgar", "gozlemevi", "enkaz"],
		"range": 980, "reward": 2370, "reputation": 4, "min_rep": 22,
		"summary": "Şimşek jetiyle Narin’in ölçüm uçağına koridor boyunca refakat et.",
		"body": "Mühürlü rapor, burna giden hava koridorunun açık olduğunu gösteriyor. Şimşek’le Narin’in uçağına yaklaş. Üç koridor noktasında onun yanında kal ve refakati tamamla. Şirket bu görev için Şimşek tahsis eder.",
		"objective": "Narin’e havada katıl, işaretli üç koridor noktasını geç.",
		"config": {"escort_speed": 37.0, "escort_range": 83.0},
		"outcome": "Narin’in ölçüm uçağı koridordan güvenle geçti. Kıyı istasyonları burnun hava hattını yeniden açtı.",
		"choices": [],
	},
]

const AIRFRAMES := [
	{"id": "marti", "name": "Martı M1", "summary": "Dengeli başlangıç uçağı", "body": "Yakın hatlarda güvenilir ve kolay idare edilir.",
		"price": 0, "min_rep": 0, "range": 660, "cruise": 27.0, "boost_speed": 46.0, "handling": 1.0, "capacity": 1.0, "scan_range": 45.0, "braking": 1.0},
	{"id": "kervan", "name": "Kervan K2", "summary": "Ağır yük ve uzun iniş devriyeleri", "body": "Geniş rezervi ve kuvvetli freniyle kargoyu daha istikrarlı taşır.",
		"price": 900, "min_rep": 2, "range": 850, "cruise": 25.0, "boost_speed": 42.0, "handling": 0.90, "capacity": 1.22, "scan_range": 48.0, "braking": 1.25},
	{"id": "sahin", "name": "Şahin S3", "summary": "Çevik ve hızlı takip uçağı", "body": "Yüksek seyir hızı ve çevik kumandalarıyla hedefi gözden kaçırmaz.",
		"price": 1150, "min_rep": 2, "range": 790, "cruise": 33.0, "boost_speed": 55.0, "handling": 1.18, "capacity": 1.05, "scan_range": 46.0, "braking": 1.08},
	{"id": "fener", "name": "Fener F4", "summary": "Geniş taramalı kurtarma uçağı", "body": "Uzun menzili ve hassas tarayıcısıyla zayıf yardım işaretlerini daha erken yakalar.",
		"price": 1490, "min_rep": 5, "range": 1070, "cruise": 29.0, "boost_speed": 49.0, "handling": 1.07, "capacity": 1.17, "scan_range": 64.0, "braking": 1.14},
	{"id": "turna", "kind": "helicopter", "name": "Turna H1", "summary": "Vinçli müdahale helikopteri", "body": "Dikey kalkış, dengeli asılı kalma, kurtarma vinci ve söndürme kovasıyla müdahale uçuşlarına uygun.",
		"price": 1940, "min_rep": 9, "range": 1260, "cruise": 24.0, "boost_speed": 40.0, "handling": 1.24, "capacity": 1.26, "scan_range": 66.0, "braking": 1.38},
	{"id": "simsek", "kind": "jet", "name": "Şimşek J1", "summary": "Yüksek süratli refakat jeti", "body": "Hızlı tırmanışı ve seyir gücüyle uzun hava koridorlarında refakat için üretilmiş.",
		"price": 2580, "min_rep": 12, "range": 1530, "cruise": 51.0, "boost_speed": 86.0, "handling": 1.02, "capacity": 1.14, "scan_range": 59.0, "braking": 0.94},
]

const IMPROVEMENTS := [
	{"id": "range", "name": "Ek menzil", "summary": "Seviye başına +185 m", "body": "Uçuş rezervini büyütür ve daha uzak sözleşmelere erişim sağlar.", "prices": [310, 520]},
	{"id": "avionics", "name": "Frekans tarayıcı", "summary": "Seviye başına +11 m tarama", "body": "Zayıf yardım işaretlerini daha uzaktan algılar.", "prices": [270, 450]},
	{"id": "charge", "name": "İtki akümülatörü", "summary": "Seviye başına +%12 itki rezervi", "body": "Takip ve uzun yaklaşmalarda daha uzun süre takviye itki sağlar.", "prices": [300, 480]},
]

const CONTACTS := {
	"selin": {"id": "selin", "name": "Selin", "title": "Uçuş sorumlusu", "location": "Operasyon masası", "recommended_mission": "soguk-zincir",
		"body": "Yeni sözleşmeleri telefondaki görev panosuna düşürüyorum. İlk iş limandan bir aşı dolabı almak. Dolabı buraya getirdiğinde sağlık ekibi kapıda olacak."},
	"mert": {"id": "mert", "name": "Mert", "title": "Uçak teknisyeni", "location": "Bakım alanı", "recommended_mission": "kayip-isaret",
		"body": "Kervan ağır kargoda, Şahin takipte, Fener aramada rahat. Menzil yükseltmesi filonun tamamına uygulanır. Uzun sözleşmeye çıkmadan telefonundaki menzili kontrol et."},
	"narin": {"id": "narin", "name": "Narin", "title": "Saha pilotu", "location": "Pist tarafı", "recommended_mission": "sessiz-kanat",
		"body": "Takibe girince uçağın dibine sokulma. Beni görüşünde tuttuğun sürece öndeki rotayı buluruz. Telsiz parazit yaparsa kanat ışıklarımı izle."},
}

var balance := OPENING_BALANCE
var chapters: Array = preload("res://scripts/war_jobs.gd").contracts()
var contracts: Array = chapters + LEGACY_CONTRACTS
var reputation := 0
var active_aircraft := STARTER
var _owned := {STARTER: true}
var _levels := {"range": 0, "avionics": 0, "charge": 0}
var _completed: Dictionary = {}


func profile() -> Dictionary:
	return {"version": SCHEMA_VERSION, "balance": balance, "reputation": reputation, "active_aircraft": active_aircraft,
		"aircraft": _owned.duplicate(), "upgrades": _levels.duplicate(), "completed": _completed.duplicate(true)}


func campaign_progress() -> int:
	for index in chapters.size():
		if not _completed.has(chapters[index].id):
			return index
	return chapters.size()


func load_profile(data: Variant) -> void:
	balance = OPENING_BALANCE
	reputation = 0
	active_aircraft = STARTER
	_owned = {STARTER: true}
	_levels = {"range": 0, "avionics": 0, "charge": 0}
	_completed.clear()
	if not data is Dictionary or _read_int(data.get("version", SCHEMA_VERSION), 0, 0, 100) != SCHEMA_VERSION:
		return
	balance = _read_int(data.get("balance", OPENING_BALANCE), OPENING_BALANCE, 0, 1_000_000_000)
	reputation = _read_int(data.get("reputation", 0), 0, 0, 10_000)
	var owned: Variant = data.get("aircraft", {})
	if owned is Dictionary:
		for aircraft in AIRFRAMES:
			if owned.get(aircraft.id, false) == true:
				_owned[aircraft.id] = true
	var stored_airframe: Variant = data.get("active_aircraft", STARTER)
	if stored_airframe is String and _owned.has(stored_airframe):
		active_aircraft = stored_airframe
	var stored_levels: Variant = data.get("upgrades", {})
	if stored_levels is Dictionary:
		for upgrade in IMPROVEMENTS:
			_levels[upgrade.id] = _read_int(stored_levels.get(upgrade.id, 0), 0, 0, upgrade.prices.size())
	var stored_missions: Variant = data.get("completed", {})
	if stored_missions is Dictionary:
		for mission_data in contracts:
			var entry: Variant = stored_missions.get(mission_data.id)
			if not entry is Dictionary:
				continue
			var decision := _read_int(entry.get("choice", -1), -1, -1, mission_data.choices.size() - 1)
			_completed[mission_data.id] = {
				"choice": decision, "count": _read_int(entry.get("count", 1), 1, 1, 1_000_000),
				"quality": _read_int(entry.get("quality", 0), 0, 0, 100),
			}


func menu() -> Dictionary:
	var missions: Array[Dictionary] = []
	for data in chapters:
		missions.append(mission(data.id))
	var archive: Array[Dictionary] = []
	if _completed.has(LEGACY_CONTRACTS[0].id) or campaign_progress() == chapters.size():
		for data in LEGACY_CONTRACTS:
			archive.append(mission(data.id))
	var aircraft: Array[Dictionary] = []
	for data in AIRFRAMES:
		var row: Dictionary = data.duplicate()
		row["title"] = row.name
		row["owned"] = _owned.has(row.id)
		row["reason"] = _aircraft_problem(row)
		row["available"] = row.reason.is_empty()
		row["status"] = "active" if row.id == active_aircraft else ("owned" if row.owned else ("available" if row.available else "locked"))
		row["stats"] = _stats_for(data)
		row["range"] = row.stats.range
		aircraft.append(row)
	var upgrades: Array[Dictionary] = []
	for data in IMPROVEMENTS:
		var row: Dictionary = data.duplicate(true)
		var level: int = _levels[row.id]
		row["title"] = row.name
		row["level"] = level
		row["max_level"] = row.prices.size()
		row["price"] = row.prices[level] if level < row.max_level else 0
		row["reason"] = _upgrade_problem(row)
		row["available"] = row.reason.is_empty()
		row["status"] = "max" if level == row.max_level else ("available" if row.available else "locked")
		upgrades.append(row)
	return {"company": COMPANY_NAME, "balance": balance, "reputation": reputation, "active_aircraft": active_aircraft,
		"range": flight_stats().range, "completed": campaign_progress(), "total": chapters.size(),
		"missions": missions, "archive": archive, "aircraft": aircraft, "upgrades": upgrades, "messages": _messages()}


func mission(id: String) -> Dictionary:
	var index := _contract_index(id)
	if index < 0:
		return {}
	var row: Dictionary = contracts[index].duplicate(true)
	var entry: Dictionary = _completed.get(id, {})
	row["range"] = _scaled_range(int(row.range))
	row["name"] = row.title
	row["price"] = 0
	row["completed"] = not entry.is_empty()
	row["quality"] = entry.get("quality", 0)
	row["reason"] = _mission_problem(index)
	row["available"] = row.reason.is_empty()
	row["status"] = ("replay" if row.completed else "available") if row.available else "locked"
	row["next_reward"] = _base_reward(row, not row.completed)
	row["contact_name"] = CONTACTS.get(row.contact, {}).get("name", row.contact)
	var vehicle := str(row.get("vehicle", ""))
	if not vehicle.is_empty():
		row["vehicle_name"] = _catalogue_row(AIRFRAMES, vehicle).get("name", vehicle)
		row["loaner"] = not _owned.has(vehicle)
	if row.completed:
		row["choices"] = []
		row["body"] += " Bu uçuş tekrar ödülü kazandırır. İlk uçuşta verdiğin karar kayıtlı kalır."
	elif id == "kayip-isaret" and _decision("sessiz-kanat") == 0:
		row["body"] += " Kıyı ekibinin paylaştığı ışık kodu elimizde."
	elif id == "acik-koridor" and _decision("iki-imza") == 0:
		row["body"] += " Geçit ekibi yaklaşma fenerlerini yeniden yaktı."
	return row


func contact(id: String) -> Dictionary:
	if not CONTACTS.has(id):
		return {}
	var row: Dictionary = CONTACTS[id].duplicate()
	if campaign_progress() < chapters.size():
		var next: Dictionary = chapters[campaign_progress()]
		row["recommended_mission"] = next.id
		if id == "selin" or next.contact == id:
			row["body"] = next.body
	else:
		row["recommended_mission"] = ""
		row["body"] = "Selin’in telsizi artık sessiz. Kurtardığımız kafile bugün ilk ortak postasını gönderdi."
	return row


func can_start(id: String) -> bool:
	var index := _contract_index(id)
	return index >= 0 and _mission_problem(index).is_empty()


func complete(id: String, success: bool, choice: int = -1, quality: int = 0) -> Dictionary:
	var index := _contract_index(id)
	if index < 0:
		return _problem("Sözleşme bulunamadı.")
	if not success:
		return {"ok": true, "success": false, "message": "Uçuş kayda alındı. Sözleşmeyi yeniden deneyebilirsin.", "reward": 0, "reputation": 0, "first_clear": false, "ending": ""}
	var blocking := _mission_problem(index)
	if not blocking.is_empty():
		return _problem(blocking)
	var row: Dictionary = contracts[index]
	var previous: Dictionary = _completed.get(id, {})
	var first_clear := previous.is_empty()
	if first_clear and not row.choices.is_empty() and (choice < 0 or choice >= row.choices.size()):
		return _problem("Ödülü almak için bir karar ver.")
	var selected: Dictionary = row.choices[choice] if first_clear and not row.choices.is_empty() else {}
	var score := clampi(quality, 0, 100)
	var payout := _base_reward(row, first_clear)
	payout += roundi(payout * 0.16 * score / 100.0) + int(selected.get("reward", 0))
	var rep := (int(row.reputation) if first_clear else 0) + int(selected.get("reputation", 0))
	var decision := choice if not selected.is_empty() else int(previous.get("choice", -1))
	_completed[id] = {"choice": decision, "count": int(previous.get("count", 0)) + 1, "quality": maxi(score, int(previous.get("quality", 0)))}
	balance += payout
	reputation += rep
	var body := str(selected.get("aftermath", row.outcome)) if first_clear else "Tekrar uçuşu tamamlandı. Önceki hikâye kararı kayıtlı kaldı."
	var ending := ""
	if first_clear and id == "hat-21":
		ending = "Selin’in son vardiyası"
	if first_clear and id == CAMPAIGN_END:
		var epilogue := _epilogue()
		ending = epilogue.title
		body += " " + str(epilogue.body)
	elif first_clear and id == INCIDENT_END:
		var epilogue := _incident_epilogue()
		ending = epilogue.title
		body += " " + str(epilogue.body)
	return {"ok": true, "success": true, "message": "Sözleşme ödülü hesabına geçti.", "title": row.title, "body": body,
		"reward": payout, "reputation": rep, "first_clear": first_clear, "ending": ending}


func buy_aircraft(id: String) -> Dictionary:
	var row := _catalogue_row(AIRFRAMES, id)
	if row.is_empty():
		return _problem("Uçak bulunamadı.")
	if _owned.has(id):
		return _problem("Bu uçak zaten filonda.")
	var blocking := _aircraft_problem(row)
	if not blocking.is_empty():
		return _problem(blocking)
	balance -= int(row.price)
	_owned[id] = true
	active_aircraft = id
	return {"ok": true, "success": true, "message": "%s filoya katıldı ve uçuşa hazır." % row.name}


func equip_aircraft(id: String) -> Dictionary:
	if not _owned.has(id):
		return _problem("Önce bu uçağı satın al.")
	active_aircraft = id
	return {"ok": true, "success": true, "message": "Aktif uçak değişti."}


func buy_upgrade(id: String) -> Dictionary:
	var row := _catalogue_row(IMPROVEMENTS, id)
	if row.is_empty():
		return _problem("Yükseltme bulunamadı.")
	var blocking := _upgrade_problem(row)
	if not blocking.is_empty():
		return _problem(blocking)
	var old_level: int = _levels[id]
	balance -= int(row.prices[old_level])
	_levels[id] = old_level + 1
	return {"ok": true, "success": true, "message": "%s yükseltmesi filoya uygulandı." % row.name}


func aircraft_for_mission(id: String) -> String:
	var index := _contract_index(id)
	var vehicle := str(contracts[index].get("vehicle", "")) if index >= 0 else ""
	return active_aircraft if vehicle.is_empty() else vehicle


func flight_stats(vehicle_id: String = "") -> Dictionary:
	var row := _catalogue_row(AIRFRAMES, active_aircraft if vehicle_id.is_empty() else vehicle_id)
	return _stats_for(row if not row.is_empty() else _catalogue_row(AIRFRAMES, active_aircraft))


func _stats_for(row: Dictionary) -> Dictionary:
	return {"id": row.id, "name": row.name, "kind": row.get("kind", "plane"), "range": _scaled_range(int(row.range)) + int(_levels.range) * RANGE_UPGRADE_METERS,
		"cruise": row.cruise, "boost_speed": row.boost_speed, "handling": row.handling,
		"capacity": float(row.capacity) + int(_levels.charge) * 0.12,
		"scan_range": float(row.scan_range) + int(_levels.avionics) * 11.0, "braking": row.braking}


func _scaled_range(meters: int) -> int:
	return roundi(meters * MAP_RANGE_SCALE / 5.0) * 5


func _contract_index(id: String) -> int:
	for index in contracts.size():
		if contracts[index].id == id:
			return index
	return -1


func _mission_problem(index: int) -> String:
	var row: Dictionary = contracts[index]
	if index > 0 and index != chapters.size() and not _completed.has(contracts[index - 1].id):
		return "Önce %s sözleşmesini tamamla." % contracts[index - 1].title
	if index < chapters.size():
		return ""
	if reputation < int(row.min_rep):
		return "En az %d itibar gerekiyor." % row.min_rep
	var required_range := _scaled_range(int(row.range))
	if int(flight_stats(aircraft_for_mission(row.id)).range) < required_range:
		return "Bu sözleşme için en az %d m menzilli bir uçak gerekli." % required_range
	return ""


func _aircraft_problem(row: Dictionary) -> String:
	if _owned.has(row.id):
		return ""
	if reputation < int(row.min_rep):
		return "En az %d itibar gerekiyor." % row.min_rep
	if balance < int(row.price):
		return "Bu uçak için %d kr daha gerekli." % (int(row.price) - balance)
	return ""


func _upgrade_problem(row: Dictionary) -> String:
	var level: int = _levels[row.id]
	if level >= row.prices.size():
		return "Son seviyeye ulaşıldı."
	var price: int = row.prices[level]
	if balance < price:
		return "Bu yükseltme için %d kr daha gerekli." % (price - balance)
	return ""


func _base_reward(row: Dictionary, first_clear: bool) -> int:
	return int(row.reward) if first_clear else roundi(float(row.reward) * REPLAY_RATE)


func _decision(id: String) -> int:
	return int(_completed.get(id, {}).get("choice", -1))


func _epilogue() -> Dictionary:
	if _decision("son-frekans") == 1:
		return {"title": "Açık hat", "body": "Bundan böyle gece yardım çağrılarının karşılığı doğrudan üs hangarından veriliyor."}
	if _decision("sessiz-kanat") == 0 and _decision("iki-imza") == 0:
		return {"title": "Ortak ışık", "body": "Önceki gece paylaştığın kayıtlar sayesinde açık adaların tümü ilk ortak aramaya cevap verdi."}
	return {"title": "İlk nöbet", "body": "Üç istasyon ilk vardiyayı paylaştı. Ada ve Narin bir sonraki gece için kalan fenerlerin sıra çizelgesini çıkardı."}


func _incident_epilogue() -> Dictionary:
	if _decision("muhurlu-evrak") == 0:
		return {"title": "Kıyı yeniden açık", "body": "Ada yangın alanını haritadan kaldırdı. İstasyonlar koridorun yeni yön işaretlerini ortak çağrı ağına ekledi."}
	return {"title": "Güvenli geçiş", "body": "Selin yeni koridoru uçuş planlarına geçirdi. Narin, ilk sağlık uçuşunu akşam vardiyasına hazırladı."}


func _messages() -> Array[Dictionary]:
	var messages: Array[Dictionary] = []
	var progress := campaign_progress()
	if progress < chapters.size():
		var next: Dictionary = chapters[progress]
		messages.append(_message("emir-" + str(next.id), CONTACTS.get(next.contact, {}).get("name", next.contact), next.title, next.body))
	if _completed.has(INCIDENT_END):
		var epilogue := _incident_epilogue()
		messages.append(_message("acik-sema-raporu", "Selin", epilogue.title, epilogue.body))
	if _completed.has(CAMPAIGN_END):
		var epilogue := _epilogue()
		messages.append(_message("gece-arsivi", "Selin", epilogue.title, epilogue.body))
	for index in range(contracts.size() - 1, -1, -1):
		var row: Dictionary = contracts[index]
		if not _completed.has(row.id):
			continue
		var decision := _decision(row.id)
		var body: String = row.choices[decision].aftermath if decision >= 0 else row.outcome
		messages.append(_message(row.id, CONTACTS.get(row.contact, {}).get("name", row.contact), row.title, body))
	messages.append(_message("hos-geldin", "Selin", "Mavi Hat’a hoş geldin", "Görev panosundan ilk sözleşmeyi seç. Mert hangarda filo ve menzil konusunda yardımcı olabilir."))
	return messages


func _message(id: String, sender: String, title: String, body: String) -> Dictionary:
	return {"id": id, "name": sender, "title": title, "summary": body, "body": body, "price": 0, "status": "received"}


func _catalogue_row(rows: Array, id: String) -> Dictionary:
	for row in rows:
		if row.id == id:
			return row
	return {}


func _problem(message: String) -> Dictionary:
	return {"ok": false, "success": false, "message": message}


func _read_int(value: Variant, fallback: int, minimum: int, maximum: int) -> int:
	if value is int:
		return clampi(value, minimum, maximum)
	if value is float and is_finite(value):
		return int(clampf(value, float(minimum), float(maximum)))
	return fallback
