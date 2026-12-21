extends RefCounted
## Nạp sprite trong assets (tạo bằng tools/make_sprites.py). Sprite vẽ ở 32px một ô,
## hiển thị với tỉ lệ 0.5 trong thế giới 16 đơn vị một ô.

const SCALE := 0.5
const OUT := Color("2a1c14")


static func get_tex(name: String) -> Texture2D:
	return load("res://assets/%s.png" % name)


static func get_img(name: String) -> Image:
	var i := get_tex(name).get_image()
	i.convert(Image.FORMAT_RGBA8)
	return i


## p là một ô trong Game.plots; days là số ngày cây cần.
static func plot(p: Dictionary, days: int) -> ImageTexture:
	var i: Image
	if p.wild != "":
		# đất hoang: cỏ, chưa thành ruộng
		i = get_img("grass").get_region(Rect2i(0, 0, 32, 32))
		_stamp(i, get_img("wild_" + p.wild))
		return ImageTexture.create_from_image(i)
	if p.tilled:
		i = get_img("soil_wet" if p.watered else "soil_dry")
	else:
		# đất cứng chưa cuốc
		i = get_img("path").get_region(Rect2i(0, 0, 32, 32))
	var rim := Color("4a2c18") if p.tilled else Color("8a5a34")
	for r in [Rect2i(0, 0, 32, 1), Rect2i(0, 31, 32, 1), Rect2i(0, 0, 1, 32), Rect2i(31, 0, 1, 32)]:
		i.fill_rect(r, rim)
	if p.planted:
		var stage: int = 3 if p.stage >= days else mini(2, p.stage * 3 / days)
		var name := "crop_%d" % stage
		if p.kind != "pumpkin" and stage >= 2:
			name = ("ripe_" if stage == 3 else "grow_") + p.kind
		_stamp(i, get_img(name))
	return ImageTexture.create_from_image(i)


static func _stamp(i: Image, over: Image) -> void:
	var at := Vector2i((32 - over.get_width()) / 2, maxi(0, 30 - over.get_height()))
	i.blend_rect(over, Rect2i(Vector2i.ZERO, over.get_size()), at)
