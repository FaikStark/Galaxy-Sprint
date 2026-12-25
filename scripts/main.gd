extends Node3D

const LANES := [-2.2, 0.0, 2.2]
const SPAWN_Z := -62.0
const REVIVE_COST := 30
const SKY := """
shader_type sky;
float hash(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float noise(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}
void sky() {
	vec3 d = EYEDIR;
	float n = noise(d * 2.5) * 0.65 + noise(d * 6.0) * 0.35;
	vec3 col = mix(vec3(0.04, 0.02, 0.12), vec3(0.14, 0.05, 0.32), clamp(1.0 - abs(d.y) * 1.6, 0.0, 1.0));
	col += vec3(0.55, 0.12, 0.55) * smoothstep(0.55, 0.9, n) * 0.6;
	col += vec3(0.05, 0.35, 0.65) * smoothstep(0.6, 0.95, noise(d * 3.3 + 7.0)) * 0.45;
	col += vec3(step(0.996, hash(floor(d * 190.0))));
	COLOR = col;
}
"""

var mode := "splash" # splash, menu, play, pause, over, shop
var camera := Camera3D.new()
var world := Node3D.new()
var hero: Hero
var ufo: Node3D
var platform: Node3D
var shield_bubble: MeshInstance3D
var ui: GameUI
var items: Array[Node3D] = []
var scenery: Array[Node3D] = []

var t := 0.0
var lane := 1
var y := 0.0
var vy := 0.0
var slide := 0.0
var speed := 14.0
var distance := 0.0
var run_crystals := 0
var next_row := 0.0
var chase := 0.0 # UFO'nun yakın olduğu süre
var safe := 0.0
var revived := false
var powers := {"magnet": 0.0, "shield": 0.0, "double": 0.0}
var bonus := 0.0
var shake := 0.0
var touch_start := Vector2.ZERO
var swiped := true

func _ready() -> void:
	_build_environment()
	add_child(world)
	_build_scenery()
	add_child(camera)
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	ufo = Props.ufo()
	add_child(ufo)
	platform = Node3D.new()
	Shapes.add(platform, Shapes.cylinder(1.25, 1.45, 0.3, 40), Shapes.mat(Color("2b2f55"), 0.8, 0.3), Vector3(0, -0.15, 0))
	Shapes.add(platform, Shapes.torus(1.2, 1.3), Shapes.mat(Color("3fe8ff"), 0.0, 0.3, 1.8))
	add_child(platform)
	ui = GameUI.new()
	ui.game = self
	add_child(ui)
	rebuild_hero()
	set_mode("splash")

func _build_environment() -> void:
	var shader := Shader.new()
	shader.code = SKY
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = shader
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8d7ac8")
	env.ambient_light_energy = 0.7
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color("2a1158")
	env.fog_depth_begin = 45.0
	env.fog_depth_end = 95.0
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -32, 0)
	sun.light_energy = 1.1
	sun.light_color = Color("fff0dc")
	add_child(sun)
	var back := DirectionalLight3D.new()
	back.rotation_degrees = Vector3(-20, 140, 0)
	back.light_energy = 0.5
	back.light_color = Color("ff6ad5")
	add_child(back)

func _build_scenery() -> void:
	var floor_mat := Shapes.mat(Color("241c4e"), 0.5, 0.45)
	var panel := Shapes.mat(Color("322866"), 0.5, 0.4)
	var line := Shapes.mat(Color("3fe8ff"), 0.0, 0.3, 1.5)
	var edge := Shapes.mat(Color("ff4fc0"), 0.0, 0.3, 1.5)
	Shapes.add(self, Shapes.box(7.2, 0.4, 130), floor_mat, Vector3(0, -0.21, -52))
	for x in [-3.65, 3.65]:
		Shapes.add(self, Shapes.box(0.18, 0.18, 130), edge, Vector3(x, 0.05, -52))
	# akan yol çizgileri ve kenar kuleleri
	for i in 14:
		var seg := Node3D.new()
		seg.position.z = 10.0 - i * 7.0
		for x in [-1.1, 1.1]:
			Shapes.add(seg, Shapes.box(0.07, 0.02, 3.0), line, Vector3(x, 0.0, 0))
		Shapes.add(seg, Shapes.box(6.8, 0.015, 0.6), panel, Vector3(0, -0.005, 3.5))
		for side in [-1.0, 1.0]:
			var h := 1.5 + float((i * 7 + int(side + 1.0)) % 5)
			Shapes.add(seg, Shapes.box(0.7, h, 0.7), floor_mat, Vector3(side * 5.6, h * 0.5 - 1.5, 0))
			Shapes.add(seg, Shapes.sphere(0.2), line if i % 2 == 0 else edge, Vector3(side * 5.6, h - 1.3, 0))
		world.add_child(seg)
		scenery.append(seg)
	# gezegen, halka ve uzaktaki kayalar
	var planet := Node3D.new()
	planet.position = Vector3(-17, 19, -85)
	Shapes.add(planet, Shapes.sphere(8.0, 40), _nofog(Color("e8559f")))
	Shapes.add(planet, Shapes.torus(10.0, 13.0), _nofog(Color("ffc27a")), Vector3.ZERO, Vector3(24, 0, 18), Vector3(1, 0.15, 1))
	add_child(planet)
	for i in 16:
		var side := -1.0 if i % 2 == 0 else 1.0
		Shapes.add(self, Shapes.asteroid(randf_range(0.4, 1.8), i), Shapes.rock_material(),
			Vector3(side * randf_range(9, 24), randf_range(-6, 12), randf_range(-70, -8)))

func _nofog(color: Color) -> StandardMaterial3D:
	var m := Shapes.mat(color, 0.0, 0.8, 0.15).duplicate() as StandardMaterial3D
	m.disable_fog = true
	return m

func rebuild_hero(character := {}, outfit := {}) -> void:
	if hero:
		hero.queue_free()
	hero = Hero.new()
	add_child(hero)
	hero.build(character if character else Data.current_character(), outfit if outfit else Data.current_outfit())
	shield_bubble = Shapes.add(hero, Shapes.sphere(1.25), Shapes.mat(Color(0.3, 1.0, 0.55, 0.2), 0.2, 0.05, 0.4), Vector3(0, 1.15, 0))
	shield_bubble.visible = false
	_place_menu_hero()

func _place_menu_hero() -> void:
	if mode in ["splash", "menu", "shop"]:
		hero.position = Vector3.ZERO
		hero.rotation.y = 0.0
	else:
		hero.rotation.y = PI

func set_mode(value: String) -> void:
	# Duraklatıp menüye dönen oyuncu topladığı kristalleri kaybetmesin.
	if mode == "pause" and value == "menu":
		Data.state.crystals += run_crystals
		run_crystals = 0
		Data.save()
	mode = value
	var showcase := mode in ["splash", "menu", "shop"]
	platform.visible = showcase
	world.visible = true
	ufo.visible = true
	if showcase:
		_clear_items()
		rebuild_hero()
		camera.position = Vector3(0, 1.9, 5.0)
		camera.look_at(Vector3(0, 1.3 if mode == "menu" else 0.55, 0))
		camera.fov = 46.0
	ui.show_screen(mode)

func _clear_items() -> void:
	for item in items:
		item.queue_free()
	items.clear()

func start_run() -> void:
	_clear_items()
	lane = 1
	y = 0.0
	vy = 0.0
	slide = 0.0
	speed = 14.0
	distance = 0.0
	bonus = 0.0
	run_crystals = 0
	next_row = 14.0
	chase = 2.5
	safe = 0.0
	revived = false
	for k in powers:
		powers[k] = 0.0
	mode = "play"
	rebuild_hero()
	platform.visible = false
	camera.fov = 58.0
	camera.position = Vector3(0, 4.1, 6.1)
	camera.look_at(Vector3(0, 1.3, -5))
	ufo.position = Vector3(0, 0.6, 1.7)
	ui.show_screen("play")

func score() -> int:
	return int(distance + bonus)

func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	t += delta
	for item in items:
		var spin := item.get_node_or_null("Spin") as Node3D
		if spin:
			spin.rotation += Vector3(1.3, 0.7, 0.2) * delta
		elif item.get_meta("kind") in ["crystal", "power"]:
			item.rotation.y += delta * 3.0
	if mode == "play":
		_play(delta)
	elif mode in ["splash", "menu", "shop"]:
		hero.animate(t, "idle")
		hero.rotation.y = sin(t * 0.7) * 0.45
		ufo.position = Vector3(1.9 + sin(t * 0.6) * 0.4, 3.0 + sin(t * 1.7) * 0.2, -6)
		_scroll(delta * 3.0)
	ui.refresh()

func _scroll(amount: float) -> void:
	for seg in scenery:
		seg.position.z += amount
		if seg.position.z > 12.0:
			seg.position.z -= 98.0

func _play(delta: float) -> void:
	speed = minf(32.0, speed + delta * 0.22)
	var step := speed * delta
	distance += step * 0.6
	if powers.double > 0.0:
		bonus += step * 0.6
	_scroll(step)
	next_row -= step
	if next_row <= 0.0:
		_spawn_row()
		next_row = maxf(13.0, speed * 0.75)

	for k in powers:
		powers[k] = maxf(0.0, powers[k] - delta)
	safe = maxf(0.0, safe - delta)
	chase = maxf(0.0, chase - delta)
	slide = maxf(0.0, slide - delta)
	vy -= 27.0 * delta
	y += vy * delta
	if y <= 0.0:
		y = 0.0
		vy = 0.0
	hero.position.x = lerpf(hero.position.x, LANES[lane], 1.0 - exp(-14.0 * delta))
	hero.position.y = y
	hero.position.z = 0.0
	hero.animate(t, "jump" if y > 0.05 else ("slide" if slide > 0.0 else "run"))
	hero.rotation.y = PI
	hero.visible = safe <= 0.0 or int(t * 14.0) % 2 == 0
	shield_bubble.visible = powers.shield > 0.0

	var target := Vector3(hero.position.x * 0.8, 0.55 + sin(t * 3.0) * 0.12, 2.2 if chase > 0.0 else 7.5)
	ufo.position = ufo.position.lerp(target, 1.0 - exp(-3.0 * delta))
	ufo.rotation.z = sin(t * 2.0) * 0.08
	ufo.scale = Vector3.ONE * 0.8

	shake = maxf(0.0, shake - delta * 2.5)
	camera.position = Vector3(hero.position.x * 0.45 + randf_range(-shake, shake) * 0.3, 4.1 + randf_range(-shake, shake) * 0.3, 6.1)
	_move_items(delta, step)

func _move_items(delta: float, step: float) -> void:
	var here := Vector3(hero.position.x, y + 1.0, 0)
	for i in range(items.size() - 1, -1, -1):
		var item := items[i]
		var kind: String = item.get_meta("kind")
		var old_z := item.position.z
		item.position.z += step
		if kind == "crystal" and powers.magnet > 0.0 and item.position.z > -14.0:
			item.position = item.position.move_toward(here, 40.0 * delta)
		var z := item.position.z
		var crossed := old_z < 0.6 and z > -0.6
		var dx := absf(item.position.x - hero.position.x)
		var gone := z > 3.0
		if crossed and kind == "crystal" and dx < 0.9 and absf(item.position.y - here.y) < 1.1:
			run_crystals += 1
			bonus += 5.0
			Sfx.play("coin")
			gone = true
		elif crossed and kind == "power" and dx < 1.0 and absf(item.position.y - here.y) < 1.3:
			powers[item.get_meta("power")] = 10.0
			Sfx.play("power")
			gone = true
		elif crossed and dx < 1.25 and safe <= 0.0:
			var hit := (kind == "rock") or (kind == "low" and y < 0.85) or (kind == "high" and (slide <= 0.0 or y > 0.3))
			if hit:
				_crash(kind)
				if mode != "play":
					return
				gone = kind == "rock"
		if gone:
			item.queue_free()
			items.remove_at(i)

func _crash(kind: String) -> void:
	Sfx.play("hit")
	shake = 0.7
	Input.vibrate_handheld(120)
	if powers.shield > 0.0:
		powers.shield = 0.0
		safe = 1.2
		return
	# İlk çarpmada UFO yaklaşır; yaklaşmışken ikinci çarpma yakalatır.
	if chase > 0.0 or kind == "rock" and speed > 26.0:
		_game_over()
		return
	chase = 7.0
	safe = 1.2

func _game_over() -> void:
	if mode != "play":
		return
	mode = "over"
	hero.visible = true
	ufo.position = Vector3(hero.position.x, 3.0, 0.3)
	Data.state.crystals += run_crystals
	var record: bool = score() > Data.state.best
	if record:
		Data.state.best = score()
	Data.save()
	ui.record = record
	ui.show_screen("over")

func revive() -> void:
	if revived or Data.state.crystals < REVIVE_COST:
		return
	Data.state.crystals -= REVIVE_COST
	Data.save()
	revived = true
	run_crystals = 0 # bu koşunun kristalleri zaten kasaya eklendi
	_clear_items()
	chase = 0.0
	safe = 2.0
	y = 0.0
	vy = 0.0
	next_row = 25.0
	mode = "play"
	ui.show_screen("play")

func _add(node: Node3D, kind: String, lane_index: int, z: float, height := 0.0) -> Node3D:
	node.set_meta("kind", kind)
	node.position = Vector3(LANES[lane_index], height, z)
	add_child(node)
	items.append(node)
	return node

func _spawn_row() -> void:
	var order := [0, 1, 2]
	order.shuffle()
	var free: int = order[0] # her sırada en az bir şerit engelsiz
	var count := 1 if distance < 120.0 else randi_range(1, 2)
	for i in count:
		var lane_index: int = order[i + 1]
		var roll := randf()
		if roll < 0.5:
			_add(Props.rock(randi()), "rock", lane_index, SPAWN_Z)
		elif roll < 0.75:
			_add(Props.low_fence(), "low", lane_index, SPAWN_Z)
			for j in 3:
				_add(Props.crystal(), "crystal", lane_index, SPAWN_Z + (j - 1) * 2.2, 2.1 if j == 1 else 1.6)
		else:
			_add(Props.high_beam(), "high", lane_index, SPAWN_Z)
	if randf() < 0.07:
		var kinds := ["magnet", "shield", "double"]
		var kind: String = kinds[randi() % 3]
		_add(Props.power(kind), "power", free, SPAWN_Z, 1.1).set_meta("power", kind)
	else:
		for j in 5:
			_add(Props.crystal(), "crystal", free, SPAWN_Z + j * 1.6, 0.9)

func act(action: String) -> void:
	if mode != "play":
		return
	match action:
		"left":
			lane = maxi(0, lane - 1)
		"right":
			lane = mini(2, lane + 1)
		"up":
			if y <= 0.01:
				vy = 10.2
				slide = 0.0
				Sfx.play("jump")
		"down":
			slide = 0.75
			if y > 0.0:
				vy = -16.0
			Sfx.play("slide")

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
		if d.length() > 45.0:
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
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		match mode:
			"play":
				pause()
			"pause", "over", "shop":
				set_mode("menu")
			_:
				get_tree().quit()
