extends RefCounted
## Luật chơi thuần, không đụng tới hình ảnh (để test được bằng dòng lệnh).

const Look := preload("res://scripts/look.gd")

## Một mùa dài bao nhiêu ngày, và tên các mùa.
const SEASON_DAYS := 10
const SEASONS := ["Xuân", "Hạ", "Thu", "Đông"]
## Lễ hội: mùa, ngày trong mùa, loại ("crop" nộp nông sản, "fish" nộp cá, "lantern" thả đèn),
## giờ mở, giờ đóng, món được thưởng gấp đôi.
const FESTIVALS := [
	{"name": "Lễ hội Hoa", "season": 0, "day": 6, "kind": "crop", "open": 10.0, "close": 19.0, "star": "turnip"},
	{"name": "Đêm Thả Đèn", "season": 1, "day": 5, "kind": "lantern", "open": 18.0, "close": 23.0, "star": ""},
	{"name": "Hội Mùa Gặt", "season": 2, "day": 8, "kind": "crop", "open": 10.0, "close": 19.0, "star": "pumpkin"},
	{"name": "Hội Câu Cá Băng", "season": 3, "day": 4, "kind": "fish", "open": 10.0, "close": 19.0, "star": "goldfish"},
]
## Nâng cấp dụng cụ: chi phí để lên cấp 1 và cấp 2, mất 2 ngày ở lò rèn.
const UPGRADES := [{"coins": 120, "stone": 6}, {"coins": 350, "stone": 10, "wood": 8}]
const TOOL_LEVELS := ["Thường", "Đồng", "Sắt"]
const FORGE_DAYS := 2

## 12 ô ruộng nhà, sau đó là 24 ô đất hoang phải khai khẩn.
const FIELD := 12
const PLOT_COUNT := 36
## Tối đa bao nhiêu ô (kể cả ô tự khai ở chỗ bất kỳ).
const PLOT_MAX := 240
## days: số ngày phải tưới. seed 0 nghĩa là không bán, chỉ đổi được với dân làng.
const CROPS := {
	"turnip": {"name": "Củ cải", "seed": 3, "sell": 10, "days": 2, "seasons": [0, 2]},
	"carrot": {"name": "Cà rốt", "seed": 5, "sell": 18, "days": 3, "seasons": [0, 1]},
	"pumpkin": {"name": "Bí", "seed": 8, "sell": 26, "days": 3, "seasons": [0, 2]},
	"corn": {"name": "Ngô", "seed": 10, "sell": 38, "days": 4, "seasons": [1, 2]},
	"berry": {"name": "Dâu rừng", "seed": 0, "sell": 60, "days": 4, "seasons": [0, 1]},
}
## speed và zone: độ khó khi kéo (cá bơi nhanh cỡ nào, vạch xanh to cỡ nào).
const FISH := {
	"fish": {"name": "Cá rô", "sell": 4, "speed": 0.34, "zone": 0.32},
	"carp": {"name": "Cá chép", "sell": 7, "speed": 0.42, "zone": 0.3},
	"catfish": {"name": "Cá trê", "sell": 9, "speed": 0.5, "zone": 0.28},
	"goldfish": {"name": "Cá vàng", "sell": 30, "speed": 0.66, "zone": 0.25},
}
const GOODS := {"wood": {"name": "Gỗ", "sell": 4}, "stone": {"name": "Đá", "sell": 3},
	"egg": {"name": "Trứng", "sell": 5}, "milk": {"name": "Sữa", "sell": 12}, "wool": {"name": "Len", "sell": 15}}
## Gia súc cho gì nếu hôm qua được chăm.
const PRODUCE := {"vat_ga": "egg", "vat_bo": "milk", "vat_cuu": "wool", "vat_cho": ""}
## Món mỗi người thích nhất (tặng được thân gấp đôi).
const LIKES := {"ba": "pumpkin", "thoren": "catfish", "banhmi": "egg", "laochai": "carp", "na": "berry",
	"truonglang": "corn", "tuu": "corn", "vai": "wool", "phong": "milk", "thi": "carrot", "tinh": "turnip",
	"moc": "wood", "cang": "fish", "lang": "berry", "ngai": "goldfish", "bin": "goldfish"}
## Đất hoang: dụng cụ cần, số nhát và thứ thu được.
const WILD := {
	"weeds": {"name": "Cỏ dại", "tool": "sickle", "hp": 1, "drop": "", "count": 0},
	"rock": {"name": "Tảng đá", "tool": "hoe", "hp": 2, "drop": "stone", "count": 2},
	"stump": {"name": "Gốc cây", "tool": "hoe", "hp": 3, "drop": "wood", "count": 3},
}
## Năng lượng: mỗi việc tốn bao nhiêu, và món ăn được hồi bao nhiêu.
const MAX_ENERGY := 100
const COST := {"hoe": 3, "can": 2, "sickle": 1, "seed": 1, "rod": 4}
const FOOD := {"turnip": 12, "carrot": 18, "pumpkin": 25, "corn": 30, "berry": 35,
	"fish": 15, "carp": 20, "catfish": 25, "goldfish": 40, "egg": 15, "milk": 25}
## Mỗi người đổi một lần mỗi ngày.
const TRADES := {
	"vai": {"give": {"turnip": 3}, "get": {"berry": 2}, "line": "Cô thèm củ cải muối. Đổi lấy hạt dâu rừng nhé?"},
	"moc": {"give": {"wood": 6}, "get": {"corn": 4}, "line": "Ông cần gỗ sửa mái. Ông còn ít hạt ngô giống."},
	"ngai": {"give": {"fish": 2}, "get": {"carrot": 4}, "line": "Mèo của bà đói. Cá đổi hạt cà rốt, được chứ?"},
	"na": {"give": {"carrot": 1}, "get": {"turnip": 4}, "line": "Cho em một củ cà rốt nha! Em đổi hạt củ cải cho."},
}
const LETTER_PRICE := 5
const RECIPIENTS := {"thoren": "Ông Bền", "banhmi": "Cô Mật", "laochai": "Lão Sóng"}

## Manh mối của cốt truyện: ngày sớm nhất xuất hiện và nội dung ghi vào sổ.
const CLUES := {
	"nhan": {"day": 2, "icon": "item_ring", "title": "Chiếc nhẫn trong bụng cá",
		"text": "Nhẫn đồng khắc hình con mắt. Mặt trong khắc: \"Cho An, để con nhận ra mẹ.\""},
	"vach": {"day": 2, "icon": "item_measure", "title": "Mười hai vạch đo",
		"text": "Vạch đo chiều cao của Na trùng khít mười hai năm. Ở đây không ai lớn lên."},
	"da": {"day": 3, "icon": "item_rune", "title": "Phiến đá trong rừng",
		"text": "Phiến đá phủ rêu cũng khắc con mắt. Hồi nhỏ mình chơi ở đây, sao chưa từng thấy?"},
	"trang": {"day": 4, "icon": "item_page", "title": "Trang sổ bị xé",
		"text": "Trong miếu cũ: \"Người Giữ Mắt hát thì làng yên. Làng yên thì làng quên người hát.\""},
	"gieng": {"day": 4, "icon": "item_note", "title": "Tiếng hát dưới giếng",
		"text": "Có người đang ru dưới đáy giếng cạn, và gọi đúng tên ở nhà của mình."},
}

## Giờ sớm nhất có thể xuống giếng.
const NIGHT := 19.0
## Số ký ức cần để cả làng cùng hát.
const ALL_MEMORIES := 4

var endings: Array = []
## Ngoại hình đã chọn (xem look.gd).
var look := {"gender": "m", "hair": 0, "hair_color": 0, "skin": 1, "shirt": 0}
var day := 1
var coins := 0
var plots: Array = []
var letters: Array = []
var took_letters := false
var fish_caught := 0
## Hạt giống và đồ đang có trong túi.
var seeds := {"turnip": 6, "pumpkin": 3}
var items := {}
var traded: Array = []
## Cấp dụng cụ, đồ đang rèn ({dụng cụ: {"level", "ready"}}) và lễ hội đã dự.
var tools := {"hoe": 0, "can": 0, "sickle": 0, "rod": 0}
var forge := {}
var joined: Array = []
## Số cây héo khi sang mùa (để báo cho người chơi).
var withered := 0
var energy := MAX_ENERGY
## Gia súc: mã con vật -> ngày chăm gần nhất.
var care := {}
var gifted: Array = []
var sold_today := 0
## Những bước hướng dẫn đã làm.
var tips: Array = []
var found: Array = []
var harvested := 0
## Độ thân với dân làng và những ai đã nhớ lại về mẹ.
var bond := {}
var memories: Array = []


func to_dict() -> Dictionary:
	return {"day": day, "coins": coins, "plots": plots.duplicate(true), "letters": letters.duplicate(),
		"took_letters": took_letters, "fish_caught": fish_caught, "harvested": harvested, "found": found.duplicate(),
		"seeds": seeds.duplicate(), "items": items.duplicate(), "traded": traded.duplicate(), "tools": tools.duplicate(), "forge": forge.duplicate(true), "joined": joined.duplicate(), "energy": energy,
		"care": care.duplicate(), "gifted": gifted.duplicate(), "sold_today": sold_today, "tips": tips.duplicate(),
		"bond": bond.duplicate(), "memories": memories.duplicate(), "endings": endings.duplicate(), "look": look.duplicate()}


## JSON trả số về dạng thực nên phải đổi lại thành số nguyên.
func load_dict(d: Dictionary) -> void:
	day = int(d.get("day", 1))
	coins = int(d.get("coins", 0))
	fish_caught = int(d.get("fish_caught", 0))
	harvested = int(d.get("harvested", 0))
	took_letters = bool(d.get("took_letters", false))
	letters = Array(d.get("letters", []))
	found = Array(d.get("found", [])).filter(func(id: String) -> bool: return CLUES.has(id))
	memories = Array(d.get("memories", []))
	endings = Array(d.get("endings", []))
	look = Look.clean(d.get("look", {}))
	traded = Array(d.get("traded", []))
	joined = Array(d.get("joined", []))
	for t in tools:
		tools[t] = clampi(int(d.get("tools", {}).get(t, 0)), 0, 2)
	forge = {}
	for t in d.get("forge", {}):
		if tools.has(t):
			forge[t] = {"level": int(d.forge[t].level), "ready": int(d.forge[t].ready)}
	energy = clampi(int(d.get("energy", MAX_ENERGY)), 0, MAX_ENERGY)
	gifted = Array(d.get("gifted", []))
	tips = Array(d.get("tips", []))
	sold_today = int(d.get("sold_today", 0))
	care = {}
	for k in d.get("care", {}):
		care[k] = int(d.care[k])
	# bản lưu cũ chưa có túi đồ thì giữ số hạt khởi đầu
	if d.has("seeds"):
		seeds = {}
		for k in d.seeds:
			if CROPS.has(k):
				seeds[k] = int(d.seeds[k])
	items = {}
	for k in d.get("items", {}):
		if has_item(k):
			items[k] = int(d.items[k])
	bond = {}
	for who in d.get("bond", {}):
		bond[who] = int(d.bond[who])
	var saved: Array = d.get("plots", [])
	plots = plots.slice(0, PLOT_COUNT)
	for i in mini(saved.size(), PLOT_MAX):
		var s: Dictionary = saved[i]
		var kind: String = s.get("kind", "pumpkin")
		var wild: String = s.get("wild", "")
		# bản lưu cũ chưa có bước cuốc đất
		var clean := {"tilled": bool(s.get("tilled", s.planted)), "planted": bool(s.planted), "stage": int(s.stage), "watered": bool(s.watered),
			"kind": kind if CROPS.has(kind) else "pumpkin", "wild": wild if WILD.has(wild) else "", "hp": int(s.get("hp", 0))}
		if i < PLOT_COUNT:
			plots[i] = clean
		elif s.has("cell"):
			clean.cell = [int(s.cell[0]), int(s.cell[1])]
			plots.append(clean)


func _init() -> void:
	for i in PLOT_COUNT:
		var wild := ""
		if i >= FIELD:
			wild = ["weeds", "weeds", "rock", "weeds", "stump"][(i * 7 + i / 6) % 5]
		plots.append({"tilled": false, "planted": false, "stage": 0, "watered": false, "kind": "pumpkin",
			"wild": wild, "hp": WILD[wild].hp if wild != "" else 0})


## Cuốc một ô cỏ trống thành ruộng mới, trả về số thứ tự ô.
func add_plot(cell: Vector2i) -> int:
	if plots.size() >= PLOT_MAX:
		return -1
	plots.append({"tilled": true, "planted": false, "stage": 0, "watered": raining(), "kind": "pumpkin",
		"wild": "", "hp": 0, "cell": [cell.x, cell.y]})
	return plots.size() - 1


func ripe(i: int) -> bool:
	var p: Dictionary = plots[i]
	return p.planted and p.stage >= CROPS[p.kind].days


## Dụng cụ mà ô đất đang cần: "hoe", "seed", "can", "sickle" hoặc "" (chờ mai).
func needed_tool(i: int) -> String:
	var p: Dictionary = plots[i]
	if p.wild != "":
		return WILD[p.wild].tool
	if not p.tilled:
		return "hoe"
	if not p.planted:
		return "seed"
	if ripe(i):
		return "sickle"
	return "" if p.watered else "can"


## Trả về "hit", "clear", "till", "plant", "water", "harvest" hoặc "" nếu không làm được.
func use_plot(i: int, tool: String, seed_kind := "", power := 1) -> String:
	if tool == "" or tool != needed_tool(i):
		return ""
	var p: Dictionary = plots[i]
	if p.wild != "":
		p.hp -= power
		if p.hp > 0:
			return "hit"
		var w: Dictionary = WILD[p.wild]
		p.wild = ""
		if w.drop != "":
			add_item(w.drop, w.count)
		return "clear"
	match tool:
		"hoe":
			p.tilled = true
			return "till"
		"seed":
			if seeds.get(seed_kind, 0) <= 0 or not in_season(seed_kind):
				return ""
			seeds[seed_kind] -= 1
			p.kind = seed_kind
			p.planted = true
			p.stage = 0
			p.watered = raining()
			return "plant"
		"can":
			p.watered = true
			return "water"
	p.planted = false
	p.stage = 0
	p.watered = false
	add_item(p.kind, 1)
	harvested += 1
	bond["ba"] = bond.get("ba", 0) + 1
	return "harvest"


func add_item(id: String, count: int) -> void:
	items[id] = items.get(id, 0) + count


## Trừ sức khi làm việc; false nếu đã kiệt.
func spend(tool: String) -> bool:
	var cost: int = COST.get(tool, 0)
	# dụng cụ tốt hơn đỡ tốn sức, nhưng làm gì cũng tốn ít nhất 1
	if cost > 1 and tools.has(tool):
		cost = maxi(1, cost - tools[tool])
	if energy < cost or energy <= 0:
		return false
	energy -= cost
	return true


## Ăn một món để hồi sức, trả về lượng hồi (0 là không ăn được hoặc đã đầy).
func eat(id: String) -> int:
	if items.get(id, 0) <= 0 or not FOOD.has(id) or energy >= MAX_ENERGY:
		return 0
	items[id] -= 1
	if items[id] <= 0:
		items.erase(id)
	var gain := mini(FOOD[id], MAX_ENERGY - energy)
	energy += gain
	return gain


## Số ô đứng thẳng phía sau ô chính mà dụng cụ cũng làm tới (bình tưới, liềm).
func reach(tool: String) -> int:
	return tools.get(tool, 0) if tool in ["can", "sickle"] else 0


func in_forge(tool: String) -> bool:
	return forge.has(tool)


func forge_ready(tool: String) -> bool:
	return forge.has(tool) and day >= forge[tool].ready


## Chi phí nâng cấp tiếp theo, rỗng nếu đã tối đa.
func upgrade_cost(tool: String) -> Dictionary:
	return {} if tools[tool] >= 2 else UPGRADES[tools[tool]]


func can_upgrade(tool: String) -> bool:
	var cost := upgrade_cost(tool)
	if cost.is_empty() or in_forge(tool) or forge.size() >= 1:
		return false
	for k in cost:
		if (coins if k == "coins" else items.get(k, 0)) < cost[k]:
			return false
	return true


func start_upgrade(tool: String) -> bool:
	if not can_upgrade(tool):
		return false
	var cost := upgrade_cost(tool)
	for k in cost:
		if k == "coins":
			coins -= cost[k]
		else:
			items[k] -= cost[k]
			if items[k] <= 0:
				items.erase(k)
	forge[tool] = {"level": tools[tool] + 1, "ready": day + FORGE_DAYS}
	return true


func collect_tool(tool: String) -> bool:
	if not forge_ready(tool):
		return false
	tools[tool] = forge[tool].level
	forge.erase(tool)
	return true


func has_item(id: String) -> bool:
	return CROPS.has(id) or FISH.has(id) or GOODS.has(id)


func info(id: String) -> Dictionary:
	if CROPS.has(id):
		return CROPS[id]
	return FISH[id] if FISH.has(id) else GOODS[id]


func item_name(id: String) -> String:
	return info(id).name


func price(id: String) -> int:
	return info(id).sell


func season() -> int:
	return ((day - 1) / SEASON_DAYS) % 4


func season_day() -> int:
	return (day - 1) % SEASON_DAYS + 1


func year() -> int:
	return (day - 1) / (SEASON_DAYS * 4) + 1


func date_text() -> String:
	return "%s %d" % [SEASONS[season()], season_day()]


func in_season(kind: String) -> bool:
	return CROPS[kind].seasons.has(season())


## Lễ hội hôm nay, rỗng nếu không có.
func festival() -> Dictionary:
	for f in FESTIVALS:
		if f.season == season() and f.day == season_day():
			return f
	return {}


func festival_open(hour: float) -> bool:
	var f := festival()
	return not f.is_empty() and hour >= f.open and hour < f.close


func festival_key() -> String:
	return "%s#%d" % [festival().get("name", ""), year()]


func festival_joined() -> bool:
	return joined.has(festival_key())


## Nộp một món cho cuộc thi, trả về tiền thưởng (0 nếu không nộp được).
func enter_contest(id: String) -> int:
	var f := festival()
	if f.is_empty() or festival_joined() or items.get(id, 0) <= 0:
		return 0
	if not ((f.kind == "crop" and CROPS.has(id)) or (f.kind == "fish" and FISH.has(id))):
		return 0
	items[id] -= 1
	if items[id] <= 0:
		items.erase(id)
	var prize: int = price(id) * (4 if id == f.star else 2)
	coins += prize
	bond["truonglang"] = bond.get("truonglang", 0) + 1
	joined.append(festival_key())
	return prize


## Thả đèn: ai cũng thân thêm một chút và mình được nghỉ đầy sức.
func release_lantern() -> bool:
	if festival().get("kind", "") != "lantern" or festival_joined():
		return false
	for who in LIKES:
		bond[who] = bond.get(who, 0) + 1
	energy = MAX_ENERGY
	joined.append(festival_key())
	return true


## Thời tiết lặp theo tuần, ngày đầu về làng luôn đẹp trời.
const SKY := ["clear", "fog", "rain", "wind", "clear", "storm", "clear"]
const SKY_NAMES := {"clear": "Nắng", "fog": "Sương", "rain": "Mưa", "wind": "Gió", "storm": "Giông", "snow": "Tuyết"}


func weather() -> String:
	var kind: String = SKY[(day - 1) % SKY.size()]
	# mùa đông mưa thành tuyết
	return "snow" if season() == 3 and kind in ["rain", "storm"] else kind


## Trời mưa thì cây tự được tưới.
func raining() -> bool:
	return weather() in ["rain", "storm"]


## Cá nào cắn câu, roll trong khoảng 0..1.
func roll_fish(spot: String, hour: float, roll: float) -> String:
	if roll < (0.18 if raining() else 0.05):
		return "goldfish"
	if hour >= 18.0 and roll < 0.6:
		return "catfish"
	if spot == "cau_ho" and roll < 0.7:
		return "carp"
	return "fish"


func fish_total() -> int:
	var n := 0
	for id in FISH:
		n += items.get(id, 0)
	return n


## Vuốt ve, cho ăn: trả về món thu được, "fed" nếu chỉ chăm, "done" nếu hôm nay chăm rồi.
func care_animal(id: String) -> String:
	if care.get(id, 0) == day:
		return "done"
	var yesterday: bool = care.has(id) and care[id] == day - 1
	care[id] = day
	var product: String = PRODUCE[id.get_slice("#", 0)]
	if product == "" or not yesterday:
		return "fed"
	add_item(product, 1)
	return product


## Tặng quà, trả về độ thân tăng thêm (0 là không tặng được).
func gift(who: String, id: String) -> int:
	if gifted.has(who) or items.get(id, 0) <= 0:
		return 0
	items[id] -= 1
	if items[id] <= 0:
		items.erase(id)
	gifted.append(who)
	var points := 2 if LIKES.get(who, "") == id else 1
	bond[who] = bond.get(who, 0) + points
	return points


func buy(kind: String) -> bool:
	var cost: int = CROPS[kind].seed
	if cost <= 0 or coins < cost:
		return false
	coins -= cost
	seeds[kind] = seeds.get(kind, 0) + 1
	return true


## Bán hết món đó, trả về số tiền nhận được.
func sell(id: String) -> int:
	var money: int = items.get(id, 0) * price(id)
	items.erase(id)
	coins += money
	sold_today += money
	return money


func can_trade(who: String) -> bool:
	if not TRADES.has(who) or traded.has(who):
		return false
	var give: Dictionary = TRADES[who].give
	return give.keys().all(func(k: String) -> bool: return items.get(k, 0) >= give[k])


func trade(who: String) -> bool:
	if not can_trade(who):
		return false
	for k in TRADES[who].give:
		items[k] -= TRADES[who].give[k]
		if items[k] <= 0:
			items.erase(k)
	for k in TRADES[who].get:
		seeds[k] = seeds.get(k, 0) + TRADES[who].get[k]
	traded.append(who)
	bond[who] = bond.get(who, 0) + 1
	return true


func take_letters() -> bool:
	if took_letters:
		return false
	took_letters = true
	letters = RECIPIENTS.keys()
	return true


func deliver(who: String) -> bool:
	if not letters.has(who):
		return false
	letters.erase(who)
	coins += LETTER_PRICE
	bond[who] = bond.get(who, 0) + 1
	return true


func catch_fish(kind := "fish") -> void:
	fish_caught += 1
	add_item(kind, 1)


func clue_ready(id: String) -> bool:
	return day >= CLUES[id].day and not found.has(id)


func find_clue(id: String) -> bool:
	if not clue_ready(id):
		return false
	found.append(id)
	return true


## Xuống giếng được khi đã nghe tiếng hát, có ít nhất một người nhớ về mẹ, và trời tối.
func can_descend(hour: float) -> bool:
	return found.has("gieng") and not memories.is_empty() and hour >= NIGHT


func can_choose(id: String) -> bool:
	return id != "cung" or memories.size() >= ALL_MEMORIES


func finish(id: String) -> void:
	if not endings.has(id):
		endings.append(id)


## Ngủ qua đêm: cây đã tưới thì lớn thêm một nấc, thư mới đến.
## late: ngất giữa đêm thì sáng dậy chỉ được nửa sức.
func sleep(late := false) -> void:
	day += 1
	energy = MAX_ENERGY / 2 if late else MAX_ENERGY
	for i in plots.size():
		var p: Dictionary = plots[i]
		if p.planted and p.watered and not ripe(i) and in_season(p.kind):
			p.stage += 1
		p.watered = false
	took_letters = false
	letters = []
	traded = []
	withered = 0
	for p in plots:
		if p.planted and not in_season(p.kind):
			p.planted = false
			p.stage = 0
			p.watered = false
			withered += 1
	gifted = []
	sold_today = 0
	if raining():
		for p in plots:
			if p.planted:
				p.watered = true
