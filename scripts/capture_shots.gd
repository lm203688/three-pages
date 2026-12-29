extends SceneTree
## Deterministic screenshot and pointer-hit driver for Compile Errors: Three Pages.
## Run: TPG_SHOT_DIR=shots godot --path . --resolution 360x640 --script scripts/capture_shots.gd

const E = preload("res://scripts/engine.gd")

var main: Control
var out_dir := ""
var tag := ""
var pointer_ok := false


func _initialize() -> void:
	out_dir = OS.get_environment("TPG_SHOT_DIR")
	if out_dir == "":
		out_dir = "res://shots"
	tag = OS.get_environment("TPG_SHOT_TAG")
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _frames(n: int = 2) -> void:
	for i in range(n):
		await process_frame


func _shot(name: String) -> void:
	await _frames(3)
	await RenderingServer.frame_post_draw
	var img: Image = get_root().get_texture().get_image()
	var path := out_dir.path_join(name)
	var err := img.save_png(path)
	print("SHOT ", tag, " ", name, " ", img.get_width(), "x", img.get_height(), " err=", err)


func _reset_progress(sound_on: bool = false) -> void:
	main.progress = {"solved": {}, "ratings": {}, "daily": {}, "seen": {},
		"settings": {"sound": sound_on}, "current": 0}
	main._normalize_progress()


func _sol(lv: Dictionary) -> Array:
	var s := str(lv.get("solution", "AAA"))
	return [E.char_index(s.substr(0, 1)), E.char_index(s.substr(1, 1)), E.char_index(s.substr(2, 1))]


func _run() -> void:
	var scene: PackedScene = load("res://scenes/Main.tscn")
	main = scene.instantiate()
	get_root().add_child(main)
	await _frames(3)
	main.today_override = "2026-12-29"
	_reset_progress(false)
	main._go_title()
	main.clock_t = 0.85
	await _frames(2)
	await _shot("01_title.png")

	# Fresh intercept 01
	main._start_level(0, true)
	await _frames(3)
	await _shot("02_intercept_01_fresh.png")

	# Pointer checks on dials and wheel hit zones.
	main._start_level(0, true)
	await _frames(3)
	var before := int(main.starts[0])
	main._pointer_down((main.buttons["rot_up:0"] as Rect2).get_center())
	var ok_up := int(main.starts[0]) == posmod(before + 1, 26)
	main._pointer_down((main.buttons["rot_down:0"] as Rect2).get_center())
	var ok_down := int(main.starts[0]) == before
	var wheel_ok := false
	if main.wheel_hits.size() > 0:
		var wh: Dictionary = main.wheel_hits[0]
		var wr: Rect2 = wh["rect"]
		main._pointer_down(Vector2(wr.get_center().x, wr.position.y + 6.0))
		wheel_ok = int(main.starts[0]) == posmod(before + 1, 26)
		main._on_button("reset_dials")
	print("POINTER ", tag, " up=", ok_up, " down=", ok_down, " wheel=", wheel_ok)

	# Page I decoded: rotor I aligned, rotors II and III still noise
	var lv0: Dictionary = main.levels[0]
	var s0: Array = _sol(lv0)
	main.starts = [s0[0], 0, 0]
	await _frames(3)
	await _shot("03_intercept_01_page1.png")

	# Solve intercept 01 through the real rotor + button
	main._start_level(0, true)
	await _frames(3)
	main.starts = [s0[0], s0[1], posmod(int(s0[2]) + 25, 26)]
	await _frames(3)
	main._pointer_down((main.buttons["rot_up:2"] as Rect2).get_center())
	await _frames(3)
	var solved_ptr: bool = bool(main.solved) and str(main.stored_rating) == "CLEAN READ"
	print("POINTER ", tag, " solve=", solved_ptr, " rating=", main.stored_rating)
	pointer_ok = ok_up and ok_down and wheel_ok and solved_ptr
	await _shot("04_intercept_01_solved.png")

	# Intercept 02 with one bombe hint used
	main._start_level(1, true)
	await _frames(3)
	main._on_button("bombe")
	await _frames(3)
	await _shot("05_intercept_02_bombe.png")

	# Chapter 2, intercept 12: Page II readable, Page III still noise
	main._start_level(11, true)
	await _frames(2)
	var lv11: Dictionary = main.level
	var s11: Array = _sol(lv11)
	main.starts = [s11[0], s11[1], 0]
	await _frames(3)
	await _shot("06_intercept_12_ch2.png")

	# Chapter 4, intercept 35: Page I readable
	main._start_level(34, true)
	await _frames(2)
	var s34: Array = _sol(main.level)
	main.starts = [s34[0], 0, 0]
	await _frames(3)
	await _shot("07_intercept_35_ch4.png")

	# Final intercept 60 fresh
	main._start_level(59, true)
	await _frames(3)
	await _shot("08_intercept_60_final.png")

	# Ledger with believable progress in chapter 2
	_reset_progress(false)
	for i in [0, 2, 3, 4, 6, 8, 10, 11, 13]:
		main.progress["solved"][str(i)] = true
		main.progress["ratings"][str(i)] = "CLEAN READ" if i % 3 != 0 else "ASSISTED READ"
	main._go_ledger(1)
	await _frames(3)
	await _shot("09_ledger_ch2.png")

	# Manual
	main._go_manual("title")
	await _frames(3)
	await _shot("10_manual.png")

	# Museum list with seven rotors collected
	_reset_progress(false)
	for rid in ["I", "II", "III", "IV", "V", "VI", "VII"]:
		main.progress["seen"][rid] = true
	main._go_museum(0)
	await _frames(3)
	await _shot("11_rotor_museum.png")

	# Rotor detail for rotor I
	main._on_button("rotor:0")
	await _frames(3)
	await _shot("12_rotor_detail.png")

	# Daily telegram for 29 Dec 2026 with rotor I aligned
	main._go_title()
	main._start_daily()
	await _frames(2)
	var sd: Array = _sol(main.level)
	main.starts = [sd[0], 0, 0]
	await _frames(3)
	await _shot("13_daily_telegram.png")

	# Settings (sound shows the default ON state)
	main.progress["settings"]["sound"] = true
	main._go_settings()
	await _frames(3)
	await _shot("14_settings.png")

	# Clean demo save
	main.progress = {"solved": {}, "ratings": {}, "daily": {}, "seen": {},
		"settings": {"sound": true}, "current": 0}
	main._write_save()
	await _frames(1)
	print("CAPTURE DONE ", tag, " pointer_ok=", pointer_ok)
	quit(0 if pointer_ok else 2)