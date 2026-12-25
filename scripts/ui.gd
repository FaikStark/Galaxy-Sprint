class_name GameUI
extends CanvasLayer

var game: Node3D
var root := Control.new()
var record := false
var tab := "character"
var preview := 0
var score_label: Label
var crystal_label: Label
var power_label: Label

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

func _logo(box: VBoxContainer) -> void:
	box.add_child(_label("GALAXY", 100))
	var second := _label("SPRINT", 100, Color("3fe8ff"))
	box.add_child(second)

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
	match screen:
		"splash":
			_splash()
		"menu":
			_menu()
		"shop":
			_shop()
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
	var box := _column(70, 90)
	_logo(box)
	_spacer(box)
	box.add_child(_label("Başlamak için dokun", 40))

func _menu() -> void:
	var box := _column(50, 40)
	box.add_child(_label("◆ %d     En iyi: %d" % [Data.state.crystals, Data.state.best], 34, Color("9ff5ff")))
	_logo(box)
	_spacer(box)
	box.add_child(_button("OYNA", game.start_run, Color("e8671c"), 60, 140))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	box.add_child(row)
	row.add_child(_button("KARAKTERLER", _open_shop.bind("character"), Color("3a2b8c"), 32))
	row.add_child(_button("KIYAFETLER", _open_shop.bind("outfit"), Color("8a2b8c"), 32))
	box.add_child(_button("SES: AÇIK" if Data.state.sound else "SES: KAPALI", _toggle_sound, Color("252046"), 28, 76))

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
	var box := _column(50, 40)
	box.add_child(_label("◆ %d" % Data.state.crystals, 40, Color("9ff5ff")))
	box.add_child(_label("KARAKTERLER" if tab == "character" else "KIYAFETLER", 56))
	_spacer(box)
	box.add_child(_label(item.name, 52, Color("ffd23f")))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	box.add_child(row)
	row.add_child(_button("<", _browse.bind(-1)))
	row.add_child(_button(">", _browse.bind(1)))
	var owned: bool = Data.state.owned.has(item.id)
	var selected: bool = Data.state[tab] == item.id
	var text := "SEÇİLİ" if selected else ("SEÇ" if owned else "SATIN AL  ◆ %d" % item.price)
	var buy := _button(text, _buy, Color("12936a"), 42, 116)
	buy.disabled = selected or (not owned and Data.state.crystals < item.price)
	box.add_child(buy)
	box.add_child(_button("GERİ", game.set_mode.bind("menu"), Color("252046"), 32, 84))

func _hud() -> void:
	var box := _column(46, 30)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(row)
	crystal_label = _label("", 44, Color("9ff5ff"))
	row.add_child(crystal_label)
	score_label = _label("", 52)
	score_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(score_label)
	var p := _button("II", game.pause, Color("252046"), 34, 76)
	p.size_flags_horizontal = Control.SIZE_SHRINK_END
	p.custom_minimum_size.x = 90
	row.add_child(p)
	power_label = _label("", 30, Color("ffd23f"))
	box.add_child(power_label)
	if game.distance < 1.0:
		var hint := _label("Kaydır: ← →  şerit\n↑ zıpla   ↓ eğil", 34)
		box.add_child(hint)
		get_tree().create_timer(3.5).timeout.connect(func() -> void:
			if is_instance_valid(hint):
				hint.hide())

func refresh() -> void:
	if not is_instance_valid(score_label):
		return
	score_label.text = str(game.score())
	crystal_label.text = "◆ %d" % game.run_crystals
	var active: Array[String] = []
	var names := {"magnet": "MIKNATIS", "shield": "KALKAN", "double": "2x PUAN"}
	for k in game.powers:
		if game.powers[k] > 0.0:
			active.append("%s %d" % [names[k], ceili(game.powers[k])])
	power_label.text = "   ".join(active)

func _over() -> void:
	_shade(0.6)
	var box := _column(230, 160)
	box.add_child(_label("YAKALANDIN!", 76, Color("ff5ec4")))
	if record:
		box.add_child(_label("YENİ REKOR!", 44, Color("ffd23f")))
	box.add_child(_label(str(game.score()), 120))
	box.add_child(_label("◆ +%d   (toplam %d)" % [game.run_crystals, Data.state.crystals], 36, Color("9ff5ff")))
	_spacer(box)
	if not game.revived:
		var r := _button("DEVAM ET  ◆ %d" % game.REVIVE_COST, game.revive, Color("12936a"))
		r.disabled = Data.state.crystals < game.REVIVE_COST
		box.add_child(r)
	box.add_child(_button("TEKRAR OYNA", game.start_run, Color("e8671c"), 46, 120))
	box.add_child(_button("ANA MENÜ", game.set_mode.bind("menu")))
