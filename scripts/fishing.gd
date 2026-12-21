extends Node2D
## Câu cá: quăng phao, chờ, cá cắn thì giật, rồi giữ E để kéo (vạch xanh đuổi theo con cá).

## "caught", "early", "missed", "lost" hoặc "cancel"
signal finished(result: String)

const Art := preload("res://scripts/art.gd")
const Ui := preload("res://scripts/ui.gd")
const Fx := preload("res://scripts/fx.gd")
const ToolAnim := preload("res://scripts/tool_anim.gd")

const ZONE := 0.3
const HEIGHT := 150.0

var player: Sprite2D
var sfx: Node
var water := Vector2.ZERO
## Con cá đang cắn và độ khó của nó.
var kind := "fish"
var fish_speed := 0.38
var zone_size := ZONE
var level := 0
var facing := "down"
var phase := "cast"
var t := 0.0
var wait := 0.0
var bobber := Sprite2D.new()
var rod := Sprite2D.new()
var ui: CanvasLayer
var zone_rect: ColorRect
var fish_icon: TextureRect
var bar: ColorRect
# toạ độ trong thanh kéo: 0 là đỉnh, 1 là đáy
var zone := 0.7
var speed := 0.0
var fish := 0.6
var fish_goal := 0.4
var fish_wait := 0.5
var progress := 0.35
var tick := 0.0


func _ready() -> void:
	z_index = 7
	var side := -1.0 if player.flip_h and facing == "side" else 1.0
	rod.texture = Art.get_tex("hold_rod")
	rod.centered = false
	rod.offset = Vector2(-2, -rod.texture.get_height() + 2)
	rod.position = ToolAnim.hand(facing, side < 0) * 2.0
	rod.scale = Vector2(side, 1)
	rod.show_behind_parent = facing == "up"
	rod.rotation = -1.2 * side
	rod.modulate = ToolAnim.tint(level)
	player.add_child(rod)
	bobber.texture = Art.get_tex("bobber")
	bobber.scale = Vector2.ONE * Art.SCALE
	bobber.visible = false
	add_child(bobber)
	var swing := player.create_tween()
	swing.tween_interval(0.15)
	swing.tween_property(rod, "rotation", 0.35 * side, 0.12)
	sfx.play("cast")
	wait = randf_range(1.5, 4.0)


func _tip() -> Vector2:
	var size := rod.texture.get_size()
	var end := Vector2(size.x - 3, -size.y + 3)
	return player.position + (rod.position + (end * rod.scale).rotated(rod.rotation)) * 0.5


func _process(delta: float) -> void:
	if phase == "done":
		return
	delta = minf(delta, 0.05)
	t += delta
	match phase:
		"cast":
			var k := clampf((t - 0.25) / 0.45, 0.0, 1.0)
			bobber.visible = k > 0.0
			bobber.position = _tip().lerp(water, k) + Vector2(0, -sin(k * PI) * 26.0)
			if k >= 1.0:
				phase = "wait"
				t = 0.0
				sfx.play("splash")
				Fx.ripple(self, water)
		"wait":
			bobber.position = water + Vector2(0, sin(t * 3.0))
			wait -= delta
			if wait <= 0.0:
				phase = "bite"
				t = 0.0
				sfx.play("bite", 0.0)
				Fx.burst(self, water, Color("cfeeff"), 14, 45, 160)
				Fx.ripple(self, water, 13.0)
		"bite":
			bobber.position = water + Vector2(sin(t * 40.0), 3.0)
			if t > 1.0:
				_end("missed")
		"reel":
			_reel(delta)
	queue_redraw()


func _draw() -> void:
	if phase != "done" and bobber.visible:
		var a := _tip()
		var b := bobber.position + Vector2(0, -3)
		var sag := 0.0 if phase == "reel" or phase == "bite" else 7.0
		var line := PackedVector2Array()
		for i in 9:
			var k := i / 8.0
			line.append(a.lerp(b, k) + Vector2(0, sin(k * PI) * sag))
		draw_polyline(line, Color(1, 1, 1, 0.75), 0.6)


## Bấm E, Space hoặc chuột.
func press() -> void:
	if phase == "wait":
		_end("early")
	elif phase == "bite":
		phase = "reel"
		_build_ui()


func cancel() -> void:
	_end("cancel")


func _holding() -> bool:
	return Input.is_physical_key_pressed(KEY_E) or Input.is_physical_key_pressed(KEY_SPACE) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)


func _reel(delta: float) -> void:
	speed += (-2.4 if _holding() else 1.8) * delta
	zone += speed * delta
	if zone < 0.0 or zone > 1.0 - zone_size:
		zone = clampf(zone, 0.0, 1.0 - zone_size)
		speed *= -0.25
	fish_wait -= delta
	if fish_wait <= 0.0:
		fish_wait = randf_range(0.6, 1.4)
		fish_goal = randf_range(0.05, 0.95)
	fish = move_toward(fish, fish_goal, fish_speed * delta)
	var on := fish >= zone and fish <= zone + zone_size
	progress += (0.34 if on else -0.2) * delta
	tick -= delta
	if on and tick <= 0.0:
		tick = 0.12
		sfx.play("tick", 0.0)
	bobber.position = water + Vector2(sin(t * 25.0) * 1.5, sin(t * 17.0) + 2.0)
	if int(t * 6.0) != int((t - delta) * 6.0):
		Fx.ripple(self, bobber.position, 7.0)
	zone_rect.position.y = zone * HEIGHT
	zone_rect.color = Color("5cc04a") if on else Color("8fae5a")
	fish_icon.position.y = fish * HEIGHT - 10.0
	bar.size.y = clampf(progress, 0.0, 1.0) * HEIGHT
	bar.position.y = HEIGHT - bar.size.y
	if progress >= 1.0:
		_end("caught")
	elif progress <= 0.0:
		_end("lost")


func _rect(parent: Control, color: Color, x: float, w: float, h: float) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.position.x = x
	r.size = Vector2(w, h)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	return r


func _build_ui() -> void:
	ui = CanvasLayer.new()
	ui.layer = 4
	add_child(ui)
	var panel := Ui.panel(ui)
	panel.position = Vector2(400, 100)
	var col := VBoxContainer.new()
	panel.add_child(col)
	col.add_child(Ui.label("Giữ E!"))
	var area := Control.new()
	area.custom_minimum_size = Vector2(44, HEIGHT)
	col.add_child(area)
	_rect(area, Color("2f6f98"), 0, 26, HEIGHT)
	zone_rect = _rect(area, Color("5cc04a"), 0, 26, zone_size * HEIGHT)
	fish_icon = Ui.icon("item_" + kind)
	fish_icon.position.x = 3
	area.add_child(fish_icon)
	_rect(area, Color("5c3a20"), 32, 8, HEIGHT)
	bar = _rect(area, Color("f0b030"), 32, 8, 0)


func _end(result: String) -> void:
	if phase == "done":
		return
	phase = "done"
	if result == "caught":
		Fx.burst(get_parent(), water, Color("cfeeff"), 18, 60, 180)
	rod.queue_free()
	finished.emit(result)
	queue_free()
