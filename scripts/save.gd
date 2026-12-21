extends RefCounted
## Ghi và đọc tiến độ dạng JSON.

const PATH := "user://save.json"


## Ghi ra file tạm rồi mới đổi tên, để tắt ngang không làm hỏng bản cũ.
static func write(path: String, data: Dictionary) -> bool:
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data))
	f.close()
	return DirAccess.rename_absolute(path + ".tmp", path) == OK


## Trả về {} nếu chưa có hoặc file hỏng.
static func read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return {}
	return json.data


## Cất bản cũ sang một bên (đuôi .bak) trước khi chơi mới.
static func backup(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(path, path + ".bak")
