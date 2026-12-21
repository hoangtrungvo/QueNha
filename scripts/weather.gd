extends CanvasLayer
## Thời tiết vẽ trên màn hình: mưa, hạt mưa bắn, giông chớp, sương sớm, gió cuốn lá, bóng mây.

const Ambient := preload("res://scripts/ambient.gd")

const HAZE := """
shader_type canvas_item;
uniform sampler2D noise : repeat_enable, filter_linear;
uniform vec4 tint : source_color;
uniform vec2 scroll;
uniform float strength;
uniform float low;
uniform float high;
void fragment() {
	// làm thô toạ độ để mảng mờ vẫn ra chất pixel
	vec2 uv = floor(UV * vec2(320.0, 180.0)) / vec2(320.0, 180.0);
	float n = texture(noise, uv * vec2(0.9, 0.55) + scroll).r;
	COLOR = vec4(tint.rgb, smoothstep(low, high, n) * strength);
}
"""

var sfx: Node
var rain := CPUParticles2D.new()
var splash := CPUParticles2D.new()
var leaves := CPUParticles2D.new()
var snow := CPUParticles2D.new()
var fog := ColorRect.new()
var clouds := ColorRect.new()
var flash := ColorRect.new()
var drift := 0.0
var next_bolt := 4.0
var thunder_in := -1.0


func _ready() -> void:
	layer = 0
	_haze(clouds, Color(0.05, 0.08, 0.18), 0.45, 0.72)
	add_child(clouds)

	_screen(splash, 90, 0.25, Vector2(320, 180), Vector2(330, 185))
	splash.gravity = Vector2(0, 160)
	splash.direction = Vector2(0, -1)
	splash.spread = 60.0
	splash.initial_velocity_min = 15.0
	splash.initial_velocity_max = 40.0
	splash.scale_amount_min = 1.0
	splash.scale_amount_max = 2.0
	splash.color = Color(0.82, 0.92, 1.0, 0.75)

	_screen(rain, 280, 0.9, Vector2(360, -20), Vector2(420, 4))
	rain.direction = Vector2(-0.2, 1)
	rain.spread = 2.0
	rain.initial_velocity_min = 380.0
	rain.initial_velocity_max = 460.0
	rain.texture = _pixels(["a", "a", "a", "a", "a", "a", "a"], {"a": Color(0.75, 0.86, 1.0, 0.65)})

	_screen(leaves, 55, 5.0, Vector2(690, 160), Vector2(10, 200))
	leaves.direction = Vector2(-1, 0.18)
	leaves.spread = 10.0
	leaves.gravity = Vector2(0, 6)
	leaves.initial_velocity_min = 120.0
	leaves.initial_velocity_max = 210.0
	leaves.scale_amount_min = 1.4
	leaves.scale_amount_max = 2.0
	leaves.angle_min = 0.0
	leaves.angle_max = 360.0
	leaves.angular_velocity_min = -240.0
	leaves.angular_velocity_max = 240.0
	leaves.texture = _pixels([".aa..", "aabb.", ".abbb", "..bb.", "....b"], {"a": Color("8fce4a"), "b": Color("5a9a2c")})
	var mix := Gradient.new()
	mix.set_color(0, Color.WHITE)
	mix.set_color(1, Color(1.6, 0.9, 0.35))
	leaves.color_initial_ramp = mix

	_screen(snow, 140, 5.0, Vector2(320, -10), Vector2(380, 4))
	snow.direction = Vector2(-0.15, 1)
	snow.spread = 14.0
	snow.initial_velocity_min = 24.0
	snow.initial_velocity_max = 52.0
	snow.scale_amount_min = 1.0
	snow.scale_amount_max = 2.2
	snow.texture = _pixels(["aa", "aa"], {"a": Color(1, 1, 1, 0.92)})

	_haze(fog, Color(0.88, 0.92, 0.95), 0.2, 0.75)
	add_child(fog)

	flash.color = Color(0.85, 0.9, 1.0, 0.0)
	flash.size = Vector2(640, 360)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(flash)


func _screen(p: CPUParticles2D, amount: int, life: float, at: Vector2, extents: Vector2) -> void:
	p.position = at
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = extents
	p.gravity = Vector2.ZERO
	p.emitting = false
	p.visible = false
	add_child(p)


func _pixels(rows: Array, colors: Dictionary) -> ImageTexture:
	var i := Image.create_empty(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].length():
			if colors.has(rows[y][x]):
				i.set_pixel(x, y, colors[rows[y][x]])
	return ImageTexture.create_from_image(i)


func _haze(rect: ColorRect, tint: Color, low: float, high: float) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = int(low * 100)
	noise.frequency = 0.012
	var texture := NoiseTexture2D.new()
	texture.noise = noise
	texture.seamless = true
	texture.width = 256
	texture.height = 256
	var shader := Shader.new()
	shader.code = HAZE
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("noise", texture)
	material.set_shader_parameter("tint", tint)
	material.set_shader_parameter("low", low)
	material.set_shader_parameter("high", high)
	material.set_shader_parameter("strength", 0.0)
	rect.material = material
	rect.size = Vector2(640, 360)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.visible = false


func _particles(p: CPUParticles2D, on: bool) -> void:
	if p.emitting != on:
		p.emitting = on
		p.visible = on


func _layer(rect: ColorRect, strength: float, scroll: Vector2) -> void:
	rect.visible = strength > 0.01
	rect.material.set_shader_parameter("strength", strength)
	rect.material.set_shader_parameter("scroll", scroll)


## kind: "clear", "fog", "rain", "wind" hoặc "storm"; view là tâm camera trong thế giới.
func update(delta: float, kind: String, hour: float, outdoors: bool, view: Vector2) -> void:
	drift += delta
	var wet := kind == "rain" or kind == "storm"
	_particles(rain, outdoors and wet)
	_particles(splash, outdoors and wet)
	_particles(leaves, outdoors and (kind == "wind" or kind == "storm"))
	_particles(snow, outdoors and kind == "snow")
	rain.direction = Vector2(-0.55 if kind == "storm" else -0.2, 1)
	Ambient.sway_material().set_shader_parameter("gust", 3.5 if kind == "wind" or kind == "storm" else 1.0)

	# bám theo thế giới để sương và bóng mây không dính vào màn hình
	var anchor := view / Vector2(360.0, 330.0)
	var haze := 0.0
	if kind == "fog":
		haze = 0.55 * clampf((12.0 - hour) / 3.0, 0.0, 1.0)
	elif kind == "clear" and hour < 8.0:
		haze = 0.3 * clampf(8.0 - hour, 0.0, 1.0)
	_layer(fog, haze if outdoors else 0.0, anchor + Vector2(drift * 0.012, drift * 0.003))
	var shade := 0.0
	if hour < 18.0:
		shade = {"clear": 0.1, "wind": 0.14, "rain": 0.16, "storm": 0.28, "fog": 0.0, "snow": 0.05}[kind]
	_layer(clouds, shade if outdoors else 0.0, anchor + Vector2(drift * (0.06 if kind == "wind" or kind == "storm" else 0.02), 0.0))

	flash.color.a = maxf(0.0, flash.color.a - delta * 2.5)
	if kind == "storm":
		next_bolt -= delta
		if next_bolt <= 0.0:
			next_bolt = randf_range(5.0, 13.0)
			flash.color.a = 0.7 if outdoors else 0.0
			thunder_in = randf_range(0.3, 1.2)
	# sấm tới sau chớp một nhịp
	if thunder_in > 0.0:
		thunder_in -= delta
		if thunder_in <= 0.0:
			sfx.play("thunder", 0.2)
