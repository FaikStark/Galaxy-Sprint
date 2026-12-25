extends Node
## Oyuncu verisi yalnızca telefonda (user://) tutulur.

const PATH := "user://save.json"

const CHARACTERS := [
	{"id": "nova", "name": "Nova", "price": 0, "skin": "f2b48c", "hair": "17a6a6", "eye": "10808c", "style": "spikes"},
	{"id": "luna", "name": "Luna", "price": 300, "skin": "c98a64", "hair": "ef4f9a", "eye": "6a3fc0", "style": "tails"},
	{"id": "rex", "name": "Rex", "price": 600, "skin": "8d5a3b", "hair": "e8412f", "eye": "3a2416", "style": "mohawk"},
	{"id": "zib", "name": "Zib", "price": 1200, "skin": "7ddc6f", "hair": "c8ff5a", "eye": "141414", "style": "antenna"},
]

const OUTFITS := [
	{"id": "klasik", "name": "Klasik", "price": 0, "main": "eef0f6", "accent": "f2761f", "dark": "202a5c", "metal": 0.1},
	{"id": "gece", "name": "Gece", "price": 200, "main": "1c1f2e", "accent": "22e6ff", "dark": "0c0e17", "metal": 0.3},
	{"id": "alev", "name": "Alev", "price": 400, "main": "d9322b", "accent": "ffc531", "dark": "4a1010", "metal": 0.2},
	{"id": "galaksi", "name": "Galaksi", "price": 700, "main": "6a2fd0", "accent": "ff5ec4", "dark": "1d0c4a", "metal": 0.4},
	{"id": "altin", "name": "Altın", "price": 1500, "main": "f5c542", "accent": "fff3b0", "dark": "7a5410", "metal": 0.8},
]

var state := {
	"crystals": 0, "best": 0, "character": "nova", "outfit": "klasik",
	"owned": ["nova", "klasik"], "sound": true,
}

func _ready() -> void:
	if not FileAccess.file_exists(PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if parsed is Dictionary:
		for key in state:
			if parsed.has(key) and typeof(parsed[key]) in [typeof(state[key]), TYPE_FLOAT]:
				state[key] = parsed[key]
		state.crystals = int(state.crystals)
		state.best = int(state.best)

func save() -> void:
	# Önce geçici dosyaya yaz: uygulama kapanırsa kayıt bozulmasın.
	var f := FileAccess.open(PATH + ".tmp", FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(state))
	f.close()
	DirAccess.rename_absolute(PATH + ".tmp", PATH)

func find(list: Array, id: String) -> Dictionary:
	for item in list:
		if item.id == id:
			return item
	return list[0]

func current_character() -> Dictionary:
	return find(CHARACTERS, state.character)

func current_outfit() -> Dictionary:
	return find(OUTFITS, state.outfit)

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
