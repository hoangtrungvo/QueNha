extends Node
## Tiếng động tổng hợp bằng code, không cần file âm thanh.

const RATE := 22050

var muted := false
var streams := {}
var players: Array = []
var next := 0
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.seed = 3
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	# mỗi đoạn: [độ dài, tần số đầu, tần số cuối, phần nhiễu, âm lượng]
	streams.hoe = _make([[0.14, 160.0, 60.0, 0.55, 0.7]])
	streams.can = _make([[0.5, 900.0, 500.0, 0.92, 0.22]])
	streams.seed = _make([[0.03, 700.0, 600.0, 0.6, 0.35], [0.04, 0.0, 0.0, 0.0, 0.0], [0.03, 820.0, 700.0, 0.6, 0.3], [0.05, 0.0, 0.0, 0.0, 0.0], [0.03, 760.0, 640.0, 0.6, 0.25]])
	streams.sickle = _make([[0.18, 1800.0, 500.0, 0.85, 0.3]])
	streams.step = _make([[0.05, 120.0, 80.0, 0.8, 0.16]])
	streams.cast = _make([[0.22, 300.0, 900.0, 0.7, 0.2]])
	streams.splash = _make([[0.25, 500.0, 120.0, 0.85, 0.4]])
	streams.bite = _make([[0.08, 880.0, 880.0, 0.0, 0.4], [0.04, 0.0, 0.0, 0.0, 0.0], [0.12, 1175.0, 1175.0, 0.0, 0.4]])
	streams.tick = _make([[0.025, 500.0, 500.0, 0.2, 0.2]])
	streams.catch = _make([[0.09, 523.0, 523.0, 0.0, 0.35], [0.09, 659.0, 659.0, 0.0, 0.35], [0.22, 784.0, 784.0, 0.0, 0.35]])
	streams.coin = _make([[0.06, 988.0, 988.0, 0.0, 0.3], [0.16, 1319.0, 1319.0, 0.0, 0.3]])
	streams.pick = _make([[0.07, 440.0, 660.0, 0.0, 0.3]])
	streams.talk = _make([[0.035, 330.0, 300.0, 0.1, 0.18]])
	streams.thunder = _make([[0.12, 400.0, 90.0, 0.9, 0.7], [1.5, 110.0, 35.0, 0.8, 0.8]])
	streams.step_snow = _make([[0.08, 420.0, 260.0, 0.93, 0.22]])
	streams.step_wood = _make([[0.05, 150.0, 90.0, 0.3, 0.26]])
	streams.bird = _make([[0.05, 2600.0, 3500.0, 0.0, 0.14], [0.03, 0.0, 0.0, 0.0, 0.0], [0.07, 3300.0, 2300.0, 0.0, 0.13], [0.03, 0.0, 0.0, 0.0, 0.0], [0.05, 2900.0, 3600.0, 0.0, 0.12]])
	streams.bird2 = _make([[0.1, 2100.0, 2900.0, 0.0, 0.12], [0.05, 0.0, 0.0, 0.0, 0.0], [0.1, 2900.0, 2100.0, 0.0, 0.12]])
	streams.cricket = _make([[0.012, 4300.0, 4300.0, 0.0, 0.07], [0.022, 0.0, 0.0, 0.0, 0.0], [0.012, 4300.0, 4300.0, 0.0, 0.07], [0.022, 0.0, 0.0, 0.0, 0.0], [0.012, 4300.0, 4300.0, 0.0, 0.07], [0.022, 0.0, 0.0, 0.0, 0.0], [0.012, 4300.0, 4300.0, 0.0, 0.07], [0.022, 0.0, 0.0, 0.0, 0.0], [0.012, 4300.0, 4300.0, 0.0, 0.07]])
	streams.frog = _make([[0.05, 260.0, 430.0, 0.1, 0.2], [0.03, 0.0, 0.0, 0.0, 0.0], [0.05, 280.0, 450.0, 0.1, 0.2]])
	streams.owl = _make([[0.3, 340.0, 300.0, 0.0, 0.22], [0.12, 0.0, 0.0, 0.0, 0.0], [0.55, 300.0, 240.0, 0.0, 0.22]])
	streams.rustle = _make([[0.45, 3200.0, 2500.0, 0.97, 0.1]])
	streams.bell = _make([[1.6, 660.0, 660.0, 0.0, 0.2]])
	streams.no = _make([[0.09, 180.0, 160.0, 0.1, 0.3], [0.05, 0.0, 0.0, 0.0, 0.0], [0.1, 150.0, 130.0, 0.1, 0.3]])


func _make(parts: Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	for p in parts:
		var count := int(p[0] * RATE)
		var phase := 0.0
		var noise := 0.0
		for i in count:
			var k := float(i) / count
			var freq := lerpf(p[1], p[2], k)
			phase += TAU * freq / RATE
			# nhiễu làm mượt theo tần số để nghe ra đất, nước hay gió
			noise = lerpf(noise, rng.randf_range(-1.0, 1.0), clampf(freq * 4.0 / RATE, 0.05, 1.0))
			var v: float = (sin(phase) * (1.0 - p[3]) + noise * p[3]) * p[4]
			v *= minf(1.0, i / 60.0) * pow(1.0 - k, 1.5)
			var s := int(clampf(v, -1.0, 1.0) * 32767)
			data.append(s & 0xff)
			data.append((s >> 8) & 0xff)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	return wav


func play(sound: String, vary := 0.08) -> void:
	if muted:
		return
	var p: AudioStreamPlayer = players[next]
	next = (next + 1) % players.size()
	p.stream = streams[sound]
	p.pitch_scale = 1.0 + randf_range(-vary, vary)
	p.play()
