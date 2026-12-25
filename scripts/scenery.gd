class_name Scenery
## Aydınlık uzay limanı.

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
	float h = clamp(d.y * 2.2, 0.0, 1.0);
	vec3 col = mix(vec3(0.62, 0.30, 0.72), vec3(0.13, 0.11, 0.42), h);
	col += vec3(0.5, 0.2, 0.6) * smoothstep(0.52, 0.9, noise(d * 3.0) * 0.65 + noise(d * 7.0) * 0.35) * 0.5;
	col += vec3(0.1, 0.4, 0.75) * smoothstep(0.55, 0.95, noise(d * 3.6 + 7.0)) * 0.4;
	col += vec3(step(0.996, hash(floor(d * 180.0)))) * h;
	COLOR = col;
}
"""

static func environment(parent: Node3D) -> void:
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
	env.ambient_light_color = Color("b9b4ee")
	env.ambient_light_energy = 0.75
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color("8a48a8")
	env.fog_depth_begin = 38.0
	env.fog_depth_end = 90.0
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	parent.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, -30, 0)
	sun.light_energy = 0.9
	sun.light_color = Color("fff1dc")
	parent.add_child(sun)

	# güverte, raylar ve gezegen
	Shapes.add(parent, Shapes.box(30, 0.4, 130), Shapes.mat(Color("565a86"), 0.1, 0.8), Vector3(0, -0.26, -52))
	Shapes.add(parent, Shapes.box(7.0, 0.4, 130), Shapes.mat(Color("3b3f66"), 0.3, 0.55), Vector3(0, -0.22, -52))
	var glow := Shapes.mat(Color("49efff"), 0.0, 0.3, 1.4)
	for x in [-3.55, -3.3, 3.3, 3.55]:
		Shapes.add(parent, Shapes.box(0.08, 0.08, 130), glow, Vector3(x, 0.0, -52))
	for lane in [-2.2, 0.0, 2.2]:
		for side in [-0.72, 0.72]:
			Shapes.add(parent, Shapes.box(0.07, 0.04, 130), Shapes.mat(Color("8fa0d8"), 0.7, 0.3), Vector3(lane + side, -0.01, -52))
	var planet := Node3D.new()
	planet.position = Vector3(12, 17, -85)
	Shapes.add(planet, Shapes.sphere(6.5, 40), _nofog(Color("f08fb4")))
	Shapes.add(planet, Shapes.torus(8.5, 11.5), _nofog(Color("ffd9a0")), Vector3.ZERO, Vector3(22, 0, 20), Vector3(1, 0.12, 1))
	parent.add_child(planet)

static func _nofog(color: Color) -> StandardMaterial3D:
	var m := Shapes.mat(color, 0.0, 0.8, 0.2).duplicate() as StandardMaterial3D
	m.disable_fog = true
	return m

## Yolun kenarındaki kayan 10 birimlik dilim.
static func segment(index: int) -> Node3D:
	var n := Node3D.new()
	var wall := Shapes.mat(Color("8d8fc0"), 0.2, 0.55)
	var light := Shapes.mat(Color("d5d7f0"), 0.2, 0.45)
	var cyan := Shapes.mat(Color("49efff"), 0.0, 0.3, 1.2)
	var orange := Shapes.mat(Color("ffac3d"), 0.0, 0.4, 1.0)
	var crane := Shapes.mat(Color("e09a32"), 0.3, 0.5)
	for lane in [-2.2, 0.0, 2.2]:
		for i in 5:
			Shapes.add(n, Shapes.box(1.75, 0.02, 0.28), Shapes.mat(Color("2b2e4d")), Vector3(lane, -0.02, i * 2.0))
	for side in [-1.0, 1.0]:
		var kind := (index * 3 + (0 if side < 0 else 1)) % 4
		var x: float = side * 7.0
		match kind:
			0: # kubbe
				Shapes.add(n, Shapes.cylinder(2.3, 2.4, 1.2), wall, Vector3(x, 0.6, 0))
				Shapes.add(n, Shapes.sphere(2.2, 24), Shapes.mat(Color("6fc8e8"), 0.5, 0.15), Vector3(x, 1.2, 0), Vector3.ZERO, Vector3(1, 0.75, 1))
				Shapes.add(n, Shapes.torus(2.15, 2.35), light, Vector3(x, 1.25, 0))
				Shapes.add(n, Shapes.box(0.1, 0.9, 0.8), orange, Vector3(x - side * 2.36, 0.45, 0))
			1: # kule
				Shapes.add(n, Shapes.cylinder(0.75, 1.0, 5.0), light, Vector3(x, 2.5, 0))
				Shapes.add(n, Shapes.cylinder(1.6, 1.0, 1.0), wall, Vector3(x, 5.4, 0))
				Shapes.add(n, Shapes.cylinder(1.65, 1.65, 0.3), cyan, Vector3(x, 5.9, 0))
				Shapes.add(n, Shapes.sphere(1.2), light, Vector3(x, 6.0, 0), Vector3.ZERO, Vector3(1, 0.5, 1))
				for h in 4:
					Shapes.add(n, Shapes.box(0.1, 0.35, 0.5), orange, Vector3(x - side * 0.92, 0.9 + h * 1.0, 0))
			2: # hangar
				Shapes.add(n, Shapes.box(3.2, 2.4, 5.0), wall, Vector3(x, 1.2, 0))
				Shapes.add(n, Shapes.cylinder(1.6, 1.6, 5.0), light, Vector3(x, 2.4, 0), Vector3(90, 0, 0))
				for i in 3:
					Shapes.add(n, Shapes.box(0.08, 0.7, 1.0), cyan, Vector3(x - side * 1.62, 1.4, -1.5 + i * 1.5))
			3: # vinç ve sandıklar
				Shapes.add(n, Shapes.box(0.35, 7.0, 0.35), crane, Vector3(x + side * 1.0, 3.5, 0))
				Shapes.add(n, Shapes.box(3.8, 0.3, 0.3), crane, Vector3(x - side * 0.5, 6.8, 0))
				Shapes.add(n, Shapes.box(0.05, 2.0, 0.05), wall, Vector3(x - side * 2.0, 5.8, 0))
				Shapes.add(n, Shapes.box(1.0, 0.8, 1.0), Shapes.mat(Color("49b8c8")), Vector3(x - side * 2.0, 4.4, 0))
				for i in 4:
					var s := 1.1 - (i % 2) * 0.3
					Shapes.add(n, Shapes.box(s, s, s), Shapes.mat(Color(["c8844a", "6d77b8"][i % 2])), Vector3(x - side * (1.8 - i * 0.55), s * 0.5, 1.6 + (i % 3) * 0.9))
		# kenar lambası
		Shapes.add(n, Shapes.cylinder(0.06, 0.1, 1.5), wall, Vector3(side * 4.3, 0.75, 4.0))
		Shapes.add(n, Shapes.sphere(0.18), cyan if index % 2 == 0 else orange, Vector3(side * 4.3, 1.6, 4.0))
	return n
