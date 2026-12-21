extends HBoxContainer
## Thanh đồ 8 ô: 5 dụng cụ chọn được, 3 ô đếm nông sản và thư.

signal picked(index: int)

const Art := preload("res://scripts/art.gd")
const ToolAnim := preload("res://scripts/tool_anim.gd")

const SLOTS := ["hoe", "can", "seed", "sickle", "rod", "bag", "fish", "letter"]
const TOOLS := 5

var selected := 0
var backs: Array = []
var labels: Array = []
var icons: Array = []


func _ready() -> void:
	add_theme_constant_override("separation", 2)
	var theme_font := preload("res://scripts/ui.gd").theme()
	theme = theme_font
	for i in SLOTS.size():
		var back := TextureRect.new()
		back.texture = Art.get_tex("slot")
		back.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				picked.emit(i))
		add_child(back)
		var icon := TextureRect.new()
		icon.texture = Art.get_tex("item_" + SLOTS[i])
		icon.position = ((back.texture.get_size() - icon.texture.get_size()) / 2.0).floor()
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		back.add_child(icon)
		icons.append(icon)
		# phím bấm ở góc trên trái, số lượng ở góc dưới phải
		if i < TOOLS:
			_tag(back, str(i + 1), Vector2(2, -3), Color("ffe9b0"))
		var count := _tag(back, "", Vector2(2, 13), Color.WHITE)
		count.size.x = 24
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		backs.append(back)
		labels.append(count)
	select(0)


func _tag(parent: Control, text: String, at: Vector2, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color("3a2010"))
	l.add_theme_constant_override("outline_size", 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.position = at
	l.text = text
	parent.add_child(l)
	return l


func select(i: int) -> void:
	selected = posmod(i, TOOLS)
	for n in backs.size():
		backs[n].self_modulate = Color(1.3, 1.15, 0.5) if n == selected else Color.WHITE
		backs[n].position.y = -3.0 if n == selected else 0.0


func tool() -> String:
	return SLOTS[selected]


## Dụng cụ cấp cao đổi màu.
func set_levels(levels: Dictionary) -> void:
	for t in levels:
		icons[SLOTS.find(t)].modulate = ToolAnim.tint(levels[t])


## Ô hạt giống hiện gói hạt đang chọn và số còn lại.
func set_seed(kind: String, count: int) -> void:
	var at := SLOTS.find("seed")
	icons[at].texture = Art.get_tex("item_seed" if kind == "pumpkin" else "item_seed_" + kind)
	labels[at].text = str(count)


func set_counts(values: Array) -> void:
	for n in values.size():
		labels[TOOLS + n].text = str(values[n])
