extends CanvasLayer
## Menu tạm dừng, bản đồ và trang hướng dẫn.

## "map", "journal", "help", "sound", "music", "tips", "save", "fullscreen", "title", "quit"
signal action(name: String)
signal closed

const Art := preload("res://scripts/art.gd")
const Ui := preload("res://scripts/ui.gd")

const HELP := """WASD / mũi tên: đi · Shift: chạy
E / Space / chuột trái: làm việc, nói chuyện, bấm vào đồ vật
1-5 hoặc lăn chuột: đổi dụng cụ · Q: đổi loại hạt
G: tặng quà người trước mặt
B: túi đồ · J: sổ tay và việc hôm nay · M: bản đồ
F5: lưu · Esc: menu

Ruộng: cuốc, gieo, tưới, chờ vài ngày rồi gặt. Trời mưa thì khỏi tưới.
Cá: cá chép ở hồ, cá trê sau 18 giờ, cá vàng hay gặp khi mưa.
Gia súc: vuốt ve hôm nay, hôm sau quay lại có trứng, sữa, len.
Đem mọi thứ ra quầy ở chợ bán.
Mỗi mùa một bản nhạc riêng; chim hót mùa xuân, dế kêu mùa hạ, cú rúc mùa thu đông.
Mỗi mùa 10 ngày, cây trái mùa sẽ héo khi sang mùa mới. Mùa đông không trồng được.
Lò rèn trong nhà Ông Bền: nâng cấp dụng cụ. Mỗi mùa có một lễ hội ở quảng trường."""

const PLACES := [["Nhà", 23.5, 13], ["Ruộng", 20, 27], ["Chợ", 65, 22], ["Giếng", 31.5, 24], ["Cầu", 49, 18],
	["Nhà nguyện", 82, 9], ["Trại", 60, 32], ["Cối xay", 78, 33], ["Hồ", 24, 56], ["Vườn táo", 68, 56], ["Miếu", 8, 27]]

## "pause", "map" hoặc "help"
var mode := "pause"
var world: Node2D
var player_at := Vector2.ZERO
var sound_on := true
var music_on := true


func _ready() -> void:
	layer = 7
	var panel := Ui.panel(self)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 3)
	panel.add_child(col)
	match mode:
		"pause":
			col.add_child(Ui.label("Tạm nghỉ"))
			var grid := GridContainer.new()
			grid.columns = 2
			col.add_child(grid)
			for item in [["", "Tiếp tục"], ["map", "Bản đồ (M)"], ["journal", "Sổ tay (J)"], ["help", "Hướng dẫn"],
					["sound", "Tiếng động: " + ("bật" if sound_on else "tắt")], ["music", "Nhạc: " + ("bật" if music_on else "tắt")],
					["tips", "Ẩn/hiện gợi ý"], ["fullscreen", "Toàn màn hình"], ["save", "Lưu (F5)"], ["title", "Về màn đầu"], ["quit", "Lưu và thoát"]]:
				var b := Button.new()
				b.text = item[1]
				b.custom_minimum_size = Vector2(150, 0)
				b.focus_mode = Control.FOCUS_NONE
				b.pressed.connect(_pick.bind(item[0]))
				grid.add_child(b)
		"help":
			col.add_child(Ui.label("Hướng dẫn"))
			col.add_child(Ui.label(HELP))
			col.add_child(Ui.label("Esc: đóng"))
		"map":
			col.add_child(Ui.label("Bản đồ làng   ·   chấm đỏ là mình   ·   Esc: đóng"))
			col.add_child(_map())
	panel.resized.connect(func() -> void: panel.position = ((Vector2(640, 360) - panel.size) / 2.0).floor())


func _map() -> Control:
	var holder := Control.new()
	var scale := 4.4
	holder.custom_minimum_size = Vector2(world.W, world.H) * scale
	var picture := TextureRect.new()
	picture.texture = world.ground_texture
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.size = holder.custom_minimum_size
	holder.add_child(picture)
	for house in world.houses:
		var roof := ColorRect.new()
		roof.color = Color("a8452c")
		roof.position = house.position * scale
		roof.size = house.size * scale
		holder.add_child(roof)
	for p in PLACES:
		var l := Ui.label(p[0])
		l.add_theme_color_override("font_color", Color.WHITE)
		l.add_theme_color_override("font_outline_color", Color("3a2010"))
		l.add_theme_constant_override("outline_size", 4)
		l.position = Vector2(p[1], p[2]) * scale - Vector2(16, 8)
		holder.add_child(l)
	var me := ColorRect.new()
	me.color = Color("ff2a2a")
	me.size = Vector2(8, 8)
	me.position = (player_at / 16.0) * scale - me.size / 2.0
	holder.add_child(me)
	return holder


func _pick(name: String) -> void:
	if name == "":
		close()
	else:
		action.emit(name)


func close() -> void:
	if is_queued_for_deletion():
		return
	closed.emit()
	queue_free()
