extends Node2D
## Cảnh tranh có lời dẫn. Gán pages = [[tên ảnh, câu], ...] trước khi thêm vào cây.

signal finished

const Art := preload("res://scripts/art.gd")
const Ui := preload("res://scripts/ui.gd")

var pages: Array = []
## "m" hoặc "f": chọn bản tranh đúng giới tính người chơi.
var gender := "m"
var page := 0
var shown := 0.0
var t := 0.0
var picture := Sprite2D.new()
var label := Label.new()


func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	picture.centered = false
	layer.add_child(picture)
	var box := Ui.panel(layer)
	box.position = Vector2(40, 276)
	box.custom_minimum_size = Vector2(560, 76)
	var col := VBoxContainer.new()
	box.add_child(col)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(label)
	var hint := Label.new()
	hint.text = "E: tiếp    Esc: bỏ qua"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.add_theme_color_override("font_color", Color("8a5a34"))
	col.add_child(hint)


func _process(delta: float) -> void:
	t += delta
	shown += delta * 40.0
	var name: String = pages[page][0]
	var variant := "%s_%s" % [name, gender]
	picture.texture = Art.get_tex(variant if ResourceLoader.exists("res://assets/%s.png" % variant) else name)
	# xe lăn bánh thì khung hình xóc nhẹ
	picture.position.y = round(sin(t * 9.0)) if name == "scene_cart" else 0.0
	label.text = pages[page][1]
	label.visible_characters = int(shown)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	get_viewport().set_input_as_handled()
	if event.keycode == KEY_ESCAPE:
		_end()
	elif event.keycode in [KEY_E, KEY_SPACE, KEY_ENTER]:
		if shown < pages[page][1].length():
			shown = 999.0
		elif page < pages.size() - 1:
			page += 1
			shown = 0.0
		else:
			_end()


func _end() -> void:
	set_process_unhandled_input(false)
	finished.emit()
	queue_free()
