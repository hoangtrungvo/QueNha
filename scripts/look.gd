extends RefCounted
## Ngoại hình người chơi: chọn bộ sprite rồi đổi màu. Trong ảnh gốc tóc tô xanh lá và áo xanh dương
## để nhận ra hai vùng này theo sắc độ màu.

const Art := preload("res://scripts/art.gd")

const GENDERS := [["m", "Nam"], ["f", "Nữ"]]
const HAIRS := {"m": ["Tóc ngắn", "Tóc buộc"], "f": ["Tóc dài", "Tết hai bím"]}
const HAIR_COLORS := [["Nâu", Color("8a5030")], ["Đen", Color("3a3340")], ["Vàng", Color("e8b850")],
	["Đỏ", Color("c04a28")], ["Bạch kim", Color("e0dccf")], ["Tím than", Color("6a4a9a")]]
const SKINS := [["Sáng", Color(1.08, 1.08, 1.08)], ["Hồng hào", Color(1.0, 1.0, 1.0)], ["Bánh mật", Color(0.82, 0.74, 0.68)], ["Nâu", Color(0.6, 0.48, 0.42)]]
const SHIRTS := [["Xanh lam", Color("3a6ea8")], ["Đỏ gạch", Color("b04438")], ["Xanh rêu", Color("4f7a3a")],
	["Vàng đất", Color("c99a2e")], ["Tím", Color("7a4f96")], ["Trắng ngà", Color("d8cfb8")]]
const DEFAULT := {"gender": "m", "hair": 0, "hair_color": 0, "skin": 1, "shirt": 0}


static func options(look: Dictionary, key: String) -> Array:
	match key:
		"gender":
			return GENDERS.map(func(g: Array) -> String: return g[1])
		"hair":
			return HAIRS[look.gender]
		"hair_color":
			return HAIR_COLORS.map(func(c: Array) -> String: return c[0])
		"skin":
			return SKINS.map(func(c: Array) -> String: return c[0])
		_:
			return SHIRTS.map(func(c: Array) -> String: return c[0])


## Dữ liệu từ file lưu có thể thiếu hoặc sai, đưa về giá trị hợp lệ.
static func clean(data: Dictionary) -> Dictionary:
	var look := DEFAULT.duplicate()
	if data.get("gender") == "f":
		look.gender = "f"
	for key in ["hair", "hair_color", "skin", "shirt"]:
		look[key] = clampi(int(data.get(key, look[key])), 0, options(look, key).size() - 1)
	return look


static func recolor(src: Image, look: Dictionary) -> Image:
	var out := src.duplicate() as Image
	var hair: Color = HAIR_COLORS[look.hair_color][1]
	var shirt: Color = SHIRTS[look.shirt][1]
	var skin: Color = SKINS[look.skin][1]
	for y in out.get_height():
		for x in out.get_width():
			var c := out.get_pixel(x, y)
			if c.a < 0.5 or c.v < 0.2:
				continue
			var hue := c.h * 360.0
			var to := c
			if hue > 70.0 and hue < 175.0 and c.s > 0.35:
				to = _shade(hair, c.v / 0.65)
			elif hue > 190.0 and hue < 250.0 and c.s > 0.3:
				to = _shade(shirt, c.v / 0.62)
			elif hue > 8.0 and hue < 42.0 and c.v > 0.72 and c.s > 0.2 and c.s < 0.7:
				to = Color(minf(c.r * skin.r, 1.0), minf(c.g * skin.g, 1.0), minf(c.b * skin.b, 1.0))
			to.a = c.a
			out.set_pixel(x, y, to)
	return out


static func _shade(base: Color, k: float) -> Color:
	return Color(minf(base.r * k, 1.0), minf(base.g * k, 1.0), minf(base.b * k, 1.0))


static func _image(look: Dictionary, facing: String, step: int) -> Image:
	return recolor(Art.get_img("look_%s%d_%s_%d" % [look.gender, look.hair, facing, step]), look)


static func frames(look: Dictionary) -> Dictionary:
	var out := {}
	for f in ["down", "up", "side"]:
		out[f] = []
		for step in 3:
			out[f].append(ImageTexture.create_from_image(_image(look, f, step)))
	return out


## Chân dung cắt từ nửa trên của sprite để luôn khớp với ngoại hình đã chọn.
static func portrait(look: Dictionary) -> ImageTexture:
	var body := _image(look, "down", 0)
	var side := mini(body.get_width(), 32)
	var head := body.get_region(Rect2i((body.get_width() - side) / 2, 0, side, side))
	head.resize(56, 56, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(head)
