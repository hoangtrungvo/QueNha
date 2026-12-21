extends RefCounted
## Động tác dùng dụng cụ: dụng cụ xoay quanh bàn tay, người ngả theo, có hiệu ứng lúc chạm đất.

const Art := preload("res://scripts/art.gd")
const Fx := preload("res://scripts/fx.gd")


## Màu dụng cụ theo cấp: thường, đồng, sắt xanh.
static func tint(level: int) -> Color:
	return [Color.WHITE, Color(1.3, 0.92, 0.7), Color(0.78, 1.0, 1.4)][clampi(level, 0, 2)]


## Vị trí bàn tay so với chân nhân vật.
static func hand(facing: String, left: bool) -> Vector2:
	if facing == "side":
		return Vector2(-5 if left else 5, -9)
	return Vector2(5, -9) if facing == "down" else Vector2(-5, -11)


## impact gọi đúng lúc dụng cụ chạm, done gọi khi hạ tay.
static func play(tool: String, player: Sprite2D, facing: String, target: Vector2, sfx: Node, impact: Callable, done: Callable, level := 0) -> void:
	var left := facing == "side" and player.flip_h
	var side := -1.0 if left else 1.0
	var pivot := Node2D.new()
	# player vẽ ở tỉ lệ 0.5 nên toạ độ con tính theo pixel ảnh
	pivot.position = hand(facing, left) * 2.0
	pivot.scale = Vector2(side, 1)
	pivot.show_behind_parent = facing == "up"
	player.add_child(pivot)
	var item := Sprite2D.new()
	item.texture = Art.get_tex("item_seed" if tool == "seed" else "hold_" + tool)
	item.centered = false
	item.modulate = tint(level)
	pivot.add_child(item)
	var size: Vector2 = item.texture.get_size()
	var world := player.get_parent()
	var lean := 0.09 * side if facing == "side" else 0.0
	var t := player.create_tween()

	match tool:
		"hoe", "sickle":
			# cán nằm ở góc dưới trái của ảnh
			item.offset = Vector2(-3, -size.y + 3)
			var sweep := tool == "sickle"
			var from := -1.6 if facing != "up" else 0.6
			var to := 1.7 if facing != "up" else -1.1
			t.tween_property(pivot, "rotation", from * side, 0.14)
			t.parallel().tween_property(player, "rotation", -lean, 0.14)
			t.tween_property(pivot, "rotation", to * side, 0.16 if sweep else 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			t.parallel().tween_property(player, "rotation", lean, 0.09)
			t.tween_callback(func() -> void:
				sfx.play(tool)
				if sweep:
					Fx.burst(world, target, Color("7ed348"), 18, 55, 90, Vector2(side, -0.6), 70)
					Fx.burst(world, target, Color("f0a030"), 6, 40, 110)
				else:
					Fx.burst(world, target + Vector2(0, 3), Color("8a5a34"), 16, 45, 160, Vector2(0, -1), 75)
					Fx.burst(world, target + Vector2(0, 3), Color("c49060"), 8, 30, 120)
				impact.call())
			t.tween_interval(0.14)
		"can":
			item.offset = Vector2(-4, -size.y * 0.55)
			t.tween_property(pivot, "rotation", 0.6 * side, 0.15)
			t.parallel().tween_property(player, "rotation", lean, 0.15)
			t.tween_callback(func() -> void:
				sfx.play("can")
				var spout := player.position + hand(facing, left) + Vector2(size.x * 0.4 * side, 1)
				Fx.burst(world, spout, Color("7ec8f0"), 26, 40, 220, (target - spout).normalized(), 18, 0.4))
			t.tween_interval(0.35)
			t.tween_callback(func() -> void:
				Fx.burst(world, target, Color("bfe6ff"), 8, 22, 80)
				impact.call())
			t.tween_interval(0.1)
		"seed":
			item.offset = -size / 2.0
			t.tween_property(pivot, "rotation", -0.5 * side, 0.1)
			t.tween_property(pivot, "rotation", 0.7 * side, 0.1)
			t.tween_callback(func() -> void:
				sfx.play("seed")
				var from_hand := player.position + hand(facing, left)
				Fx.burst(world, from_hand, Color("e8d39a"), 10, 45, 180, (target - from_hand).normalized(), 25, 0.35))
			t.tween_interval(0.25)
			t.tween_callback(impact)
			t.tween_interval(0.08)

	t.tween_property(player, "rotation", 0.0, 0.08)
	t.tween_callback(func() -> void:
		pivot.queue_free()
		done.call())
