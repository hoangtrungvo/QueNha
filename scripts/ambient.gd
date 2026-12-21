extends Node2D
## Không khí của làng: nước chảy, cây đung đưa, đèn đêm, đom đóm.

## Đổi màu những chỗ xanh lá theo mùa: vàng hạ, cam thu, trắng đông.
const RECOLOR := """
global uniform float season;
vec3 seasonal(vec3 c, float leafy) {
	float green = clamp((c.g - max(c.r, c.b)) * 6.0, 0.0, 1.0);
	float blue = clamp((c.b - c.r) * 5.0 - 0.3, 0.0, 1.0);
	if (season > 2.5) {
		vec3 snow = vec3(0.86, 0.92, 0.98) * (0.72 + c.g * 0.4);
		c = mix(c, snow, green * mix(0.78, 0.5, leafy));
		c = mix(c, vec3(0.74, 0.86, 0.95), blue * 0.6);
	} else if (season > 1.5) {
		vec3 field = vec3(c.g * 0.95, c.g * 0.8, c.g * 0.34);
		vec3 tree = vec3(c.g * 1.3, c.g * 0.52, c.g * 0.14);
		c = mix(c, mix(field, tree, leafy), green * mix(0.75, 1.0, leafy));
	} else if (season > 0.5) {
		c = mix(c, c * vec3(1.08, 1.03, 0.78), green);
	}
	return c;
}
"""

const SWAY := """
shader_type canvas_item;
""" + RECOLOR + """
uniform float gust = 1.0;
void vertex() {
	float phase = MODEL_MATRIX[3].x * 0.07 + MODEL_MATRIX[3].y * 0.03;
	VERTEX.x += (sin(TIME * 1.4 + phase) * 1.6 + (gust - 1.0) * sin(TIME * 3.1 + phase * 2.0)) * (1.0 - UV.y);
}
void fragment() {
	vec4 t = texture(TEXTURE, UV);
	COLOR = vec4(seasonal(t.rgb, 1.0), t.a);
}
"""

const STATIC := """
shader_type canvas_item;
""" + RECOLOR + """
void fragment() {
	vec4 t = texture(TEXTURE, UV);
	COLOR = vec4(seasonal(t.rgb, 0.0), t.a);
}
"""

## Chỗ có đèn, tính theo ô: [x, y, bán kính tính theo pixel].
const LIGHTS := [
	[20.5, 16.5, 90], [34.5, 19.3, 90], [45.5, 16.5, 90], [58.5, 19.3, 90], [72.5, 19.3, 90],
	[23.5, 14.0, 80], [39.0, 10.0, 70], [43.0, 24.0, 70], [38.0, 31.0, 60], [76.0, 16.5, 100], [82.5, 9.0, 60],
]

static var sway: ShaderMaterial
static var still: ShaderMaterial
static var season_ready := false

var world: Node2D
var water: Array = []
var lamps: Array = []
var fireflies: Array = []
var time := 0.0


## 0 xuân, 1 hạ, 2 thu, 3 đông.
static func set_season(value: int) -> void:
	if not season_ready:
		season_ready = true
		RenderingServer.global_shader_parameter_add("season", RenderingServer.GLOBAL_VAR_TYPE_FLOAT, float(value))
	else:
		RenderingServer.global_shader_parameter_set("season", float(value))


## Dành cho nền và cây cối không đung đưa.
static func season_material() -> ShaderMaterial:
	if still == null:
		set_season(0)
		var shader := Shader.new()
		shader.code = STATIC
		still = ShaderMaterial.new()
		still.shader = shader
	return still


static func sway_material() -> ShaderMaterial:
	if sway == null:
		set_season(0)
		var shader := Shader.new()
		shader.code = SWAY
		sway = ShaderMaterial.new()
		sway.shader = shader
	return sway


func _ready() -> void:
	for y in world.H:
		for x in world.W:
			if world.is_water(x, y) and not world.is_dock(x, y):
				water.append(Vector2i(x, y))
	var glow := GradientTexture2D.new()
	glow.gradient = Gradient.new()
	glow.gradient.set_color(0, Color(1, 1, 1, 1))
	glow.gradient.set_color(1, Color(1, 1, 1, 0))
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 0.5)
	glow.width = 128
	glow.height = 128
	for l in LIGHTS:
		var light := PointLight2D.new()
		light.texture = glow
		light.texture_scale = l[2] / 64.0
		light.color = Color(1.0, 0.72, 0.38)
		light.position = Vector2(l[0], l[1]) * 16
		light.enabled = false
		add_child(light)
		lamps.append(light)
	for at in [Vector2(24, 49), Vector2(12, 30), Vector2(30, 24), Vector2(68, 52), Vector2(46, 34), Vector2(9, 12)]:
		var p := CPUParticles2D.new()
		p.position = at * 16
		p.amount = 14
		p.lifetime = 4.0
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		p.emission_rect_extents = Vector2(70, 40)
		p.gravity = Vector2.ZERO
		p.initial_velocity_min = 3.0
		p.initial_velocity_max = 9.0
		p.spread = 180.0
		p.scale_amount_min = 1.0
		p.scale_amount_max = 1.5
		var ramp := Gradient.new()
		ramp.set_color(0, Color(0.9, 1.0, 0.4, 0.0))
		ramp.add_point(0.5, Color(0.95, 1.0, 0.5, 1.0))
		ramp.set_color(ramp.get_point_count() - 1, Color(0.9, 1.0, 0.4, 0.0))
		p.color_ramp = ramp
		var bright := CanvasItemMaterial.new()
		bright.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		p.material = bright
		p.z_index = 6
		p.emitting = false
		add_child(p)
		fireflies.append(p)


## dark: 0 là ban ngày, 1 là đêm hẳn.
func update(delta: float, dark: float, raining: bool) -> void:
	time += delta
	for light in lamps:
		light.enabled = dark > 0.05
		light.energy = dark * 0.85
	for p in fireflies:
		var on := dark > 0.6 and not raining
		if p.emitting != on:
			p.emitting = on
	queue_redraw()


## Những vệt sáng trôi theo dòng nước quanh chỗ đang nhìn.
func _draw() -> void:
	var camera := get_viewport().get_camera_2d()
	if camera == null:
		return
	var center := camera.get_screen_center_position()
	var half := Vector2(336, 196) / camera.zoom * 2.0
	var view := Rect2(center - half / 2.0, half)
	for c in water:
		var base := Vector2(c) * 16.0
		if not view.has_point(base):
			continue
		var seed: int = c.x * 37 + c.y * 91
		var k := fposmod(time * 0.45 + (seed % 100) / 100.0, 1.0)
		var at := base + Vector2(2 + seed % 9, 1 + k * 12.0).floor()
		draw_rect(Rect2(at, Vector2(4, 1)), Color(0.8, 0.95, 1.0, sin(k * PI) * 0.6))
