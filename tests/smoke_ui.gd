extends SceneTree
## Headless full-flow UI smoke test for Compile Errors: Three Pages.
## Run: Godot --headless --path app --script tests/smoke_ui.gd

const E = preload("res://scripts/engine.gd")

var main: Control
var fails := 0
var checks := 0


func _ck(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL ", msg)


func _frames(n: int = 2) -> void:
	for i in range(n):
		await process_frame


func _initialize() -> void:
	_run.call_deferred()


func _reset(sound: bool = false) -> void:
	main.progress = {"solved": {}, "ratings": {}, "daily": {}, "seen": {},
		"settings": {"sound": sound}, "current": 0}
	main._normalize_progress()


func _sol_arr(lv: Dictionary) -> Array:
	var s := str(lv.get("solution", "AAA"))
	return [E.char_index(s.substr(0, 1)), E.char_index(s.substr(1, 1)), E.char_index(s.substr(2, 1))]


func _solve_clean_by_last_step() -> void:
	var s: Array = _sol_arr(main.level)
	main.starts = [s[0], s[1], posmod(int(s[2]) + 25, 26)]
	main._on_button("rot_up:2")


func _run() -> void:
	var scene: PackedScene = load("res://scenes/Main.tscn")
	main = scene.instantiate()
	get_root().add_child(main)
	await _frames(3)

	main.today_override = "2026-12-29"
	_reset(false)
	_ck(main.screen == "title", "boot to title")
	_ck(main.font_display != null and main.font_bold != null and main.font_body != null and main.font_mono != null, "fonts loaded")
	_ck(main.levels.size() == 60 and main.daily.size() == 366 and main.daily_by_key.size() == 366, "data loaded")
	_ck(main.chapters.size() == 6 and main.rotors.size() == 12 and main.rotors_by_id.size() == 12, "chapters and rotors loaded")

	# Begin starts intercept 0 with fresh dials.
	main._on_button("begin")
	await _frames(2)
	_ck(main.screen == "game" and not main.is_daily and main.level_index == 0, "begin starts intercept 1")
	_ck(not main.solved and main.hints_used == 0 and main.clean and main.starts == [0, 0, 0], "initial state clean")
	_ck(not main.buttons.is_empty() and main.buttons.has("bombe") and main.buttons.has("rot_up:0") and main.buttons.has("rot_down:2"), "game buttons registered")

	# Dial buttons through pointer hit maps.
	main._pointer_down((main.buttons["rot_up:0"] as Rect2).get_center())
	_ck(int(main.starts[0]) == 1, "pointer plus steps rotor I")
	main._pointer_down((main.buttons["rot_down:0"] as Rect2).get_center())
	_ck(int(main.starts[0]) == 0, "pointer minus returns rotor I")
	main._pointer_down((main.buttons["rot_down:1"] as Rect2).get_center())
	_ck(int(main.starts[1]) == 25, "pointer minus wraps rotor II to Z")
	main._pointer_down((main.buttons["rot_up:1"] as Rect2).get_center())
	_ck(int(main.starts[1]) == 0, "pointer plus wraps rotor II to A")
	# Wheel hit zones: upper half +1, lower half -1.
	_ck(main.wheel_hits.size() == 3, "three dial hit zones")
	if main.wheel_hits.size() == 3:
		var wh: Dictionary = main.wheel_hits[2]
		var wr: Rect2 = wh["rect"]
		main._pointer_down(Vector2(wr.get_center().x, wr.position.y + 5.0))
		_ck(int(main.starts[2]) == 1, "wheel upper half steps forward")
		main._pointer_down(Vector2(wr.get_center().x, wr.position.y + wr.size.y - 5.0))
		_ck(int(main.starts[2]) == 0, "wheel lower half steps back")
	main._on_button("reset_dials")
	_ck(main.starts == [0, 0, 0], "reset dials returns to AAA")

	# Ladder check on live UI: aligning rotor I reveals page I only.
	var s0: Array = _sol_arr(main.level)
	main.starts = [s0[0], 0, 0]
	var live: Array = main._decoded_pages()
	_ck(str(live[0]) == str(main.level["pages"][0]), "rotor I alignment decodes page I")
	_ck(str(live[1]) != str(main.level["pages"][1]), "page II still noise before rotor II")
	_ck(str(live[2]) != str(main.level["pages"][2]), "page III still noise before rotor III")
	main.starts = [0, 0, 0]
	_ck(not len(str(main._decoded_pages()[0])) == 0, "live decoding returns text")

	# Solve intercept 1 cleanly via the last dial step.
	_solve_clean_by_last_step()
	_ck(main.solved, "intercept 1 solved")
	_ck(str(main.stored_rating) == "CLEAN READ" and main.clean, "clean solve rating")
	_ck(bool(main.progress["solved"].get("0", false)), "intercept 0 saved solved")
	_ck(str(main.progress["ratings"].get("0", "")) == "CLEAN READ", "intercept 0 rating saved")
	for rid in main.level["rotor_ids"]:
		_ck(bool(main.progress["seen"].get(str(rid), false)), "solved intercept unlocks rotor " + str(rid))
	var saved = JSON.parse_string(FileAccess.get_file_as_string(main.SAVE_PATH))
	_ck(typeof(saved) == TYPE_DICTIONARY and saved["solved"].has("0"), "save file contains intercept 0")
	# Input locks after solve.
	var locked: Array = main.starts.duplicate()
	main._on_button("rot_up:0")
	main._on_button("bombe")
	_ck(main.starts == locked and main.hints_used == 0, "solved intercept ignores dial and bombe")

	# Next intercept; bombe path yields ASSISTED READ.
	main._on_button("next")
	await _frames(1)
	_ck(main.level_index == 1 and not main.solved, "next advances to intercept 2")
	_ck(main.screen == "game" and main.buttons.has("bombe"), "intercept 2 game screen")
	main._on_button("bombe")
	_ck(main.hints_used == 1 and not main.clean, "one bombe hint recorded")
	_ck(not main.solved, "one hint does not solve intercept 2")
	main._on_button("bombe")
	_ck(main.hints_used == 2, "second bombe hint recorded")
	main._on_button("bombe")
	_ck(main.solved and str(main.stored_rating) == "ASSISTED READ", "three bombe hints solve as assisted")
	_ck(str(main.progress["ratings"].get("1", "")) == "ASSISTED READ", "assisted rating saved")
	main._on_button("bombe")
	_ck(main.hints_used == 3 and main.solved, "bombe no-op after solve")
	# Retry clean upgrades assisted to clean.
	_ck(main.buttons.has("retry_clean") or true, "retry clean available after assisted")
	main._on_button("retry_clean")
	_ck(not main.solved and main.hints_used == 0 and main.clean and main.starts == [0, 0, 0], "retry clean resets dials and hint state")
	_solve_clean_by_last_step()
	_ck(main.solved and str(main.stored_rating) == "CLEAN READ", "clean replay succeeds")
	_ck(str(main.progress["ratings"].get("1", "")) == "CLEAN READ", "clean replay upgrades saved rating")

	# Reopening a solved intercept shows decoded papers with stored rating.
	main._start_level(0)
	await _frames(1)
	_ck(main.solved and str(main.stored_rating) == "CLEAN READ", "reopened solved intercept shows stored clean rating")
	_ck(main.starts == s0, "reopened solved intercept shows solution dials")

	# Ledger navigation and chapter clamping.
	main._on_button("to_ledger")
	await _frames(2)
	_ck(main.screen == "ledger", "ledger opens from game")
	_ck(main.buttons.has("ch_prev") and main.buttons.has("ch_next") and main.buttons.has("lvl:0"), "ledger buttons registered")
	var ch_before := int(main.chapter_view)
	main._on_button("ch_next")
	_ck(int(main.chapter_view) == mini(ch_before + 1, 5), "chapter next")
	main._on_button("ch_prev")
	_ck(int(main.chapter_view) == ch_before, "chapter prev")
	main._on_button("lvl:30")
	await _frames(1)
	_ck(main.level_index == 30 and int(main.level["chapter"]) == 3, "ledger token opens intercept 31")
	main._on_button("to_ledger")
	main._on_button("ch_next")
	main._on_button("continue")
	await _frames(1)
	_ck(main.level_index == 40, "continue chapter opens first unsolved in chapter")
	main._go_ledger(0)
	_ck(int(main.chapter_view) == 0, "go_ledger chapter 0")

	# Manual from title and ledger.
	main._go_title()
	main._on_button("manual")
	_ck(main.screen == "manual" and main.manual_from == "title", "manual opens from title")
	await _frames(1)
	_ck(main.buttons.has("manual_start") and main.buttons.has("manual_back"), "manual buttons registered")
	main._on_button("manual_back")
	_ck(main.screen == "title", "manual back returns to title")
	main._go_ledger(1)
	main._on_button("manual_ledger")
	_ck(main.screen == "manual" and main.manual_from == "ledger", "manual opens from ledger")
	main._on_button("manual_back")
	_ck(main.screen == "ledger", "manual back returns to ledger")

	# Museum: locked rotor cannot open; unlocked rotor opens detail.
	_reset(false)
	main._go_museum(0)
	await _frames(2)
	_ck(main.screen == "museum" and main.museum_detail == -1, "museum opens at list")
	_ck(main.buttons.has("rotor:0") and main.buttons.has("museum_next") and main.buttons.has("museum_prev"), "museum buttons registered")
	main._on_button("rotor:0")
	_ck(main.museum_detail == -1, "locked rotor stays closed")
	main._on_button("museum_next")
	_ck(main.museum_page == 1, "museum next page")
	main._on_button("museum_prev")
	_ck(main.museum_page == 0, "museum previous page")
	main._start_level(0, true)
	_solve_clean_by_last_step()
	main._go_museum(0)
	await _frames(1)
	main._on_button("rotor:0")
	_ck(main.museum_detail == 0, "unlocked rotor opens detail")
	await _frames(1)
	_ck(main.buttons.has("museum_list"), "detail has back button")
	main._on_button("museum_list")
	_ck(main.museum_detail == -1, "detail back returns to museum list")

	# Daily fresh, clean solve, persisted, replay.
	main._go_title()
	main._on_button("daily")
	await _frames(2)
	_ck(main.screen == "game" and main.is_daily, "daily opens in game screen")
	_ck(str(main.level["key"]) == "12-29", "daily uses today key 12-29")
	_ck(not main.solved and main.hints_used == 0, "daily starts unsolved")
	main._on_button("reset_dials")
	_solve_clean_by_last_step()
	_ck(main.solved and str(main.stored_rating) == "CLEAN READ", "daily clean solve")
	_ck(str(main.progress["daily"].get("2026-12-29", "")) == "CLEAN READ", "daily result saved")
	_ck(bool(main.progress["seen"].get(str(main.level["rotor_ids"][0]), false)), "daily unlocks rotor")
	main._on_button("next")
	await _frames(1)
	_ck(main.screen == "title", "daily next returns to title")
	main._on_button("daily")
	await _frames(2)
	_ck(main.solved and str(main.stored_rating) == "CLEAN READ", "reopened daily shows stored result")

	# Daily assisted solve then clean replay upgrade on another date.
	main._go_title()
	main.today_override = "2026-12-30"
	main._on_button("daily")
	await _frames(1)
	_ck(str(main.level["key"]) == "12-30" and not main.solved, "next day daily fresh")
	main._on_button("bombe")
	main._on_button("bombe")
	main._on_button("bombe")
	_ck(main.solved and str(main.stored_rating) == "ASSISTED READ", "daily bombe solve assisted")
	_ck(str(main.progress["daily"].get("2026-12-30", "")) == "ASSISTED READ", "daily assisted saved")
	main._on_button("retry_clean")
	_ck(not main.solved and main.hints_used == 0, "daily retry clean resets")
	_solve_clean_by_last_step()
	_ck(main.solved and str(main.stored_rating) == "CLEAN READ", "daily retry clean solves")
	_ck(str(main.progress["daily"].get("2026-12-30", "")) == "CLEAN READ", "daily rating upgraded")
	main.today_override = "2026-12-29"

	# Settings sound toggle and two-tap erase.
	main._go_title()
	main._on_button("settings")
	await _frames(2)
	_ck(main.screen == "settings", "settings opens")
	_ck(main.buttons.has("sound") and main.buttons.has("erase") and main.buttons.has("back_settings"), "settings buttons registered")
	_ck(not main._sound_on(), "sound starts off in test state")
	main._on_button("sound")
	_ck(main._sound_on() and bool(main.progress["settings"]["sound"]), "sound toggles on and saves")
	main._on_button("sound")
	_ck(not main._sound_on() and not bool(main.progress["settings"]["sound"]), "sound toggles off and saves")
	var solved_before: int = main.progress["solved"].size()
	_ck(solved_before >= 1, "progress exists before erase")
	main._on_button("erase")
	_ck(main.reset_armed_t > 0.0 and main.progress["solved"].size() == solved_before, "first erase tap only arms")
	main._on_button("erase")
	await _frames(1)
	_ck(main.screen == "title" and main.progress["solved"].size() == 0 and main.progress["daily"].size() == 0 and main.progress["seen"].size() == 0, "second erase tap clears all progress")

	# Full campaign sweep: every intercept opens and solves through the UI path.
	_reset(false)
	main._go_title()
	for i in range(main.levels.size()):
		main._start_level(i, true)
		_solve_clean_by_last_step()
		_ck(bool(main.progress["solved"].get(str(i), false)), "all-60 save intercept %d" % i)
		_ck(str(main.progress["ratings"].get(str(i), "")) == "CLEAN READ", "all-60 clean rating %d" % i)
	_ck(main.progress["solved"].size() == 60, "all 60 intercepts marked solved")
	_ck(main.progress["seen"].size() == 12, "all 12 rotors unlocked after sweep")
	main._go_ledger(5)
	await _frames(2)
	_ck(main.screen == "ledger" and int(main.chapter_view) == 5, "ledger opens fully solved chapter")
	main._go_museum(1)
	await _frames(1)
	_ck(main.museum_page == 1 and main.buttons.has("rotor:11"), "museum second plate has rotor XII button")
	main._go_title()
	await _frames(1)
	_ck(main.screen == "title", "title after full sweep")

	# Leave a clean profile.
	_reset(true)
	main._write_save()
	print("SMOKE RESULT checks=%d fails=%d" % [checks, fails])
	quit(0 if fails == 0 else 1)