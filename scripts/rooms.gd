extends RefCounted
## Bên trong bốn căn nhà. Phòng nằm phía trên bản đồ (y âm) nên không đụng tới làng.
## Toạ độ trong bảng là pixel trên ảnh phòng thu còn 600x448; nhân UNIT ra đơn vị thế giới.

const Art := preload("res://scripts/art.gd")

const UNIT := 0.4
const SIZE := Vector2(240, 179.2)
const IDS := ["nha", "thoren", "banhmi", "laochai"]

const ROOMS := {
	"nha": {"floor": Rect2(136, 190, 328, 212), "door": Vector2(300, 422), "things": [
		["bed", 170, 205, "Đi ngủ", ""],
		["look", 300, 196, "Mở rương", "Trong rương có chiếc khăn len nhỏ, vừa đúng cỡ mình hồi bé. Ai đan nhỉ?"],
		["look", 420, 200, "Xem bếp lò", "Lò còn ấm. Mùi cháo bí của bà."]]},
	"thoren": {"floor": Rect2(40, 185, 530, 222), "door": Vector2(300, 428), "things": [
		["look", 90, 200, "Xem lò rèn", "Than đỏ rực. Ông Bền chưa bao giờ để lò tắt."],
		["forge", 195, 195, "Lò rèn: nâng cấp dụng cụ", ""],
		["look", 375, 195, "Xem giá dụng cụ", "Một móc treo để trống, bên dưới khắc hình con mắt."]]},
	"banhmi": {"floor": Rect2(40, 160, 520, 235), "door": Vector2(300, 404), "things": [
		["look", 95, 172, "Xem lò bánh", "Bánh mật mới ra lò, thơm nức."],
		["look", 240, 165, "Xem quầy bánh", "Có một cái bánh để riêng, không ai được mua."],
		["look", 390, 165, "Xem kệ hũ", "Hũ mật ong ghi chữ: dành cho H."]]},
	"laochai": {"floor": Rect2(64, 204, 488, 200), "door": Vector2(300, 424), "things": [
		["look", 118, 210, "Xem giường", "Chăn gấp vuông vắn kiểu người đi sông."],
		["look", 360, 215, "Xem cuốn sổ", "Sổ ghi mực nước từng ngày. Có một trang bị gập góc từ mười hai năm trước."],
		["look", 500, 225, "Xem giỏ cá", "Cá còn tươi. Mèo Mực mà thấy thì khổ."]]},
}


static func origin(id: String) -> Vector2:
	return Vector2(IDS.find(id) * 600.0, -1200.0)


## Phòng đang đứng ("" là ngoài trời).
static func at(p: Vector2) -> String:
	if p.y >= 0.0:
		return ""
	return IDS[clampi(int(floor((p.x + 180.0) / 600.0)), 0, IDS.size() - 1)]


static func entry(id: String) -> Vector2:
	return origin(id) + (ROOMS[id].door - Vector2(0, 26)) * UNIT


static func walkable(p: Vector2) -> bool:
	var id := at(p)
	var r: Dictionary = ROOMS[id]
	var local := (p - origin(id)) / UNIT
	var door := Rect2(r.door.x - 26, r.floor.end.y - 4, 52, r.door.y - r.floor.end.y + 14)
	return r.floor.has_point(local) or door.has_point(local)


static func build(world: Node2D) -> void:
	for id in IDS:
		var back := ColorRect.new()
		back.color = Color("120c10")
		back.position = origin(id) - Vector2(200, 120)
		back.size = SIZE + Vector2(400, 240)
		back.z_index = -2
		world.soil.add_child(back)
		var picture := Sprite2D.new()
		picture.centered = false
		picture.texture = Art.get_tex("room_" + id)
		picture.position = origin(id)
		picture.scale = SIZE / picture.texture.get_size()
		picture.z_index = -1
		world.soil.add_child(picture)
		var r: Dictionary = ROOMS[id]
		world.spot("exit_" + id, origin(id) + r.door * UNIT, "Ra ngoài", 16.0)
		world.spots.back().indoor = true
		var n := 0
		for t in r.things:
			var sid: String = t[0] if t[0] in ["bed", "forge"] else "look_%s#%d" % [id, n]
			n += 1
			world.spot(sid, origin(id) + Vector2(t[1], t[2]) * UNIT, t[3], 22.0)
			world.spots.back().indoor = true
			world.spots.back().line = t[4]
