extends SceneTree
## Chạy: Godot --headless --path . -s tests/test_game.gd

const Game := preload("res://scripts/game.gd")
const Story := preload("res://scripts/story.gd")
const Look := preload("res://scripts/look.gd")
const Art := preload("res://scripts/art.gd")
var failed := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failed += 1
		printerr("FAIL: ", what)


func _init() -> void:
	var g := Game.new()

	check(g.use_plot(0, "seed", "pumpkin") == "" and g.needed_tool(0) == "hoe", "đất cứng thì chưa gieo được")
	check(g.use_plot(0, "hoe") == "till", "cuốc đất")
	check(g.use_plot(0, "seed", "corn") == "", "không có hạt thì không gieo")
	check(g.use_plot(0, "seed", "pumpkin") == "plant" and g.seeds.pumpkin == 2, "gieo hạt tốn một hạt")
	check(g.use_plot(0, "can") == "water", "tưới")
	check(g.needed_tool(0) == "" and g.use_plot(0, "can") == "", "đã tưới thì thôi")
	g.sleep()
	check(g.day == 2 and g.plots[0].stage == 1, "lớn sau một đêm")
	g.sleep()
	check(g.plots[0].stage == 1, "không tưới thì không lớn")
	for n in 2:
		g.use_plot(0, "can")
		g.sleep()
	check(g.ripe(0), "chín sau ba lần tưới")
	check(g.use_plot(0, "can") == "", "bí chín thì không tưới")
	check(g.use_plot(0, "sickle") == "harvest" and g.items.pumpkin == 1 and g.coins == 0, "gặt vào túi")
	check(g.plots[0].tilled and not g.plots[0].planted, "đất vẫn tơi, gieo lại được")

	# bán, mua, đổi
	check(g.sell("pumpkin") == Game.CROPS.pumpkin.sell and g.coins == Game.CROPS.pumpkin.sell and not g.items.has("pumpkin"), "bán bí")
	check(g.buy("corn") and g.seeds.corn == 1 and g.coins == 16, "mua hạt ngô")
	check(g.buy("corn") and not g.buy("corn"), "hết tiền thì thôi")
	check(not g.buy("berry"), "hạt dâu không bán")
	check(not g.can_trade("vai"), "thiếu đồ thì không đổi")
	g.add_item("turnip", 4)
	check(g.trade("vai") and g.seeds.berry == 2 and g.items.turnip == 1, "đổi hạt dâu")
	g.add_item("turnip", 3)
	check(not g.trade("vai"), "mỗi ngày đổi một lần")
	g.sleep()
	check(g.can_trade("vai"), "hôm sau đổi tiếp được")

	# khai hoang: đủ số nhát thì thành đất thường
	for kind in Game.WILD:
		var i := -1
		for n in range(Game.FIELD, Game.PLOT_COUNT):
			if g.plots[n].wild == kind:
				i = n
				break
		check(i >= 0, "có ô " + kind)
		var w: Dictionary = Game.WILD[kind]
		for n in w.hp - 1:
			check(g.use_plot(i, w.tool) == "hit", "chưa đủ nhát " + kind)
		check(g.use_plot(i, w.tool) == "clear" and g.plots[i].wild == "" and g.needed_tool(i) == "hoe", "dọn xong " + kind)
	check(g.items.get("wood", 0) == 3 and g.items.get("stone", 0) == 2, "được gỗ và đá")
	var copy := Game.new()
	copy.load_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
	check(copy.to_dict() == g.to_dict(), "lưu rồi nạp lại giữ túi đồ và đất hoang")

	var farm := Game.new()
	check(farm.care_animal("vat_ga#1") == "fed" and farm.care_animal("vat_ga#1") == "done", "chăm gà một lần một ngày")
	farm.sleep()
	check(farm.care_animal("vat_ga#1") == "egg" and farm.items.egg == 1, "hôm sau có trứng")
	farm.sleep()
	farm.sleep()
	check(farm.care_animal("vat_ga#1") == "fed", "bỏ một ngày thì không có trứng")
	check(farm.gift("banhmi", "egg") == 2 and farm.bond.banhmi == 2 and not farm.items.has("egg"), "tặng đúng món thích")
	farm.add_item("stone", 2)
	check(farm.gift("banhmi", "stone") == 0, "mỗi ngày tặng một lần")
	check(farm.gift("na", "stone") == 1, "món thường thân ít hơn")
	check(farm.roll_fish("cau", 9.0, 0.01) == "goldfish" and farm.roll_fish("cau", 20.0, 0.3) == "catfish"
		and farm.roll_fish("cau_ho", 9.0, 0.3) == "carp" and farm.roll_fish("cau", 9.0, 0.3) == "fish", "cá theo chỗ và giờ")
	var tired := Game.new()
	for n in 100:
		tired.spend("hoe")
	check(tired.energy <= 2 and not tired.spend("hoe"), "hết sức thì không làm được")
	tired.add_item("carrot", 1)
	check(tired.eat("carrot") == Game.FOOD.carrot and tired.energy > 0, "ăn hồi sức")
	check(tired.eat("carrot") == 0, "hết món thì không ăn")
	tired.sleep(true)
	check(tired.energy == Game.MAX_ENERGY / 2, "ngất thì dậy nửa sức")
	tired.sleep()
	check(tired.energy == Game.MAX_ENERGY, "ngủ đúng giờ thì đầy sức")
	var free := Game.new()
	var spot := free.add_plot(Vector2i(10, 40))
	check(spot == Game.PLOT_COUNT and free.needed_tool(spot) == "seed", "ô tự khai sẵn đất tơi, chờ gieo")
	var again := Game.new()
	again.load_dict(JSON.parse_string(JSON.stringify(free.to_dict())))
	check(again.plots.size() == Game.PLOT_COUNT + 1 and again.plots[spot].cell == [10, 40], "lưu rồi nạp lại giữ ô tự khai")
	# bốn mùa
	var cal := Game.new()
	check(cal.date_text() == "Xuân 1" and cal.year() == 1, "ngày đầu là xuân")
	cal.day = 11
	check(cal.date_text() == "Hạ 1" and not cal.in_season("pumpkin") and cal.in_season("corn"), "sang hạ")
	cal.day = 41
	check(cal.date_text() == "Xuân 1" and cal.year() == 2, "hết năm lại về xuân")
	check(cal.use_plot(0, "hoe") == "till", "xuân cuốc được")
	var season := Game.new()
	season.seeds = {"pumpkin": 2, "corn": 1}
	season.use_plot(0, "hoe")
	check(season.use_plot(0, "seed", "corn") == "", "xuân không trồng được ngô")
	check(season.use_plot(0, "seed", "pumpkin") == "plant", "xuân trồng được bí")
	season.day = 10
	season.sleep()
	check(season.date_text() == "Hạ 1" and season.withered == 1 and not season.plots[0].planted, "sang hạ thì bí héo")
	season.day = 30
	season.sleep()
	check(season.weather() in ["clear", "fog", "wind", "snow"] and season.date_text() == "Đông 1", "sang đông")
	season.day = 31
	check(season.weather() == "snow", "mùa đông mưa thành tuyết")
	var snow := Game.new()
	snow.day = 31
	snow.use_plot(0, "hoe")
	check(snow.use_plot(0, "seed", "turnip") == "", "mùa đông không gieo được gì")

	# lễ hội
	var fest := Game.new()
	fest.day = 6
	check(fest.festival().name == "Lễ hội Hoa" and fest.festival_open(12.0) and not fest.festival_open(8.0), "lễ hội xuân ngày 6")
	fest.add_item("turnip", 1)
	check(fest.enter_contest("fish") == 0 and fest.enter_contest("turnip") == Game.CROPS.turnip.sell * 4, "nộp món được thưởng gấp bốn")
	fest.add_item("turnip", 1)
	check(fest.enter_contest("turnip") == 0, "mỗi lễ hội dự một lần")
	fest.day = 15
	check(fest.release_lantern() and not fest.release_lantern() and fest.bond.ba == 1, "thả đèn một lần, ai cũng thân thêm")
	fest.day = 2
	check(fest.festival().is_empty(), "ngày thường không có lễ hội")

	# rèn dụng cụ
	var smith := Game.new()
	check(not smith.start_upgrade("hoe"), "không đủ tiền thì không rèn")
	smith.coins = 500
	smith.add_item("stone", 20)
	smith.add_item("wood", 10)
	check(smith.start_upgrade("hoe") and smith.coins == 380 and smith.in_forge("hoe"), "gửi cuốc đi rèn")
	check(not smith.start_upgrade("can"), "lò chỉ rèn một món một lúc")
	check(not smith.collect_tool("hoe"), "chưa xong thì chưa nhận")
	smith.sleep()
	smith.sleep()
	check(smith.collect_tool("hoe") and smith.tools.hoe == 1 and not smith.in_forge("hoe"), "nhận cuốc đồng")
	smith.energy = 100
	smith.spend("hoe")
	check(smith.energy == 98, "cuốc tốt đỡ tốn sức")
	check(smith.reach("can") == 0 and smith.start_upgrade("can"), "gửi bình tưới đi rèn")
	smith.sleep()
	smith.sleep()
	check(smith.collect_tool("can") and smith.reach("can") == 1, "bình tưới tốt tưới xa hơn")
	var saved_tools := Game.new()
	saved_tools.load_dict(JSON.parse_string(JSON.stringify(smith.to_dict())))
	check(saved_tools.tools == smith.tools and saved_tools.joined == smith.joined, "lưu rồi nạp lại cấp dụng cụ")
	var seen := {}
	var probe := Game.new()
	for d in range(1, 8):
		probe.day = d
		seen[probe.weather()] = true
	check(seen.size() == 5, "một tuần đủ năm kiểu thời tiết")
	var wet := Game.new()
	wet.use_plot(0, "hoe")
	wet.use_plot(0, "seed", "turnip")
	wet.sleep()
	wet.sleep()
	check(wet.day == 3 and wet.raining() and wet.plots[0].watered, "mưa tự tưới")

	var old := Game.new()
	old.load_dict({"plots": [{"planted": true, "stage": 1, "watered": false}]})
	check(old.plots[0].tilled and not old.plots[1].tilled, "bản lưu cũ: ô có cây coi như đã cuốc")

	check(not g.deliver("thoren"), "chưa lấy thư thì không giao được")
	check(g.take_letters(), "lấy thư")
	check(not g.take_letters(), "mỗi ngày lấy một lần")
	var before := g.coins
	check(g.deliver("thoren") and not g.deliver("thoren"), "mỗi nhà một thư")
	check(g.coins == before + Game.LETTER_PRICE and g.letters.size() == 2, "tiền giao thư")
	g.sleep()
	check(g.letters.is_empty() and g.take_letters(), "hôm sau có thư mới")

	var h := Game.new()
	check(not h.find_clue("nhan"), "ngày 1 chưa có manh mối")
	h.sleep()
	check(h.find_clue("nhan") and not h.find_clue("nhan"), "nhặt manh mối một lần")
	check(not h.clue_ready("gieng"), "giếng phải tới ngày 4")

	check(not Story.talk(h, "ba").is_empty(), "bà có lời để nói")
	h.bond["banhmi"] = Story.MEMORY_BOND
	check(Story.talk(h, "banhmi") != Story.MEMORIES.banhmi, "chưa nghe giếng thì chưa nhớ")
	h.day = 4
	h.find_clue("gieng")
	check(Story.talk(h, "banhmi") == Story.MEMORIES.banhmi, "đủ thân thì nhớ lại")
	check(Story.talk(h, "banhmi") != Story.MEMORIES.banhmi and h.memories.size() == 1, "ký ức chỉ kể một lần")
	check(Story.chapter(h).begins_with("Chương 4"), "sang chương gom ký ức")
	for who in Story.TALK:
		for d in range(1, 8):
			h.day = d
			for line in Story.talk(h, who):
				check(Story.NAMES.has(line.get_slice(":", 0)), "người nói lạ: " + line)
			check(who == "me" or not Story.talk(h, who).is_empty(), "%s im lặng ngày %d" % [who, d])

	var k := Game.new()
	check(not k.can_descend(20.0), "chưa biết gì thì không xuống")
	k.found.append("gieng")
	check(not k.can_descend(20.0), "chưa ai nhớ thì không xuống")
	k.memories.append("ba")
	check(not k.can_descend(12.0) and k.can_descend(Game.NIGHT), "chỉ xuống lúc tối")
	check(k.can_choose("thay") and k.can_choose("dut") and not k.can_choose("cung"), "thiếu ký ức thì chưa cùng hát")
	k.memories = Story.MEMORIES.keys()
	check(k.memories.size() == Game.ALL_MEMORIES and k.can_choose("cung"), "đủ ký ức thì cùng hát")
	for c in Story.CHOICES:
		check(Story.ENDINGS.has(c.id), "thiếu kết " + c.id)
		for page in Story.ENDINGS.get(c.id, []):
			for name in [page[0] + "_m", page[0] + "_f"]:
				check(ResourceLoader.exists("res://assets/%s.png" % name), "thiếu tranh: " + name)
	k.finish("dut")
	k.finish("dut")
	check(k.endings.size() == 1 and Story.chapter(k).contains("1/3"), "ghi nhận cái kết")

	# lưu rồi đọc lại qua JSON phải y nguyên
	var saved := Game.new()
	for tool in ["hoe", "seed", "can"]:
		saved.use_plot(3, tool, "turnip")
	saved.sleep()
	saved.take_letters()
	saved.deliver("banhmi")
	saved.find_clue("nhan")
	saved.memories.append("ba")
	saved.finish("thay")
	saved.look = {"gender": "f", "hair": 1, "hair_color": 3, "skin": 2, "shirt": 4}
	var loaded := Game.new()
	loaded.load_dict(JSON.parse_string(JSON.stringify(saved.to_dict())))
	check(loaded.to_dict() == saved.to_dict(), "đọc lại khác lúc lưu: %s" % [loaded.to_dict()])
	check(typeof(loaded.plots[3].stage) == TYPE_INT and typeof(loaded.bond.banhmi) == TYPE_INT, "số phải là số nguyên")

	# ngoại hình: dữ liệu hỏng về mặc định, đổi màu đúng vùng
	check(Look.clean({}) == Look.DEFAULT and Look.clean({"gender": "f", "hair": 9}).hair == 1, "làm sạch ngoại hình")
	check(Story.address("{ac} à", "f") == "Chị à" and Story.address("{ac} à", "m") == "Anh à", "xưng hô")
	for gender in ["m", "f"]:
		for hair in 2:
			var src := Art.get_img("look_%s%d_down_0" % [gender, hair])
			var out := Look.recolor(src, {"gender": gender, "hair": hair, "hair_color": 3, "skin": 1, "shirt": 1})
			var green := 0
			var changed := 0
			for y in src.get_height():
				for x in src.get_width():
					var c := out.get_pixel(x, y)
					if c.a > 0.5 and c.s > 0.35 and c.v > 0.2 and c.h > 0.2 and c.h < 0.48:
						green += 1
					if c != src.get_pixel(x, y):
						changed += 1
			check(changed > 100 and green == 0, "%s%d còn sót màu đánh dấu: %d xanh, %d đổi" % [gender, hair, green, changed])

	var icons: Array = Game.CLUES.values().map(func(c: Dictionary) -> String: return c.icon)
	for who in Story.NAMES:
		icons.append("face_" + who)
	for icon in icons:
		check(ResourceLoader.exists("res://assets/%s.png" % icon), "thiếu ảnh: " + icon)

	print("OK" if failed == 0 else "%d lỗi" % failed)
	quit(1 if failed else 0)
