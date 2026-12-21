extends CanvasLayer
## Màn tạo nhân vật. Gán look trước khi thêm vào cây.

signal done(look: Dictionary)

const Art := preload("res://scripts/art.gd")
const Ui := preload("res://scripts/ui.gd")
const Look := preload("res://scripts/look.gd")

const ROWS := [["gender", "Giới tính"], ["hair", "Kiểu tóc"], ["hair_color", "Màu tóc"], ["skin", "Màu da"], ["shirt", "Màu áo"]]

var look: Dictionary = Look.DEFAULT.duplicate()
var row := 0
var t := 0.0
var frames := {}
var body := Sprite2D.new()
var face: TextureRect
var names: Array = []
var values: Array = []


func _ready() -> void:
	layer = 8
	var back := Sprite2D.new()
	back.centered = false
	back.texture = Art.get_tex("scene_cart_" + look.gender)
	back.modulate = Color(0.55, 0.55, 0.6)
	add_child(back)

	var stage := Ui.panel(self)
	stage.position = Vector2(60, 50)
	stage.custom_minimum_size = Vector2(170, 260)
	body.scale = Vector2(3, 3)
	body.position = Vector2(145, 215)
	add_child(body)
	face = Ui.icon("face_an")
	face.position = Vector2(74, 62)
	add_child(face)

	var panel := Ui.panel(self)
	panel.position = Vector2(250, 50)
	panel.custom_minimum_size = Vector2(330, 260)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 3)
	panel.add_child(col)
	col.add_child(Ui.label("TẠO NHÂN VẬT"))
	for n in ROWS.size():
		var line := HBoxContainer.new()
		col.add_child(line)
		var title := Ui.label(ROWS[n][1])
		title.custom_minimum_size = Vector2(90, 0)
		line.add_child(title)
		names.append(title)
		line.add_child(_button("<", func() -> void: change(n, -1)))
		var value := Ui.label()
		value.custom_minimum_size = Vector2(100, 0)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.add_child(value)
		values.append(value)
		line.add_child(_button(">", func() -> void: change(n, 1)))
	col.add_child(_button("Bắt đầu (Enter)", finish))
	col.add_child(Ui.label("W/S: chọn dòng   A/D: đổi"))
	refresh()


func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.theme = Ui.theme()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(action)
	return b


func change(n: int, step: int) -> void:
	row = n
	var key: String = ROWS[n][0]
	var count: int = Look.options(look, key).size()
	if key == "gender":
		look.gender = "f" if look.gender == "m" else "m"
	else:
		look[key] = posmod(look[key] + step, count)
	refresh()


func refresh() -> void:
	for n in ROWS.size():
		var key: String = ROWS[n][0]
		var index: int = (0 if look.gender == "m" else 1) if key == "gender" else look[key]
		values[n].text = Look.options(look, key)[index]
		names[n].add_theme_color_override("font_color", Color("a0391f") if n == row else Color("3d200e"))
	frames = Look.frames(look)
	face.texture = Look.portrait(look)
	_animate()


## Nhân vật bước đi và xoay dần để xem đủ các phía.
func _animate() -> void:
	var facing: String = ["down", "side", "up", "side"][int(t / 2.0) % 4]
	body.flip_h = int(t / 2.0) % 4 == 3
	body.texture = frames[facing][[1, 0, 2, 0][int(t * 6.0) % 4]]


func _process(delta: float) -> void:
	t += delta
	_animate()


func finish() -> void:
	set_process_unhandled_input(false)
	done.emit(look)
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	get_viewport().set_input_as_handled()
	match event.physical_keycode:
		KEY_W, KEY_UP:
			row = posmod(row - 1, ROWS.size())
			refresh()
		KEY_S, KEY_DOWN:
			row = posmod(row + 1, ROWS.size())
			refresh()
		KEY_A, KEY_LEFT:
			change(row, -1)
		KEY_D, KEY_RIGHT:
			change(row, 1)
		KEY_ENTER, KEY_E, KEY_SPACE:
			finish()
