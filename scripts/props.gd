class_name Props
## Engeller, trenler, toplanabilirler.

const TRAIN_H := 1.6
const RAMP := 4.0

static func sprite(path: String, width: float, lift := 0.0) -> Sprite3D:
	var s := Sprite3D.new()
	var tex: Texture2D = load("res://assets/" + path + ".png")
	s.texture = tex
	s.pixel_size = width / tex.get_width()
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	s.shaded = false
	s.position.y = tex.get_height() * s.pixel_size * 0.5 + lift
	return s

static func _wrap(child: Node3D) -> Node3D:
	var n := Node3D.new()
	n.add_child(child)
	return n

static func rock() -> Node3D:
	return _wrap(sprite("obj/asteroid", 2.0))

static func low_fence() -> Node3D:
	return _wrap(sprite("obj/fence", 2.15))

static func high_beam() -> Node3D:
	return _wrap(sprite("obj/beam", 2.5, 0.15))

static func crystal() -> Node3D:
	var s := sprite("icons/crystal", 0.62)
	s.position.y = 0.0
	return _wrap(s)

static func power(id: String) -> Node3D:
	var n := Node3D.new()
	var s := sprite("icons/capsule" if id == "capsule" else "icons/p_" + id, 1.35)
	s.position.y = 0.0
	s.name = "Spin"
	n.add_child(s)
	Shapes.add(n, Shapes.torus(0.72, 0.78), Shapes.mat(Color("7ff6ff"), 0.0, 0.3, 1.5), Vector3.ZERO, Vector3(75, 0, 0))
	return n

## Üstünde koşulabilen uzay treni. Merkez z=0; rampa +z ucunda.
static func train(length: float, ramp: bool, tint: int) -> Node3D:
	var n := Node3D.new()
	var shell := Shapes.mat(Color(["e4e7f2", "cfd8f5", "eadcf5"][tint]), 0.2, 0.45)
	var trim := Shapes.mat(Color(["ff9a2e", "35c8ff", "c35cff"][tint]), 0.1, 0.4, 0.35)
	var dark := Shapes.mat(Color("454a66"), 0.4, 0.45)
	var window := Shapes.mat(Color("5ff0ff"), 0.0, 0.2, 1.1)
	var lamp := Shapes.mat(Color("ffd35a"), 0.0, 0.3, 1.8)
	Shapes.add(n, Shapes.box(1.9, 1.25, length), shell, Vector3(0, 0.85, 0))
	Shapes.add(n, Shapes.box(1.72, 0.14, length - 0.3), dark, Vector3(0, TRAIN_H - 0.07, 0))
	for side in [-1.0, 1.0]:
		Shapes.add(n, Shapes.box(0.04, 0.13, length - 0.2), trim, Vector3(side * 0.96, 0.62, 0))
		Shapes.add(n, Shapes.box(0.1, 0.1, length - 0.2), trim, Vector3(side * 0.9, TRAIN_H, 0))
		for i in int(length / 2.0):
			var z := -length * 0.5 + 1.2 + i * 2.0
			Shapes.add(n, Shapes.box(0.05, 0.36, 1.1), window, Vector3(side * 0.96, 1.08, z))
			Shapes.add(n, Shapes.cylinder(0.22, 0.22, 0.14, 14), dark, Vector3(side * 0.86, 0.2, z), Vector3(0, 0, 90))
	for i in int(length / 2.5):
		Shapes.add(n, Shapes.box(1.2, 0.04, 1.2), shell, Vector3(0, TRAIN_H + 0.01, -length * 0.5 + 1.4 + i * 2.5))
	var front := length * 0.5
	Shapes.add(n, Shapes.box(1.55, 1.0, 0.1), dark, Vector3(0, 0.85, front + 0.03))
	if ramp:
		var slope := sqrt(RAMP * RAMP + TRAIN_H * TRAIN_H)
		var holder := Node3D.new()
		holder.position = Vector3(0, TRAIN_H * 0.5, front + RAMP * 0.5)
		holder.rotation.x = atan2(TRAIN_H, RAMP)
		n.add_child(holder)
		Shapes.add(holder, Shapes.box(1.7, 0.1, slope), shell, Vector3(0, -0.05, 0))
		for side in [-1.0, 1.0]:
			Shapes.add(holder, Shapes.box(0.1, 0.12, slope), lamp, Vector3(side * 0.85, 0.01, 0))
		for i in 6:
			Shapes.add(holder, Shapes.box(0.5, 0.03, 0.22), trim, Vector3(0, 0.02, -slope * 0.5 + 0.5 + i * 0.75))
	else:
		Shapes.add(n, Shapes.box(1.2, 0.34, 0.05), window, Vector3(0, 1.13, front + 0.09))
		for side in [-1.0, 1.0]:
			Shapes.add(n, Shapes.sphere(0.13), lamp, Vector3(side * 0.6, 0.55, front + 0.09))
		Shapes.add(n, Shapes.box(1.9, 0.16, 0.06), trim, Vector3(0, 0.3, front + 0.06))
	return n
