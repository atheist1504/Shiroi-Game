extends SceneTree

# (2026-12-25) Mất điện giữa các bước đổi tên khi lưu: dựng lại đúng trạng thái tệp còn sót rồi
# kiểm nút Tiếp tục, tải và lưu tiếp. Tệp save thật do tests/run_tests.ps1 sao lưu và trả lại.
const SLOT := 1

var _passed := 0
var _total := 0
var _save: Node
var _wallet: Node
var _main: String
var _backup: String

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	await process_frame
	_save = root.get_node("SaveManager")
	_wallet = root.get_node("WalletManager")
	_main = _save.get_save_path(SLOT)
	_backup = _main + ".replace_backup"
	var title := scene.get_node("TitleMenu")
	_clear()
	_check(not _save.has_save_file(SLOT), "Không có tệp nào thì không có bản lưu")

	# Hai bản lưu khác nhau: cũ và mới.
	var old_text: String = await _make_save(111)
	var new_text: String = await _make_save(222)
	_check(not FileAccess.file_exists(_backup), "Lưu bình thường không để sót bản dự phòng")

	# Ngắt giữa hai lần đổi tên: tệp chính chưa có, còn bản dự phòng và tệp tạm.
	_clear()
	_write(_backup, old_text)
	_write(_main + ".tmp", new_text)
	_check(_save.has_save_file(SLOT), "Ngắt giữa hai lần đổi tên: vẫn nhận ra có bản lưu")
	title.open()
	_check(not title._continue_button.disabled, "Nút Tiếp tục bấm được")
	title.visible = false
	paused = false
	_check(await _load() and _gold() == 111, "Tải lại đúng bản cũ")
	_check(FileAccess.file_exists(_main) and not FileAccess.file_exists(_backup), "Bản dự phòng được đưa về tệp chính")
	_check(await _store(), "Lưu tiếp được")

	# Cùng tình huống nhưng lưu ngay, không tải.
	_clear()
	_write(_backup, old_text)
	_check(await _store() and _is_clean(), "Chỉ còn bản dự phòng: lưu ngay vẫn được")

	# Ngắt sau lần đổi tên thứ hai: còn cả hai tệp.
	_clear()
	_write(_main, new_text)
	_write(_backup, old_text)
	_check(await _load() and _gold() == 222, "Còn cả hai tệp: tải bản mới")
	_check(_is_clean(), "Bản dự phòng thừa được dọn")
	_write(_backup, old_text)
	_check(await _store() and _is_clean(), "Còn cả hai tệp: lưu không bị chặn")

	# Tệp chính hỏng, bản dự phòng tốt.
	_clear()
	_write(_main, "{ hỏng")
	_write(_backup, old_text)
	_check(await _load() and _gold() == 111, "Tệp chính hỏng: dùng bản dự phòng")

	# Cả hai cùng hỏng: báo lỗi, không sập, vẫn lưu mới được.
	_clear()
	_write(_main, "{ hỏng")
	_write(_backup, "")
	_check(not await _load(), "Cả hai hỏng: tải báo thất bại")
	_check(await _store() and _is_clean(), "Cả hai hỏng: vẫn lưu mới được")

	_clear()
	print("Save recovery checks: %d/%d passed" % [_passed, _total])
	quit(0 if _passed == _total else 1)

func _make_save(gold: int) -> String:
	_wallet.add_gold(gold - _gold())
	if _gold() != gold:
		_wallet.spend_gold(_gold() - gold)
	_check(await _store() and _gold() == gold, "Chuẩn bị bản lưu %d vàng" % gold)
	return FileAccess.get_file_as_string(_main)

func _gold() -> int:
	return int(_wallet.to_dict()["gold"])

# SaveManager bỏ qua hai lần lưu/tải cách nhau dưới 400 ms.
func _store() -> bool:
	await create_timer(0.45).timeout
	return bool(_save.save_game(SLOT))

func _load() -> bool:
	await create_timer(0.45).timeout
	var ok := bool(_save.load_game(SLOT))
	await process_frame
	return ok

func _is_clean() -> bool:
	return FileAccess.file_exists(_main) and not FileAccess.file_exists(_backup) and not FileAccess.file_exists(_main + ".tmp")

func _clear() -> void:
	for path in [_main, _backup, _main + ".tmp"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)

func _write(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()

func _check(ok: bool, description: String) -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS: " + description)
	else:
		printerr("FAIL: " + description)
