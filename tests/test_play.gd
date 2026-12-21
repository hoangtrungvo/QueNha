extends SceneTree
## Chơi tự động: bấm vào mọi điểm tương tác qua nhiều ngày để bắt lỗi khi chạy.
## Chạy: Godot --headless --path . -s tests/test_play.gd

const Main := preload("res://scripts/main.gd")
const Cutscene := preload("res://scripts/cutscene.gd")
const Save := preload("res://scripts/save.gd")
const Creator := preload("res://scripts/creator.gd")
## File lưu riêng cho test, không đụng tới bản lưu của người chơi.
const TEST_SAVE := "user://test_save.json"


func _skip_scenes(m: Node) -> void:
	for c in m.get_children():
		if c is Cutscene and not c.is_queued_for_deletion():
			c._end()
	m.dialog.visible = false
	m.queue = []


func _initialize() -> void:
	Engine.time_scale = 12.0
	_clean()
	var m := Main.new()
	m.save_path = TEST_SAVE
	root.add_child(m)
	await process_frame
	# chơi mới: tạo nhân vật nữ rồi mới tới cảnh mở đầu
	for c in m.get_children():
		if c is Creator:
			c.change(0, 1)
			c.change(2, 1)
			c.finish()
	await process_frame
	for c in m.get_children():
		if c is Cutscene:
			c._end()
	await process_frame
	if m.player == null or m.game.look.gender != "f" or m.game.look.hair_color != 1:
		print("Tạo nhân vật không áp dụng")
		quit(1)
		return
	for day in 7:
		m.hour = 20.0
		m.world.set_night_visitor(day >= 4)
		# lấy thư ở bảng tin trước rồi mới đi giao
		var order: Array = m.world.spots.filter(func(x: Dictionary) -> bool: return x.id == "board")
		order.append_array(m.world.spots.filter(func(x: Dictionary) -> bool: return x.id != "board"))
		for s in order:
			if s.id in ["nha", "bed"] or s.get("off", false):
				continue
			m.hour = 20.0
			m.game.energy = 100
			m.player.position = s.pos
			if s.id.begins_with("plot"):
				var need: String = m.game.needed_tool(int(s.id.substr(4)))
				if need != "":
					m.hotbar.select(m._slot_of(need))
			elif s.id.begins_with("cau"):
				m.hotbar.select(m._slot_of("rod"))
			m._interact(s)
			# chờ động tác dụng cụ chạy xong thật
			while m.acting:
				await process_frame
			if m.fisher != null:
				# đi hết quăng, chờ, giật, kéo
				var before: int = m.game.fish_caught
				while m.fisher.phase != "bite":
					await process_frame
				m.fisher.press()
				m.fisher.progress = 2.0
				while m.fisher != null:
					await process_frame
				if m.game.fish_caught != before + 1:
					print("Kéo cá xong mà không được cá")
					quit(1)
			if s.id.begins_with("shop") and m.shop != null:
				# bán hết rồi mua lại hạt bằng chính các nút trong quầy
				for id in m.game.items.keys():
					m.shop._sell(id)
				m.shop._buy("turnip")
				m.shop.close()
			while m.dialog.visible:
				m._next_line()
			if m.shop != null:
				m.shop._trade()
			if m.shop != null:
				m.shop.close()
			_skip_scenes(m)
		for i in 30:
			await process_frame
		m.journal.visible = true
		m._refresh_journal()
		m.journal.visible = false
		m.game.sleep()
		m._refresh_plots()
		m._refresh_marks()
	# vào nhà, ra lại, ngủ trên giường
	var home: Dictionary = m.world.spots.filter(func(x: Dictionary) -> bool: return x.id == "nha")[0]
	m.player.position = home.pos
	m._interact(home)
	if m.Rooms.at(m.player.position) != "nha":
		print("Không vào được nhà")
		quit(1)
	var day_before: int = m.game.day
	m._interact(m.world.spots.filter(func(x: Dictionary) -> bool: return x.id == "bed")[0])
	while m.sleeping:
		await process_frame
	m.dialog.visible = false
	m.queue = []
	m._interact(m.world.spots.filter(func(x: Dictionary) -> bool: return x.id == "exit_nha")[0])
	if m.game.day != day_before + 1 or m.player.position.distance_to(home.pos) > 1.0:
		print("Ngủ hoặc ra khỏi nhà sai")
		quit(1)
	# lễ hội: nộp bài dự thi, đủ phần thưởng; lò rèn nâng cấp dụng cụ
	m.game.day = 6
	m.hour = 12.0
	m.game.items = {"turnip": 2}
	var coins_before: int = m.game.coins
	var fest: Dictionary = m.world.spots.filter(func(x: Dictionary) -> bool: return x.id == "festival")[0]
	await process_frame
	await process_frame
	if fest.get("off", true):
		print("Sân khấu lễ hội không mở")
		quit(1)
	m._interact(fest)
	m.shop._enter("turnip")
	if m.game.coins <= coins_before or not m.game.festival_joined():
		print("Dự thi lễ hội không được thưởng")
		quit(1)
	m.dialog.visible = false
	m.queue = []
	m.game.coins = 500
	m.game.items = {"stone": 10}
	m._interact(m.world.spots.filter(func(x: Dictionary) -> bool: return x.id == "forge")[0])
	m.shop._upgrade("hoe")
	m.shop.close()
	if not m.game.in_forge("hoe"):
		print("Không gửi cuốc đi rèn được")
		quit(1)
	m.game.day += 2
	m.game.collect_tool("hoe")
	# cuốc ruộng mới ở một bãi cỏ bất kỳ
	var tilled := Vector2i(14, 30)
	await check_free(m, tilled)
	# menu, bản đồ, hướng dẫn, tặng quà
	for mode in ["pause", "map", "help"]:
		m._open_menu(mode)
		await process_frame
	m.menu_screen.close()
	m.game.items = {"egg": 1}
	m.game.gifted = []
	m._open_shop("gift", "ba")
	m.shop._give("egg")
	if m.shop != null or m.game.items.has("egg"):
		print("Tặng quà sai")
		quit(1)
	m.dialog.visible = false
	m.queue = []

	# đi cả ba cái kết qua giếng
	var well: Dictionary = m.world.spots.filter(func(x: Dictionary) -> bool: return x.id == "gieng")[0]
	for c in m.Story.CHOICES:
		m.hour = 20.0
		m.dialog.visible = false
		m.player.position = well.pos
		m._interact()
		_skip_scenes(m)
		if m.choosing:
			m._choose(c.id)
			_skip_scenes(m)
		await process_frame
	var g = m.game
	var ok: bool = g.found.size() == g.CLUES.size() and g.memories.size() == 4 and g.harvested > 0 and g.endings.size() == 3
	if not ok:
		print("Thiếu: manh mối %s, ký ức %s, thu hoạch %d, kết %s" % [g.found, g.memories, g.harvested, g.endings])

	# tắt game rồi mở lại: chơi tiếp phải đúng chỗ cũ
	m.hour = 14.0
	m.player.position = Vector2(66, 21) * 16
	m.save_game()
	var before: Dictionary = g.to_dict()
	m.queue_free()
	await process_frame
	var again := Main.new()
	again.save_path = TEST_SAVE
	root.add_child(again)
	await process_frame
	if again.title == null:
		ok = false
		print("Không hiện màn Chơi tiếp")
	else:
		again._continue()
		if again.game.to_dict() != before or again.hour < 14.0 or again.hour > 14.1 or again.player.position.distance_to(Vector2(66, 21) * 16) > 1.0:
			ok = false
			print("Chơi tiếp sai tiến độ")
	again.queue_free()
	await process_frame

	# đổi ngoại hình từ màn đầu: giữ tiến độ, áp dụng và lưu ngoại hình mới
	var third := Main.new()
	third.save_path = TEST_SAVE
	root.add_child(third)
	await process_frame
	third._restyle()
	for c in third.get_children():
		if c is Creator:
			c.change(4, 1)
			c.finish()
	await process_frame
	var stored: Dictionary = Save.read(TEST_SAVE).game
	if third.in_scene or int(stored.look.shirt) != 1 or stored.look.gender != "f" or int(stored.day) != before.day:
		ok = false
		print("Đổi ngoại hình sai: ", stored.look)
	third.queue_free()
	await process_frame

	# chơi mới vẫn giữ bản dự phòng; file hỏng thì coi như chưa có
	Save.backup(TEST_SAVE)
	if Save.read(TEST_SAVE + ".bak").is_empty():
		ok = false
		print("Không có bản dự phòng")
	FileAccess.open(TEST_SAVE, FileAccess.WRITE).store_string("{hỏng")
	if not Save.read(TEST_SAVE).is_empty():
		ok = false
		print("Đọc được file hỏng")
	_clean()
	if ok:
		print("OK")
	quit(0 if ok else 1)


func check_free(m: Node, cell: Vector2i) -> void:
	if not m.world.can_till(cell):
		print("Bãi cỏ thử không cuốc được: ", cell)
		quit(1)
		return
	var before: int = m.game.plots.size()
	m.hotbar.select(0)
	m.player.position = (Vector2(cell) + Vector2(0.5, 1.6)) * 16.0
	m.facing = "up"
	m._interact()
	while m.acting:
		await process_frame
	if m.game.plots.size() != before + 1 or m.world.plot_sprites.size() != before + 1 or m.world.can_till(cell):
		print("Khai ruộng mới không thành")
		quit(1)


func _clean() -> void:
	for f in [TEST_SAVE, TEST_SAVE + ".bak"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)
