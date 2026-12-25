extends Node3D

const LANES := [-2.2, 0.0, 2.2]
const SPAWN_Z := -60.0
const REVIVE_COST := 30
const SEGMENTS := 10

var mode := "splash" # splash, menu, shop, powers, missions, play, pause, over
var camera := Camera3D.new()
var hero: Hero
var shadow: MeshInstance3D
var board: Node3D
var drone: Node3D
var wings: Node3D
var ufo: Node3D
var platform := Node3D.new()
var ui: GameUI
var items: Array[Node3D] = []
var scenery: Array[Node3D] = []

var t := 0.0
var lane := 1
var prev_lane := 1
var y := 0.0
var vy := 0.0
var ground := 0.0
var slide := 0.0
var speed := 15.0
var distance := 0.0
var bonus := 0.0
var run_crystals := 0
var next_row := 0.0
var busy := [0.0, 0.0, 0.0] # trenlerin kapladığı şeritler
var chase := 0.0 # UFO'nun yakın olduğu süre
var safe := 0.0
var revived := false
var powers := {}
var shake := 0.0
var cam_y := 0.0
var touch_start := Vector2.ZERO
var swiped := true

func _ready() -> void:
	Scenery.environment(self)
	for i in SEGMENTS:
		var seg := Scenery.segment(i)
		seg.position.z = 4.0 - i * 10.0
		add_child(seg)
		scenery.append(seg)
	add_child(camera)
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	ufo = Node3D.new()
	ufo.add_child(Props.sprite("obj/ufo", 2.3))
	add_child(ufo)
	Shapes.add(platform, Shapes.cylinder(1.2, 1.4, 0.3, 40), Shapes.mat(Color("d5d7f0"), 0.5, 0.3), Vector3(0, -0.14, 0))
	Shapes.add(platform, Shapes.torus(1.15, 1.25), Shapes.mat(Color("3fe8ff"), 0.0, 0.3, 1.8), Vector3(0, 0.02, 0))
	add_child(platform)
	shadow = Shapes.add(self, Shapes.cylinder(0.55, 0.55, 0.02), Shapes.mat(Color(0.03, 0.02, 0.1, 0.45)))
	board = _wrap(Props.sprite("icons/p_board", 1.9), Vector3(0, -0.6, 0.02))
	drone = _wrap(Props.sprite("icons/p_drone", 0.9), Vector3.ZERO)
	wings = _wrap(Props.sprite("icons/p_wings", 2.8), Vector3(0, 0.0, -0.05))
	ui = GameUI.new()
	ui.game = self
	add_child(ui)
	_reset_powers()
	rebuild_hero()
	set_mode("splash")

func _wrap(s: Sprite3D, offset: Vector3) -> Node3D:
	var n := Node3D.new()
	s.position = offset
	n.add_child(s)
	n.visible = false
	add_child(n)
	return n

func rebuild_hero(character := {}, outfit := {}) -> void:
	if hero:
		hero.queue_free()
	hero = Hero.new()
	add_child(hero)
	var c: Dictionary = character if character else Data.find(Data.CHARACTERS, Data.state.character)
	var o: Dictionary = outfit if outfit else Data.find(Data.OUTFITS, Data.state.outfit)
	hero.build(c.id, o)

func _reset_powers() -> void:
	for k in Data.POWERS:
		powers[k] = 0.0

func showcase() -> bool:
	return mode in ["splash", "menu", "shop", "powers", "missions"]

func set_mode(value: String) -> void:
	# Duraklatıp menüye dönen oyuncu topladığı kristalleri kaybetmesin.
	if mode == "pause" and value == "menu":
		Data.state.crystals += run_crystals
		run_crystals = 0
		Data.save()
	mode = value
	platform.visible = showcase()
	if showcase():
		_clear_items()
		_reset_powers()
		for node in [board, drone, wings]:
			node.visible = false
		rebuild_hero()
		shadow.visible = false
		ufo.position = Vector3(2.2, 3.3, -5)
		camera.fov = 46.0
		camera.position = Vector3(0, 2.0, 7.0 if mode == "menu" else 5.4)
		camera.look_at(Vector3(0, 1.05 if mode == "menu" else 0.6, 0))
	ui.show_screen(mode)

func _clear_items() -> void:
	for item in items:
		item.queue_free()
	items.clear()
	busy = [0.0, 0.0, 0.0]

func start_run() -> void:
	_clear_items()
	_reset_powers()
	lane = 1
	prev_lane = 1
	y = 0.0
	vy = 0.0
	ground = 0.0
	cam_y = 0.0
	slide = 0.0
	speed = 15.0
	distance = 0.0
	bonus = 0.0
	run_crystals = 0
	next_row = 6.0
	chase = 2.5
	safe = 0.0
	revived = false
	mode = "play"
	rebuild_hero()
	platform.visible = false
	shadow.visible = true
	camera.fov = 58.0
	ufo.position = Vector3(0, 0.2, 2.2)
	ufo.visible = true
	_camera(0.0)
	ui.show_screen("play")

func score() -> int:
	return int(distance + bonus)

func _camera(jitter: float) -> void:
	var x := hero.position.x * 0.5
	camera.position = Vector3(x + randf_range(-jitter, jitter), 3.9 + cam_y + randf_range(-jitter, jitter), 5.3)
	camera.rotation = Vector3(deg_to_rad(-15.0), 0, 0)

func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	t += delta
	for item in items:
		var spin := item.get_node_or_null("Spin") as Node3D
		if spin:
			spin.position.y = sin(t * 4.0) * 0.12
		elif item.get_meta("kind") == "rock":
			(item.get_child(0) as Node3D).rotation.z = sin(t * 3.0 + item.position.x) * 0.12
		elif item.get_meta("kind") == "crystal":
			item.scale.x = 0.55 + 0.45 * absf(cos(t * 3.0 + item.position.z * 0.3))
	if mode == "play":
		_play(delta)
	elif showcase():
		hero.position = Vector3.ZERO
		hero.animate(t, "idle")
		ufo.position = Vector3(2.5 + sin(t * 0.6) * 0.2, 2.6 + sin(t * 1.7) * 0.15, -6)
		ufo.visible = mode == "menu" or mode == "shop"
		_scroll(delta * 2.5)
	ui.refresh()

func _scroll(amount: float) -> void:
	for seg in scenery:
		seg.position.z += amount
		if seg.position.z > 14.0:
			seg.position.z -= SEGMENTS * 10.0

func _play(delta: float) -> void:
	speed = minf(30.0, speed + delta * 0.18)
	var v := speed
	if powers.time > 0.0:
		v *= 0.6
	if powers.comet > 0.0:
		v *= 1.7
	var step := v * delta
	var mult := 2.0 if powers.double > 0.0 else 1.0
	distance += step * 0.6
	bonus += step * 0.6 * (mult - 1.0)
	Data.progress("score", score())
	_scroll(step)
	for i in 3:
		busy[i] = maxf(0.0, busy[i] - step)
	next_row -= step
	if next_row <= 0.0:
		_spawn_row()
		next_row = maxf(13.0, speed * 0.78)

	for k in powers:
		if powers[k] > 0.0:
			powers[k] = maxf(0.0, powers[k] - delta)
			if powers[k] == 0.0 and (k == "wings" or k == "comet"):
				safe = 1.8
	safe = maxf(0.0, safe - delta)
	chase = maxf(0.0, chase - delta)
	slide = maxf(0.0, slide - delta)
	hero.position.x = lerpf(hero.position.x, LANES[lane], 1.0 - exp(-14.0 * delta))

	_move_items(delta, step)
	if mode != "play":
		return

	var flying: bool = powers.wings > 0.0
	if flying:
		y = lerpf(y, 4.0, 1.0 - exp(-5.0 * delta))
		vy = 0.0
	else:
		var was_air := y > ground + 0.01
		vy -= 28.0 * delta
		y += vy * delta
		if y <= ground:
			if was_air and ground > 1.0:
				_mission("roofs")
			y = ground
			vy = 0.0
	hero.position.y = y
	var pose := "run"
	if flying:
		pose = "fly"
	elif y > ground + 0.05:
		pose = "jump"
	elif slide > 0.0:
		pose = "slide"
	elif powers.board > 0.0:
		pose = "ride"
	hero.animate(t, pose, v)
	if powers.board > 0.0:
		hero.position.y += 0.2
	hero.visible = safe <= 0.0 or safe > 3.0 or int(t * 14.0) % 2 == 0
	shadow.position = Vector3(hero.position.x, ground + 0.02, 0)

	board.visible = powers.board > 0.0
	board.position = hero.position
	board.position.y += 0.6
	wings.visible = flying
	wings.position = hero.position + Vector3(0, 1.0 + sin(t * 9.0) * 0.08, 0)
	drone.visible = powers.drone > 0.0
	drone.position = hero.position + Vector3(1.1, 2.0 + sin(t * 5.0) * 0.12, 0)

	var target := Vector3(hero.position.x * 0.85, ground - 0.2 + sin(t * 3.0) * 0.1, 1.9 if chase > 0.0 else 9.0)
	ufo.position = ufo.position.lerp(target, 1.0 - exp(-3.0 * delta))

	shake = maxf(0.0, shake - delta * 2.5)
	cam_y = lerpf(cam_y, y * 0.6, 1.0 - exp(-5.0 * delta))
	_camera(shake * 0.2)

func _train_height(item: Node3D, z: float) -> float:
	var d := -z # oyuncunun tren merkezine göre yeri
	var half: float = item.get_meta("length") * 0.5
	if absf(d) <= half:
		return Props.TRAIN_H
	if item.get_meta("ramp") and d > half and d <= half + Props.RAMP:
		return Props.TRAIN_H * (1.0 - (d - half) / Props.RAMP)
	return 0.0

func _move_items(delta: float, step: float) -> void:
	var here := Vector3(hero.position.x, y + 1.0, 0)
	ground = 0.0
	var flying: bool = powers.wings > 0.0
	for i in range(items.size() - 1, -1, -1):
		var item := items[i]
		var kind: String = item.get_meta("kind")
		var old_z := item.position.z
		item.position.z += step
		if kind == "crystal" and powers.magnet > 0.0 and item.position.z > -16.0:
			item.position = item.position.move_toward(here, 45.0 * delta)
		var z := item.position.z
		var dx := absf(item.position.x - hero.position.x)
		var gone := z > 5.0

		if kind == "train":
			gone = z - float(item.get_meta("length")) * 0.5 > 6.0
			var h := _train_height(item, z)
			if h > 0.0 and dx < 1.1 and not flying:
				if y >= h - 0.55:
					ground = maxf(ground, h)
				elif safe <= 0.0 and powers.comet <= 0.0:
					if lane != prev_lane and absf(hero.position.x - LANES[lane]) > 0.2:
						lane = prev_lane # yandan çarptı: geri sek
						_crash()
					elif _crash():
						gone = true
					if mode != "play":
						return
		else:
			var crossed := old_z < 0.6 and z > -0.6
			if crossed and kind == "crystal" and dx < 1.0 and absf(item.position.y - here.y) < 1.2:
				var amount := 2 if powers.double > 0.0 else 1
				run_crystals += amount
				bonus += 5.0 * amount
				_mission("crystals", amount)
				Sfx.play("coin")
				gone = true
			elif crossed and kind == "power" and dx < 1.1 and absf(item.position.y - here.y) < 1.5:
				_collect(item.get_meta("power"))
				return
			elif crossed and dx < 1.2 and safe <= 0.0 and not flying and powers.comet <= 0.0:
				var rel := y - item.position.y # engelin kendi zeminine göre
				var hit := (kind == "rock" and rel < 1.3) or (kind == "low" and rel < 0.8) or (kind == "high" and rel < 1.4 and (slide <= 0.0 or rel > 0.4))
				if hit:
					if _crash():
						gone = true
					if mode != "play":
						return
		if gone:
			item.queue_free()
			items.remove_at(i)

func _mission(type: String, amount := 1) -> void:
	if Data.progress(type, amount):
		ui.toast("GÖREV TAMAM!")
		Sfx.play("power")

func _collect(id: String) -> void:
	for i in range(items.size() - 1, -1, -1):
		var item := items[i]
		if item.get_meta("kind") == "power" and absf(item.position.z) < 0.8:
			item.queue_free()
			items.remove_at(i)
	Sfx.play("power")
	_mission("powers")
	if id == "capsule":
		if randf() < 0.4:
			var gift := [20, 30, 50, 100][randi() % 4] as int
			run_crystals += gift
			ui.toast("KAPSÜL: ◆ +%d" % gift)
			return
		var pool := Data.POWERS.keys()
		id = pool[randi() % pool.size()]
	ui.toast(Data.POWERS[id].name)
	match id:
		"wormhole":
			_clear_items()
			distance += 250.0
			safe = 1.5
			next_row = 25.0
		"key":
			Data.state.keys += 1
			Data.save()
		_:
			powers[id] = Data.duration(id)
			if id == "wings":
				slide = 0.0
				for j in 30:
					_add(Props.crystal(), "crystal", (int(j / 5.0)) % 3, -12.0 - j * 2.2, 5.0)

## Çarpma. Engel yok olmalıysa true döner.
func _crash() -> bool:
	Sfx.play("hit")
	shake = 0.8
	Input.vibrate_handheld(100)
	for guard in ["drone", "board"]:
		if powers[guard] > 0.0:
			powers[guard] = 0.0
			safe = 1.5
			ui.toast("KURTARDI!")
			return true
	# İlk çarpmada UFO yaklaşır; yaklaşmışken ikinci çarpma yakalatır.
	if chase > 0.0:
		_game_over()
		return false
	chase = 6.0
	safe = 1.3
	return true

func _game_over() -> void:
	if mode != "play":
		return
	mode = "over"
	hero.visible = true
	ufo.position = Vector3(hero.position.x, y + 2.4, 0.2)
	Data.state.crystals += run_crystals
	var record: bool = score() > Data.state.best
	if record:
		Data.state.best = score()
	Data.save()
	ui.record = record
	ui.show_screen("over")

func can_revive() -> bool:
	return Data.state.keys > 0 or (not revived and Data.state.crystals >= REVIVE_COST)

func revive() -> void:
	if not can_revive():
		return
	if Data.state.keys > 0:
		Data.state.keys -= 1
	else:
		Data.state.crystals -= REVIVE_COST
		revived = true
	Data.save()
	run_crystals = 0 # bu koşunun kristalleri zaten kasaya eklendi
	_clear_items()
	_reset_powers()
	chase = 0.0
	safe = 2.0
	y = 0.0
	vy = 0.0
	next_row = 20.0
	mode = "play"
	ui.show_screen("play")

func _add(node: Node3D, kind: String, lane_index: int, z: float, height := 0.0) -> Node3D:
	node.set_meta("kind", kind)
	node.position = Vector3(LANES[lane_index], height, z)
	add_child(node)
	items.append(node)
	return node

func _spawn_train(lane_index: int) -> void:
	var length := float(randi_range(4, 6) * 2)
	# orta şeritte hep rampa olur ki yol kapanmasın
	var ramp := lane_index == 1 or randf() < 0.6
	var z := SPAWN_Z - length * 0.5 - Props.RAMP
	var train := Props.train(length, ramp, randi() % 3)
	train.set_meta("length", length)
	train.set_meta("ramp", ramp)
	_add(train, "train", lane_index, z)
	busy[lane_index] = length + Props.RAMP + 10.0
	for j in int(length / 2.0):
		_add(Props.crystal(), "crystal", lane_index, z + length * 0.5 - 1.0 - j * 2.0, Props.TRAIN_H + 0.8)

func _spawn_row() -> void:
	var open: Array = [0, 1, 2].filter(func(l: int) -> bool: return busy[l] <= 0.0)
	open.shuffle()
	if open.size() >= 2 and distance > 40.0 and randf() < 0.45:
		_spawn_train(open.pop_back())
	if open.is_empty():
		return
	var free: int = open.pop_back() # bu şeritte engel yok
	var count := mini(open.size(), 1 if distance < 150.0 else randi_range(1, 2))
	for i in count:
		var l: int = open[i]
		var roll := randf()
		if roll < 0.4:
			_add(Props.rock(), "rock", l, SPAWN_Z)
		elif roll < 0.72:
			_add(Props.low_fence(), "low", l, SPAWN_Z)
			for j in 3:
				_add(Props.crystal(), "crystal", l, SPAWN_Z + (j - 1) * 2.2, 2.3 if j == 1 else 1.8)
		else:
			_add(Props.high_beam(), "high", l, SPAWN_Z)
	if randf() < 0.14:
		var pool := ["board", "comet", "gravity", "magnet", "drone", "wings", "time", "double", "magnet", "double", "capsule", "capsule", "wormhole"]
		if randf() < 0.12:
			pool = ["key"]
		var id: String = pool[randi() % pool.size()]
		_add(Props.power(id), "power", free, SPAWN_Z, 1.2).set_meta("power", id)
	else:
		for j in 5:
			_add(Props.crystal(), "crystal", free, SPAWN_Z + j * 1.6, 0.9)

func act(action: String) -> void:
	if mode != "play":
		return
	match action:
		"left", "right":
			var next := clampi(lane + (-1 if action == "left" else 1), 0, 2)
			if next != lane:
				prev_lane = lane
				lane = next
		"up":
			if y <= ground + 0.05 and powers.wings <= 0.0:
				vy = 15.0 if powers.gravity > 0.0 else 10.8
				slide = 0.0
				Sfx.play("jump")
				_mission("jumps")
		"down":
			slide = 0.75
			if y > ground + 0.05:
				vy = -18.0
			Sfx.play("slide")
			_mission("slides")

func pause() -> void:
	if mode == "play":
		mode = "pause"
		ui.show_screen("pause")

func resume() -> void:
	mode = "play"
	ui.show_screen("play")

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		touch_start = event.position
		swiped = not event.pressed
		if event.pressed and mode == "splash":
			set_mode("menu")
	elif event is InputEventScreenDrag and not swiped:
		var d: Vector2 = event.position - touch_start
		if d.length() > 40.0:
			swiped = true
			if absf(d.x) > absf(d.y):
				act("right" if d.x > 0.0 else "left")
			else:
				act("down" if d.y > 0.0 else "up")
	elif event is InputEventKey and event.pressed and not event.echo:
		var keys := {KEY_LEFT: "left", KEY_RIGHT: "right", KEY_UP: "up", KEY_DOWN: "down"}
		if keys.has(event.keycode):
			act(keys[event.keycode])

func _notification(what: int) -> void:
	if ui == null:
		return
	if what == NOTIFICATION_APPLICATION_PAUSED:
		pause()
		Data.save()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		match mode:
			"play":
				pause()
			"pause", "over", "shop", "powers", "missions":
				set_mode("menu")
			_:
				get_tree().quit()
