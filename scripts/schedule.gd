extends RefCounted
## Một ngày của dân làng: [từ giờ nào, đứng ở ô nào]. Khuya thì về nhà ngủ (biến mất).

## Giờ đi ngủ. Lính Cang, Lãng và Bác Tửu thức khuya.
const BED := 22.0
const NIGHT_OWLS := ["cang", "lang", "tuu"]

const DAYS := {
	"ba": [[6.0, Vector2(27.5, 16.5)], [12.0, Vector2(23.0, 17.2)], [15.0, Vector2(27.5, 16.5)], [18.0, Vector2(27.0, 21.5)]],
	"thoren": [[6.0, Vector2(37.2, 12.0)], [12.0, Vector2(65.5, 22.0)], [14.0, Vector2(37.2, 12.0)], [19.0, Vector2(74.0, 19.3)]],
	"banhmi": [[6.0, Vector2(41.2, 26.0)], [10.0, Vector2(69.5, 20.5)], [16.0, Vector2(41.2, 26.0)]],
	"laochai": [[6.0, Vector2(45.0, 27.2)], [11.0, Vector2(36.2, 33.0)], [19.0, Vector2(76.0, 20.6)]],
	"na": [[6.0, Vector2(33.5, 21.5)], [11.0, Vector2(61.0, 24.5)], [16.0, Vector2(33.5, 21.5)]],
	"truonglang": [[6.0, Vector2(34.5, 17.2)], [11.0, Vector2(64.5, 21.0)], [17.0, Vector2(34.5, 17.2)]],
	"tuu": [[6.0, Vector2(76.5, 19.5)]],
	"vai": [[6.0, Vector2(61.5, 20.5)], [19.0, Vector2(78.5, 19.3)]],
	"lang": [[6.0, Vector2(66.5, 23.5)], [18.0, Vector2(73.0, 20.5)]],
	"tinh": [[6.0, Vector2(82.5, 12.5)], [16.0, Vector2(91.0, 10.8)]],
	"moc": [[6.0, Vector2(90.5, 13.5)], [12.0, Vector2(59.5, 23.5)], [15.0, Vector2(90.5, 13.5)]],
	"cang": [[6.0, Vector2(45.0, 19.0)], [20.0, Vector2(30.0, 19.0)]],
	"phong": [[6.0, Vector2(78.0, 37.0)], [19.0, Vector2(73.5, 19.5)]],
	"thi": [[6.0, Vector2(66.5, 32.5)], [17.0, Vector2(67.5, 21.5)]],
	"ngai": [[6.0, Vector2(12.0, 30.0)], [20.0, Vector2(9.5, 29.5)]],
	"bin": [[6.0, Vector2(30.0, 47.0)], [13.0, Vector2(29.0, 51.0)], [18.0, Vector2(38.5, 33.5)]],
}


static func asleep(id: String, hour: float) -> bool:
	return DAYS.has(id) and not NIGHT_OWLS.has(id) and hour >= BED


## Ô mà người này nên đứng vào giờ đó.
static func station(id: String, hour: float) -> Vector2:
	var plan: Array = DAYS[id]
	var at: Vector2 = plan[0][1]
	for step in plan:
		if hour >= step[0]:
			at = step[1]
	return at
