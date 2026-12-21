extends SceneTree
## Dựng hết các bản nhạc: mỗi bản phải có tiếng và lặp được.
## Chạy: Godot --headless --path . -s tests/test_music.gd

const Music := preload("res://scripts/music.gd")


func _initialize() -> void:
	var m := Music.new()
	root.add_child(m)
	await process_frame
	var keys := ["0", "1", "2", "3", "0n", "1n", "2n", "3n", "fest"]
	for k in keys:
		m.request(k)
	var frames := 0
	while m.tunes.size() < keys.size() and frames < 6000:
		m._process(0.016)
		frames += 1
	var ok: bool = m.tunes.size() == keys.size()
	for k in m.tunes:
		var wav: AudioStreamWAV = m.tunes[k]
		var peak := 0
		for i in range(0, wav.data.size() - 1, 2):
			peak = maxi(peak, absi(wav.data.decode_s16(i)))
		if wav.data.size() < RATE_MIN or peak < 800 or wav.loop_end <= 0:
			ok = false
			print("Bản nhạc lỗi: ", k, " peak ", peak)
	# gọi cập nhật qua đủ mùa, giờ, thời tiết để chắc không lỗi
	for season in 4:
		for hour in [6.0, 13.0, 21.0]:
			for weather in ["clear", "rain", "snow", "storm", "wind"]:
				for room in ["", "nha"]:
					m.update(0.1, {"season": season, "hour": hour, "weather": weather, "room": room, "festival": season == 0, "water": 0.5})
	print("OK" if ok else "Lỗi nhạc")
	quit(0 if ok else 1)


const RATE_MIN := 2000
