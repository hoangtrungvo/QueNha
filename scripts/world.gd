extends Node2D
## Làng quê: nền vẽ một lần, vật thể xếp theo trục y, và lưới ô không đi qua được.

const Art := preload("res://scripts/art.gd")
const Schedule := preload("res://scripts/schedule.gd")
const Rooms := preload("res://scripts/rooms.gd")
const Ambient := preload("res://scripts/ambient.gd")
const T := 16
## Chỗ dân làng tụ họp ở quảng trường ngày lễ.
const GATHER := [Vector2(64.5, 21.5), Vector2(66, 20.8), Vector2(68, 21.2), Vector2(70.2, 21.6), Vector2(71.5, 23.2), Vector2(65, 23.6),
	Vector2(69, 23.2), Vector2(63.5, 24.4), Vector2(61, 24.3), Vector2(65.5, 24.8), Vector2(60, 23.9), Vector2(68.8, 24.6),
	Vector2(70.5, 22.8), Vector2(62, 20.6), Vector2(59.5, 25), Vector2(72, 25.4)]

## Lời khi ngắm đồ vật ngoài trời.
const LOOKS := {
	"barrel": ["Xem thùng gỗ", "Thùng đầy nước mưa."], "crates": ["Xem thùng hàng", "Hàng từ dưới xuôi chở lên, chưa ai mở."],
	"hay": ["Xem đống rơm", "Thơm mùi nắng. Hồi bé mình hay nhảy vào đây."], "cart": ["Xem xe ngựa", "Bánh xe dính bùn đỏ của con đường về làng."],
	"lamp": ["Xem cột đèn", "Đèn dầu, tối đến tự sáng. Ai châm nhỉ?"], "sign": ["Đọc biển gỗ", "\"Đất hoang. Ai khai khẩn thì người ấy trồng.\""],
	"bench": ["Xem ghế đá", "Ghế mòn một bên, như có người ngồi đợi ai rất lâu."], "fountain": ["Ném đồng xu", "Đài phun nước. Mình ước một điều, không nói ra đâu."],
	"tavern": ["Ngó vào quán", "Tiếng cười nói, mùi ngô nướng."], "chapel": ["Nhìn nhà nguyện", "Chuông không có dây."],
	"windmill": ["Xem cối xay", "Cánh quạt kẽo kẹt dù trời lặng gió."], "scarecrow": ["Xem bù nhìn", "Bù nhìn mặc chiếc áo cũ của một người đàn bà."],
	"grave": ["Đọc bia mộ", "Tên đã mòn. Không bia nào ghi năm mất."], "apple": ["Hái táo", "Táo còn xanh. Để vài hôm nữa."],
}
const W := 100
const H := 70
## Vùng nước của hồ (tâm và bán kính, tính theo ô).
const LAKE := Vector2(24, 56)
const LAKE_R := Vector2(9.5, 5.6)
## Quảng trường chợ lát đất.
const PLAZA := Rect2i(58, 20, 15, 6)
## Số pixel của một ô trong ảnh.
const P := 32

var solid := {}
var objects := Node2D.new()
## Ô ruộng nằm trên nền và dưới mọi vật thể.
var soil := Node2D.new()
## Mỗi điểm tương tác: {id, pos, label, radius}
var spots: Array = []
var plot_sprites: Array = []
var marks := {}
var walkers: Array = []
var houses: Array = []
var ground_texture: Texture2D
var ambient: Node2D
var astar := AStarGrid2D.new()
var animals := 0
## Ô lưới -> số thứ tự ô ruộng.
var plot_cells := {}
var festival_decor: Array = []
var festival_mark: Sprite2D
var visitor: Sprite2D
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.seed = 7
	var ground := Sprite2D.new()
	ground.centered = false
	ground_texture = _paint_ground()
	ground.texture = ground_texture
	ground.material = Ambient.season_material()
	ground.scale = Vector2.ONE * Art.SCALE
	add_child(ground)
	add_child(soil)
	ambient = Ambient.new()
	ambient.world = self
	add_child(ambient)
	objects.y_sort_enabled = true
	add_child(objects)
	_build()
	Rooms.build(self)
	astar.region = Rect2i(0, 0, W, H)
	astar.cell_size = Vector2(T, T)
	astar.offset = Vector2(T, T) / 2.0
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	astar.update()
	for cell in solid:
		if astar.region.has_point(cell):
			astar.set_point_solid(cell)


func river_x(y: int) -> int:
	return 48 + int(round(sin(y * 0.28) * 1.6))


func is_bridge(x: int, y: int) -> bool:
	for top in [18, 46]:
		if (y == top or y == top + 1) and x >= river_x(top) - 1 and x <= river_x(top + 1) + 3:
			return true
	return false


func is_water(x: int, y: int) -> bool:
	if is_bridge(x, y):
		return false
	var lake := ((Vector2(x, y) - LAKE) / LAKE_R).length() <= 1.0
	return lake or (x >= river_x(y) and x < river_x(y) + 3)


func is_dock(x: int, y: int) -> bool:
	if x == 27 and y >= 50 and y <= 53:
		return true
	return y == 27 and x >= river_x(y) - 3 and x <= river_x(y)


func _is_path(x: int, y: int) -> bool:
	if (y == 18 or y == 19) and x >= 1 and x < W - 2:
		return true
	if PLAZA.has_point(Vector2i(x, y)):
		return true
	# các đường nhánh ra khu mới: [x đầu, y đầu, x cuối, y cuối]
	for p in [[27, 20, 27, 49], [27, 46, 68, 47], [66, 20, 66, 38], [58, 38, 84, 38], [68, 39, 68, 50], [82, 10, 82, 17], [88, 16, 92, 17]]:
		if x >= p[0] and x <= p[2] and y >= p[1] and y <= p[3]:
			return true
	for p in [[23, 15, 18], [39, 11, 18], [43, 19, 25], [38, 19, 32], [30, 19, 23]]:
		if x == p[0] and y >= p[1] and y <= p[2]:
			return true
	if (x == 13 and y >= 19 and y <= 28) or (y == 28 and x >= 8 and x <= 13):
		return true
	return (y == 27 and x >= 38 and x < river_x(y) - 3) or (y == 9 and x >= 8 and x <= 14) or (x == 14 and y >= 9 and y <= 18)


func _paint_ground() -> ImageTexture:
	var patches := {}
	for n in ["grass", "path", "water", "plank"]:
		patches[n] = Art.get_img(n)
	var i := Image.create_empty(W * P, H * P, false, Image.FORMAT_RGBA8)
	for y in H:
		for x in W:
			var at := Vector2i(x, y) * P
			var kind := _kind(x, y)
			i.blit_rect(patches[kind], Rect2i(Vector2i(x % 3, y % 3) * P, Vector2i(P, P)), at)
			if kind == "water" and not is_dock(x, y):
				solid[Vector2i(x, y)] = true
	for y in H:
		for x in W:
			var kind := _kind(x, y)
			if kind == "path" or kind == "water":
				_edges(i, x, y, patches.grass, Color("a7784a") if kind == "path" else Color("8a6a45"))
	return ImageTexture.create_from_image(i)


func _kind(x: int, y: int) -> String:
	if is_bridge(x, y) or is_dock(x, y):
		return "plank"
	if is_water(x, y):
		return "water"
	return "path" if _is_path(x, y) else "grass"


## Cỏ lấn vào mép đường và bờ nước theo đường răng cưa, kèm viền đất.
func _edges(i: Image, x: int, y: int, grass: Image, rim: Color) -> void:
	for side in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
		var n: Vector2i = Vector2i(x, y) + side
		if n.x < 0 or n.y < 0 or n.x >= W or n.y >= H or _kind(n.x, n.y) != "grass":
			continue
		var depth := 5
		for k in P:
			if k % 3 == 0:
				depth = rng.randi_range(3, 7)
			for d in depth + 2:
				var q := Vector2i(k, d if side.y < 0 else P - 1 - d)
				if side.x != 0:
					q = Vector2i(d if side.x < 0 else P - 1 - d, k)
				var at := Vector2i(x, y) * P + q
				var c := grass.get_pixel(x % 3 * P + q.x, y % 3 * P + q.y)
				i.set_pixelv(at, c if d < depth else rim)


## Đặt sprite sao cho chân nằm tại foot (toạ độ thế giới) để xếp lớp đúng.
func put(texture: Texture2D, foot: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = texture
	s.position = foot
	s.scale = Vector2.ONE * Art.SCALE
	s.offset = Vector2(0, -texture.get_height() / 2.0)
	objects.add_child(s)
	return s


func block(x: int, y: int, w := 1, h := 1) -> void:
	for a in range(x, x + w):
		for b in range(y, y + h):
			solid[Vector2i(a, b)] = true


func spot(id: String, pos: Vector2, label: String, radius := 22.0) -> void:
	spots.append({"id": id, "pos": pos, "label": label, "radius": radius})


func _house(x: int, y: int, w: int, h: int, id: String, label: String) -> void:
	put(Art.get_tex("house_" + id), Vector2((x + w / 2.0) * T, (y + h) * T))
	block(x, y, w, h)
	houses.append(Rect2(x, y, w, h))
	spot(id if id == "nha" else "door_" + id, Vector2((x + w / 2.0) * T, (y + h) * T + 6), label)


## Người có lịch sinh hoạt nên là người đi được.
func _person(id: String, tile: Vector2, label: String) -> void:
	_walker(id, tile, 0.8, 24, id, label)


## Ô cỏ trống cuốc được thành ruộng.
func can_till(cell: Vector2i) -> bool:
	if cell.x < 1 or cell.y < 1 or cell.x >= W - 1 or cell.y >= H - 1 or plot_cells.has(cell) or solid.has(cell):
		return false
	if _kind(cell.x, cell.y) != "grass":
		return false
	# không cuốc đè lên chỗ có cổng, cửa, người
	for s in spots:
		if not s.get("indoor", false) and not s.id.begins_with("plot") and Vector2(cell * T) .distance_to(s.pos) < 14.0:
			return false
	return true


func add_plot(n: int, cell: Vector2i) -> void:
	_plot(n, Vector2(cell))


func _plot(n: int, tile: Vector2) -> void:
	plot_cells[Vector2i(tile)] = n
	var s := Sprite2D.new()
	s.centered = false
	s.scale = Vector2.ONE * Art.SCALE
	s.position = tile * T
	soil.add_child(s)
	plot_sprites.append(s)
	spot("plot%d" % n, (tile + Vector2(0.5, 0.5)) * T, "", 13.0)


func _mark(id: String, pos: Vector2) -> void:
	var s := Sprite2D.new()
	s.texture = Art.get_tex("item_alert")
	s.scale = Vector2.ONE * Art.SCALE
	s.position = pos
	s.z_index = 5
	add_child(s)
	marks[id] = s


func _build() -> void:
	_house(20, 10, 7, 5, "nha", "Vào nhà ngủ")
	_house(36, 7, 6, 4, "thoren", "Giao thư")
	_house(40, 21, 6, 4, "banhmi", "Giao thư")
	_house(35, 28, 6, 4, "laochai", "Giao thư")

	_person("ba", Vector2(27.5, 16.5), "Nói chuyện với Bà Mơ")
	_person("thoren", Vector2(37.2, 12.0), "Nói chuyện với Ông Bền")
	_person("banhmi", Vector2(41.2, 26.0), "Nói chuyện với Cô Mật")
	_person("laochai", Vector2(36.2, 33.0), "Nói chuyện với Lão Sóng")
	_person("na", Vector2(33.5, 21.5), "Nói chuyện với Bé Na")
	_person("truonglang", Vector2(34.5, 17.2), "Nói chuyện với Trưởng làng")
	# người áo choàng chỉ hiện về đêm
	visitor = put(Art.get_tex("me"), Vector2(29.5, 24.2) * T)
	visitor.visible = false
	spot("me", Vector2(29.5, 24.2) * T, "Lại gần người lạ", 24.0)
	spots.back().off = true

	# ghế cạnh giếng để ngồi đợi trời tối
	put(Art.get_tex("bench"), Vector2(29.0, 22.0) * T)
	block(28, 21, 2, 1)
	spot("ghe", Vector2(29.0 * T, 22.0 * T + 6), "Ngồi chờ trời tối", 18.0)
	put(Art.get_tex("shrine"), Vector2(7.5 * T, 27.8 * T))
	block(6, 26, 3, 2)
	spot("trang", Vector2(7.5 * T, 28.4 * T), "Xem miếu cũ")
	for d in [["barrel", 42.5, 11.0], ["crates", 41.8, 32.0], ["hay", 25.5, 23.0], ["hay", 25.3, 24.8], ["cart", 39.3, 25.8],
			["sign", 12.0, 18.0], ["lamp", 20.5, 18.0], ["lamp", 34.5, 20.8], ["lamp", 45.5, 18.0]]:
		put(Art.get_tex(d[0]), Vector2(d[1], d[2]) * T)
		block(int(d[1]), int(d[2] - 0.5))
		_look(d[0], Vector2(d[1], d[2]) * T)

	for row in 3:
		for col in 4:
			_plot(row * 4 + col, Vector2(18 + col, 22 + row))
	# bãi đất hoang phía nam, khai khẩn dần
	for row in 4:
		for col in 6:
			_plot(12 + row * 6 + col, Vector2(17 + col, 28 + row))
	_prop("sign", 24.0, 29.0)
	for x in range(16, 25):
		for y in [20, 26]:
			if x == 20 and y == 20:
				continue
			put(Art.get_tex("fence"), Vector2(x * T + 8, y * T + 16))
			block(x, y)

	put(Art.get_tex("board"), Vector2(31.5 * T, 18 * T - 2))
	block(31, 17)
	spot("board", Vector2(31.5 * T, 18 * T + 4), "Bảng tin: nhận thư")

	put(Art.get_tex("well"), Vector2(31.5 * T, 24 * T))
	block(31, 23)
	spot("gieng", Vector2(31.5 * T, 24 * T + 4), "Nhìn xuống giếng")

	put(Art.get_tex("stone"), Vector2(7.5 * T, 9.8 * T))
	block(7, 9)
	spot("da", Vector2(8.2 * T, 9.6 * T), "Xem phiến đá")

	spot("cau", Vector2((river_x(27) - 0.2) * T, 27.5 * T), "Câu cá")
	spots.back().water = Vector2((river_x(27) + 1.9) * T, 27.4 * T)
	spot("cau_ho", Vector2(27.5 * T, 53.5 * T), "Câu cá")
	spots.back().water = Vector2(27.5 * T, 56.0 * T)

	_mark("board", Vector2(31.5 * T, 16 * T - 6))
	_mark("thoren", Vector2(39 * T, 6 * T))
	_mark("banhmi", Vector2(43 * T, 20 * T))
	_mark("laochai", Vector2(38 * T, 27 * T))

	_expand()
	_forest()


func _prop(name: String, x: float, y: float, w := 1, h := 1) -> Sprite2D:
	var s := put(Art.get_tex(name), Vector2(x, y) * T)
	if w > 0:
		block(int(x - w / 2.0), int(y - h), w, h)
	if name == "apple":
		s.material = Ambient.sway_material()
	_look(name, Vector2(x, y) * T)
	return s


## Đồ vật ngoài trời bấm E được.
func _look(name: String, at: Vector2) -> void:
	if not LOOKS.has(name):
		return
	spot("look_%s#%d" % [name, spots.size()], at + Vector2(0, 5), LOOKS[name][0], 13.0)
	spots.back().line = LOOKS[name][1]


func _fence_box(r: Rect2i, gate: Vector2i) -> void:
	for x in range(r.position.x, r.end.x):
		for y in [r.position.y, r.end.y - 1]:
			if Vector2i(x, y) != gate:
				put(Art.get_tex("fence"), Vector2(x * T + 8, y * T + 16))
				block(x, y)
	# hai cạnh dọc: cọc rào
	for y in range(r.position.y + 1, r.end.y - 1):
		for x in [r.position.x, r.end.x - 1]:
			if Vector2i(x, y) != gate:
				for dy in [8, 16]:
					put(Art.get_tex("fence_post"), Vector2(x * T + 8, y * T + dy))
				block(x, y)


## Người hoặc con vật đi loanh quanh chỗ của mình.
func _walker(name: String, tile: Vector2, radius: float, speed: float, id: String, label: String) -> void:
	var s := put(Art.get_tex(name), tile * T)
	if id.begins_with("vat_"):
		# mỗi con một mã riêng để nhớ đã chăm con nào
		id = "%s#%d" % [id, animals]
		animals += 1
	spot(id, tile * T, label, 24.0)
	walkers.append({"id": id, "sprite": s, "home": tile * T, "target": tile * T, "radius": radius * T, "path": [],
		"frames": _steps(s.texture), "speed": speed, "wait": rng.randf() * 3.0, "spot": spots.back(), "t": 0.0})


## Hai khung bước chân dựng từ ảnh đứng: nhấc từng nửa phần chân lên.
func _steps(texture: Texture2D) -> Array:
	var base := texture.get_image()
	base.convert(Image.FORMAT_RGBA8)
	var w := base.get_width()
	var h := base.get_height()
	var legs := maxi(5, h / 6)
	var out := [texture]
	for half in 2:
		var i := base.duplicate() as Image
		var area := Rect2i(half * (w / 2), h - legs, w / 2, legs)
		i.fill_rect(area, Color(0, 0, 0, 0))
		i.blit_rect(base, area, area.position - Vector2i(0, 2))
		out.append(ImageTexture.create_from_image(i))
	return out


## Đặt mọi người về đúng chỗ theo giờ (khi nạp game, ngủ dậy).
func place_walkers(hour: float, gather := false) -> void:
	for w in walkers:
		if Schedule.DAYS.has(w.id):
			w.home = _station(w.id, hour, gather) * T
			w.sprite.position = w.home
			w.target = w.home
			w.spot.pos = w.home
			w.path = []
			_sleeping(w, hour, gather)


func _station(id: String, hour: float, gather: bool) -> Vector2:
	if gather:
		var at := Schedule.DAYS.keys().find(id)
		for j in GATHER.size():
			var tile: Vector2 = GATHER[(at + j) % GATHER.size()]
			if not solid.has(Vector2i(tile)):
				return tile
	return Schedule.station(id, hour)


## Ngày lễ: bật trang trí và điểm tương tác ở quảng trường.
func set_festival(on: bool, joined: bool) -> void:
	for d in festival_decor:
		d.visible = on
	festival_mark.visible = on and not joined
	for s in spots:
		if s.id == "festival":
			s.off = not on


func _sleeping(w: Dictionary, hour: float, gather := false) -> bool:
	var gone := Schedule.asleep(w.id, hour) and not gather
	w.sprite.visible = not gone
	w.spot.off = gone
	return gone


func _path(from: Vector2, to: Vector2) -> Array:
	var a := Vector2i((from / T).floor())
	var b := Vector2i((to / T).floor())
	if not astar.region.has_point(a) or not astar.region.has_point(b):
		return []
	var cells := astar.get_id_path(a, b, true)
	var out: Array = []
	for c in cells:
		out.append(Vector2(c) * T + Vector2(T, T) / 2.0)
	return out


func update_walkers(delta: float, player_pos: Vector2, hour := 12.0, gather := false) -> void:
	for w in walkers:
		var s: Sprite2D = w.sprite
		var rest: float = -s.texture.get_height() / 2.0
		if _sleeping(w, hour, gather):
			continue
		if Schedule.DAYS.has(w.id):
			var home: Vector2 = _station(w.id, hour, gather) * T
			if home != w.home:
				w.home = home
				w.target = home
				w.path = _path(s.position, home)
				w.wait = 0.0
		var travelling: bool = not w.path.is_empty()
		# đứng lại khi người chơi tới gần để còn bắt chuyện
		if s.position.distance_to(player_pos) < 24.0 or w.wait > 0.0:
			w.wait -= delta
			s.texture = w.frames[0]
			s.offset.y = rest
			continue
		var goal: Vector2 = w.path[0] if travelling else w.target
		var next: Vector2 = s.position.move_toward(goal, w.speed * delta * (1.6 if travelling else 1.0))
		if travelling:
			if next.distance_to(goal) < 0.5:
				w.path.pop_front()
		elif next.distance_to(s.position) < 0.01 or not walkable(next):
			w.wait = rng.randf_range(1.0, 4.0)
			w.target = w.home + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * w.radius
			s.texture = w.frames[0]
			continue
		if absf(next.x - s.position.x) > 0.05:
			s.flip_h = next.x < s.position.x
		s.position = next
		w.t += delta
		var step: int = [1, 0, 2, 0][int(w.t * 8.0) % 4]
		s.texture = w.frames[step]
		s.offset.y = rest - (1.0 if step == 0 else 0.0)
		w.spot.pos = next


func _expand() -> void:
	# chợ và quán rượu
	_prop("stall", 61.0, 18.0, 4, 2)
	_prop("stall", 69.5, 18.0, 4, 2)
	spot("shop", Vector2(61.0 * T, 18.0 * T + 6), "Quầy hàng: mua hạt, bán đồ")
	spot("shop2", Vector2(69.5 * T, 18.0 * T + 6), "Quầy hàng: mua hạt, bán đồ")
	_prop("fountain", 62.5, 23.5, 4, 2)
	_prop("tavern", 76.0, 18.0, 6, 4)
	# sân khấu lễ hội: chỉ hiện vào ngày lễ
	spot("festival", Vector2(66.5, 22.6) * T, "Lễ hội", 24.0)
	spots.back().off = true
	# hai dây cờ vắt ngang quảng trường, đèn lồng treo dưới
	for row in 2:
		var rope := Line2D.new()
		rope.width = 1.0
		rope.default_color = Color("6b3a22")
		rope.z_index = 6
		rope.visible = false
		add_child(rope)
		festival_decor.append(rope)
		for n in 15:
			var along := n / 14.0
			var at := Vector2(58.5 + n, 19.9 + row * 0.9 + sin(along * PI) * 0.45) * T
			rope.add_point(at)
			if n % 2 == 1:
				var flag := Polygon2D.new()
				flag.polygon = PackedVector2Array([Vector2(-3, 0), Vector2(3, 0), Vector2(0, 6)])
				flag.color = [Color("c8402a"), Color("e8b030"), Color("3a7ac0"), Color("4a9a3a")][(n + row) % 4]
				flag.position = at
				flag.z_index = 6
				flag.visible = false
				add_child(flag)
				festival_decor.append(flag)
	for n in 5:
		var lantern := Sprite2D.new()
		lantern.texture = Art.get_tex("item_lantern")
		lantern.scale = Vector2.ONE * 0.9
		lantern.position = Vector2(61.5 + n * 2.5, 21.6 - sin(n / 4.0 * PI) * 0.45) * T
		lantern.z_index = 6
		lantern.visible = false
		add_child(lantern)
		festival_decor.append(lantern)
	festival_mark = Sprite2D.new()
	festival_mark.texture = Art.get_tex("item_alert")
	festival_mark.scale = Vector2.ONE * Art.SCALE
	festival_mark.position = Vector2(66.5, 21.0) * T
	festival_mark.z_index = 5
	festival_mark.visible = false
	add_child(festival_mark)
	for d in [["bench", 59.5, 22.0], ["bench", 70.5, 25.0], ["lamp", 58.5, 20.8], ["lamp", 72.5, 20.8], ["barrel", 80.0, 17.8], ["crates", 64.8, 18.0], ["cart", 68.0, 25.0]]:
		_prop(d[0], d[1], d[2])
	# nhà nguyện và nghĩa trang
	_prop("chapel", 82.5, 10.0, 5, 4)
	_fence_box(Rect2i(87, 6, 10, 10), Vector2i(90, 15))
	for gy in [9, 12]:
		for gx in [89, 92, 95]:
			_prop("grave", gx + 0.5, gy)
	# trại, đồng cỏ, cối xay
	_fence_box(Rect2i(54, 27, 11, 10), Vector2i(64, 32))
	_prop("windmill", 78.0, 34.0, 5, 3)
	_prop("scarecrow", 74.0, 45.0)
	for row in 3:
		for col in 8:
			put(Art.get_tex("crop_2"), Vector2(71 + col, 42 + row * 2) * T)
	for d in [["hay", 72.0, 34.0], ["hay", 84.0, 35.0], ["hay", 63.5, 29.0], ["crates", 75.0, 35.0], ["cart", 82.0, 37.0], ["sign", 67.5, 38.0]]:
		_prop(d[0], d[1], d[2])
	# hồ và vườn táo
	put(Art.get_tex("boat"), Vector2(21, 56) * T)
	_prop("barrel", 29.5, 50.0)
	_prop("bench", 24.0, 49.5, 2, 1)
	for y in range(52, 64, 4):
		for x in range(58, 80, 4):
			if absi(x - 68) > 2:
				_prop("apple", x + 0.5, y + 1)

	_walker("tuu", Vector2(76.5, 19.5), 2, 14, "tuu", "Nói chuyện với Bác Tửu")
	_walker("vai", Vector2(61.5, 20.5), 1.5, 12, "vai", "Nói chuyện với Dì Lụa")
	_walker("lang", Vector2(66.5, 23.5), 3, 16, "lang", "Nghe Lãng hát rong")
	_walker("tinh", Vector2(82.5, 12.5), 2, 12, "tinh", "Nói chuyện với Sơ Tĩnh")
	_walker("moc", Vector2(90.5, 13.5), 2.5, 10, "moc", "Nói chuyện với Ông Mộc")
	_walker("cang", Vector2(45.0, 19.0), 2, 18, "cang", "Nói chuyện với Lính Cang")
	_walker("phong", Vector2(78.0, 37.0), 3, 16, "phong", "Nói chuyện với Chú Phong")
	_walker("thi", Vector2(66.5, 32.5), 1.5, 18, "thi", "Nói chuyện với Chị Thì")
	_walker("ngai", Vector2(12.0, 30.0), 2, 9, "ngai", "Nói chuyện với Bà Ngải")
	_walker("bin", Vector2(30.0, 47.0), 4, 34, "bin", "Nói chuyện với Cu Bin")
	for p in [Vector2(56.5, 30), Vector2(60, 33)]:
		_walker("cow", p, 2.5, 8, "vat_bo", "Vuốt ve con bò")
	for p in [Vector2(58, 34), Vector2(61.5, 29.5), Vector2(57, 32)]:
		_walker("sheep", p, 2.5, 9, "vat_cuu", "Vuốt ve con cừu")
	for p in [Vector2(73, 36), Vector2(75, 40), Vector2(29, 17), Vector2(17, 17.5)]:
		_walker("chicken", p, 2, 22, "vat_ga", "Xua đàn gà")
	_walker("dog", Vector2(52, 22), 4, 30, "vat_cho", "Xoa đầu con chó")


func _free_for_tree(x: int, y: int) -> bool:
	# Chừa khoảng trống quanh nhà, ruộng, đường, bờ sông và phiến đá.
	for r in [Rect2i(17, 8, 14, 10), Rect2i(14, 19, 13, 10), Rect2i(34, 5, 11, 9), Rect2i(28, 16, 8, 11),
			Rect2i(38, 20, 10, 8), Rect2i(33, 27, 12, 8), Rect2i(4, 7, 9, 7), Rect2i(4, 24, 9, 7),
			Rect2i(55, 10, 27, 18), Rect2i(75, 3, 23, 16), Rect2i(52, 25, 36, 25), Rect2i(55, 49, 27, 17), Rect2i(14, 46, 22, 18)]:
		if r.has_point(Vector2i(x, y)):
			return false
	for dx in range(-1, 2):
		for dy in range(-1, 4):
			if _is_path(x + dx, y + dy) or is_water(x + dx, y + dy) or solid.has(Vector2i(x + dx, y + dy)):
				return false
	return not is_dock(x, y)


func _forest() -> void:
	var trees: Array = []
	for n in ["oak", "oak", "oak", "pine", "pine", "apple"]:
		trees.append(Art.get_tex(n))
	for gy in range(1, H, 2):
		for gx in range(0, W, 2):
			var x := gx + rng.randi() % 2
			var y := gy
			var edge := x < 4 or x > W - 5 or y < 5 or y > H - 5 or (x < 15 and y < 48)
			if rng.randf() < (0.9 if edge else 0.14) and x < W and y < H and _free_for_tree(x, y) and not Rect2i(15, 27, 11, 7).has_point(Vector2i(x, y)):
				put(trees[rng.randi() % trees.size()], Vector2(x * T + 8, y * T + 14)).material = Ambient.sway_material()
				block(x, y)
	for n in 1200:
		var x := rng.randi() % W
		var y := rng.randi() % H
		if _is_path(x, y) or _is_path(x, y - 1) or is_water(x, y) or is_dock(x, y) or solid.has(Vector2i(x, y - 1)) or solid.has(Vector2i(x, y)) or Rect2i(16, 20, 9, 13).has_point(Vector2i(x, y)):
			continue
		put(Art.get_tex(["bush", "rock", "tuft", "tuft", "flower_white", "flower_pink", "mushroom"][n % 7]), Vector2(x * T + rng.randi_range(4, 12), y * T + rng.randi_range(8, 15))).material = Ambient.season_material()


func walkable(p: Vector2) -> bool:
	if p.y < 0.0:
		return Rooms.walkable(p)
	for off in [Vector2(-4, -3), Vector2(4, -3), Vector2(-4, 2), Vector2(4, 2)]:
		var q: Vector2 = p + off
		var cell := Vector2i(floori(q.x / T), floori(q.y / T))
		if cell.x < 0 or cell.y < 0 or cell.x >= W or cell.y >= H or solid.has(cell):
			return false
	return true


func set_night_visitor(on: bool) -> void:
	visitor.visible = on
	for s in spots:
		if s.id == "me":
			s.off = not on


func nearest_spot(p: Vector2) -> Dictionary:
	var best := {}
	var best_d := INF
	for s in spots:
		var d: float = p.distance_to(s.pos)
		if not s.get("off", false) and d <= s.radius and d < best_d:
			best = s
			best_d = d
	return best
