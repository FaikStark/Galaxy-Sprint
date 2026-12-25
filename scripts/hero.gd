class_name Hero
extends Node3D
## Kahraman: hazır çizim karelerinden canlandırılır.

const HEIGHT := 2.25
const SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha, fog_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(1.0);
uniform float amount = 0.0;
uniform float neck = 0.45;
void fragment() {
	vec4 c = texture(tex, UV);
	float lum = dot(c.rgb, vec3(0.3, 0.6, 0.1));
	if (UV.y > neck) c.rgb = mix(c.rgb, tint * (lum * 1.5 + 0.06), amount);
	ALBEDO = c.rgb;
	ALPHA = c.a;
}
"""
static var _shader: Shader

var quad := QuadMesh.new()
var mesh := MeshInstance3D.new()
var material := ShaderMaterial.new()
var frames := {}
var unit := 0.01
var front_unit := 0.01
var neck_bonus := 0.0

func build(id: String, outfit: Dictionary) -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	for n in ["run0", "run1", "run2", "run3", "run4", "run5", "jump", "slide", "front"]:
		frames[n] = load("res://assets/heroes/%s_%s.png" % [id, n])
	unit = HEIGHT / frames.run0.get_height()
	front_unit = HEIGHT * 1.08 / frames.front.get_height()
	neck_bonus = 0.04 if id == "zib" else 0.0
	material.shader = _shader
	material.set_shader_parameter("tint", Color(outfit.tint))
	material.set_shader_parameter("amount", outfit.amount)
	mesh.mesh = quad
	mesh.material_override = material
	add_child(mesh)
	show_frame("front")

func show_frame(n: String) -> void:
	var tex: Texture2D = frames[n]
	var u := front_unit if n == "front" else unit
	quad.size = Vector2(tex.get_width(), tex.get_height()) * u
	mesh.position.y = quad.size.y * 0.5
	var neck: float = {"front": 0.41, "slide": 0.62}.get(n, 0.45)
	material.set_shader_parameter("tex", tex)
	material.set_shader_parameter("neck", neck + neck_bonus)

func animate(t: float, mode: String, speed := 14.0) -> void:
	mesh.rotation.z = 0.0
	match mode:
		"run":
			var f := t * (speed * 0.75)
			show_frame("run%d" % (int(f) % 6))
			mesh.position.y += absf(sin(f * PI / 3.0)) * 0.07
		"jump":
			show_frame("jump")
		"slide":
			show_frame("slide")
		"fly":
			show_frame("jump")
			mesh.rotation.z = sin(t * 4.0) * 0.08
		"ride":
			show_frame("run0")
			mesh.rotation.z = sin(t * 5.0) * 0.05
		_:
			show_frame("front")
			mesh.position.y += sin(t * 2.5) * 0.03
