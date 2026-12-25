class_name Shapes
## Ortak 3B parçalar ve malzemeler.

static var _mats := {}

static func mat(color: Color, metal := 0.0, rough := 0.6, glow := 0.0) -> StandardMaterial3D:
	var key := "%s|%s|%s|%s" % [color.to_html(), metal, rough, glow]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.metallic = metal * 0.6
		m.roughness = rough
		if color.a < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		if glow > 0.0:
			m.emission_enabled = true
			m.emission = Color(color, 1.0)
			m.emission_energy_multiplier = glow
		m.rim_enabled = true
		m.rim = 0.35
		_mats[key] = m
	return _mats[key]

static func add(parent: Node3D, mesh: Mesh, material: Material, pos := Vector3.ZERO, rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	mi.rotation_degrees = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi

static func sphere(r: float, segments := 24) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = segments
	m.rings = segments / 2
	return m

static func box(x: float, y: float, z: float) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = Vector3(x, y, z)
	return m

static func capsule(r: float, h: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = h
	m.radial_segments = 16
	m.rings = 6
	return m

static func cylinder(top: float, bottom: float, h: float, segments := 20) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	m.radial_segments = segments
	return m

static func torus(inner: float, outer: float) -> TorusMesh:
	var m := TorusMesh.new()
	m.inner_radius = inner
	m.outer_radius = outer
	m.rings = 32
	m.ring_segments = 10
	return m

static func asteroid(radius: float, seed_value: int) -> ArrayMesh:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 0.9
	var base := sphere(1.0, 18).get_mesh_arrays()
	var verts: PackedVector3Array = base[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = base[Mesh.ARRAY_INDEX]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1) # düz yüzeyli kaya görünümü
	for i in index:
		var v := verts[i]
		var k := 1.0 + noise.get_noise_3dv(v * 1.6) * 0.55
		var shade := 0.75 + noise.get_noise_3dv(v * 4.0) * 0.5
		st.set_color(Color(shade, shade, shade))
		st.add_vertex(v * radius * k)
	st.generate_normals()
	return st.commit()

static func rock_material() -> StandardMaterial3D:
	var m := mat(Color("a07868"), 0.0, 0.95)
	m.vertex_color_use_as_albedo = true
	return m
