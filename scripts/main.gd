extends Node
## Ghép cảnh truyện, làng, nhân vật, tương tác và giao diện.
## Chụp ảnh thử: Godot --path . -- --shot=<file.png> --view=autumn|winter|festival|forge|free|rain|fog|wind|storm|lamps|room|room2|pause|map|gift|shop|bag|trade|wild|swing|pour|fish|letter|cart|well|village|field|river|shrine|night|talk|journal|creator|market|chapel|farm|lake|map|choice|end_thay|end_dut|end_cung

const Art := preload("res://scripts/art.gd")
const Ui := preload("res://scripts/ui.gd")
const Game := preload("res://scripts/game.gd")
const Story := preload("res://scripts/story.gd")
const World := preload("res://scripts/world.gd")
const Cutscene := preload("res://scripts/cutscene.gd")
const Save := preload("res://scripts/save.gd")
const Look := preload("res://scripts/look.gd")
const Creator := preload("res://scripts/creator.gd")
const Sfx := preload("res://scripts/sfx.gd")
const Fx := preload("res://scripts/fx.gd")
const ToolAnim := preload("res://scripts/tool_anim.gd")
const Fishing := preload("res://scripts/fishing.gd")
const Hotbar := preload("res://scripts/hotbar.gd")
const Shop := preload("res://scripts/shop.gd")
const Menu := preload("res://scripts/menu.gd")
const Music := preload("res://scripts/music.gd")
const Rooms := preload("res://scripts/rooms.gd")
const Weather := preload("res://scripts/weather.gd")
const Ambient := preload("res://scripts/ambient.gd")

## Gợi ý cho người mới: [việc, lời nhắc].
const TIPS := [["move", "Đi bằng WASD hoặc phím mũi tên"], ["talk", "Lại gần một người, bấm E để nói chuyện"],
	["till", "Ở ruộng: chọn Cuốc (1), bấm E"], ["plant", "Chọn Hạt giống (3), gieo lên đất đã cuốc"],
	["water", "Chọn Bình tưới (2), tưới hạt vừa gieo"], ["mail", "Ra bảng tin nhận thư"], ["shop", "Đến quầy ở chợ (phía đông) mua hạt, bán đồ"]]
const SETTINGS := "user://settings.json"

const TOOL_NAMES := {"hoe": "Cuốc", "seed": "Hạt giống", "can": "Bình tưới", "sickle": "Liềm", "rod": "Cần câu"}
const TOOL_VERBS := {"hoe": "Cuốc đất", "seed": "Gieo hạt", "can": "Tưới nước", "sickle": "Gặt"}

const AUTOSAVE_SECONDS := 30.0

const SPEED := 72.0
## Giữ Shift để chạy.
const RUN := 1.8

const ANIMAL_LINES := {"vat_bo": "Ụm bò...", "vat_cuu": "Beee. Lông mềm thật.", "vat_ga": "Cục tác! Cả đàn chạy toán loạn.", "vat_cho": "Gâu! Nó vẫy đuôi như đã quen mình từ lâu."}

var game := Game.new()
## Để trống thì không lưu (dùng khi chụp ảnh thử).
var save_path := Save.PATH
var since_save := 0.0
var title: CanvasLayer
var my_face: Texture2D
var world: Node2D
var player: Sprite2D
var camera := Camera2D.new()
var tint := CanvasModulate.new()
var cat: Sprite2D
var sfx := Sfx.new()
var hotbar: HBoxContainer
var cursor := Sprite2D.new()
var fisher: Node2D
## Đang giữa một động tác dùng dụng cụ.
var acting := false
var note := ""
var note_time := 0.0
var seed_kind := "turnip"
var shop: CanvasLayer
## Người đang chờ mời đổi hạt sau khi nói chuyện xong.
var offer := ""
var menu_screen: CanvasLayer
var music := Music.new()
var sky: CanvasLayer
var tip_box: PanelContainer
var tip_label: Label
var energy_fill: ColorRect
var shown_season := -1
var water_timer := 0.0
var near_water := 0.0
var energy_label: Label
var frames := {}
var facing := "down"
var walk := 0.0
var hour := 7.0
var sleeping := false
var in_scene := false
var queue: Array = []
var menu := CanvasLayer.new()
## Đang chờ người chơi chọn cái kết.
var choosing := false

var hud := CanvasLayer.new()
var stats := {}
var chapter_label: Label
var tasks: Label
var prompt: Label
var dialog: PanelContainer
var face: TextureRect
var speaker: Label
var dialog_text: Label
var journal: PanelContainer
var journal_list := VBoxContainer.new()
var fade := ColorRect.new()


func _ready() -> void:
	add_child(sfx)
	music.sfx = sfx
	add_child(music)
	var prefs: Variant = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS)) if FileAccess.file_exists(SETTINGS) else null
	if prefs is Dictionary:
		sfx.muted = not prefs.get("sound", true)
		music.enabled = prefs.get("music", true)
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	var view: String = args.get("view", "")
	if view != "" or args.has("shot"):
		save_path = ""
	if args.has("look"):
		game.look = Look.clean(JSON.parse_string(args.look))
	if view == "creator":
		_create(func() -> void: pass)
	elif view == "" or view == "title":
		if view == "title" or not Save.read(save_path).is_empty():
			_show_title()
		else:
			_new_game()
	elif view in ["letter", "cart", "well"]:
		var pages: Array = Story.WELL if view == "well" else Story.INTRO.slice(0 if view == "letter" else 3)
		_play_scene(pages, func() -> void: pass)
	else:
		_start_village()
		_setup_view(view)
	if args.has("shot"):
		await get_tree().create_timer(2.0, true, false, true).timeout
		get_viewport().get_texture().get_image().save_png(args.shot)
		get_tree().quit()


func _new_game() -> void:
	_create(func() -> void:
		_play_scene(Story.INTRO, func() -> void:
			_start_village()
			_talk("ba")))


func _create(after: Callable) -> void:
	var creator := Creator.new()
	creator.look = game.look.duplicate()
	creator.done.connect(func(look: Dictionary) -> void:
		game.look = look
		after.call())
	add_child(creator)


func _apply_look() -> void:
	frames = Look.frames(game.look)
	my_face = Look.portrait(game.look)
	player.texture = frames[facing][0]
	player.offset.y = -player.texture.get_height() / 2.0


## Tiếp tục bản lưu rồi mở màn tạo nhân vật để đổi ngoại hình.
func _restyle() -> void:
	_continue()
	in_scene = true
	hud.visible = false
	_create(func() -> void:
		in_scene = false
		hud.visible = true
		_apply_look()
		save_game())


func _show_title() -> void:
	title = CanvasLayer.new()
	add_child(title)
	var picture := Sprite2D.new()
	picture.centered = false
	picture.texture = Art.get_tex("scene_cart_" + Look.clean(Save.read(save_path).get("game", {}).get("look", {})).gender)
	title.add_child(picture)
	var panel := Ui.panel(title)
	panel.position = Vector2(220, 30)
	panel.custom_minimum_size = Vector2(200, 0)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)
	col.add_child(Ui.label("QUÊ NHÀ"))
	for n in [["1. Chơi tiếp", "item_journal", _continue], ["2. Chơi mới", "item_seed", _restart], ["3. Đổi ngoại hình", "item_ring", _restyle]]:
		var b := Button.new()
		b.text = n[0]
		b.icon = Art.get_tex(n[1])
		b.expand_icon = true
		b.custom_minimum_size = Vector2(0, 42)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(n[2])
		col.add_child(b)


func _close_title() -> void:
	title.queue_free()
	title = null


func _continue() -> void:
	var data := Save.read(save_path)
	_close_title()
	_start_village()
	game.load_dict(data.get("game", {}))
	for i in range(world.plot_sprites.size(), game.plots.size()):
		world.add_plot(i, Vector2i(game.plots[i].cell[0], game.plots[i].cell[1]))
	_apply_look()
	hour = float(data.get("hour", 7.0))
	var at := Vector2(float(data.get("x", player.position.x)), float(data.get("y", player.position.y)))
	if world.walkable(at):
		player.position = at
	seed_kind = "turnip"
	if game.seeds.get(seed_kind, 0) <= 0:
		_next_seed()
	cat.position = player.position + Vector2(20, -8)
	world.place_walkers(hour, game.festival_open(hour))
	_refresh_plots()
	_refresh_marks()


func _restart() -> void:
	Save.backup(save_path)
	_close_title()
	_new_game()


func save_game() -> bool:
	# chưa vào làng thì chưa có gì để lưu
	if save_path == "" or player == null:
		return false
	since_save = 0.0
	return Save.write(save_path, {"game": game.to_dict(), "hour": hour, "x": player.position.x, "y": player.position.y})


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()


func _setup_view(view: String) -> void:
	if view in ["rain", "lamps", "fog", "wind", "storm"]:
		game.day = {"rain": 3, "lamps": 5, "fog": 2, "wind": 4, "storm": 6}[view]
		hour = 21.0 if view == "lamps" else (8.0 if view == "fog" else 12.0)
		player.position = Vector2(66, 22) * 16 if view == "lamps" else Vector2(45.5, 27.8) * 16
		world.place_walkers(hour, game.festival_open(hour))
	elif view in ["room", "room2"]:
		_enter("nha" if view == "room" else "banhmi")
	elif view in ["pause", "map"]:
		_open_menu(view)
	elif view == "gift":
		game.items = {"pumpkin": 2, "egg": 1, "carp": 1, "wool": 3}
		player.position = Vector2(27.5, 17.6) * 16
		_open_shop("gift", "ba")
	elif view in ["autumn", "winter", "festival", "forge"]:
		game.day = {"autumn": 25, "winter": 35, "festival": 6, "forge": 1}[view]
		hour = 12.0
		player.position = Vector2(66.5, 24) * 16 if view == "festival" else Vector2(27, 21) * 16
		if view == "forge":
			game.coins = 500
			game.items = {"stone": 12, "wood": 9}
			_enter("thoren")
			_open_shop("forge")
		world.place_walkers(hour, game.festival_open(hour))
	elif view == "free":
		for cell in [Vector2i(28, 27), Vector2i(29, 27), Vector2i(29, 28), Vector2i(30, 28), Vector2i(31, 28)]:
			var i := game.add_plot(cell)
			world.add_plot(i, cell)
		game.plots[Game.PLOT_COUNT + 1].planted = true
		game.plots[Game.PLOT_COUNT + 1].stage = 2
		_refresh_plots()
		hotbar.select(0)
		player.position = Vector2(30.5, 30) * 16
		facing = "up"
		game.energy = 63
	elif view == "wild":
		for i in [12, 13, 14, 18]:
			game.plots[i].wild = ""
			game.plots[i].tilled = true
		for i in [12, 13]:
			game.plots[i].planted = true
			game.plots[i].kind = ["corn", "berry"][i - 12]
			game.plots[i].stage = 4
		_refresh_plots()
		player.position = Vector2(20, 29.5) * 16
	elif view in ["shop", "bag", "trade"]:
		game.items = {"turnip": 4, "corn": 2, "fish": 3, "wood": 6, "stone": 2}
		game.coins = 25
		player.position = Vector2(61, 19) * 16
		if view == "trade":
			_open_shop("trade", "moc")
		else:
			_open_shop(view)
	elif view in ["field", "swing", "pour"]:
		for i in 12:
			var p: Dictionary = game.plots[i]
			p.tilled = i % 6 != 0
			p.planted = p.tilled and i % 6 > 1
			p.kind = ["pumpkin", "turnip", "carrot", "corn"][i / 3]
			p.stage = [0, 0, 0, 2, 3, 4][i % 6]
			p.watered = i % 2 == 0 and p.planted
		_refresh_plots()
		player.position = Vector2(19.5, 22.5) * 16
		if view != "field":
			# làm chậm thời gian để chụp được giữa động tác
			facing = "side"
			player.texture = frames.side[0]
			hotbar.select(0 if view == "swing" else 1)
			acting = true
			Engine.time_scale = 0.09
			ToolAnim.play(hotbar.tool(), player, facing, player.position + Vector2(12, 0), sfx, func() -> void: pass, func() -> void: pass)
	elif view == "fish":
		player.position = Vector2((world.river_x(27) - 0.2) * 16, 27.5 * 16)
		hotbar.select(4)
		_interact(world.nearest_spot(player.position))
		fisher.wait = 0.0
		get_tree().create_timer(1.2, true, false, true).timeout.connect(fisher.press)
	elif view == "river":
		player.position = Vector2(45.5, 27.8) * 16
	elif view == "shrine":
		player.position = Vector2(9, 29) * 16
	elif view == "night":
		game.day = 5
		hour = 20.0
		player.position = Vector2(29, 24) * 16
	elif view in ["market", "chapel", "farm", "lake"]:
		player.position = {"market": Vector2(66, 21), "chapel": Vector2(86, 13), "farm": Vector2(68, 33), "lake": Vector2(27.5, 51)}[view] * 16
	elif view == "map":
		camera.reparent(self)
		camera.position = Vector2(world.W, world.H) * 8.0
		camera.zoom = Vector2.ONE * 0.32
		hud.visible = false
	elif view == "choice":
		game.found.append("gieng")
		game.memories.append("ba")
		_show_choices()
	elif view.begins_with("end_"):
		_play_scene(Story.ENDINGS[view.substr(4)].slice(2), _after_ending)
	elif view == "talk":
		_talk("ba")
	elif view == "journal":
		game.day = 5
		for id in Game.CLUES:
			game.find_clue(id)
		journal.visible = true
		_refresh_journal()


func _play_scene(pages: Array, after: Callable) -> void:
	in_scene = true
	hud.visible = false
	var cut := Cutscene.new()
	cut.pages = pages
	cut.gender = game.look.gender
	cut.finished.connect(func() -> void:
		in_scene = false
		hud.visible = true
		after.call())
	add_child(cut)


func _start_village() -> void:
	world = World.new()
	add_child(world)
	frames = Look.frames(game.look)
	my_face = Look.portrait(game.look)
	player = world.put(frames.down[0], Vector2(23.5, 17.0) * 16)
	cat = world.put(Art.get_tex("muc"), Vector2(25.5, 16.5) * 16)
	camera.zoom = Vector2(2, 2)
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = world.W * 16
	camera.limit_bottom = world.H * 16
	player.add_child(camera)
	cursor.texture = Art.get_tex("cursor")
	cursor.scale = Vector2.ONE * Art.SCALE
	cursor.visible = false
	world.soil.add_child(cursor)
	world.place_walkers(hour, game.festival_open(hour))
	sky = Weather.new()
	sky.sfx = sfx
	add_child(sky)
	camera.make_current()
	add_child(tint)
	_build_hud()
	menu.layer = 6
	add_child(menu)
	_refresh_marks()


func _build_hud() -> void:
	add_child(hud)
	var top := Ui.panel(hud)
	top.position = Vector2(4, 4)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	top.add_child(row)
	stats.time = Ui.label()
	row.add_child(stats.time)
	for k in ["coin"]:
		row.add_child(Ui.icon("item_" + k))
		stats[k] = Ui.label()
		row.add_child(stats[k])
	var todo := Ui.panel(hud)
	todo.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	todo.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	todo.offset_top = 4
	todo.offset_right = -4
	var col := VBoxContainer.new()
	todo.add_child(col)
	chapter_label = Ui.label()
	col.add_child(chapter_label)
	tasks = Ui.label()
	col.add_child(tasks)
	var hint := Ui.panel(hud)
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hint.offset_bottom = -36
	prompt = Ui.label()
	hint.add_child(prompt)

	hotbar = Hotbar.new()
	hotbar.picked.connect(_select)
	hud.add_child(hotbar)
	hotbar.position = Vector2((640 - 8 * 28 - 7 * 2) / 2.0, 328)

	var meter := Ui.panel(hud)
	meter.position = Vector2(604, 212)
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(16, 70)
	meter.add_child(holder)
	var back := ColorRect.new()
	back.color = Color("3a2010")
	back.size = Vector2(16, 70)
	holder.add_child(back)
	energy_fill = ColorRect.new()
	energy_fill.size = Vector2(12, 66)
	energy_fill.position = Vector2(2, 2)
	holder.add_child(energy_fill)
	energy_label = Ui.label("")
	energy_label.position = Vector2(-4, 74)
	holder.add_child(energy_label)

	tip_box = Ui.panel(hud)
	tip_box.position = Vector2(4, 34)
	tip_label = Ui.label()
	tip_box.add_child(tip_label)

	dialog = Ui.panel(hud)
	dialog.position = Vector2(60, 270)
	dialog.custom_minimum_size = Vector2(520, 84)
	var talk_row := HBoxContainer.new()
	talk_row.add_theme_constant_override("separation", 8)
	dialog.add_child(talk_row)
	face = Ui.icon("face_an")
	talk_row.add_child(face)
	var talk_col := VBoxContainer.new()
	talk_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	talk_row.add_child(talk_col)
	speaker = Ui.label()
	speaker.add_theme_color_override("font_color", Color("a0391f"))
	talk_col.add_child(speaker)
	dialog_text = Ui.label()
	dialog_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialog_text.custom_minimum_size = Vector2(420, 0)
	talk_col.add_child(dialog_text)
	dialog.visible = false

	journal = Ui.panel(hud)
	journal.position = Vector2(80, 36)
	journal.custom_minimum_size = Vector2(480, 290)
	journal_list.add_theme_constant_override("separation", 6)
	journal.add_child(journal_list)
	journal.visible = false

	fade.color = Color(0, 0, 0, 0)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(fade)


## Món đồ nảy lên trên đầu nhân vật.
func _pop(names: Array) -> void:
	for n in names.size():
		var s := Sprite2D.new()
		s.texture = Art.get_tex("item_" + names[n])
		s.scale = Vector2.ONE * Art.SCALE
		s.position = player.position + Vector2((n - (names.size() - 1) / 2.0) * 12.0, -30)
		s.z_index = 10
		world.add_child(s)
		var t := s.create_tween()
		t.tween_property(s, "position:y", s.position.y - 12.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_interval(0.5)
		t.tween_property(s, "modulate:a", 0.0, 0.25)
		t.tween_callback(s.queue_free)


func _clue_line(id: String) -> String:
	_pop([Game.CLUES[id].icon.trim_prefix("item_")])
	return "%s:%s (Đã ghi vào sổ: J)" % [Game.CLUES[id].icon, Game.CLUES[id].text]


## lines là các chuỗi "người:lời"; không có "người:" thì là lời dẫn.
func _say(lines: Array) -> void:
	queue = lines.duplicate()
	_next_line()


func _next_line() -> void:
	if queue.is_empty():
		dialog.visible = false
		if offer != "":
			var who := offer
			offer = ""
			_open_shop("trade", who)
		return
	var line: String = queue.pop_front()
	var who := line.get_slice(":", 0)
	var known := Story.NAMES.has(who)
	var title := ""
	var picture := ""
	if known:
		title = Story.NAMES[who]
		picture = "face_" + who
	elif who.begins_with("item_"):
		picture = who
		for c in Game.CLUES.values():
			if c.icon == who:
				title = c.title
	dialog_text.text = Story.address(line.substr(who.length() + 1) if picture != "" else line, game.look.gender)
	speaker.text = title
	speaker.visible = title != ""
	face.visible = picture != ""
	if picture != "":
		face.texture = my_face if who == "an" else Art.get_tex(picture)
		face.custom_minimum_size = Vector2(56, 56)
	dialog.visible = true


func _select(i: int) -> void:
	if i < Hotbar.TOOLS and not _busy():
		hotbar.select(i)
		sfx.play("pick")


## Dòng nhắc ngắn hiện trong chốc lát, không chặn người chơi.
func _flash(text: String) -> void:
	note = text
	note_time = 1.6


func _direction() -> Vector2:
	if facing == "side":
		return Vector2(-1 if player.flip_h else 1, 0)
	return Vector2(0, 1 if facing == "down" else -1)


## Ô đất ngay trước mặt được ưu tiên, nếu không thì điểm gần nhất.
func _target() -> Dictionary:
	var front: Dictionary = world.nearest_spot(player.position + _direction() * 12.0)
	if not front.is_empty() and front.id.begins_with("plot"):
		return front
	return world.nearest_spot(player.position)


func _face(point: Vector2) -> void:
	var d := point - player.position
	if d.length() < 5.0:
		return
	if absf(d.x) > absf(d.y):
		facing = "side"
		player.flip_h = d.x < 0
	else:
		facing = "down" if d.y > 0 else "up"
		player.flip_h = false
	player.texture = frames[facing][0]


func _tired() -> void:
	_flash("Kiệt sức rồi. Ăn gì đó (B) hoặc về ngủ.")
	sfx.play("no", 0.0)


func _slot_of(tool: String) -> int:
	return Hotbar.SLOTS.find(tool)


func _need(tool: String) -> void:
	_flash("Cần %s (phím %d)" % [TOOL_NAMES[tool], _slot_of(tool) + 1])
	sfx.play("no", 0.0)


func _farm(i: int, at: Vector2) -> void:
	var need := game.needed_tool(i)
	if need == "":
		_flash("Đã tưới rồi, mai quay lại.")
		sfx.play("no", 0.0)
		return
	if hotbar.tool() != need:
		_need(need)
		return
	if game.in_forge(need):
		_flash("%s đang nâng cấp ở lò rèn." % TOOL_NAMES[need])
		sfx.play("no", 0.0)
		return
	if need == "seed" and not game.in_season(seed_kind):
		_next_seed()
		if not game.in_season(seed_kind):
			_flash("Mùa này không gieo được hạt nào đang có.")
			sfx.play("no", 0.0)
			return
	if need == "seed" and game.seeds.get(seed_kind, 0) <= 0:
		_next_seed()
		if game.seeds.get(seed_kind, 0) <= 0:
			_flash("Hết hạt giống. Ra quầy ở chợ mua.")
			sfx.play("no", 0.0)
			return
	if not game.spend(need):
		_tired()
		return
	acting = true
	walk = 0.0
	_face(at)
	var wild: String = game.plots[i].wild
	var impact := func() -> void:
		var did := game.use_plot(i, need, seed_kind, 1 + game.tools.hoe if need == "hoe" else 1)
		if did in ["till", "plant", "water"]:
			_learn(did)
		# dụng cụ tốt làm thêm các ô thẳng phía trước
		var step := Vector2i(_direction().round())
		var base := Vector2i((at / 16.0).floor())
		for k in range(1, game.reach(need) + 1):
			var j: int = world.plot_cells.get(base + step * k, -1)
			if j >= 0 and game.needed_tool(j) == need:
				var more := game.use_plot(j, need, seed_kind)
				var spot_at := (Vector2(base + step * k) + Vector2(0.5, 0.5)) * 16.0
				Fx.burst(world, spot_at, Color("bfe6ff") if need == "can" else Color("7ed348"), 8, 28, 90)
				if more == "harvest":
					_pop([game.plots[j].kind])
		_refresh_plots()
		if did == "harvest":
			var kind: String = game.plots[i].kind
			_pop([kind])
			sfx.play("pick")
			_flash("Được %s. Đem ra chợ bán nhé." % game.item_name(kind).to_lower())
		elif did == "clear" and Game.WILD[wild].drop != "":
			var drop: String = Game.WILD[wild].drop
			_pop([drop])
			sfx.play("pick")
			_flash("+%d %s" % [Game.WILD[wild].count, game.item_name(drop).to_lower()])
	ToolAnim.play(need, player, facing, at, sfx, impact, func() -> void: acting = false, game.tools.get(need, 0))


func _festival() -> void:
	var f := game.festival()
	if game.festival_joined():
		_say(["truonglang:Con đã dự rồi. Cứ vui chơi đến hết hội nhé."])
	elif f.kind == "lantern":
		if game.release_lantern():
			_pop(["lantern"])
			sfx.play("catch", 0.0)
			_say(["Bạn thả chiếc đèn lồng xuống đài nước. Nó xoay một vòng rồi trôi đi, mang theo một điều ước.",
				"Chợt có tiếng hát rất khẽ vọng lên từ phía giếng, rồi tan vào tiếng cười của mọi người.", "Nghỉ ngơi một chút, bạn thấy khoẻ hẳn."])
	else:
		_open_shop("contest")


func _tend(s: Dictionary) -> void:
	var animal: String = s.id.get_slice("#", 0)
	sfx.play("talk", 0.4)
	_face(s.pos)
	var got := game.care_animal(s.id)
	match got:
		"done":
			_say([ANIMAL_LINES[animal]])
		"fed":
			_pop(["lantern"] if animal == "vat_cho" else ["seed"])
			_flash("Đã chăm. Nó vẫy đuôi mừng." if animal == "vat_cho" else "Đã cho ăn. Mai quay lại nhé.")
		_:
			sfx.play("pick")
			_pop([got])
			_flash("Được %s" % game.item_name(got).to_lower())


func _fish(spot: Dictionary) -> void:
	if hotbar.tool() != "rod":
		_need("rod")
		return
	if game.in_forge("rod"):
		_flash("Cần câu đang nâng cấp ở lò rèn.")
		return
	if not game.spend("rod"):
		_tired()
		return
	walk = 0.0
	_face(spot.water)
	fisher = Fishing.new()
	fisher.player = player
	fisher.sfx = sfx
	fisher.water = spot.water
	fisher.kind = game.roll_fish(spot.id, hour, randf())
	fisher.fish_speed = Game.FISH[fisher.kind].speed
	fisher.zone_size = Game.FISH[fisher.kind].zone + 0.05 * game.tools.rod
	fisher.level = game.tools.rod
	fisher.facing = facing
	fisher.finished.connect(_fished)
	world.add_child(fisher)


func _fished(result: String) -> void:
	var kind: String = fisher.kind
	fisher = null
	match result:
		"caught":
			game.catch_fish(kind)
			sfx.play("catch", 0.0)
			if game.find_clue("nhan"):
				_say([_clue_line("nhan")])
			else:
				_pop([kind])
				_flash("Được %s!" % game.item_name(kind).to_lower())
		"early":
			_flash("Giật sớm quá.")
		"missed", "lost":
			_flash("Cá chạy mất rồi.")


func _talk(who: String) -> void:
	var remembered := game.memories.size()
	var lines: Array = Story.talk(game, who)
	if game.memories.size() > remembered:
		_pop(["lantern"])
	# bé Na khoe vạch đo chiều cao là một manh mối
	if who == "na" and game.find_clue("vach"):
		lines = lines + [_clue_line("vach")]
	if game.can_trade(who):
		offer = who
	elif Game.TRADES.has(who) and not game.traded.has(who):
		var deal: Dictionary = Game.TRADES[who]
		lines = lines + ["%s:%s (Cần %s)" % [who, deal.line, _list(deal.give)]]
	_say(lines)


func _list(things: Dictionary) -> String:
	return ", ".join(things.keys().map(func(k: String) -> String: return "%d %s" % [things[k], game.item_name(k).to_lower()]))


func _open_shop(mode: String, who := "") -> void:
	shop = Shop.new()
	shop.game = game
	shop.sfx = sfx
	shop.mode = mode
	shop.who = who
	shop.closed.connect(func() -> void: shop = null)
	shop.said.connect(func(line: String) -> void:
		_pop(["lantern"])
		_say([line]))
	if mode == "shop":
		_learn("shop")
	add_child(shop)


## G: tặng quà cho người đang đứng trước mặt.
func _give() -> void:
	var s := _target()
	if s.is_empty() or not Story.TALK.has(s.id):
		_flash("Lại gần một người rồi bấm G.")
		return
	if game.gifted.has(s.id):
		_flash("Hôm nay đã tặng %s rồi." % Story.NAMES[s.id])
		return
	_face(s.pos)
	_open_shop("gift", s.id)


## Đổi sang loại hạt kế tiếp còn trong túi.
func _next_seed() -> void:
	var kinds: Array = Game.CROPS.keys()
	var from := kinds.find(seed_kind)
	for n in range(1, kinds.size() + 1):
		var k: String = kinds[(from + n) % kinds.size()]
		if game.seeds.get(k, 0) > 0:
			seed_kind = k
			return


func _busy() -> bool:
	return in_scene or choosing or dialog.visible or journal.visible or sleeping or acting or fisher != null or shop != null or menu_screen != null


func _process(delta: float) -> void:
	if player == null:
		return
	since_save += delta
	if since_save >= AUTOSAVE_SECONDS and not _busy():
		save_game()
	if not _busy():
		hour += delta / 20.0
		# khuya quá thì ngất, sáng dậy chỉ được nửa sức
		if hour >= 23.0 and Rooms.at(player.position) == "":
			_flash("Kiệt sức, ngất bên đường...")
			_sleep(true)
		hour = minf(hour, 23.0)
		_move(delta)
	note_time -= delta
	hotbar.visible = not dialog.visible
	# mèo Mực lững thững theo sau
	var gap := player.position - cat.position
	if gap.length() > 26.0:
		cat.position += gap.normalized() * minf(gap.length() - 26.0, SPEED * 1.5 * delta)
		cat.flip_h = gap.x < 0
	if not _busy():
		world.update_walkers(delta, player.position, hour, game.festival_open(hour))
	world.set_night_visitor(game.day >= 5 and hour >= 19.0)
	_weather(delta)
	var fest := game.festival_open(hour)
	world.set_festival(fest, game.festival_joined())
	_refresh_hud()


## Mưa, đèn, nhạc và camera trong nhà.
func _weather(delta: float) -> void:
	var room := Rooms.at(player.position)
	var wet := game.raining()
	var dark := clampf((hour - 17.5) / 2.0, 0.0, 1.0)
	sky.update(delta, game.weather(), hour, room == "", camera.get_screen_center_position())
	world.ambient.update(delta, 0.0 if room != "" else dark, wet)
	music.update(delta, {"season": game.season(), "hour": hour, "weather": game.weather(), "room": room,
		"festival": game.festival_open(hour), "water": _water_near(delta)})
	if room == "":
		camera.offset = Vector2.ZERO
		camera.limit_left = 0
		camera.limit_top = 0
		camera.limit_right = world.W * 16
		camera.limit_bottom = world.H * 16
	else:
		camera.limit_left = -100000
		camera.limit_top = -100000
		camera.limit_right = 100000
		camera.limit_bottom = 100000
		camera.offset = Rooms.origin(room) + Rooms.SIZE / 2.0 - player.position


## 0 là xa nước, 1 là sát mép nước; tính thưa cho nhẹ máy.
func _water_near(delta: float) -> float:
	water_timer -= delta
	if water_timer > 0.0:
		return near_water
	water_timer = 0.4
	var here := Vector2i((player.position / 16.0).floor())
	var best := 7.0
	for dx in range(-6, 7):
		for dy in range(-6, 7):
			if world.is_water(here.x + dx, here.y + dy):
				best = minf(best, Vector2(dx, dy).length())
	near_water = clampf(1.0 - best / 7.0, 0.0, 1.0)
	return near_water


func _enter(room: String) -> void:
	sfx.play("pick")
	player.position = Rooms.entry(room)
	cat.position = player.position + Vector2(14, -6)
	facing = "up"


func _leave(room: String) -> void:
	sfx.play("pick")
	var door: Dictionary = world.spots.filter(func(s: Dictionary) -> bool: return s.id == ("nha" if room == "nha" else "door_" + room))[0]
	player.position = door.pos
	cat.position = player.position + Vector2(20, -4)
	facing = "down"


func _learn(what: String) -> void:
	if not game.tips.has(what):
		game.tips.append(what)


func _open_menu(mode: String) -> void:
	if menu_screen != null:
		menu_screen.close()
	menu_screen = Menu.new()
	menu_screen.mode = mode
	menu_screen.world = world
	var room := Rooms.at(player.position)
	menu_screen.player_at = player.position if room == "" else world.spots.filter(func(s: Dictionary) -> bool: return s.id == ("nha" if room == "nha" else "door_" + room))[0].pos
	menu_screen.sound_on = not sfx.muted
	menu_screen.music_on = music.enabled
	menu_screen.action.connect(_menu_action)
	var me := menu_screen
	menu_screen.closed.connect(func() -> void:
		if menu_screen == me:
			menu_screen = null)
	add_child(menu_screen)


func _menu_action(what: String) -> void:
	match what:
		"map", "help":
			_open_menu(what)
		"journal":
			menu_screen.close()
			journal.visible = true
			_refresh_journal()
		"sound", "music":
			if what == "sound":
				sfx.muted = not sfx.muted
			else:
				music.enabled = not music.enabled
			FileAccess.open(SETTINGS, FileAccess.WRITE).store_string(JSON.stringify({"sound": not sfx.muted, "music": music.enabled}))
			_open_menu("pause")
		"tips":
			var all: Array = TIPS.map(func(t: Array) -> String: return t[0])
			game.tips = [] if all.all(func(k: String) -> bool: return game.tips.has(k)) else all
			menu_screen.close()
		"fullscreen":
			var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
		"save":
			menu_screen.close()
			if save_game():
				_flash("Đã lưu")
		"title":
			save_game()
			get_tree().reload_current_scene()
		"quit":
			save_game()
			get_tree().quit()


func _move(delta: float) -> void:
	var dir := Vector2(
		float(_down(KEY_D, KEY_RIGHT)) - float(_down(KEY_A, KEY_LEFT)),
		float(_down(KEY_S, KEY_DOWN)) - float(_down(KEY_W, KEY_UP))).normalized()
	if dir == Vector2.ZERO:
		walk = 0.0
	else:
		facing = "side" if dir.x != 0 else ("up" if dir.y < 0 else "down")
		player.flip_h = dir.x < 0
		var before := int(walk)
		walk += delta * 9.0
		_learn("move")
		var step := dir * SPEED * delta * (RUN if Input.is_physical_key_pressed(KEY_SHIFT) else 1.0)
		for axis in [Vector2(step.x, 0), Vector2(0, step.y)]:
			if world.walkable(player.position + axis):
				player.position += axis
		# mỗi bước chân một tiếng, chạy thì tung bụi
		if int(walk) != before and int(walk) % 2 == 0:
			sfx.play("step_wood" if Rooms.at(player.position) != "" else ("step_snow" if game.season() == 3 else "step"), 0.2)
			if Input.is_physical_key_pressed(KEY_SHIFT):
				Fx.burst(world, player.position, Color(0.85, 0.75, 0.55, 0.8), 5, 18, 20, -dir, 40, 0.35)
	var tex: Texture2D = frames[facing][0 if walk == 0.0 else [1, 0, 2, 0][int(walk) % 4]]
	player.texture = tex
	player.offset.y = -tex.get_height() / 2.0


func _down(a: Key, b: Key) -> bool:
	return Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if player != null and title == null and shop == null and menu_screen == null and not in_scene and not sleeping and not choosing:
			if event.button_index == MOUSE_BUTTON_LEFT:
				_use()
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				_select(posmod(hotbar.selected + 1, Hotbar.TOOLS))
			elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
				_select(posmod(hotbar.selected - 1, Hotbar.TOOLS))
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if menu_screen != null:
		if event.physical_keycode == KEY_ESCAPE or (event.physical_keycode == KEY_M and menu_screen.mode == "map"):
			menu_screen.close()
		return
	if shop != null:
		if event.physical_keycode in [KEY_ESCAPE, KEY_E, KEY_B]:
			shop.close()
		return
	if title != null:
		if event.physical_keycode == KEY_1:
			_continue()
		elif event.physical_keycode == KEY_2:
			_restart()
		elif event.physical_keycode == KEY_3:
			_restyle()
		return
	if player == null or in_scene or sleeping:
		return
	if event.physical_keycode == KEY_F5:
		if save_game():
			_pop(["journal"])
		return
	if choosing:
		if event.physical_keycode in [KEY_1, KEY_2, KEY_3]:
			_choose(Story.CHOICES[event.physical_keycode - KEY_1].id)
		elif event.physical_keycode == KEY_ESCAPE:
			_close_choices()
		return
	if event.physical_keycode >= KEY_1 and event.physical_keycode <= KEY_5:
		var index: int = event.physical_keycode - KEY_1
		# bấm lại ô hạt giống thì đổi loại hạt
		if index == hotbar.selected and hotbar.tool() == "seed" and not _busy():
			_next_seed()
			sfx.play("pick")
		else:
			_select(index)
	elif event.physical_keycode == KEY_Q and not _busy():
		_next_seed()
		sfx.play("pick")
	elif event.physical_keycode == KEY_B and not _busy():
		_open_shop("bag")
	elif event.physical_keycode == KEY_J:
		journal.visible = not journal.visible and not dialog.visible and fisher == null and not acting
		_refresh_journal()
	elif event.physical_keycode == KEY_ESCAPE:
		if journal.visible or dialog.visible or fisher != null:
			journal.visible = false
			dialog.visible = false
			queue = []
			offer = ""
			if fisher != null:
				fisher.cancel()
		elif not acting:
			_open_menu("pause")
	elif event.physical_keycode == KEY_M and not _busy():
		_open_menu("map")
	elif event.physical_keycode == KEY_G and not _busy():
		_give()
	elif event.physical_keycode in [KEY_E, KEY_SPACE]:
		_use()


## E, Space hoặc chuột trái.
func _use() -> void:
	if dialog.visible:
		sfx.play("talk")
		_next_line()
	elif fisher != null:
		fisher.press()
	elif not journal.visible and not acting:
		_interact()


## Ô cỏ trước mặt, nếu đang cầm cuốc và cuốc được; không thì Vector2i(-1, -1).
func _till_cell() -> Vector2i:
	if hotbar.tool() != "hoe" or Rooms.at(player.position) != "" or game.plots.size() >= Game.PLOT_MAX:
		return Vector2i(-1, -1)
	var cell := Vector2i(((player.position + _direction() * 14.0) / 16.0).floor())
	return cell if world.can_till(cell) else Vector2i(-1, -1)


func _new_field(cell: Vector2i) -> void:
	if game.in_forge("hoe"):
		_flash("Cuốc đang nâng cấp ở lò rèn.")
		return
	if not game.spend("hoe"):
		_tired()
		return
	var i := game.add_plot(cell)
	world.add_plot(i, cell)
	_refresh_plots()
	# vung cuốc như khi cuốc ô khác, nhưng ô mới đã sẵn đất tơi nên chỉ cần làm động tác
	acting = true
	walk = 0.0
	var at := (Vector2(cell) + Vector2(0.5, 0.5)) * 16.0
	_face(at)
	ToolAnim.play("hoe", player, facing, at, sfx, func() -> void: _learn("till"), func() -> void: acting = false, game.tools.hoe)
	_flash("Khai thêm một ô ruộng (%d ô)" % game.plots.size())


func _interact(s: Dictionary = {}) -> void:
	if s.is_empty():
		s = _target()
		var cell := _till_cell()
		var near: bool = not s.is_empty() and not s.id.begins_with("plot") and player.position.distance_to(s.pos) < 14.0
		if cell.x >= 0 and not near and (s.is_empty() or not s.id.begins_with("plot")):
			_new_field(cell)
			return
	if s.is_empty():
		return
	var id: String = s.id
	if id.begins_with("plot"):
		_farm(int(id.substr(4)), s.pos)
	elif id == "nha":
		_enter("nha")
	elif id == "bed":
		_sleep()
	elif id == "forge":
		sfx.play("hoe")
		_open_shop("forge")
	elif id == "festival":
		_festival()
	elif id.begins_with("exit_"):
		_leave(id.substr(5))
	elif id.begins_with("look_"):
		sfx.play("talk")
		_face(s.pos)
		_say([s.line])
	elif id.begins_with("shop"):
		sfx.play("pick")
		_open_shop("shop")
	elif id == "board":
		_learn("mail")
		if game.take_letters():
			sfx.play("pick")
			_pop(["letter", "letter", "letter"])
			_say(["Bạn nhận 3 lá thư: Ông Bền, Cô Mật, Lão Sóng. Nhà có dấu chấm than là nơi cần giao."])
		else:
			_say(["Hôm nay hết thư rồi."])
		_refresh_marks()
	elif id.begins_with("door_"):
		var who := id.substr(5)
		if game.deliver(who):
			sfx.play("coin")
			_pop(["letter", "coin"])
			_say(["%s:Thư của tôi à? Cảm ơn nhé. Đây, %d đồng." % [who, Game.LETTER_PRICE]])
		elif Rooms.ROOMS.has(who):
			_enter(who)
		else:
			_say(["Cửa đóng."])
		_refresh_marks()
	elif Story.TALK.has(id):
		sfx.play("talk")
		_learn("talk")
		_face(s.pos)
		_talk(id)
	elif id.begins_with("vat_"):
		_tend(s)
	elif id.begins_with("cau"):
		_fish(s)
	elif id == "ghe":
		if hour < Game.NIGHT:
			_wait_for_night()
		else:
			_say(["Trời tối rồi. Giếng ở ngay kia."])
	elif id == "gieng":
		if game.can_descend(hour):
			_play_scene(Story.descend(game), _show_choices)
		elif game.find_clue(id):
			_play_scene(Story.WELL, func() -> void: _say([_clue_line("gieng")]))
		elif not game.found.has("gieng"):
			_say(["Cái giếng cạn. Chỉ có bóng tối."])
		elif game.memories.is_empty():
			_say(["Mình chưa dám xuống. Phải có ai đó trong làng nhớ về mẹ trước đã. Giúp họ nhiều hơn, rồi nói chuyện."])
		else:
			_say(["Tiếng hát chỉ rõ khi trời tối. Ghế bên giếng đủ để ngồi đợi."])
	elif id == "da" or id == "trang":
		if game.find_clue(id):
			sfx.play("catch", 0.0)
			_say([_clue_line(id)])
		else:
			_say(["Một phiến đá cũ phủ rêu." if id == "da" else "Miếu cũ đổ nát, hương tàn đã lâu."])


func _wait_for_night() -> void:
	sleeping = true
	var t := create_tween()
	t.tween_property(fade, "color:a", 1.0, 0.6)
	t.tween_callback(func() -> void:
		hour = Game.NIGHT + 0.5
		world.place_walkers(hour, game.festival_open(hour)))
	t.tween_property(fade, "color:a", 0.0, 0.6)
	t.tween_callback(func() -> void:
		sleeping = false
		_say(["Mặt trời lặn sau rừng tây."]))


func _show_choices() -> void:
	choosing = true
	var panel := Ui.panel(menu)
	panel.position = Vector2(170, 90)
	panel.custom_minimum_size = Vector2(300, 0)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)
	col.add_child(Ui.label("Con chọn gì?"))
	for n in Story.CHOICES.size():
		var c: Dictionary = Story.CHOICES[n]
		var b := Button.new()
		b.icon = Art.get_tex(c.icon)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text = "%d. %s" % [n + 1, c.title]
		if not game.can_choose(c.id):
			b.disabled = true
			b.text += "  (ký ức %d/%d)" % [game.memories.size(), Game.ALL_MEMORIES]
		b.pressed.connect(_choose.bind(c.id))
		col.add_child(b)
	col.add_child(Ui.label("Esc: trèo lên, nghĩ thêm"))


func _close_choices() -> void:
	choosing = false
	for child in menu.get_children():
		child.queue_free()


func _choose(id: String) -> void:
	if not game.can_choose(id):
		return
	_close_choices()
	game.finish(id)
	_play_scene(Story.ENDINGS[id], _after_ending)


## Sau cái kết, quay về sáng hôm sau để còn thử ngả khác.
func _after_ending() -> void:
	game.sleep()
	hour = 7.0
	world.place_walkers(hour, game.festival_open(hour))
	player.position = Vector2(29.5, 24.8) * 16
	_refresh_plots()
	_refresh_marks()
	save_game()
	_say(["Tỉnh dậy bên bờ giếng, như vừa qua một giấc mơ dài. Ký ức vẫn còn. Đêm nay vẫn có thể xuống và chọn khác."])


func _sleep(late := false) -> void:
	sleeping = true
	var t := create_tween()
	t.tween_property(fade, "color:a", 1.0, 0.7)
	t.tween_callback(func() -> void:
		game.sleep(late)
		hour = 7.0
		world.place_walkers(hour, game.festival_open(hour))
		_refresh_plots()
		_refresh_marks())
	t.tween_interval(0.4)
	t.tween_property(fade, "color:a", 0.0, 0.7)
	t.tween_callback(func() -> void:
		sleeping = false
		var saved := "  (Đã lưu)" if save_game() else ""
		var news := {"clear": "", "fog": " Sương giăng kín lối.", "rain": " Trời đổ mưa, khỏi phải tưới.", "wind": " Gió lớn, lá bay đầy đường.", "storm": " Giông kéo tới, khỏi phải tưới.", "snow": " Tuyết rơi trắng xóa."}
		var extra := ""
		if game.season_day() == 1:
			extra += " Sang mùa %s." % Game.SEASONS[game.season()].to_lower()
		if game.withered > 0:
			extra += " %d ô cây héo vì sang mùa." % game.withered
		elif game.season_day() == Game.SEASON_DAYS:
			extra += " Mai sang mùa mới, cây trái mùa sẽ héo."
		var fest := game.festival()
		if not fest.is_empty():
			extra += " Hôm nay là %s, ra quảng trường lúc %d giờ!" % [fest.name, int(fest.open)]
		for made in game.forge:
			if game.forge_ready(made):
				extra += " Đồ rèn đã xong, ra lò rèn nhận."
				break
		_say(["%s, năm %d. Gà gáy rồi.%s%s%s" % [game.date_text(), game.year(), news[game.weather()], extra, saved]]))


func _refresh_plots() -> void:
	for i in game.plots.size():
		var p: Dictionary = game.plots[i]
		world.plot_sprites[i].texture = Art.plot(p, Game.CROPS[p.kind].days)


func _refresh_marks() -> void:
	world.marks.board.visible = not game.took_letters
	for id in Game.RECIPIENTS:
		world.marks[id].visible = game.letters.has(id)


func _plot_label(i: int) -> String:
	var p: Dictionary = game.plots[i]
	var need := game.needed_tool(i)
	if need == "":
		return "%s: đã tưới, mai quay lại" % game.item_name(p.kind)
	if hotbar.tool() != need:
		var what := "%s. " % Game.WILD[p.wild].name if p.wild != "" else ""
		return "%sChọn %s (%d)" % [what, TOOL_NAMES[need], _slot_of(need) + 1]
	if p.wild != "":
		return "E: Dọn %s (còn %d nhát)" % [Game.WILD[p.wild].name.to_lower(), p.hp]
	if need == "seed":
		return "E: Gieo %s (còn %d) · Q: đổi hạt" % [game.item_name(seed_kind).to_lower(), game.seeds.get(seed_kind, 0)]
	return "E: " + TOOL_VERBS[need]


func _refresh_hud() -> void:
	if shown_season != game.season():
		shown_season = game.season()
		Ambient.set_season(shown_season)
	stats.time.text = "%s  %02d:%02d  %s " % [game.date_text(), int(hour), int(fmod(hour, 1.0) * 6) * 10, Game.SKY_NAMES[game.weather()]]
	hotbar.set_levels(game.tools)
	stats.coin.text = str(game.coins)
	var produce := 0
	for k in game.items:
		if Game.CROPS.has(k):
			produce += game.items[k]
	hotbar.set_counts([produce, game.fish_total(), game.letters.size()])
	hotbar.set_seed(seed_kind, game.seeds.get(seed_kind, 0))
	var ratio := float(game.energy) / Game.MAX_ENERGY
	energy_fill.size.y = 66.0 * ratio
	energy_fill.position.y = 2.0 + 66.0 * (1.0 - ratio)
	energy_fill.color = Color("5cc04a") if ratio > 0.5 else (Color("e0b030") if ratio > 0.2 else Color("d04a2a"))
	energy_label.text = str(game.energy)
	chapter_label.text = Story.chapter(game)
	var goal := ""
	if game.can_descend(Game.NIGHT):
		goal = "• Ký ức %d/%d, tối ra giếng được\n" % [game.memories.size(), Game.ALL_MEMORIES]
	elif game.found.has("gieng"):
		goal = "• Tìm người còn nhớ mẹ\n"
	var todo := _jobs().filter(func(j: Array) -> bool: return not j[1]).slice(0, 3)
	tasks.text = "%s%sEsc: menu · J: sổ tay" % [goal, "".join(todo.map(func(j: Array) -> String: return "• %s\n" % j[0]))]
	tip_box.visible = false
	for tip in TIPS:
		if not game.tips.has(tip[0]):
			tip_label.text = "Gợi ý: " + tip[1]
			tip_box.visible = not dialog.visible and not journal.visible
			break

	var text := ""
	cursor.visible = false
	if fisher != null:
		text = {"wait": "Chờ cá cắn...", "bite": "CẮN CÂU! Bấm E!", "reel": "Giữ E để kéo"}.get(fisher.phase, "")
	elif note_time > 0.0:
		text = note
	elif not _busy():
		var s := _target()
		if not s.is_empty():
			var id: String = s.id
			if id.begins_with("plot"):
				var i := int(id.substr(4))
				text = _plot_label(i)
				cursor.visible = true
				cursor.position = s.pos
				cursor.modulate = Color.WHITE if game.needed_tool(i) == hotbar.tool() else Color(1, 1, 1, 0.45)
			else:
				text = "E: " + s.label
			if id == "gieng" and game.can_descend(hour):
				text = "E: Xuống giếng"
	if fisher == null and note_time <= 0.0 and not _busy() and not cursor.visible:
		var cell := _till_cell()
		if cell.x >= 0:
			cursor.visible = true
			cursor.position = (Vector2(cell) + Vector2(0.5, 0.5)) * 16.0
			cursor.modulate = Color(0.6, 1.0, 0.6)
			text = "E: Khai ruộng mới tại đây"
	prompt.text = text
	prompt.get_parent().visible = text != "" and not dialog.visible

	# sáng ban ngày, ngả cam lúc chiều, xanh tối về đêm
	var c := Color.WHITE.lerp(Color(1.0, 0.82, 0.66), clampf((hour - 16.0) / 2.5, 0.0, 1.0))
	tint.color = c.lerp(Color(0.48, 0.52, 0.78), clampf((hour - 18.5) / 2.0, 0.0, 1.0))
	# trời âm u khi mưa; trong nhà thì luôn sáng đèn
	if Rooms.at(player.position) != "":
		tint.color = Color(1.0, 0.96, 0.9)
	elif game.raining():
		tint.color *= Color(0.74, 0.78, 0.9) if game.weather() == "storm" else Color(0.86, 0.89, 0.96)


## Việc trong ngày: [nội dung, đã xong chưa].
func _jobs() -> Array:
	var mail := "Nhận thư ở bảng tin"
	if game.took_letters:
		mail = "Giao thư: còn %d nhà" % game.letters.size() if game.letters.size() else "Giao thư: xong"
	var dry := 0
	for p in game.plots:
		if p.planted and not p.watered and p.stage < Game.CROPS[p.kind].days:
			dry += 1
	var tended := game.care.values().filter(func(d: int) -> bool: return d == game.day).size()
	var jobs: Array = []
	if not game.festival().is_empty():
		jobs.append(["%s: ra quảng trường (%d giờ)" % [game.festival().name, int(game.festival().open)], game.festival_joined()])
	for t in game.forge:
		if game.forge_ready(t):
			jobs.append(["Nhận đồ rèn ở lò Ông Bền", false])
			break
	return jobs + [[mail, game.took_letters and game.letters.is_empty()], ["Tưới cây: còn %d ô" % dry, dry == 0],
		["Chăm gia súc: %d con" % tended, tended > 0], ["Tặng quà ai đó (G)", not game.gifted.is_empty()],
		["Bán đồ ở chợ", game.sold_today > 0]]


func _entry(icon_name: String, title: String, text: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(Ui.icon(icon_name))
	var l := Ui.label(title + ": " + text)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(420, 0)
	row.add_child(l)
	journal_list.add_child(row)


func _refresh_journal() -> void:
	for child in journal_list.get_children():
		child.queue_free()
	journal_list.add_child(Ui.label("SỔ TAY  ·  %s  ·  %s, năm %d" % [Story.chapter(game), game.date_text(), game.year()]))
	var next_fest := ""
	for f in Game.FESTIVALS:
		if f.season >= game.season() and (f.season > game.season() or f.day >= game.season_day()):
			next_fest = "Lễ hội kế tiếp: %s (%s %d)" % [f.name, Game.SEASONS[f.season], f.day]
			break
	if next_fest == "":
		next_fest = "Lễ hội kế tiếp: %s (%s %d, năm sau)" % [Game.FESTIVALS[0].name, Game.SEASONS[0], Game.FESTIVALS[0].day]
	journal_list.add_child(Ui.label(next_fest))
	var jobs: Array = _jobs().map(func(j: Array) -> String: return ("[x] " if j[1] else "[  ] ") + j[0])
	journal_list.add_child(Ui.label("   ".join(jobs.slice(0, 2)) + "\n" + "   ".join(jobs.slice(2))))
	if game.found.is_empty():
		journal_list.add_child(Ui.label("Chưa có gì lạ. Chỉ là những ngày bình yên ở quê."))
	for id in game.found:
		_entry(Game.CLUES[id].icon, Game.CLUES[id].title, Game.CLUES[id].text)
	if not game.memories.is_empty():
		var names: Array = game.memories.map(func(w: String) -> String: return Story.NAMES[w])
		_entry("item_lantern", "Ký ức về mẹ", "%d/%d (%s)" % [names.size(), Story.MEMORIES.size(), ", ".join(names)])
