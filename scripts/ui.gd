class_name GameUI
extends CanvasLayer

var game: Node3D
var root := Control.new()
var record := false
var tab := "character"
var preview := 0
var score_label: Label
var crystal_label: Label
var toast_label: Label
var toast_time := 0.0
var chips: HBoxContainer
var chip_labels := {}
var scroll: ScrollContainer

func _ready() -> void:
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

func _style(color: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.border_color = border
	s.set_border_width_all(4)
	s.border_width_bottom = 10
	s.set_corner_radius_all(28)
	s.set_content_margin_all(14)
	return s

func _button(text: String, action: Callable, color := Color("3a2b8c"), size := 38, height := 100) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, height)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_constant_override("outline_size", 8)
	b.add_theme_color_override("font_outline_color", Color("120a2e"))
	b.add_theme_stylebox_override("normal", _style(color, color.lightened(0.35)))
	b.add_theme_stylebox_override("hover", _style(color, color.lightened(0.35)))
	b.add_theme_stylebox_override("pressed", _style(color.darkened(0.25), Color.WHITE))
	b.add_theme_stylebox_override("disabled", _style(Color("3b3852"), Color("5a5775")))
	b.pressed.connect(func() -> void:
		Sfx.play("click")
		action.call())
	return b

func _label(text: String, size: int, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color("160b38"))
	l.add_theme_constant_override("outline_size", maxi(6, size / 5))
	return l

## Ekranı yukarıdan aşağı dizen kutu.
func _column(top: float, bottom: float) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 40
	box.offset_right = -40
	box.offset_top = top
	box.offset_bottom = -bottom
	box.add_theme_constant_override("separation", 18)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(box)
	return box

func _spacer(box: VBoxContainer) -> void:
	var c := Control.new()
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(c)

func _logo(box: VBoxContainer, size := 100) -> void:
	box.add_theme_constant_override("separation", 6 if size < 100 else 14)
	box.add_child(_label("GALAXY", size))
	box.add_child(_label("SPRINT", size, Color("3fe8ff")))

func _shade(alpha: float) -> void:
	var r := ColorRect.new()
	r.color = Color(0.05, 0.02, 0.14, alpha)
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(r)

func show_screen(screen: String) -> void:
	for child in root.get_children():
		root.remove_child(child)
		child.queue_free()
	score_label = null
	toast_label = null
	match screen:
		"splash":
			_splash()
		"menu":
			_menu()
		"shop":
			_shop()
		"powers":
			_powers()
		"missions":
			_missions()
		"play":
			_hud()
		"pause":
			_shade(0.55)
			var box := _column(380, 380)
			box.add_child(_label("DURAKLATILDI", 64))
			box.add_child(_button("DEVAM ET", game.resume, Color("12936a")))
			box.add_child(_button("ANA MENÜ", game.set_mode.bind("menu")))
		"over":
			_over()

func _splash() -> void:
	var art := TextureRect.new()
	art.texture = load("res://assets/hero.jpg")
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(art)
	var box := _column(60, 80)
	_logo(box)
	_spacer(box)
	box.add_child(_label("Başlamak için dokun", 44))

func _row(box: VBoxContainer) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(row)
	return row

func _icon(path: String, size: int) -> TextureRect:
	var r := TextureRect.new()
	r.texture = load("res://assets/icons/" + path + ".png")
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(size, size)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

func _wallet(box: VBoxContainer) -> void:
	var row := _row(box)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(_icon("crystal", 54))
	row.add_child(_label(str(Data.state.crystals), 40, Color("9ff5ff")))
	row.add_child(_icon("p_key", 54))
	row.add_child(_label(str(Data.state.keys), 40, Color("ffd97a")))

func _menu() -> void:
	var box := _column(40, 30)
	_wallet(box)
	_logo(box, 70)
	box.add_child(_label("En iyi: %d" % Data.state.best, 30, Color("d8d4ff")))
	_spacer(box)
	box.add_child(_button("OYNA", game.start_run, Color("f0701c"), 62, 140))
	var row := _row(box)
	row.add_child(_button("KARAKTERLER", _open_shop.bind("character"), Color("4a35b0"), 30, 92))
	row.add_child(_button("KIYAFETLER", _open_shop.bind("outfit"), Color("a0308c"), 30, 92))
	row = _row(box)
	row.add_child(_button("GÜÇLER", game.set_mode.bind("powers"), Color("1478a8"), 30, 92))
	row.add_child(_button("GÖREVLER", game.set_mode.bind("missions"), Color("12836a"), 30, 92))
	row = _row(box)
	var gift := _button("HEDİYE ◆100" if Data.gift_ready() else "YARIN GEL", _gift, Color("b8860b"), 28, 80)
	gift.disabled = not Data.gift_ready()
	row.add_child(gift)
	row.add_child(_button("SES: AÇIK" if Data.state.sound else "SES: KAPALI", _toggle_sound, Color("2c2760"), 28, 80))

func _gift() -> void:
	Data.take_gift()
	Sfx.play("power")
	show_screen("menu")

func _toggle_sound() -> void:
	Data.state.sound = not Data.state.sound
	Data.save()
	Sfx.apply()
	show_screen("menu")

func _items() -> Array:
	return Data.CHARACTERS if tab == "character" else Data.OUTFITS

func _open_shop(kind: String) -> void:
	tab = kind
	preview = _items().find(Data.find(_items(), Data.state[tab]))
	game.set_mode("shop")

func _browse(step: int) -> void:
	preview = wrapi(preview + step, 0, _items().size())
	var item: Dictionary = _items()[preview]
	if tab == "character":
		game.rebuild_hero(item)
	else:
		game.rebuild_hero({}, item)
	show_screen("shop")

func _buy() -> void:
	if Data.buy_or_select(tab, _items()[preview]):
		Sfx.play("power")
	show_screen("shop")

func _shop() -> void:
	var item: Dictionary = _items()[preview]
	var box := _column(40, 30)
	_wallet(box)
	box.add_child(_label("KARAKTERLER" if tab == "character" else "KIYAFETLER", 56))
	_spacer(box)
	box.add_child(_label(item.name, 56, Color("ffd23f")))
	var row := _row(box)
	row.add_child(_button("<", _browse.bind(-1)))
	row.add_child(_button(">", _browse.bind(1)))
	var owned: bool = Data.state.owned.has(item.id)
	var selected: bool = Data.state[tab] == item.id
	var text := "SEÇİLİ" if selected else ("SEÇ" if owned else "SATIN AL  ◆ %d" % item.price)
	var buy := _button(text, _buy, Color("12936a"), 42, 116)
	buy.disabled = selected or (not owned and Data.state.crystals < item.price)
	box.add_child(buy)
	box.add_child(_button("GERİ", game.set_mode.bind("menu"), Color("2c2760"), 32, 84))

func _panel(box: VBoxContainer) -> HBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _style(Color(0.13, 0.08, 0.32, 0.92), Color("6a5ad0")))
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	box.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.add_child(row)
	return row

func _text(parent: Control, text: String, size: int, color := Color.WHITE) -> void:
	var l := _label(text, size, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)

func _upgrade(id: String) -> void:
	var at := scroll.scroll_vertical
	if Data.upgrade(id):
		Sfx.play("power")
	show_screen("powers")
	scroll.set_deferred("scroll_vertical", at)

func _powers() -> void:
	_shade(0.45)
	var box := _column(40, 30)
	_wallet(box)
	box.add_child(_label("GÜÇLER", 56))
	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 12)
	scroll.add_child(list)
	for id in Data.POWERS:
		var p: Dictionary = Data.POWERS[id]
		var row := _panel(list)
		row.add_child(_icon("p_" + id, 110))
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.mouse_filter = Control.MOUSE_FILTER_PASS
		row.add_child(info)
		_text(info, p.name, 32, Color("ffd97a"))
		_text(info, p.desc, 23)
		if p.time > 0.0:
			var l := Data.level(id)
			_text(info, "%s  %d sn" % ["■".repeat(l) + "□".repeat(5 - l), Data.duration(id)], 26, Color("7ff6ff"))
			var full := l >= 5
			var b := _button("TAM" if full else "◆ %d" % Data.UPGRADE_COSTS[l], _upgrade.bind(id), Color("12936a"), 26, 76)
			b.size_flags_horizontal = Control.SIZE_SHRINK_END
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			b.custom_minimum_size.x = 140
			b.mouse_filter = Control.MOUSE_FILTER_PASS
			b.disabled = full or Data.state.crystals < Data.UPGRADE_COSTS[l]
			row.add_child(b)
	box.add_child(_button("GERİ", game.set_mode.bind("menu"), Color("2c2760"), 32, 84))

func _missions() -> void:
	_shade(0.45)
	var box := _column(40, 30)
	_wallet(box)
	box.add_child(_label("GÖREVLER", 56))
	for m in Data.state.missions:
		var row := _panel(box)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		_text(info, Data.MISSION_TYPES[m.type].text % int(m.goal), 34)
		_text(info, "%d / %d" % [int(m.progress), int(m.goal)], 28, Color("7ff6ff"))
		_text(info, "Ödül: ◆ %d" % int(m.reward), 26, Color("ffd97a"))
	_spacer(box)
	box.add_child(_button("GERİ", game.set_mode.bind("menu"), Color("2c2760"), 32, 84))

func toast(text: String) -> void:
	if is_instance_valid(toast_label):
		toast_label.text = text
		toast_time = 1.8

func _hud() -> void:
	var box := _column(46, 30)
	var row := _row(box)
	row.add_child(_icon("crystal", 58))
	crystal_label = _label("", 44, Color("9ff5ff"))
	row.add_child(crystal_label)
	score_label = _label("", 54)
	score_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(score_label)
	var p := _button("II", game.pause, Color("2c2760"), 34, 76)
	p.size_flags_horizontal = Control.SIZE_SHRINK_END
	p.custom_minimum_size.x = 90
	row.add_child(p)
	chips = _row(box)
	chip_labels = {}
	toast_label = _label("", 42, Color("ffe27a"))
	box.add_child(toast_label)
	if game.distance < 1.0:
		toast_label.text = "Kaydır: ← →  ↑ zıpla  ↓ kay"
		toast_label.add_theme_font_size_override("font_size", 34)
		toast_time = 3.5

## Etkin güçler: simge ve kalan süre.
func _chips() -> void:
	for id in game.powers:
		var left: float = game.powers[id]
		if left > 0.0 and not chip_labels.has(id):
			var chip := HBoxContainer.new()
			chip.add_child(_icon("p_" + id, 68))
			var l := _label("", 30)
			chip.add_child(l)
			chips.add_child(chip)
			chip_labels[id] = l
		if chip_labels.has(id):
			var l: Label = chip_labels[id]
			l.get_parent().visible = left > 0.0
			l.text = str(ceili(left))

func refresh() -> void:
	if not is_instance_valid(score_label):
		return
	score_label.text = str(game.score())
	crystal_label.text = str(game.run_crystals)
	_chips()
	if toast_time > 0.0:
		toast_time -= get_process_delta_time()
		if toast_time <= 0.0:
			toast_label.text = ""

func _over() -> void:
	_shade(0.6)
	var box := _column(200, 140)
	box.add_child(_label("YAKALANDIN!", 76, Color("ff6fd0")))
	if record:
		box.add_child(_label("YENİ REKOR!", 44, Color("ffd23f")))
	box.add_child(_label(str(game.score()), 120))
	box.add_child(_label("◆ +%d   (toplam %d)" % [game.run_crystals, Data.state.crystals], 36, Color("9ff5ff")))
	_spacer(box)
	var text := "DEVAM ET  (Kilit Taşı: %d)" % Data.state.keys if Data.state.keys > 0 else "DEVAM ET  ◆ %d" % game.REVIVE_COST
	var r := _button(text, game.revive, Color("12936a"))
	r.disabled = not game.can_revive()
	box.add_child(r)
	box.add_child(_button("TEKRAR OYNA", game.start_run, Color("f0701c"), 46, 120))
	box.add_child(_button("ANA MENÜ", game.set_mode.bind("menu")))
