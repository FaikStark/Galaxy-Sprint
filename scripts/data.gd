extends Node
## Oyuncu verisi yalnızca telefonda (user://) tutulur.

const PATH := "user://save.json"
const UPGRADE_COSTS := [150, 400, 900, 2000, 4000]

const CHARACTERS := [
	{"id": "nova", "name": "Nova", "price": 0},
	{"id": "luna", "name": "Luna", "price": 500},
	{"id": "rex", "name": "Rex", "price": 1200},
	{"id": "zib", "name": "Zib", "price": 2500},
]

const OUTFITS := [
	{"id": "klasik", "name": "Klasik", "price": 0, "tint": "ffffff", "amount": 0.0},
	{"id": "gece", "name": "Gece", "price": 300, "tint": "3a4670", "amount": 0.85},
	{"id": "alev", "name": "Alev", "price": 700, "tint": "ff5a3c", "amount": 0.75},
	{"id": "galaksi", "name": "Galaksi", "price": 1400, "tint": "8a55ff", "amount": 0.75},
	{"id": "altin", "name": "Altın", "price": 3000, "tint": "ffc93c", "amount": 0.85},
]

## time = 0 olanlar anlık etki eder, yükseltilmez.
const POWERS := {
	"board": {"name": "Yörünge Sörfü", "desc": "Kayakta bir çarpmayı atlat", "time": 12.0},
	"comet": {"name": "Kuyruklu Kızak", "desc": "Çok hızlı, dokunulmaz", "time": 5.0},
	"gravity": {"name": "Yerçekimi Halkası", "desc": "Çok yükseğe zıpla", "time": 10.0},
	"magnet": {"name": "Kütle Çekici", "desc": "Kristalleri çeker", "time": 10.0},
	"drone": {"name": "Tarayıcı Drone", "desc": "Bir çarpmadan korur", "time": 15.0},
	"wings": {"name": "Nebula Kanatları", "desc": "Uç ve kristal topla", "time": 8.0},
	"time": {"name": "Zaman Kristali", "desc": "Zamanı yavaşlatır", "time": 8.0},
	"double": {"name": "Çift Yankı", "desc": "Puan ve kristal x2", "time": 10.0},
	"wormhole": {"name": "Solucan Deliği", "desc": "İleri sıçra, +250 puan", "time": 0.0},
	"key": {"name": "Kilit Taşı", "desc": "Bedava devam hakkı", "time": 0.0},
}

const MISSION_TYPES := {
	"crystals": {"text": "%d kristal topla", "base": 60},
	"score": {"text": "Tek koşuda %d puan yap", "base": 500},
	"jumps": {"text": "%d kez zıpla", "base": 30},
	"slides": {"text": "%d kez kay", "base": 20},
	"powers": {"text": "%d güç topla", "base": 5},
	"roofs": {"text": "%d kez trene çık", "base": 5},
}

var state := {
	"crystals": 0, "best": 0, "character": "nova", "outfit": "klasik",
	"owned": ["nova", "klasik"], "sound": true, "keys": 0,
	"upgrades": {}, "missions": [], "mission_level": 0, "gift_day": "",
}

func _ready() -> void:
	if FileAccess.file_exists(PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if parsed is Dictionary:
			for k in state:
				if not parsed.has(k):
					continue
				if typeof(state[k]) == TYPE_INT and typeof(parsed[k]) == TYPE_FLOAT:
					state[k] = int(parsed[k])
				elif typeof(parsed[k]) == typeof(state[k]):
					state[k] = parsed[k]
	while state.missions.size() < 3:
		state.missions.append(_new_mission())

func save() -> void:
	# Önce geçici dosyaya yaz: uygulama kapanırsa kayıt bozulmasın.
	var f := FileAccess.open(PATH + ".tmp", FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(state))
	f.close()
	DirAccess.rename_absolute(PATH + ".tmp", PATH)

func _new_mission() -> Dictionary:
	var used: Array = state.missions.map(func(m: Dictionary) -> String: return m.type)
	var free: Array = MISSION_TYPES.keys().filter(func(k: String) -> bool: return not used.has(k))
	var type: String = free.pick_random()
	var level := int(state.mission_level)
	var goal := int(MISSION_TYPES[type].base * (1.0 + level * 0.25))
	return {"type": type, "goal": goal, "progress": 0, "reward": 100 + level * 25}

## Tamamlanan görevin ödülünü verir ve yenisini koyar. Tamamlandıysa true.
func progress(type: String, amount := 1) -> bool:
	for i in state.missions.size():
		var m: Dictionary = state.missions[i]
		if m.type != type:
			continue
		m.progress = amount if type == "score" else int(m.progress) + amount
		if m.progress >= m.goal:
			state.crystals += int(m.reward)
			state.mission_level += 1
			state.missions[i] = _new_mission()
			save()
			return true
	return false

func gift_ready() -> bool:
	return state.gift_day != Time.get_date_string_from_system()

func take_gift() -> void:
	if gift_ready():
		state.gift_day = Time.get_date_string_from_system()
		state.crystals += 100
		save()

func find(list: Array, id: String) -> Dictionary:
	for item in list:
		if item.id == id:
			return item
	return list[0]

func level(power: String) -> int:
	return int(state.upgrades.get(power, 0))

func duration(power: String) -> float:
	return POWERS[power].time + level(power) * 2.0

func upgrade(power: String) -> bool:
	var l := level(power)
	if l >= UPGRADE_COSTS.size() or state.crystals < UPGRADE_COSTS[l]:
		return false
	state.crystals -= UPGRADE_COSTS[l]
	state.upgrades[power] = l + 1
	save()
	return true

## Satın alınmışsa seçer; değilse parası yetiyorsa alıp seçer.
func buy_or_select(kind: String, item: Dictionary) -> bool:
	if not state.owned.has(item.id):
		if state.crystals < item.price:
			return false
		state.crystals -= int(item.price)
		state.owned.append(item.id)
	state[kind] = item.id
	save()
	return true
