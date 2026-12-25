class_name Hero
extends Node3D
## Astronot karakteri. Yüzü +Z yönüne bakar.

var body := Node3D.new()
var head := Node3D.new()
var arms: Array[Node3D] = []
var legs: Array[Node3D] = []
var flames: Array[Node3D] = []

func build(c: Dictionary, o: Dictionary) -> void:
	add_child(body)
	var suit := Shapes.mat(Color(o.main), o.metal, 0.45)
	var accent := Shapes.mat(Color(o.accent), o.metal, 0.4)
	var dark := Shapes.mat(Color(o.dark), 0.1, 0.55)
	var skin := Shapes.mat(Color(c.skin), 0.0, 0.7)
	var cyan := Shapes.mat(Color("3fe8ff"), 0.0, 0.3, 1.4)

	Shapes.add(body, Shapes.capsule(0.34, 0.85), suit, Vector3(0, 1.0, 0))
	Shapes.add(body, Shapes.cylinder(0.33, 0.33, 0.14), dark, Vector3(0, 0.76, 0))
	Shapes.add(body, Shapes.box(0.3, 0.26, 0.1), accent, Vector3(0, 1.1, 0.31))
	Shapes.add(body, Shapes.sphere(0.05), cyan, Vector3(0, 1.12, 0.37))
	Shapes.add(body, Shapes.torus(0.24, 0.36), cyan, Vector3(0, 1.4, 0))
	# sırt çantası ve jet alevleri
	Shapes.add(body, Shapes.box(0.5, 0.55, 0.24), dark, Vector3(0, 1.08, -0.38))
	for side in [-1.0, 1.0]:
		Shapes.add(body, Shapes.capsule(0.11, 0.55), accent, Vector3(side * 0.17, 1.08, -0.52))
		var flame := Shapes.add(body, Shapes.cylinder(0.09, 0.0, 0.3), Shapes.mat(Color("ffb02e"), 0.0, 0.5, 2.0), Vector3(side * 0.17, 0.66, -0.52))
		flames.append(flame)

		var arm := Node3D.new()
		arm.position = Vector3(side * 0.42, 1.27, 0)
		arm.rotation_degrees.z = side * 12.0
		body.add_child(arm)
		Shapes.add(arm, Shapes.sphere(0.15), accent)
		Shapes.add(arm, Shapes.capsule(0.11, 0.55), suit, Vector3(0, -0.25, 0))
		Shapes.add(arm, Shapes.sphere(0.13), dark, Vector3(0, -0.55, 0))
		arms.append(arm)

		var leg := Node3D.new()
		leg.position = Vector3(side * 0.18, 0.72, 0)
		body.add_child(leg)
		Shapes.add(leg, Shapes.capsule(0.14, 0.62), suit, Vector3(0, -0.27, 0))
		Shapes.add(leg, Shapes.box(0.25, 0.2, 0.4), dark, Vector3(0, -0.6, 0.06))
		Shapes.add(leg, Shapes.box(0.26, 0.06, 0.42), accent, Vector3(0, -0.69, 0.06))
		legs.append(leg)

	_build_head(c, skin, accent, dark, cyan)

func _build_head(c: Dictionary, skin: Material, accent: Material, dark: Material, cyan: Material) -> void:
	head.position = Vector3(0, 1.82, 0)
	body.add_child(head)
	var hair := Shapes.mat(Color(c.hair), 0.0, 0.5)
	var white := Shapes.mat(Color.WHITE, 0.0, 0.3)
	var black := Shapes.mat(Color("140d1c"), 0.0, 0.3)
	Shapes.add(head, Shapes.sphere(0.36, 32), skin)
	for side in [-1.0, 1.0]:
		Shapes.add(head, Shapes.sphere(0.09), white, Vector3(side * 0.13, 0.02, 0.31), Vector3.ZERO, Vector3(1, 1.15, 0.6))
		Shapes.add(head, Shapes.sphere(0.052), Shapes.mat(Color(c.eye), 0.0, 0.2), Vector3(side * 0.125, 0.015, 0.36), Vector3.ZERO, Vector3(1, 1.1, 0.5))
		Shapes.add(head, Shapes.sphere(0.026), black, Vector3(side * 0.123, 0.015, 0.385))
		Shapes.add(head, Shapes.sphere(0.012), white, Vector3(side * 0.123 + 0.018, 0.04, 0.41))
		Shapes.add(head, Shapes.box(0.15, 0.035, 0.04), black, Vector3(side * 0.13, 0.14, 0.33), Vector3(0, side * 20.0, side * 10.0))
		Shapes.add(head, Shapes.sphere(0.07), skin, Vector3(side * 0.36, -0.02, 0))
	Shapes.add(head, Shapes.sphere(0.04), skin, Vector3(0, -0.07, 0.36))
	Shapes.add(head, Shapes.sphere(0.09), Shapes.mat(Color("5c1626")), Vector3(0, -0.17, 0.3), Vector3.ZERO, Vector3(1.2, 0.55, 0.5))
	Shapes.add(head, Shapes.box(0.15, 0.03, 0.03), white, Vector3(0, -0.145, 0.345))

	if c.style == "antenna":
		for side in [-1.0, 1.0]:
			Shapes.add(head, Shapes.cylinder(0.015, 0.025, 0.2), skin, Vector3(side * 0.14, 0.42, 0), Vector3(0, 0, -side * 20.0))
			Shapes.add(head, Shapes.sphere(0.055), Shapes.mat(Color(c.hair), 0.0, 0.3, 1.5), Vector3(side * 0.18, 0.52, 0))
	else:
		# saç örtüsü, arkadan da dolu görünür
		Shapes.add(head, Shapes.sphere(0.37, 24), hair, Vector3(0, 0.07, -0.07))
		var spike := Shapes.cylinder(0.0, 0.11, 0.26, 8)
		if c.style == "mohawk":
			for i in 7:
				var a := -0.7 + i * 0.35
				Shapes.add(head, spike, hair, Vector3(0, cos(a) * 0.4, -sin(a) * 0.4), Vector3(-rad_to_deg(a), 0, 0), Vector3(0.7, 1.1, 1))
		else:
			for i in 16:
				var yaw := i * TAU / 8.0 + (0.4 if i >= 8 else 0.0)
				var tilt := 0.95 if i < 8 else 0.45
				var dir := Vector3(sin(yaw) * sin(tilt), cos(tilt), cos(yaw) * sin(tilt) - 0.2).normalized()
				var mi := Shapes.add(head, spike, hair, dir * 0.4)
				mi.quaternion = Quaternion(Vector3.UP, dir)
		if c.style == "tails":
			for side in [-1.0, 1.0]:
				Shapes.add(head, Shapes.capsule(0.11, 0.5), hair, Vector3(side * 0.4, -0.06, -0.14), Vector3(0, 0, side * 22.0))

	# gözlük
	Shapes.add(head, Shapes.torus(0.355, 0.385), dark, Vector3(0, 0.2, -0.01), Vector3(-12, 0, 0))
	for side in [-1.0, 1.0]:
		Shapes.add(head, Shapes.torus(0.075, 0.11), Shapes.mat(Color("c8ccd8"), 0.9, 0.25), Vector3(side * 0.14, 0.27, 0.31), Vector3(65, side * 22.0, 0))
		Shapes.add(head, Shapes.sphere(0.085), Shapes.mat(Color("ff9a1f"), 0.5, 0.1, 0.5), Vector3(side * 0.14, 0.27, 0.31), Vector3(-25, side * 22.0, 0), Vector3(1, 1, 0.35))

	# cam kask
	var glass := Shapes.mat(Color(0.65, 0.9, 1.0, 0.13), 0.3, 0.03)
	Shapes.add(head, Shapes.sphere(0.57, 32), glass, Vector3(0, 0.04, 0))
	Shapes.add(head, Shapes.torus(0.37, 0.45), accent, Vector3(0, -0.36, 0))
	for side in [-1.0, 1.0]:
		Shapes.add(head, Shapes.cylinder(0.09, 0.09, 0.07), dark, Vector3(side * 0.56, 0.0, 0), Vector3(0, 0, 90))
		Shapes.add(head, Shapes.sphere(0.04), cyan, Vector3(side * 0.6, 0.0, 0))
	Shapes.add(head, Shapes.sphere(0.06), white, Vector3(-0.26, 0.34, 0.37), Vector3(0, -30, 35), Vector3(1.6, 0.45, 0.2))

func animate(t: float, mode: String) -> void:
	var s := sin(t * 11.0)
	body.rotation = Vector3.ZERO
	body.position = Vector3.ZERO
	for flame in flames:
		flame.scale = Vector3.ONE * (1.0 + 0.25 * sin(t * 40.0))
		flame.visible = mode == "jump"
	match mode:
		"run":
			for i in 2:
				var k := s if i == 0 else -s
				legs[i].rotation.x = k * 0.9
				arms[i].rotation.x = -k * 0.9
			body.position.y = absf(cos(t * 11.0)) * 0.09
			body.rotation.x = 0.1
		"jump":
			legs[0].rotation.x = -0.9
			legs[1].rotation.x = 0.4
			arms[0].rotation.x = -2.4
			arms[1].rotation.x = -2.4
		"slide":
			for i in 2:
				legs[i].rotation.x = -0.2
				arms[i].rotation.x = 0.5
			body.rotation.x = -1.35
			body.position = Vector3(0, 0.3, 0.55)
		"idle":
			for i in 2:
				legs[i].rotation.x = 0.0
				arms[i].rotation.x = sin(t * 2.0 + i) * 0.08
			body.position.y = sin(t * 2.0) * 0.02
