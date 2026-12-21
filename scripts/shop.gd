extends CanvasLayer
## Bảng quầy hàng (mua hạt, bán đồ), túi đồ và lời mời đổi hạt.

signal closed
## Lời người được tặng quà nói.
signal said(line: String)

const Art := preload("res://scripts/art.gd")
const Ui := preload("res://scripts/ui.gd")
const Game := preload("res://scripts/game.gd")

var game: RefCounted
var sfx: Node
## "shop", "bag" hoặc "trade"
var mode := "shop"
var who := ""
var box: PanelContainer


func _ready() -> void:
	layer = 5
	_build()


func close() -> void:
	if is_queued_for_deletion():
		return
	closed.emit()
	queue_free()


func _seed_icon(kind: String) -> String:
	return "item_seed" if kind == "pumpkin" else "item_seed_" + kind


func _build() -> void:
	if box != null:
		box.queue_free()
	box = Ui.panel(self)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	box.add_child(col)
	if mode == "forge":
		_build_forge(col)
	elif mode == "contest":
		col.add_child(Ui.label("%s: nộp một món dự thi (mỗi người một lần)" % game.festival().name))
		var kinds: Dictionary = Game.CROPS if game.festival().kind == "crop" else Game.FISH
		var grid := GridContainer.new()
		grid.columns = 2
		col.add_child(grid)
		var any := false
		for id in game.items:
			if kinds.has(id):
				any = true
				_button(grid, "item_" + id, "%s x%d" % [game.item_name(id), game.items[id]], _enter.bind(id))
		if not any:
			col.add_child(Ui.label("Chưa có món nào hợp để dự thi."))
	elif mode == "gift":
		col.add_child(Ui.label("Tặng gì đây?"))
		var grid := GridContainer.new()
		grid.columns = 2
		col.add_child(grid)
		for id in game.items:
			_button(grid, "item_" + id, "%s x%d" % [game.item_name(id), game.items[id]], _give.bind(id))
		if game.items.is_empty():
			col.add_child(Ui.label("Trong túi chưa có gì để tặng."))
	elif mode == "trade":
		_build_trade(col)
	else:
		col.add_child(Ui.label(("Quầy hàng" if mode == "shop" else "Túi đồ") + "   ·   %d đồng   ·   sức %d/%d" % [game.coins, game.energy, Game.MAX_ENERGY]))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		col.add_child(row)
		var left := _column(row, "Mua hạt giống" if mode == "shop" else "Hạt giống")
		for k in Game.CROPS:
			var crop: Dictionary = Game.CROPS[k]
			var have: int = game.seeds.get(k, 0)
			if mode == "shop":
				if crop.seed > 0:
					var b := _button(left, _seed_icon(k), "%s  %dđ  (có %d)" % [crop.name, crop.seed, have], _buy.bind(k))
					b.disabled = game.coins < crop.seed
			elif have > 0:
				_line(left, _seed_icon(k), "%s x%d" % [crop.name, have])
		var right := _column(row, "Bán (cả xấp)" if mode == "shop" else "Đồ trong túi")
		for id in game.items:
			var count: int = game.items[id]
			if mode == "shop":
				_button(right, "item_" + id, "%s x%d  +%dđ" % [game.item_name(id), count, count * game.price(id)], _sell.bind(id))
			elif Game.FOOD.has(id):
				_button(right, "item_" + id, "%s x%d  (ăn +%d)" % [game.item_name(id), count, Game.FOOD[id]], _eat.bind(id))
			else:
				_line(right, "item_" + id, "%s x%d" % [game.item_name(id), count])
		if mode == "bag":
			right.add_child(Ui.label("Bấm vào món ăn được để ăn, hồi sức."))
		if game.items.is_empty():
			right.add_child(Ui.label("Chưa có gì."))
	_button(col, "", "Đóng (Esc)" if mode != "trade" else "Thôi (Esc)", close)
	box.resized.connect(_center)
	_center.call_deferred()


func _center() -> void:
	box.position = ((Vector2(640, 360) - box.size) / 2.0).floor()


func _build_trade(col: VBoxContainer) -> void:
	var deal: Dictionary = Game.TRADES[who]
	col.add_child(Ui.label(deal.line))
	for k in deal.give:
		_line(col, "item_" + k, "Đưa %d %s" % [deal.give[k], game.item_name(k).to_lower()])
	for k in deal.get:
		_line(col, _seed_icon(k), "Nhận %d hạt %s" % [deal.get[k], game.item_name(k).to_lower()])
	_button(col, "", "Đổi", _trade)


func _column(row: HBoxContainer, title: String) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(190, 0)
	col.add_theme_constant_override("separation", 2)
	col.add_child(Ui.label(title))
	row.add_child(col)
	return col


func _line(parent: Control, icon: String, text: String) -> void:
	var row := HBoxContainer.new()
	row.add_child(Ui.icon(icon))
	row.add_child(Ui.label(text))
	parent.add_child(row)


func _button(parent: Control, icon: String, text: String, action: Callable) -> Button:
	var b := Button.new()
	if icon != "":
		b.icon = Art.get_tex(icon)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _buy(kind: String) -> void:
	if game.buy(kind):
		sfx.play("coin")
		_build()


func _build_forge(col: VBoxContainer) -> void:
	col.add_child(Ui.label("Lò rèn Ông Bền   ·   %d đồng   ·   rèn mất %d ngày, mỗi lần một món" % [game.coins, Game.FORGE_DAYS]))
	for tool in ["hoe", "can", "sickle", "rod"]:
		var name: String = {"hoe": "Cuốc", "can": "Bình tưới", "sickle": "Liềm", "rod": "Cần câu"}[tool]
		var level: int = game.tools[tool]
		var head := "%s (%s)" % [name, Game.TOOL_LEVELS[level]]
		if game.forge_ready(tool):
			_button(col, "hold_" + tool, "%s: đã rèn xong, nhận lại" % name, _collect.bind(tool))
		elif game.in_forge(tool):
			_line(col, "hold_" + tool, "%s: đang rèn, xong ngày %d" % [head, game.forge[tool].ready])
		elif game.upgrade_cost(tool).is_empty():
			_line(col, "hold_" + tool, "%s: đã tốt nhất" % head)
		else:
			var cost: Dictionary = game.upgrade_cost(tool)
			var text := "%s lên %s: %dđ" % [name, Game.TOOL_LEVELS[level + 1], cost.coins]
			for k in cost:
				if k != "coins":
					text += ", %d %s" % [cost[k], game.item_name(k).to_lower()]
			var b := _button(col, "hold_" + tool, text, _upgrade.bind(tool))
			b.disabled = not game.can_upgrade(tool)
	col.add_child(Ui.label("Cuốc đỡ tốn sức; bình tưới và liềm làm thêm ô phía trước; cần câu có vạch kéo rộng hơn."))


func _upgrade(tool: String) -> void:
	if game.start_upgrade(tool):
		sfx.play("hoe")
		_build()


func _collect(tool: String) -> void:
	if game.collect_tool(tool):
		sfx.play("catch", 0.0)
		_build()


func _enter(id: String) -> void:
	var prize: int = game.enter_contest(id)
	if prize == 0:
		return
	sfx.play("coin")
	close()
	said.emit("truonglang:Bài dự thi của con thật đáng nể! Phần thưởng %d đồng nhé." % prize)


func _eat(id: String) -> void:
	if game.eat(id) > 0:
		sfx.play("pick")
		_build()


func _sell(id: String) -> void:
	if game.sell(id) > 0:
		sfx.play("coin")
		_build()


func _give(id: String) -> void:
	var points: int = game.gift(who, id)
	if points == 0:
		return
	sfx.play("catch", 0.0)
	var line := "Ôi, đúng món mình thích! Cảm ơn nhiều lắm." if points > 1 else "Cảm ơn nhé, quý hoá quá."
	close()
	said.emit("%s:%s" % [who, line])


func _trade() -> void:
	if game.trade(who):
		sfx.play("catch", 0.0)
		close()
