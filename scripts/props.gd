class_name Props
## Engeller, kristaller, güçler, UFO.

static func rock(seed_value: int) -> Node3D:
	var n := Node3D.new()
	var spin := Node3D.new()
	spin.name = "Spin"
	spin.position.y = 0.9
	n.add_child(spin)
	Shapes.add(spin, Shapes.asteroid(0.92, seed_value), Shapes.rock_material())
	return n

static func low_fence() -> Node3D:
	var n := Node3D.new()
	var metal := Shapes.mat(Color("2b2f55"), 0.7, 0.35)
	var laser := Shapes.mat(Color("ff2e6e"), 0.0, 0.3, 2.0)
	for side in [-1.0, 1.0]:
		Shapes.add(n, Shapes.cylinder(0.1, 0.16, 0.9), metal, Vector3(side * 0.95, 0.45, 0))
		Shapes.add(n, Shapes.sphere(0.13), laser, Vector3(side * 0.95, 0.92, 0))
	for y in [0.4, 0.72]:
		Shapes.add(n, Shapes.box(1.9, 0.11, 0.11), laser, Vector3(0, y, 0))
	return n

static func high_beam() -> Node3D:
	var n := Node3D.new()
	var metal := Shapes.mat(Color("2b2f55"), 0.7, 0.35)
	var yellow := Shapes.mat(Color("ffc531"), 0.2, 0.4, 0.6)
	for side in [-1.0, 1.0]:
		Shapes.add(n, Shapes.box(0.16, 2.6, 0.16), metal, Vector3(side * 1.02, 1.3, 0))
	Shapes.add(n, Shapes.box(2.2, 1.0, 0.3), metal, Vector3(0, 1.85, 0))
	for i in 4:
		Shapes.add(n, Shapes.box(0.24, 0.9, 0.04), yellow, Vector3(-0.75 + i * 0.5, 1.85, 0.17), Vector3(0, 0, -30))
	Shapes.add(n, Shapes.box(2.2, 0.08, 0.34), Shapes.mat(Color("ff2e6e"), 0.0, 0.3, 2.0), Vector3(0, 1.32, 0))
	return n

static func crystal() -> Node3D:
	var n := Node3D.new()
	var m := Shapes.mat(Color("35e4ff"), 0.3, 0.15, 0.9)
	Shapes.add(n, Shapes.cylinder(0.0, 0.24, 0.32, 6), m, Vector3(0, 0.16, 0))
	Shapes.add(n, Shapes.cylinder(0.24, 0.0, 0.32, 6), m, Vector3(0, -0.16, 0))
	return n

static func power(kind: String) -> Node3D:
	var n := Node3D.new()
	var colors := {"magnet": "ff3b4e", "shield": "46ff8a", "double": "ffd23f"}
	var texts := {"magnet": "M", "shield": "K", "double": "x2"}
	Shapes.add(n, Shapes.sphere(0.5), Shapes.mat(Color(Color(colors[kind]), 0.35), 0.2, 0.1, 0.6))
	Shapes.add(n, Shapes.torus(0.58, 0.66), Shapes.mat(Color(colors[kind]), 0.3, 0.3, 1.5), Vector3.ZERO, Vector3(75, 0, 0))
	var label := Label3D.new()
	label.text = texts[kind]
	label.font_size = 96
	label.outline_size = 24
	label.pixel_size = 0.006
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	n.add_child(label)
	return n

static func ufo() -> Node3D:
	var n := Node3D.new()
	var metal := Shapes.mat(Color("8d96b8"), 0.9, 0.25)
	var glow := Shapes.mat(Color("6dff7a"), 0.0, 0.3, 1.8)
	Shapes.add(n, Shapes.sphere(1.0, 32), metal, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.27, 1.0))
	Shapes.add(n, Shapes.torus(0.88, 1.04), Shapes.mat(Color("47306e"), 0.6, 0.3))
	for i in 10:
		var a := i * TAU / 10.0
		Shapes.add(n, Shapes.sphere(0.09), glow, Vector3(sin(a) * 1.02, 0, cos(a) * 1.02))
	# uzaylı pilot
	var skin := Shapes.mat(Color("7ddc6f"))
	var black := Shapes.mat(Color("0b0b12"), 0.0, 0.1)
	Shapes.add(n, Shapes.capsule(0.16, 0.45), Shapes.mat(Color("5a2a8a")), Vector3(0, 0.34, 0))
	Shapes.add(n, Shapes.sphere(0.27), skin, Vector3(0, 0.68, 0), Vector3.ZERO, Vector3(1.1, 1.0, 1.0))
	for side in [-1.0, 1.0]:
		Shapes.add(n, Shapes.sphere(0.09), black, Vector3(side * 0.12, 0.7, -0.23), Vector3(0, 0, side * 30.0), Vector3(1.0, 0.65, 0.5))
		Shapes.add(n, Shapes.sphere(0.09), black, Vector3(side * 0.12, 0.7, 0.23), Vector3(0, 0, side * 30.0), Vector3(1.0, 0.65, 0.5))
		Shapes.add(n, Shapes.cylinder(0.012, 0.018, 0.2), skin, Vector3(side * 0.12, 0.96, 0), Vector3(0, 0, -side * 22.0))
		Shapes.add(n, Shapes.sphere(0.045), glow, Vector3(side * 0.16, 1.06, 0))
	Shapes.add(n, Shapes.sphere(0.62, 32), Shapes.mat(Color(0.6, 1.0, 0.85, 0.18), 0.3, 0.03), Vector3(0, 0.55, 0), Vector3.ZERO, Vector3(1, 1.05, 1))
	return n
