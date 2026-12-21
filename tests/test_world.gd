extends SceneTree
## Đi thử từ chỗ xuất phát: mọi điểm tương tác phải tới được.
## Chạy: Godot --headless --path . -s tests/test_world.gd

const World := preload("res://scripts/world.gd")


func _initialize() -> void:
	var w := World.new()
	root.add_child(w)
	await process_frame
	w.set_night_visitor(true)
	w.set_festival(true, false)
	var start := Vector2(23.5, 17.0) * 16
	var seen := {start: true}
	var queue: Array = [start]
	var reached := {}
	while queue.size():
		var p: Vector2 = queue.pop_back()
		var s: Dictionary = w.nearest_spot(p)
		if not s.is_empty():
			reached[s.id] = true
		for d in [Vector2(4, 0), Vector2(-4, 0), Vector2(0, 4), Vector2(0, -4)]:
			var q: Vector2 = p + d
			if not seen.has(q) and w.walkable(q):
				seen[q] = true
				queue.append(q)
	# trong nhà: từ cửa vào phải tới được mọi thứ trong phòng
	for room in w.Rooms.IDS:
		var from: Vector2 = w.Rooms.entry(room)
		var done := {from: true}
		var todo: Array = [from]
		while todo.size():
			var p: Vector2 = todo.pop_back()
			var s: Dictionary = w.nearest_spot(p)
			if not s.is_empty():
				reached[s.id] = true
			for d in [Vector2(4, 0), Vector2(-4, 0), Vector2(0, 4), Vector2(0, -4)]:
				var q: Vector2 = p + d
				if not done.has(q) and w.walkable(q):
					done[q] = true
					todo.append(q)
	# người đi làm cả ngày: mọi chỗ đứng trong lịch phải đi tới được
	for id in w.Schedule.DAYS:
		var at: Vector2 = w.Schedule.DAYS[id][0][1]
		for step in w.Schedule.DAYS[id]:
			var path: Array = w._path(at * 16, step[1] * 16)
			if path.is_empty() or path.back().distance_to(step[1] * 16) > 24.0:
				print("Không tới được chỗ hẹn: ", id, " ", step)
				quit(1)
				return
			at = step[1]
	# ngày lễ ai cũng đi được tới quảng trường
	for id in w.Schedule.DAYS:
		var meet: Vector2 = w._station(id, 12.0, true)
		var path: Array = w._path(Vector2(33.5, 21.5) * 16, meet * 16)
		if path.is_empty() or path.back().distance_to(meet * 16) > 24.0:
			print("Không đi tới chỗ tụ họp ngày lễ: ", id, " ", meet)
			quit(1)
			return
	var missing: Array = w.spots.filter(func(s: Dictionary) -> bool: return not reached.has(s.id)).map(func(s: Dictionary) -> String: return s.id)
	var ok: bool = w.walkable(start) and missing.is_empty()
	print("OK" if ok else "Không tới được: %s" % [missing])
	quit(0 if ok else 1)
