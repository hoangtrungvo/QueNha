extends RefCounted
## Khung và chữ kiểu pixel dùng chung.

const Art := preload("res://scripts/art.gd")


static func theme() -> Theme:
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Tahoma", "Verdana", "sans-serif"])
	font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	font.hinting = TextServer.HINTING_NORMAL
	font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	var th := Theme.new()
	th.default_font = font
	th.default_font_size = 12
	th.set_color("font_color", "Label", Color("3d200e"))
	var box := StyleBoxTexture.new()
	box.texture = Art.get_tex("frame")
	box.set_texture_margin_all(9)
	box.set_content_margin_all(11)
	th.set_stylebox("panel", "PanelContainer", box)
	th.set_color("font_color", "Button", Color("3d200e"))
	th.set_color("font_hover_color", "Button", Color("a0391f"))
	th.set_color("font_disabled_color", "Button", Color("4f3a28"))
	for state in ["normal", "hover", "pressed", "disabled"]:
		var b := box.duplicate() as StyleBoxTexture
		b.modulate_color = {"normal": Color.WHITE, "hover": Color(1.12, 1.1, 1.0), "pressed": Color(0.85, 0.8, 0.75), "disabled": Color(0.86, 0.82, 0.78)}[state]
		th.set_stylebox(state, "Button", b)
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	return th


static func panel(parent: Node) -> PanelContainer:
	var p := PanelContainer.new()
	p.theme = theme()
	parent.add_child(p)
	return p


static func icon(name: String) -> TextureRect:
	var r := TextureRect.new()
	r.texture = Art.get_tex(name)
	r.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	return r


static func label(text := "") -> Label:
	var l := Label.new()
	l.text = text
	return l
