extends RefCounted
## Hạt hiệu ứng vuông kiểu pixel: bụi đất, giọt nước, lá, gợn sóng.


static func burst(parent: Node, pos: Vector2, color: Color, amount: int, speed: float, gravity: float,
		direction := Vector2(0, -1), spread := 180.0, life := 0.45) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.z_index = 8
	p.one_shot = true
	p.explosiveness = 0.85
	p.amount = amount
	p.lifetime = life
	p.direction = direction
	p.spread = spread
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.gravity = Vector2(0, gravity)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	p.color = color
	parent.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


## Vòng sóng lan trên mặt nước.
static func ripple(parent: Node, pos: Vector2, radius := 9.0) -> void:
	var line := Line2D.new()
	line.width = 1.0
	line.default_color = Color(0.85, 0.96, 1.0, 0.9)
	line.closed = true
	for i in 14:
		line.add_point(Vector2.from_angle(TAU * i / 14.0) * Vector2(radius, radius * 0.5))
	line.position = pos
	line.scale = Vector2.ONE * 0.3
	parent.add_child(line)
	var t := line.create_tween().set_parallel()
	t.tween_property(line, "scale", Vector2.ONE, 0.7)
	t.tween_property(line, "modulate:a", 0.0, 0.7)
	t.chain().tween_callback(line.queue_free)
