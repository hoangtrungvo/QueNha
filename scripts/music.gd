extends Node
## Nhạc nền và âm thanh môi trường, tổng hợp bằng code: mỗi mùa một giai điệu (ngày, đêm), nhạc lễ hội,
## tiếng gió, mưa, suối chảy, và chim, dế, cú, chuông tuỳ mùa. Nhạc được dựng dần qua nhiều khung hình.

const RATE := 12000
## Mỗi khung hình dành tối đa bấy nhiêu micro giây để dựng nhạc.
const BUDGET_US := 5000

## Nốt theo nửa cung so với La 220Hz; null là nghỉ. Mỗi bản 32 phách.
const TUNES := {
	"0": {"beat": 0.36, "roots": [0, -3, -5, 0], "bell": false, "notes": [12, 14, 16, 14, 12, 9, 7, null, 9, 12, 14, 12, 9, 7, 4, null,
		7, 9, 12, 14, 16, 14, 12, null, 9, 7, 4, 7, 9, null, null, null]},
	"1": {"beat": 0.3, "roots": [0, 7, 5, 0], "bell": false, "notes": [7, null, 12, 11, 9, null, 7, 9, 12, null, 14, 12, 11, 9, 7, null,
		4, 7, 9, 11, 12, null, 14, 16, 14, 12, 11, 9, 7, null, null, null]},
	"2": {"beat": 0.5, "roots": [0, -4, -2, -7], "bell": false, "notes": [12, null, 10, 7, null, 5, 7, null, 3, null, 5, 7, 10, null, 7, null,
		12, 15, 12, 10, 7, null, 5, null, 3, 5, 3, 0, null, null, null, null]},
	"3": {"beat": 0.6, "roots": [0, -5, -7, -5], "bell": true, "notes": [19, null, null, null, 16, null, null, null, 14, null, null, null, 12, null, 16, null,
		19, null, null, null, 21, null, 19, null, 16, null, 12, null, null, null, null, null]},
	"fest": {"beat": 0.26, "roots": [0, 5, 7, 0], "bell": false, "notes": [12, 12, 16, 12, 19, 16, 12, null, 14, 14, 17, 14, 21, 17, 14, null,
		12, 16, 19, 24, 19, 16, 12, null, 14, 17, 14, 12, 9, 12, null, null]},
}

var enabled := true
var sfx: Node
var player := AudioStreamPlayer.new()
var wind := AudioStreamPlayer.new()
var water := AudioStreamPlayer.new()
var rain := AudioStreamPlayer.new()
var tunes := {}
var jobs: Array = []
var playing := ""
var rng := RandomNumberGenerator.new()
var timers := {"bird": 2.0, "cricket": 1.0, "owl": 8.0, "rustle": 4.0, "frog": 3.0}
var last_hour := -1


func _ready() -> void:
	rng.randomize()
	for p in [player, wind, water, rain]:
		add_child(p)
		p.volume_db = -60.0
	wind.stream = _bed(0.05, 0.5, [[0.25, 0.5], [0.5, 0.25]])
	water.stream = _bed(0.3, 0.22, [[3.0, 0.3], [5.0, 0.2]])
	rain.stream = _bed(0.5, 0.3, [])
	for p in [wind, water, rain]:
		p.play()


## Một đoạn tiếng ồn lặp được: coef càng nhỏ càng trầm (gió), mods là [tần số lặp/4 giây, độ sâu].
func _bed(coef: float, volume: float, mods: Array) -> AudioStreamWAV:
	var seconds := 4
	var count := RATE * seconds
	var data := PackedByteArray()
	data.resize(count * 2)
	var last := 0.0
	for i in count:
		last = lerpf(last, rng.randf_range(-1.0, 1.0), coef)
		var level := 1.0
		for m in mods:
			level *= 1.0 - m[1] + m[1] * (0.5 + 0.5 * sin(TAU * m[0] * i / count * seconds))
		data.encode_s16(i * 2, int(clampf(last * volume * level * 3.0, -1.0, 1.0) * 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = count
	return wav


## Dựng một bản nhạc (nếu chưa có hoặc chưa xếp hàng).
func request(key: String) -> void:
	if tunes.has(key) or jobs.any(func(j: Dictionary) -> bool: return j.key == key):
		return
	var base: Dictionary = TUNES[key.substr(0, 1) if key != "fest" and not key.begins_with("fest") else "fest"]
	var night := key.ends_with("n")
	var notes: Array = []
	for i in base.notes.size():
		var n: Variant = base.notes[i]
		# ban đêm: xuống một quãng tám và thưa nốt
		notes.append(null if n == null or (night and i % 2 == 1) else (n - 12 if night else n))
	var beat: float = base.beat * (1.45 if night else 1.0)
	var step := int(beat * RATE)
	var mix := PackedFloat32Array()
	mix.resize(step * notes.size())
	jobs.append({"key": key, "notes": notes, "beat": beat, "step": step, "roots": base.roots, "bell": base.bell, "gain": 0.75 if night else 1.0,
		"mix": mix, "at": 0, "stage": 0, "data": PackedByteArray(), "wrote": 0})


func _process(delta: float) -> void:
	var start := Time.get_ticks_usec()
	while not jobs.is_empty() and Time.get_ticks_usec() - start < BUDGET_US:
		_advance(jobs[0])
		if jobs[0].stage == 2:
			tunes[jobs[0].key] = _finish(jobs[0])
			jobs.pop_front()


func _advance(job: Dictionary) -> void:
	var step: int = job.step
	if job.stage == 0:
		var n: int = job.at
		if job.notes[n] != null:
			_pluck(job.mix, n * step, 220.0 * pow(2.0, job.notes[n] / 12.0), step * (6 if job.bell else 3), 0.22 * job.gain, 0.5 if job.bell else 0.25)
		if n % 8 == 0:
			_pluck(job.mix, n * step, 110.0 * pow(2.0, job.roots[(n / 8) % 4] / 12.0), step * 7, 0.2 * job.gain, 0.2)
		job.at += 1
		if job.at >= job.notes.size():
			job.stage = 1
			job.data.resize(job.mix.size() * 2)
	else:
		# đổi sang 16 bit từng đoạn nhỏ
		var end: int = mini(job.wrote + 6000, job.mix.size())
		for i in range(job.wrote, end):
			job.data.encode_s16(i * 2, int(clampf(job.mix[i], -1.0, 1.0) * 32767))
		job.wrote = end
		if end >= job.mix.size():
			job.stage = 2


func _finish(job: Dictionary) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = job.data
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = job.data.size() / 2
	return wav


func _pluck(mix: PackedFloat32Array, at: int, freq: float, length: int, volume: float, overtone: float) -> void:
	var size := mix.size()
	for i in length:
		var k := float(i) / length
		var w := TAU * freq * i / RATE
		# nốt cuối vắt sang đầu vòng để lặp không bị hẫng
		mix[(at + i) % size] += (sin(w) + overtone * sin(w * 2.0) + overtone * 0.4 * sin(w * 3.0)) * volume * minf(1.0, i / 100.0) * pow(1.0 - k, 2.5)


func _fade(p: AudioStreamPlayer, db: float, delta: float) -> void:
	p.volume_db = move_toward(p.volume_db, db, 60.0 * delta)


func _chance(name: String, delta: float, low: float, high: float) -> bool:
	timers[name] -= delta
	if timers[name] > 0.0:
		return false
	timers[name] = rng.randf_range(low, high)
	return true


## ctx: season (0-3), hour, weather, room, festival, water (0-1, gần nước cỡ nào).
func update(delta: float, ctx: Dictionary) -> void:
	var outdoors: bool = ctx.room == ""
	var night: bool = ctx.hour >= 19.0 or ctx.hour < 5.5
	var wet: bool = ctx.weather in ["rain", "storm"]
	var key := "%d%s" % [ctx.season, "n" if night else ""]
	if ctx.festival and outdoors:
		key = "fest"
	if not enabled:
		key = ""
	if key != "":
		request(key)
	if key != playing:
		if key == "" or tunes.has(key):
			playing = key
			player.stop()
			if key != "":
				player.stream = tunes[key]
				player.play()
	# trong nhà nhạc nhỏ lại, ra ngoài thì rõ
	var music_db := -13.0 if outdoors else -21.0
	_fade(player, music_db if playing != "" else -60.0, delta)

	var quiet: bool = sfx == null or sfx.muted
	var windy: bool = ctx.weather in ["wind", "storm", "snow"] or ctx.season == 3
	_fade(wind, -60.0 if quiet or not outdoors else (-14.0 if ctx.weather in ["wind", "storm"] else (-24.0 if windy else -60.0)), delta)
	_fade(rain, -60.0 if quiet or not wet else (-14.0 if outdoors else -26.0), delta)
	_fade(water, -60.0 if quiet or not outdoors else lerpf(-60.0, -20.0, ctx.water), delta)
	if quiet or sfx == null:
		return

	# chuông nhà nguyện: sáng, trưa, chiều; lễ hội mở thì rung hai hồi
	var hour_now := int(ctx.hour)
	if hour_now != last_hour:
		last_hour = hour_now
		if outdoors and hour_now in [7, 12, 18]:
			sfx.play("bell", 0.0)
		elif outdoors and ctx.festival and ctx.hour < 11.0:
			sfx.play("bell", 0.0)
	if not outdoors or wet:
		return
	if not night and ctx.season in [0, 1] and _chance("bird", delta, 2.0 if ctx.season == 0 else 4.0, 7.0):
		sfx.play(["bird", "bird2"][rng.randi() % 2], 0.25)
	if night and ctx.season in [1, 2] and _chance("cricket", delta, 1.2, 3.5):
		sfx.play("cricket", 0.1)
	if night and ctx.season == 1 and ctx.water > 0.3 and _chance("frog", delta, 2.5, 6.0):
		sfx.play("frog", 0.2)
	if night and ctx.season in [2, 3] and _chance("owl", delta, 10.0, 22.0):
		sfx.play("owl", 0.05)
	if not night and ctx.season == 2 and _chance("rustle", delta, 3.0, 8.0):
		sfx.play("rustle", 0.3)
