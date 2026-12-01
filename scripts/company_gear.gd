extends RefCounted

const CATALOG := {
	"tabanca": {"name": "Kıvılcım tabancası", "summary": "Uzak güvenlik drone’larına karşı", "detail": "Atış başına bir mermi. 1 ile seç.", "kind": "weapon", "slot": "weapon", "price": 185, "pack": 1, "damage": 25.0, "reach": 22.0, "delay": 0.36},
	"kilic": {"name": "Kıyı kılıcı", "summary": "Yakın mesafede güçlü darbe", "detail": "Her savuruş 11 dayanıklılık harcar. 2 ile seç.", "kind": "melee", "slot": "weapon", "price": 150, "pack": 1, "damage": 42.0, "reach": 3.45, "strain": 11.0, "delay": 0.52},
	"bicak": {"name": "Kurtarma bıçağı", "summary": "Kemer keser ve yakın savunma sağlar", "detail": "Çantada bulunması tahliyede yeterli. Çatışmada 3 ile seç.", "kind": "melee", "slot": "weapon", "price": 65, "pack": 1, "damage": 22.0, "reach": 2.55, "strain": 6.0, "delay": 0.28},
	"mermi": {"name": "Mühimmat", "summary": "12 mermilik ikmal paketi", "detail": "Tabancayla atış yaptıkça azalır.", "kind": "ammo", "price": 55, "pack": 12},
	"kalkan": {"name": "Katlanır kalkan", "summary": "Önden gelen darbeleri emer", "detail": "Sağ fareyi basılı tut. Savunma dayanıklılık harcar.", "kind": "shield", "slot": "shield", "price": 145, "pack": 1},
	"zirh": {"name": "Takviyeli pilot yeleği", "summary": "Kuşanıldığında hasarı azaltır", "detail": "Çatışma boyunca her darbede koruma sağlar.", "kind": "armor", "slot": "armor", "price": 170, "pack": 1},
	"erzak": {"name": "Saha erzağı", "summary": "Can ve dayanıklılık kazandırır", "detail": "H ile kullan. Üs dışındaki görevlerde yedek tut.", "kind": "consumable", "price": 38, "pack": 1},
	"tarayici": {"name": "Cep frekans tarayıcısı", "summary": "Kısa süreli sinyal paraziti ve iz tespiti", "detail": "G ile çalışır. Altı saniye sonra yeniden kullanılabilir.", "kind": "gadget", "slot": "gadget", "price": 115, "pack": 1},
	"sis_isareti": {"name": "Sis işareti", "summary": "Güvenlik drone’larını geçici olarak şaşırtır", "detail": "Çantada seç, yerde G ile kullan. Kullanıldığında bir adet harcanır.", "kind": "gadget", "slot": "gadget", "price": 45, "pack": 2},
}

const INITIAL := {"tabanca": 1, "kilic": 1, "bicak": 1, "kalkan": 1, "zirh": 1, "mermi": 18, "erzak": 2, "tarayici": 1, "sis_isareti": 2}
const DEFAULT_SLOTS := {"weapon": "tabanca", "shield": "kalkan", "armor": "zirh", "gadget": "tarayici"}

var items := INITIAL.duplicate()
var slots := DEFAULT_SLOTS.duplicate()


func profile() -> Dictionary:
	return {"items": items.duplicate(), "slots": slots.duplicate()}


func load_profile(data: Variant) -> void:
	if not data is Dictionary:
		return
	var stock: Variant = data.get("items", {})
	if stock is Dictionary:
		for id in CATALOG:
			var value: Variant = stock.get(id, items[id])
			if value is int:
				items[id] = clampi(value, 0, 240)
	var equipped: Variant = data.get("slots", {})
	if equipped is Dictionary:
		for slot in slots:
			var id := str(equipped.get(slot, slots[slot]))
			if id.is_empty() and slot in ["armor", "shield"]:
				slots[slot] = ""
			elif CATALOG.has(id) and str(CATALOG[id].get("slot", "")) == slot and count(id) > 0:
				slots[slot] = id
	if count(selected("gadget")) == 0 and count("tarayici") > 0:
		slots["gadget"] = "tarayici"


func count(id: String) -> int:
	return int(items.get(id, 0))


func selected(slot: String) -> String:
	return str(slots.get(slot, ""))


func equip(id: String, toggle: bool = true) -> bool:
	if not CATALOG.has(id) or count(id) <= 0:
		return false
	var slot := str(CATALOG[id].get("slot", ""))
	if slot.is_empty():
		return false
	slots[slot] = "" if toggle and id == selected(slot) and slot in ["shield", "armor"] else id
	return true


func take(id: String) -> bool:
	if count(id) <= 0:
		return false
	items[id] = count(id) - 1
	return true


func cost(id: String) -> int:
	if not CATALOG.has(id):
		return -1
	var row: Dictionary = CATALOG[id]
	if count(id) > 0 and row.kind not in ["ammo", "consumable"] and id != "sis_isareti":
		return -1
	return int(row.price) if count(id) + int(row.pack) <= 240 else -1


func restock(id: String) -> void:
	items[id] = count(id) + int(CATALOG[id].pack)


func label(id: String) -> String:
	return str(CATALOG.get(id, {}).get("name", "—"))


func description(id: String) -> Dictionary:
	return CATALOG.get(id, {})


func menu(balance: int, shop: bool) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for id: String in CATALOG:
		var row: Dictionary = CATALOG[id].duplicate()
		var slot := str(row.get("slot", ""))
		row.merge({"id": id, "quantity": count(id), "owned": count(id) > 0,
			"equipped": not slot.is_empty() and selected(slot) == id,
			"can_buy": shop and cost(id) >= 0 and balance >= cost(id)})
		rows.append(row)
	return rows
