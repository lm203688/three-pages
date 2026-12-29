extends Control
## Compile Errors: Three Pages - a brass-rotor decipher puzzle.
## Screens: title, manual, ledger, game (campaign or daily), rotor museum, settings.
## All artwork is drawn in code; all audio is synthesized at runtime.

const E = preload("res://scripts/engine.gd")
const LEVELS_PATH := "res://data/levels.json"
const SAVE_PATH := "user://three_pages_save.json"

const BG := Color("1a120d")
const BG2 := Color("241811")
const WOOD := Color("2e1e14")
const WOOD_HI := Color("3d281a")
const WOOD_HI2 := Color("4b3220")
const BRASS := Color("d9a441")
const BRASS_HI := Color("f3cd7a")
const BRASS_DK := Color("8a6426")
const COPPER := Color("c77743")
const STEEL := Color("a9b8b8")
const PAPER := Color("f2e4c8")
const PAPER2 := Color("e2cda4")
const INK := Color("2b1b12")
const INK_SOFT := Color("6a4f38")
const RED := Color("a8322a")
const RED_HI := Color("cf5648")
const CREAM := Color("f5e8cf")
const MUTED := Color("c0a98b")
const DIM := Color("806a55")
const PATINA := Color("5a7a6a")

const DIAL_TINTS := [Color("d9a441"), Color("c77743"), Color("a9b8b8")]

var data: Dictionary = {}
var rotors: Array = []
var rotors_by_id: Dictionary = {}
var chapters: Array = []
var levels: Array = []
var daily: Array = []
var daily_by_key: Dictionary = {}

var font_display: Font
var font_bold: Font
var font_body: Font
var font_mono: Font

var screen := "title"
var level_index := 0
var level: Dictionary = {}
var chapter_view := 0
var is_daily := false
var daily_date := ""
var starts: Array = [0, 0, 0]
var hints_used := 0
var solved := false
var clean := true
var stored_rating := ""
var museum_page := 0
var museum_detail := -1
var manual_from := "title"

var progress: Dictionary = {}
var today_override := ""
var buttons: Dictionary = {}
var wheel_hits: Array = []
var clock_t := 0.0
var solved_pulse_t := 0.0
var reset_armed_t := 0.0
var dial_pulse_t := 0.0
var dial_pulse_idx := -1

var audio_player: AudioStreamPlayer
var streams: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_load_fonts()
	_load_levels()
	_load_save()
	_setup_audio()
	resized.connect(queue_redraw)
	set_process(true)
	_go_title()


func _load_fonts() -> void:
	font_display = ThemeDB.fallback_font
	font_bold = ThemeDB.fallback_font
	font_body = ThemeDB.fallback_font
	font_mono = ThemeDB.fallback_font
	var a = load("res://assets/fonts/Lato-Black.ttf")
	if a is Font:
		font_display = a
	var b = load("res://assets/fonts/Lato-Bold.ttf")
	if b is Font:
		font_bold = b
	var c = load("res://assets/fonts/Lato-Regular.ttf")
	if c is Font:
		font_body = c
	var d = load("res://assets/fonts/ShareTechMono-Regular.ttf")
	if d is Font:
		font_mono = d


func _load_levels() -> void:
	var f := FileAccess.open(LEVELS_PATH, FileAccess.READ)
	if f == null:
		push_error("levels.json missing")
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY:
		data = parsed
		rotors = data.get("rotors", [])
		chapters = data.get("chapters", [])
		levels = data.get("levels", [])
		daily = data.get("daily", [])
		for r in rotors:
			rotors_by_id[str((r as Dictionary).get("id", ""))] = r
		for d in daily:
			daily_by_key[str((d as Dictionary).get("key", ""))] = d


func _normalize_progress() -> void:
	if typeof(progress) != TYPE_DICTIONARY:
		progress = {}
	for k in ["solved", "ratings", "daily", "seen"]:
		if typeof(progress.get(k)) != TYPE_DICTIONARY:
			progress[k] = {}
	var st = progress.get("settings")
	if typeof(st) != TYPE_DICTIONARY:
		st = {}
		progress["settings"] = st
	if typeof(st.get("sound")) != TYPE_BOOL:
		st["sound"] = true
	if typeof(progress.get("current")) != TYPE_FLOAT and typeof(progress.get("current")) != TYPE_INT:
		progress["current"] = 0


func _load_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
		var parsed = JSON.parse_string(f.get_as_text())
		if typeof(parsed) == TYPE_DICTIONARY:
			progress = parsed
	_normalize_progress()


func _write_save() -> void:
	_normalize_progress()
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(progress))


func _sound_on() -> bool:
	var st: Dictionary = progress.get("settings", {})
	return bool(st.get("sound", true))


func _setup_audio() -> void:
	audio_player = AudioStreamPlayer.new()
	audio_player.name = "Tones"
	add_child(audio_player)
	streams["click"] = _make_wav([420.0, 520.0], 0.028, 0.22, "soft")
	streams["dial"] = _make_wav([180.0, 260.0], 0.022, 0.26, "clack")
	streams["bombe"] = _make_wav([330.0, 392.0, 494.0], 0.09, 0.24, "soft")
	streams["success"] = _make_wav([392.0, 523.25, 659.25, 783.99, 1046.5], 0.085, 0.26, "brass")
	streams["alarm"] = _make_wav([196.0, 146.8], 0.12, 0.28, "soft")


func _make_wav(freqs: Array, step: float, vol: float, timbre: String = "soft") -> AudioStreamWAV:
	var rate := 22050
	var total := int(float(freqs.size()) * step * rate)
	var bytes := PackedByteArray()
	bytes.resize(total * 2)
	for i in range(total):
		var t := float(i) / float(rate)
		var idx: int = min(int(t / step), freqs.size() - 1)
		var f := float(freqs[idx])
		var local := fmod(t, step) / step
		var env := (1.0 - local) * 0.8 + 0.06
		var s := sin(TAU * f * t)
		if timbre == "clack":
			s = s * 0.55 + sin(TAU * f * 2.0 * t) * 0.25 + sin(TAU * f * 5.0 * t) * 0.12
		elif timbre == "brass":
			s = s * 0.7 + sin(TAU * f * 2.0 * t) * 0.2 + sin(TAU * f * 3.0 * t) * 0.1
		else:
			s = s * 0.85 + sin(TAU * f * 2.0 * t) * 0.1
		var v := int(clamp(s * vol * env, -1.0, 1.0) * 32767.0)
		bytes.encode_s16(i * 2, v)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = bytes
	return wav


func _play(kind: String) -> void:
	if not _sound_on() or audio_player == null:
		return
	var s = streams.get(kind)
	if s is AudioStreamWAV:
		audio_player.stream = s
		audio_player.play()


func _today() -> String:
	if today_override != "":
		return today_override
	var d := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [int(d["year"]), int(d["month"]), int(d["day"])]


func _today_md() -> String:
	var t := _today()
	if t.length() >= 5:
		return t.substr(t.length() - 5)
	return "12-29"


func _today_pretty() -> String:
	var t := _today()
	if t.length() < 10:
		return t
	var months := ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]
	var mi: int = int(t.substr(5, 2)) - 1
	if mi < 0 or mi > 11:
		mi = 0
	return "%s %s" % [t.substr(8, 2), months[mi]]


func _process(delta: float) -> void:
	clock_t += delta
	solved_pulse_t = maxf(0.0, solved_pulse_t - delta)
	dial_pulse_t = maxf(0.0, dial_pulse_t - delta)
	if reset_armed_t > 0.0:
		reset_armed_t = maxf(0.0, reset_armed_t - delta)
	queue_redraw()


# ------------------------------------------------------------------ navigation
func _go_title() -> void:
	screen = "title"
	level = {}
	is_daily = false
	reset_armed_t = 0.0
	queue_redraw()


func _go_manual(from_screen: String = "title") -> void:
	manual_from = from_screen
	screen = "manual"
	queue_redraw()


func _go_ledger(chapter: int = -1) -> void:
	screen = "ledger"
	is_daily = false
	if chapter >= 0:
		chapter_view = clampi(chapter, 0, chapters.size() - 1)
	elif not level.is_empty() and level.has("chapter"):
		chapter_view = clampi(int(level.get("chapter", 0)), 0, chapters.size() - 1)
	else:
		var first_i: int = E.first_unsolved(levels, progress["solved"])
		if first_i >= 0 and first_i < levels.size():
			chapter_view = clampi(int((levels[first_i] as Dictionary).get("chapter", 0)), 0, chapters.size() - 1)
		chapter_view = clampi(chapter_view, 0, chapters.size() - 1)
	queue_redraw()


func _go_museum(page: int = 0) -> void:
	screen = "museum"
	museum_detail = -1
	museum_page = clampi(page, 0, 1)
	queue_redraw()


func _go_settings() -> void:
	screen = "settings"
	reset_armed_t = 0.0
	queue_redraw()


func _start_level(idx: int, fresh: bool = false) -> void:
	if idx < 0 or idx >= levels.size():
		return
	level_index = idx
	level = levels[idx]
	is_daily = false
	stored_rating = str(progress["ratings"].get(str(int(level.get("id", idx))), ""))
	var already: bool = bool(progress["solved"].get(str(int(level.get("id", idx))), false))
	if already and not fresh:
		starts = _solution_starts(level)
		solved = true
		clean = stored_rating == "CLEAN READ"
		hints_used = 0 if clean else 1
	else:
		starts = E.initial_starts()
		solved = false
		clean = true
		hints_used = 0
		stored_rating = ""
	screen = "game"
	chapter_view = clampi(int(level.get("chapter", 0)), 0, chapters.size() - 1)
	solved_pulse_t = 0.0
	dial_pulse_t = 0.0
	progress["current"] = idx
	_write_save()
	_play("click")
	queue_redraw()


func _solution_starts(lv: Dictionary) -> Array:
	var sol := str(lv.get("solution", "AAA"))
	return [E.char_index(sol.substr(0, 1)), E.char_index(sol.substr(1, 1)), E.char_index(sol.substr(2, 1))]


func _start_daily() -> void:
	daily_date = _today()
	var key := _today_md()
	var lv = daily_by_key.get(key)
	if lv == null and daily.size() > 0:
		lv = daily[0]
	if lv == null:
		return
	level = lv
	is_daily = true
	var done = progress["daily"].get(daily_date, "")
	stored_rating = str(done) if done is String else ""
	if stored_rating == "CLEAN READ" or stored_rating == "ASSISTED READ":
		starts = _solution_starts(level)
		solved = true
		clean = stored_rating == "CLEAN READ"
		hints_used = 0 if clean else 1
	else:
		starts = E.initial_starts()
		solved = false
		clean = true
		hints_used = 0
		stored_rating = ""
	screen = "game"
	solved_pulse_t = 0.0
	dial_pulse_t = 0.0
	_play("click")
	queue_redraw()


func _rotor_defs() -> Array:
	return E.rotor_defs_for(level, rotors_by_id)


func _decoded_pages() -> Array:
	return E.decrypt_pages(level, rotors_by_id, starts)


func _step_rotor(i: int, delta: int) -> void:
	if solved or level.is_empty():
		return
	E.step_rotor(starts, i, delta)
	dial_pulse_t = 0.16
	dial_pulse_idx = i
	_play("dial")
	_check_solved()


func _check_solved() -> void:
	if solved or level.is_empty():
		return
	if E.pages_match_plain(level, rotors_by_id, starts):
		_on_solved()


func _on_solved() -> void:
	solved = true
	clean = hints_used == 0
	var r: String = E.rating(clean)
	if is_daily:
		if E.rating_rank(r) >= E.rating_rank(str(stored_rating)):
			progress["daily"][daily_date] = r
		else:
			r = str(stored_rating)
	else:
		var key := str(level_index)
		progress["solved"][key] = true
		var old := str(progress["ratings"].get(key, ""))
		if E.rating_rank(r) >= E.rating_rank(old):
			progress["ratings"][key] = r
		else:
			r = old
	stored_rating = r
	for rid in level.get("rotor_ids", []):
		progress["seen"][str(rid)] = true
	_write_save()
	solved_pulse_t = 0.8
	_play("success")


func _bombe() -> void:
	if solved or level.is_empty():
		return
	var changed: int = E.bombe_reveal(level, starts)
	if changed >= 0:
		hints_used += 1
		clean = false
		dial_pulse_t = 0.3
		dial_pulse_idx = changed
		_play("bombe")
		_check_solved()


func _retry_clean() -> void:
	if level.is_empty():
		return
	starts = E.initial_starts()
	hints_used = 0
	clean = true
	solved = false
	stored_rating = ""
	dial_pulse_t = 0.0
	_play("click")
	queue_redraw()


func _reset_dials() -> void:
	if solved or level.is_empty():
		return
	starts = E.initial_starts()
	_play("click")
	queue_redraw()


func _on_button(id: String) -> void:
	if id == "begin":
		_start_level(E.first_unsolved(levels, progress["solved"]))
	elif id == "continue":
		_start_level(E.first_unsolved_in_chapter(levels, progress["solved"], chapter_view))
	elif id == "manual":
		_go_manual("title")
	elif id == "manual_ledger":
		_go_manual("ledger")
	elif id == "manual_back":
		if manual_from == "ledger":
			_go_ledger()
		else:
			_go_title()
	elif id == "manual_start":
		_start_level(E.first_unsolved(levels, progress["solved"]))
	elif id == "title" or id == "to_title":
		_go_title()
	elif id == "ledger" or id == "to_ledger":
		_go_ledger()
	elif id == "daily":
		_start_daily()
	elif id == "museum":
		_go_museum(0)
	elif id == "settings":
		_go_settings()
	elif id == "back_settings":
		_go_title()
	elif id == "ch_prev":
		chapter_view = clampi(chapter_view - 1, 0, chapters.size() - 1)
		_play("click")
	elif id == "ch_next":
		chapter_view = clampi(chapter_view + 1, 0, chapters.size() - 1)
		_play("click")
	elif id.begins_with("lvl:"):
		_start_level(int(id.substr(4)))
	elif id.begins_with("rot_up:"):
		_step_rotor(int(id.substr(7)), 1)
	elif id.begins_with("rot_down:"):
		_step_rotor(int(id.substr(9)), -1)
	elif id == "bombe":
		_bombe()
	elif id == "reset_dials":
		_reset_dials()
	elif id == "retry_clean":
		_retry_clean()
	elif id == "next":
		if is_daily:
			_go_title()
		elif level_index + 1 < levels.size():
			_start_level(level_index + 1)
		else:
			_go_ledger()
	elif id == "museum_prev":
		museum_page = clampi(museum_page - 1, 0, 1)
		_play("click")
	elif id == "museum_next":
		museum_page = clampi(museum_page + 1, 0, 1)
		_play("click")
	elif id == "museum_list":
		museum_detail = -1
		_play("click")
	elif id.begins_with("rotor:"):
		var ri := int(id.substr(6))
		if ri >= 0 and ri < rotors.size():
			var rid := str((rotors[ri] as Dictionary).get("id", ""))
			if bool(progress["seen"].get(rid, false)):
				museum_detail = ri
				_play("click")
	elif id == "sound":
		progress["settings"]["sound"] = not _sound_on()
		_write_save()
		if _sound_on():
			_play("click")
	elif id == "erase":
		if reset_armed_t > 0.0:
			progress = {"solved": {}, "ratings": {}, "daily": {}, "seen": {},
				"settings": {"sound": true}, "current": 0}
			_write_save()
			reset_armed_t = 0.0
			_go_title()
		else:
			reset_armed_t = 3.0
			_play("alarm")


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_pointer_down(event.position)
		accept_event()
	elif event is InputEventScreenTouch and event.pressed:
		_pointer_down(event.position)
		accept_event()


func _pointer_down(pos: Vector2) -> void:
	for id in buttons.keys():
		var r: Rect2 = buttons[id]
		if r.has_point(pos):
			_on_button(str(id))
			return
	if screen == "game" and not level.is_empty() and not solved:
		for wh in wheel_hits:
			var wr: Rect2 = wh["rect"]
			if wr.has_point(pos):
				var center: Vector2 = wr.get_center()
				var idx := int(wh["index"])
				if pos.y <= center.y:
					_step_rotor(idx, 1)
				else:
					_step_rotor(idx, -1)
				return


# ------------------------------------------------------------------ drawing helpers
func _panel(rect: Rect2, fill: Color = WOOD, border: Color = WOOD_HI2, border_w: float = 1.0) -> void:
	draw_rect(rect, fill, true)
	if border_w > 0.0:
		draw_rect(rect, border, false, border_w)


func _button(id: String, rect: Rect2, label: String, style: String = "secondary", fsize: int = 11, mono: bool = true) -> void:
	buttons[id] = rect
	var f: Font = font_mono if mono else font_bold
	var fill := WOOD_HI
	var border := BRASS_DK
	var fg := CREAM
	if style == "primary":
		fill = BRASS
		border = BRASS_HI
		fg = INK
	elif style == "copper":
		fill = COPPER
		border = BRASS_HI
		fg = INK
	elif style == "ghost":
		fill = Color(WOOD, 0.6)
		border = Color(BRASS_DK, 0.7)
		fg = MUTED
	elif style == "danger":
		fill = RED
		border = RED_HI
		fg = CREAM
	elif style == "small":
		fill = WOOD_HI
		border = BRASS_DK
		fg = BRASS_HI
	# Slight drop shadow for tactile brass plate feel.
	draw_rect(Rect2(rect.position.x + 1.5, rect.position.y + 2.0, rect.size.x, rect.size.y), Color(0, 0, 0, 0.28), true)
	draw_rect(rect, fill, true)
	if style != "primary" and style != "copper" and style != "danger":
		draw_rect(Rect2(rect.position.x, rect.position.y, rect.size.x, 1.0), border, true)
		draw_rect(Rect2(rect.position.x, rect.position.y + rect.size.y - 1.0, rect.size.x, 1.0), Color(border, 0.6), true)
	draw_rect(rect, border, false, 1.0)
	# tiny rivets on wide plates
	if rect.size.x >= 120.0 and style != "ghost":
		draw_circle(Vector2(rect.position.x + 8.0, rect.position.y + rect.size.y * 0.5), 1.6, Color(border, 0.9))
		draw_circle(Vector2(rect.position.x + rect.size.x - 8.0, rect.position.y + rect.size.y * 0.5), 1.6, Color(border, 0.9))
	var baseline := rect.position.y + rect.size.y * 0.5 + float(fsize) * 0.34
	draw_string(f, Vector2(rect.position.x, baseline), label, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, fsize, fg)


func _draw_bg(w: float, h: float) -> void:
	draw_rect(Rect2(0, 0, w, h), BG, true)
	# Warm lamp glow from top left and bottom right.
	draw_circle(Vector2(w * 0.18, h * 0.12), minf(w, h) * 0.55, Color(BRASS, 0.045))
	draw_circle(Vector2(w * 0.88, h * 0.86), minf(w, h) * 0.5, Color(COPPER, 0.04))
	# Faint tabletop grain: long horizontal sine lines.
	var lines := 16
	for i in range(lines):
		var yy := h * float(i) / float(lines - 1)
		var pts := PackedVector2Array()
		for sx in range(0, int(w) + 12, 12):
			var wob := sin(float(sx) * 0.035 + float(i) * 1.7) * 2.2 + sin(float(sx) * 0.011 + float(i) * 0.6) * 3.0
			pts.append(Vector2(float(sx), yy + wob))
		draw_polyline(pts, Color(BRASS, 0.035 if i % 2 == 0 else 0.022), 1.0, true)
	# Coffee ring stain top right.
	var ring_c := Vector2(w - 38.0, 86.0)
	draw_arc(ring_c, 44.0, 0.0, TAU, 48, Color(BRASS, 0.055), 3.0, true)
	draw_arc(ring_c + Vector2(2, 1), 40.0, 0.0, TAU, 48, Color(BRASS, 0.035), 1.2, true)
	# Vignette edges.
	draw_rect(Rect2(0, 0, w, 12), Color(0, 0, 0, 0.25), true)
	draw_rect(Rect2(0, h - 14, w, 14), Color(0, 0, 0, 0.3), true)


func _wrap_lines(text: String, font: Font, fsize: int, max_w: float) -> Array:
	var words := text.split(" ", false)
	var lines: Array = []
	var cur := ""
	for wd in words:
		var word := str(wd)
		var trial := word if cur == "" else cur + " " + word
		if font.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x > max_w and cur != "":
			lines.append(cur)
			cur = word
		else:
			cur = trial
	if cur != "":
		lines.append(cur)
	if lines.is_empty():
		lines.append("")
	return lines


func _draw_wrapped(text: String, pos: Vector2, font: Font, fsize: int, color: Color, max_w: float, line_h: float) -> float:
	var lines: Array = _wrap_lines(text, font, fsize, max_w)
	for i in range(lines.size()):
		draw_string(font, Vector2(pos.x, pos.y + float(i) * line_h), str(lines[i]), HORIZONTAL_ALIGNMENT_LEFT, max_w, fsize, color)
	return float(lines.size()) * line_h


func _draw_title_header(w: float, title: String, sub: String = "", x0: float = 0.0, x1: float = -1.0, size: float = 24.0) -> void:
	if x1 < 0.0:
		x1 = w
	var span := x1 - x0
	draw_string(font_display, Vector2(x0, 44.0), title, HORIZONTAL_ALIGNMENT_CENTER, span, size, BRASS_HI)
	if sub != "":
		draw_string(font_mono, Vector2(x0, 62.0), sub, HORIZONTAL_ALIGNMENT_CENTER, span, 9, MUTED)


func _draw_small_back(id: String, label: String, x: float, y: float) -> void:
	_button(id, Rect2(x, y, 76.0, 28.0), label, "small", 9, true)


# ------------------------------------------------------------------ main draw
func _draw() -> void:
	buttons.clear()
	wheel_hits.clear()
	var w := size.x
	var h := size.y
	if screen == "title":
		_draw_title(w, h)
	elif screen == "manual":
		_draw_manual(w, h)
	elif screen == "ledger":
		_draw_ledger(w, h)
	elif screen == "game":
		_draw_game(w, h)
	elif screen == "museum":
		_draw_museum(w, h)
	elif screen == "settings":
		_draw_settings(w, h)


# ------------------------------------------------------------------ title
func _draw_title(w: float, h: float) -> void:
	_draw_bg(w, h)
	# Decorative three fanned pages behind a brass rotor.
	var n_solved: int = E.count_solved(levels, progress["solved"])
	var n_seen := 0
	for r in rotors:
		if bool(progress["seen"].get(str((r as Dictionary).get("id", "")), false)):
			n_seen += 1
	var btn_h := 36.0
	var btn_gap := 8.0
	var n_btns := 5
	var total_btns := n_btns * btn_h + (n_btns - 1) * btn_gap
	var start_y := h - total_btns - 26.0
	var spare_h := maxf(0.0, start_y - 402.0)
	var art_c := Vector2(w * 0.5, clampf(340.0 + spare_h * 0.32, 290.0, start_y - 62.0))
	# page cards fan
	for k in range(3):
		var ang := (float(k) - 1.0) * 0.16
		draw_set_transform(art_c + Vector2((float(k) - 1.0) * 18.0, float(k) * 4.0), ang, Vector2.ONE)
		draw_rect(Rect2(-38, -52, 76, 104), Color(PAPER, 0.92), true)
		draw_rect(Rect2(-38, -52, 76, 104), Color(PAPER2, 0.9), false, 1.0)
		for ln in range(4):
			draw_line(Vector2(-26, -30 + ln * 13), Vector2(26, -30 + ln * 13), Color(INK_SOFT, 0.35), 1.2)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# brass rotor in front
	var rc := art_c + Vector2(0, 6)
	draw_circle(rc + Vector2(2, 3), 46.0, Color(0, 0, 0, 0.35))
	draw_circle(rc, 44.0, BRASS_DK)
	draw_circle(rc, 39.0, WOOD)
	draw_arc(rc, 44.0, 0.0, TAU, 48, BRASS_HI, 2.2, true)
	draw_arc(rc, 34.0, 0.0, TAU, 40, Color(BRASS, 0.75), 1.2, true)
	for t in range(26):
		var a := TAU * float(t) / 26.0
		var p1 := rc + Vector2(cos(a), sin(a)) * 36.5
		var p2 := rc + Vector2(cos(a), sin(a)) * 42.0
		draw_line(p1, p2, Color(BRASS_HI if t % 2 == 0 else BRASS, 0.85), 1.2)
	draw_string(font_display, Vector2(rc.x - 30, rc.y + 14), "A", HORIZONTAL_ALIGNMENT_CENTER, 60, 38, BRASS_HI)
	# steam curls from a cup
	var cup_c := Vector2(w * 0.5 + 94.0, art_c.y + 34.0)
	if cup_c.x < w - 22.0:
		for s in range(3):
			var pts := PackedVector2Array()
			for i in range(13):
				var tt := float(i) / 12.0
				pts.append(cup_c + Vector2(sin(tt * 5.0 + float(s) * 1.4) * 4.0, -12.0 - tt * 26.0 + float(s) * 4.0))
			draw_polyline(pts, Color(CREAM, 0.2), 1.2, true)
	# Title text
	draw_string(font_mono, Vector2(0, 26), "COMPILE ERRORS  /  VOLUME II", HORIZONTAL_ALIGNMENT_CENTER, w, 9, MUTED)
	draw_string(font_display, Vector2(0, 122), "THREE", HORIZONTAL_ALIGNMENT_CENTER, w, 62, CREAM)
	draw_string(font_display, Vector2(0, 178), "PAGES", HORIZONTAL_ALIGNMENT_CENTER, w, 62, BRASS_HI)
	draw_line(Vector2(w * 0.5 - 78, 194), Vector2(w * 0.5 + 78, 194), Color(BRASS_DK, 0.9), 1.2)
	draw_circle(Vector2(w * 0.5, 194), 2.6, BRASS)
	draw_string(font_mono, Vector2(0, 214), "A ROTOR DECIPHER PUZZLE", HORIZONTAL_ALIGNMENT_CENTER, w, 10, MUTED)
	# progress line
	draw_string(font_mono, Vector2(0, 242.0), "INTERCEPTS %d / %d  /  ROTORS %d / %d" % [n_solved, levels.size(), n_seen, rotors.size()], HORIZONTAL_ALIGNMENT_CENTER, w, 8.5, MUTED)
	var bx := 42.0
	var bw := w - 84.0
	var y := start_y
	var begin_label := "BEGIN" if n_solved == 0 else "CONTINUE"
	_button("begin", Rect2(bx, y, bw, btn_h), begin_label, "primary", 14, false)
	y += btn_h + btn_gap
	_button("daily", Rect2(bx, y, bw, btn_h), "DAILY TELEGRAM / " + _today_pretty(), "copper", 10, true)
	y += btn_h + btn_gap
	_button("museum", Rect2(bx, y, bw, btn_h), "ROTOR MUSEUM", "secondary", 10, true)
	y += btn_h + btn_gap
	_button("settings", Rect2(bx, y, bw, btn_h), "SETTINGS", "secondary", 10, true)
	y += btn_h + btn_gap
	_button("manual", Rect2(bx, y, bw, btn_h), "HOW TO READ", "ghost", 10, true)
	draw_string(font_mono, Vector2(0, h - 8.0), "OFFLINE / NO ADS / NO ACCOUNTS", HORIZONTAL_ALIGNMENT_CENTER, w, 7.5, Color(DIM, 0.85))


# ------------------------------------------------------------------ manual
func _draw_manual(w: float, h: float) -> void:
	_draw_bg(w, h)
	_draw_small_back("manual_back", "< BACK", 16.0, 14.0)
	draw_string(font_display, Vector2(104, 44.0), "HOW TO READ", HORIZONTAL_ALIGNMENT_CENTER, w - 116.0, 23, BRASS_HI)
	draw_string(font_mono, Vector2(104, 62.0), "THE STOLEN MANUAL IN FIVE LINES", HORIZONTAL_ALIGNMENT_CENTER, w - 116.0, 9, MUTED)
	var x := 18.0
	var yy := 84.0
	var cw := w - 36.0
	var card_h := minf(h - 220.0, 392.0)
	_panel(Rect2(x, yy, cw, card_h), Color(PAPER, 0.96), PAPER2, 1.0)
	draw_string(font_mono, Vector2(x + 16, yy + 24), "THE MANUAL ON THE CAFE TABLE", HORIZONTAL_ALIGNMENT_LEFT, cw - 32, 9, INK_SOFT)
	var steps := [
		["1", "Every dispatch is three short pages on thin paper."],
		["2", "Rotor I decodes Page I. Turn its brass wheel until Page I reads like English."],
		["3", "Rotor II decodes Page II once Rotor I is true. Rotor III completes Page III."],
		["4", "The crib is a word known to sit on the named page. Use it as an anchor."],
		["5", "BOMBE sets one wrong rotor for you. Finish without it for a CLEAN READ."],
	]
	var sy := yy + 48.0
	for st in steps:
		draw_circle(Vector2(x + 26, sy - 4), 10.0, BRASS_DK)
		draw_string(font_bold, Vector2(x + 16, sy), str(st[0]), HORIZONTAL_ALIGNMENT_CENTER, 20, 10, CREAM)
		var spent: float = _draw_wrapped(str(st[1]), Vector2(x + 44, sy), font_body, 11, INK, cw - 62.0, 15.5)
		sy += maxf(spent + 8.0, 34.0)
	# tiny diagram: three pages + rotors
	var dy := minf(yy + card_h - 64.0, sy + 6.0)
	if dy + 54.0 < yy + card_h:
		for i in range(3):
			var cx := x + 52.0 + float(i) * (cw - 104.0) / 2.0
			draw_rect(Rect2(cx - 16, dy, 32, 20), PAPER2, true)
			draw_line(Vector2(cx, dy + 20), Vector2(cx, dy + 30), BRASS_DK, 1.5)
			draw_circle(Vector2(cx, dy + 40), 11.0, BRASS)
			draw_circle(Vector2(cx, dy + 40), 7.0, WOOD)
			draw_string(font_mono, Vector2(cx - 18, dy + 59), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, 36, 10, INK)
	var by := h - 88.0
	_button("manual_start", Rect2(42.0, by, w - 84.0, 38.0), "START READING", "primary", 13, false)
	_button("title", Rect2(42.0, by + 46.0, w - 84.0, 32.0), "TITLE", "ghost", 9, true)


# ------------------------------------------------------------------ ledger
func _draw_ledger(w: float, h: float) -> void:
	_draw_bg(w, h)
	_draw_small_back("title", "< TITLE", 16.0, 14.0)
	_draw_title_header(w, "THE LEDGER", "CHOOSE AN INTERCEPT")
	var ch_i: int = clampi(chapter_view, 0, chapters.size() - 1)
	var ch: Dictionary = chapters[ch_i]
	var ch_levels: Array = ch.get("levels", [])
	var done_in_ch := 0
	for lid in ch_levels:
		if bool(progress["solved"].get(str(int(lid)), false)):
			done_in_ch += 1
	# chapter nav plate
	var nav_y := 86.0
	var arrow_w := 44.0
	_button("ch_prev", Rect2(18.0, nav_y, arrow_w, 52.0), "<", "small", 18, false)
	_button("ch_next", Rect2(w - 18.0 - arrow_w, nav_y, arrow_w, 52.0), ">", "small", 18, false)
	_panel(Rect2(18.0 + arrow_w + 6.0, nav_y, w - 36.0 - 2.0 * arrow_w - 12.0, 52.0), WOOD, WOOD_HI2, 1.0)
	var cx_mid := w * 0.5
	draw_string(font_mono, Vector2(0, nav_y + 16.0), "CHAPTER %s OF VI" % _roman(ch_i + 1), HORIZONTAL_ALIGNMENT_CENTER, w, 8, BRASS)
	draw_string(font_bold, Vector2(0, nav_y + 32.0), str(ch.get("name", "")), HORIZONTAL_ALIGNMENT_CENTER, w, 12.5, CREAM)
	draw_string(font_mono, Vector2(0, nav_y + 45.0), "%d / %d DECODED" % [done_in_ch, ch_levels.size()], HORIZONTAL_ALIGNMENT_CENTER, w, 8, MUTED)
	draw_string(font_body, Vector2(18, nav_y + 72.0), str(ch.get("subtitle", "")), HORIZONTAL_ALIGNMENT_CENTER, w - 36.0, 10, MUTED)
	# 5x2 tokens
	var grid_y := nav_y + 94.0
	var gap_x := 8.0
	var cols := 5
	var tw := (w - 36.0 - float(cols - 1) * gap_x) / float(cols)
	var th := 86.0
	var gap_y := 12.0
	for i in range(ch_levels.size()):
		var lid := int(ch_levels[i])
		var lv_i: int = E.level_by_id(levels, lid)
		if lv_i < 0:
			continue
		var col := i % cols
		var row := i / cols
		var r := Rect2(18.0 + float(col) * (tw + gap_x), grid_y + float(row) * (th + gap_y), tw, th)
		buttons["lvl:" + str(lv_i)] = r
		var is_done: bool = bool(progress["solved"].get(str(lid), false))
		var rating := str(progress["ratings"].get(str(lid), ""))
		var cc := Vector2(r.position.x + tw * 0.5, r.position.y + 30.0)
		if is_done:
			var fill := BRASS if rating == "CLEAN READ" else COPPER
			draw_circle(cc + Vector2(1.5, 2.0), 25.0, Color(0, 0, 0, 0.3))
			draw_circle(cc, 24.0, fill)
			draw_arc(cc, 24.0, 0.0, TAU, 36, BRASS_HI, 1.5, true)
			draw_arc(cc, 19.0, 0.0, TAU, 32, Color(INK, 0.25), 1.0, true)
			draw_string(font_display, Vector2(r.position.x, cc.y + 6.5), "%02d" % (i + 1), HORIZONTAL_ALIGNMENT_CENTER, tw, 18, INK)
			draw_string(font_mono, Vector2(r.position.x, r.position.y + 72.0), "CLEAN" if rating == "CLEAN READ" else "ASSISTED", HORIZONTAL_ALIGNMENT_CENTER, tw, 7, BRASS_HI if rating == "CLEAN READ" else COPPER)
		else:
			draw_circle(cc, 24.0, WOOD_HI)
			draw_arc(cc, 24.0, 0.0, TAU, 36, BRASS_DK, 1.5, true)
			draw_string(font_display, Vector2(r.position.x, cc.y + 6.5), "%02d" % (i + 1), HORIZONTAL_ALIGNMENT_CENTER, tw, 18, MUTED)
			draw_string(font_mono, Vector2(r.position.x, r.position.y + 72.0), "OPEN", HORIZONTAL_ALIGNMENT_CENTER, tw, 7, DIM)
	# lower info / buttons
	var info_y := grid_y + 2.0 * (th + gap_y) + 4.0
	_panel(Rect2(18.0, info_y, w - 36.0, 44.0), Color(WOOD, 0.7), WOOD_HI2, 1.0)
	draw_string(font_mono, Vector2(30.0, info_y + 18.0), "INTERCEPTS ARE OPENED IN ANY ORDER", HORIZONTAL_ALIGNMENT_LEFT, w - 60.0, 8, MUTED)
	draw_string(font_mono, Vector2(30.0, info_y + 32.0), "CLEAN READ: SOLVE WITHOUT BOMBE. REPLAY TO UPGRADE.", HORIZONTAL_ALIGNMENT_LEFT, w - 60.0, 7.2, DIM)
	var by := minf(h - 100.0, info_y + 58.0)
	_button("continue", Rect2(42.0, by, w - 84.0, 38.0), "CONTINUE CHAPTER", "primary", 12, false)
	var half := (w - 84.0 - 8.0) * 0.5
	_button("manual_ledger", Rect2(42.0, by + 46.0, half, 30.0), "HOW TO READ", "ghost", 8.5, true)
	_button("title", Rect2(42.0 + half + 8.0, by + 46.0, half, 30.0), "TITLE", "ghost", 8.5, true)


# ------------------------------------------------------------------ game
func _draw_game(w: float, h: float) -> void:
	_draw_bg(w, h)
	if level.is_empty():
		return
	var margin := 18.0
	if is_daily:
		_draw_small_back("to_title", "< TITLE", margin, 14.0)
		draw_string(font_mono, Vector2(0, 22), "DAILY TELEGRAM", HORIZONTAL_ALIGNMENT_CENTER, w, 13, BRASS_HI)
		draw_string(font_mono, Vector2(0, 36), _today_pretty() + " / ONE EACH DAY", HORIZONTAL_ALIGNMENT_CENTER, w, 8, MUTED)
	else:
		_draw_small_back("to_ledger", "< LEDGER", margin, 14.0)
		draw_string(font_mono, Vector2(0, 22), "INTERCEPT %02d / %02d" % [level_index + 1, levels.size()], HORIZONTAL_ALIGNMENT_CENTER, w, 13, BRASS_HI)
		var ch_i := clampi(int(level.get("chapter", 0)), 0, chapters.size() - 1)
		draw_string(font_mono, Vector2(0, 36), "CHAPTER %s / %s" % [_roman(ch_i + 1), str(chapters[ch_i].get("name", ""))], HORIZONTAL_ALIGNMENT_CENTER, w, 7.5, MUTED)
	draw_string(font_mono, Vector2(w - margin - 90.0, 22), "HINTS %d" % hints_used, HORIZONTAL_ALIGNMENT_RIGHT, 90.0, 8.5, MUTED if hints_used == 0 else COPPER)
	# Paper card
	var paper_top := 52.0
	var paper_h := clampf(h - 52.0 - 242.0, 230.0, 380.0)
	var pr := Rect2(margin, paper_top, w - 2.0 * margin, paper_h)
	_draw_paper(pr, _decoded_pages())
	# Dials
	var dials_top := pr.position.y + pr.size.y + 8.0
	_draw_dials(w, dials_top)
	# Bottom bar
	var bar_y := dials_top + 152.0
	_draw_game_bar(w, bar_y)
	var foot_y := bar_y + 47.0
	if foot_y < h - 6.0:
		if solved:
			draw_string(font_mono, Vector2(0, foot_y), "EVERY PAGE READS CLEAN. THE DISPATCH IS YOURS.", HORIZONTAL_ALIGNMENT_CENTER, w, 8, BRASS_HI)
		elif hints_used == 0:
			draw_string(font_mono, Vector2(0, foot_y), "TURN THE BRASS UNTIL ALL THREE PAGES READ CLEAN", HORIZONTAL_ALIGNMENT_CENTER, w, 8, DIM)
		else:
			draw_string(font_mono, Vector2(0, foot_y), "%d HINT USED / CLEAN READ NO LONGER AVAILABLE" % hints_used, HORIZONTAL_ALIGNMENT_CENTER, w, 8, COPPER)


func _draw_paper(pr: Rect2, decrypted: Array) -> void:
	# shadow and sheet
	draw_rect(Rect2(pr.position.x + 3.0, pr.position.y + 4.0, pr.size.x, pr.size.y), Color(0, 0, 0, 0.35), true)
	draw_rect(pr, PAPER, true)
	draw_rect(pr, PAPER2, false, 1.2)
	# faint ruled lines on paper
	var rule_y := pr.position.y + 44.0
	while rule_y < pr.position.y + pr.size.y - 32.0:
		draw_line(Vector2(pr.position.x + 10.0, rule_y), Vector2(pr.position.x + pr.size.x - 10.0, rule_y), Color(INK_SOFT, 0.07), 1.0)
		rule_y += 22.0
	# red margin rule
	draw_line(Vector2(pr.position.x + 12.0, pr.position.y + 8.0), Vector2(pr.position.x + 12.0, pr.position.y + pr.size.y - 8.0), Color(RED, 0.35), 1.0)
	var x := pr.position.x + 22.0
	var max_w := pr.size.x - 38.0
	draw_string(font_mono, Vector2(x, pr.position.y + 18.0), "AS RECEIVED  /  WIRE COPY", HORIZONTAL_ALIGNMENT_LEFT, max_w - 72.0, 8.0, INK_SOFT)
	draw_string(font_mono, Vector2(pr.position.x, pr.position.y + 18.0), "PAPER NO. %02d" % (level_index + 1 if not is_daily else daily.find(level) + 1), HORIZONTAL_ALIGNMENT_RIGHT, pr.size.x - 16.0, 7.5, Color(INK_SOFT, 0.8))
	var cipher_blob := ""
	for m in range(3):
		var cp: Array = level.get("cipher", [])
		if m < cp.size():
			cipher_blob += E.format_cipher(str(cp[m])) + "  /  "
	cipher_blob = cipher_blob.strip_edges()
	var cy := pr.position.y + 34.0
	cy += _draw_wrapped(cipher_blob, Vector2(x, cy), font_mono, 8.6, Color(INK_SOFT, 0.9), max_w, 11.0)
	cy += 3.0
	draw_line(Vector2(x, cy), Vector2(pr.position.x + pr.size.x - 16.0, cy), Color(INK_SOFT, 0.45), 1.0)
	var y := cy + 24.0
	var crib_page := int(level.get("crib_page", 0))
	var crib := str(level.get("crib", ""))
	var foot_line_y := pr.position.y + pr.size.y - 36.0
	for m in range(3):
		var lbl := E.page_label(m)
		draw_string(font_mono, Vector2(x, y), lbl, HORIZONTAL_ALIGNMENT_LEFT, max_w, 8.5, Color(BRASS_DK, 0.95))
		if m == crib_page:
			draw_string(font_mono, Vector2(x + 48.0, y), "/ CRIB PAGE", HORIZONTAL_ALIGNMENT_LEFT, max_w, 7.5, Color(COPPER, 0.95))
		var txt := str(decrypted[m]) if m < decrypted.size() else ""
		var fsize := 18
		var lh := 20.0
		var lines: Array = _wrap_lines(txt, font_bold, fsize, max_w)
		if lines.size() > 1:
			fsize = 15
			lh = 17.0
			lines = _wrap_lines(txt, font_bold, fsize, max_w)
		# Keep the last page clear of the crib footer.
		if m == 2 and y + 24.0 + float(lines.size() - 1) * lh > foot_line_y - 8.0:
			fsize = 14
			lh = 15.5
			lines = _wrap_lines(txt, font_bold, fsize, max_w)
		var base_y := y + 25.0
		for li in range(lines.size()):
			var line := str(lines[li])
			var line_base := base_y + float(li) * lh
			if m == crib_page and crib != "" and E.word_contains(line, crib):
				var idx := line.find(crib)
				if idx >= 0:
					var pre := line.substr(0, idx)
					var pre_w: float = font_bold.get_string_size(pre, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
					var crib_w: float = font_bold.get_string_size(crib, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
					draw_rect(Rect2(x + pre_w - 2.0, line_base - float(fsize) + 1.0, crib_w + 4.0, float(fsize) + 2.0), Color(BRASS, 0.5), true)
			draw_string(font_bold, Vector2(x, line_base), line, HORIZONTAL_ALIGNMENT_LEFT, max_w, fsize, INK)
		y = base_y + float(lines.size() - 1) * lh + 40.0
	# crib footer
	draw_line(Vector2(x, foot_line_y), Vector2(pr.position.x + pr.size.x - 16.0, foot_line_y), Color(INK_SOFT, 0.4), 1.0)
	draw_string(font_mono, Vector2(x, foot_line_y + 15.0), "CRIB NOTE", HORIZONTAL_ALIGNMENT_LEFT, max_w, 7.5, INK_SOFT)
	draw_string(font_bold, Vector2(x + 60.0, foot_line_y + 15.5), "Page %s carries \"%s\"" % [_roman(crib_page + 1), crib], HORIZONTAL_ALIGNMENT_LEFT, max_w - 60.0, 11.0, INK)
	# small corner fold shadow
	draw_polygon(PackedVector2Array([
		Vector2(pr.position.x + pr.size.x - 16.0, pr.position.y),
		Vector2(pr.position.x + pr.size.x, pr.position.y),
		Vector2(pr.position.x + pr.size.x, pr.position.y + 16.0)
	]), PackedColorArray([Color(PAPER2, 0.95), Color(PAPER2, 0.9), Color(INK_SOFT, 0.25)]))
	draw_polyline(PackedVector2Array([
		Vector2(pr.position.x + pr.size.x - 16.0, pr.position.y),
		Vector2(pr.position.x + pr.size.x - 16.0, pr.position.y + 16.0),
		Vector2(pr.position.x + pr.size.x, pr.position.y + 16.0)
	]), Color(INK_SOFT, 0.35), 1.0, true)


func _draw_dials(w: float, top: float) -> void:
	var margin := 18.0
	var gw := (w - 2.0 * margin) / 3.0
	var r := 33.0
	var defs: Array = _rotor_defs()
	for i in range(3):
		var cx := margin + (float(i) + 0.5) * gw
		var tint: Color = DIAL_TINTS[i % DIAL_TINTS.size()]
		var def: Dictionary = defs[i] if i < defs.size() else {}
		var rid := str(def.get("id", "?"))
		var rname := str(def.get("name", "ROTOR"))
		var ring_ch := str(def.get("ring", "A"))
		var letter := E.index_char(int(starts[i])) if i < starts.size() else "A"
		var alpha := 0.45 if solved else 1.0
		draw_string(font_mono, Vector2(cx - gw * 0.5, top + 10.0), "ROTOR %s" % rid, HORIZONTAL_ALIGNMENT_CENTER, gw, 8.5, Color(BRASS_HI if not solved else MUTED, alpha))
		# plus / minus plates
		var pw := 58.0
		var up_r := Rect2(cx - pw * 0.5, top + 16.0, pw, 22.0)
		var dn_r := Rect2(cx - pw * 0.5, top + 114.0, pw, 22.0)
		if not solved:
			_button("rot_up:" + str(i), up_r, "+", "small", 14, true)
			_button("rot_down:" + str(i), dn_r, "-", "small", 14, true)
		else:
			draw_rect(up_r, Color(WOOD_HI, 0.4), true)
			draw_rect(dn_r, Color(WOOD_HI, 0.4), true)
			draw_string(font_mono, Vector2(up_r.position.x, up_r.position.y + 16.0), "+", HORIZONTAL_ALIGNMENT_CENTER, pw, 12, Color(DIM, 0.5))
			draw_string(font_mono, Vector2(dn_r.position.x, dn_r.position.y + 16.0), "-", HORIZONTAL_ALIGNMENT_CENTER, pw, 12, Color(DIM, 0.5))
		var cc := Vector2(cx, top + 74.0)
		if not solved:
			wheel_hits.append({"rect": Rect2(cc.x - r - 2.0, cc.y - r - 2.0, 2.0 * r + 4.0, 2.0 * r + 4.0), "index": i})
		var pulse := 0.0
		if dial_pulse_t > 0.0 and dial_pulse_idx == i:
			pulse = dial_pulse_t / 0.16
		# wheel body
		draw_circle(cc + Vector2(1.5, 2.5), r + 2.0, Color(0, 0, 0, 0.35 * alpha))
		draw_circle(cc, r + 2.0, Color(BRASS_DK, alpha))
		draw_circle(cc, r - 4.0, Color(tint.darkened(0.22), alpha))
		draw_circle(cc, r - 10.0, Color(WOOD, alpha))
		draw_arc(cc, r + 2.0, 0.0, TAU, 40, Color(BRASS_HI, (0.55 + 0.45 * pulse) * alpha), 1.8 + pulse * 1.2, true)
		draw_arc(cc, r - 4.0, 0.0, TAU, 36, Color(BRASS, 0.75 * alpha), 1.0, true)
		# 26 teeth
		for t in range(26):
			var a := TAU * float(t) / 26.0 - PI * 0.5
			var p1 := cc + Vector2(cos(a), sin(a)) * (r - 1.5)
			var p2 := cc + Vector2(cos(a), sin(a)) * (r + 1.5)
			draw_line(p1, p2, Color(BRASS_HI if t % 2 == 0 else BRASS, 0.8 * alpha), 1.0)
		# pointer notch at top
		draw_polygon(PackedVector2Array([
			cc + Vector2(-4.0, -r - 5.0), cc + Vector2(4.0, -r - 5.0), cc + Vector2(0.0, -r + 2.0)
		]), PackedColorArray([Color(BRASS_HI, alpha), Color(BRASS_HI, alpha), Color(BRASS, alpha)]))
		draw_string(font_display, Vector2(cc.x - 24.0, cc.y + 12.0), letter, HORIZONTAL_ALIGNMENT_CENTER, 48.0, 33, Color(CREAM, alpha))
		# ring mark
		var ring_pos := cc + Vector2(0, r - 11.0)
		draw_circle(ring_pos, 7.5, Color(BRASS_DK, alpha))
		draw_string(font_mono, Vector2(ring_pos.x - 6.0, ring_pos.y + 3.2), ring_ch, HORIZONTAL_ALIGNMENT_CENTER, 12.0, 7.0, Color(CREAM, alpha))
		draw_string(font_mono, Vector2(cx - gw * 0.5, top + 148.0), rname, HORIZONTAL_ALIGNMENT_CENTER, gw, 7.2, Color(MUTED, alpha))


func _draw_game_bar(w: float, y: float) -> void:
	var margin := 18.0
	var bh := 38.0
	if solved:
		var full := w - 2.0 * margin
		# wax seal
		var seal_c := Vector2(margin + 20.0, y + bh * 0.5)
		draw_circle(seal_c, 18.0, RED)
		draw_arc(seal_c, 18.0, 0.0, TAU, 28, RED_HI, 1.5, true)
		draw_arc(seal_c, 13.0, 0.0, TAU, 24, Color(CREAM, 0.55), 1.0, true)
		draw_string(font_display, Vector2(seal_c.x - 14.0, seal_c.y + 4.0), "OK", HORIZONTAL_ALIGNMENT_CENTER, 28.0, 11, CREAM)
		var rating_txt := "CLEAN READ" if clean else "ASSISTED READ"
		draw_string(font_bold, Vector2(margin + 44.0, y + 17.0), rating_txt, HORIZONTAL_ALIGNMENT_LEFT, 140.0, 11.5, BRASS_HI if clean else COPPER)
		draw_string(font_mono, Vector2(margin + 44.0, y + 31.0), "NO BOMBE USED" if clean else "BOMBE USED", HORIZONTAL_ALIGNMENT_LEFT, 140.0, 7.5, MUTED)
		if is_daily:
			if clean:
				_button("next", Rect2(w - margin - 120.0, y, 120.0, bh), "BACK TO TITLE", "primary", 9.5, true)
			else:
				_button("retry_clean", Rect2(w - margin - 170.0, y, 78.0, bh), "RETRY", "ghost", 8.5, true)
				_button("next", Rect2(w - margin - 86.0, y, 86.0, bh), "TITLE", "primary", 9.5, true)
		else:
			if clean:
				_button("next", Rect2(w - margin - 120.0, y, 120.0, bh), "NEXT  >", "primary", 10, true)
			else:
				_button("retry_clean", Rect2(w - margin - 176.0, y, 78.0, bh), "RETRY", "ghost", 8.5, true)
				_button("next", Rect2(w - margin - 92.0, y, 92.0, bh), "NEXT >", "primary", 9.5, true)
		return
	# unsolved bar: bombe + reset
	var bw_b := 188.0
	_button("bombe", Rect2(margin, y, bw_b, bh), "BOMBE / REVEAL ONE ROTOR", "copper", 9.2, true)
	_button("reset_dials", Rect2(w - margin - 96.0, y, 96.0, bh), "RESET", "ghost", 9, true)


# ------------------------------------------------------------------ museum
func _rotor_unlocked(r: Dictionary) -> bool:
	return bool(progress["seen"].get(str(r.get("id", "")), false))


func _draw_museum(w: float, h: float) -> void:
	_draw_bg(w, h)
	if museum_detail >= 0 and museum_detail < rotors.size():
		_draw_rotor_detail(w, h, museum_detail)
		return
	_draw_small_back("title", "< TITLE", 16.0, 14.0)
	var n_seen := 0
	for r in rotors:
		if _rotor_unlocked(r):
			n_seen += 1
	_draw_title_header(w, "ROTOR MUSEUM", "%d / %d BRASS WHEELS COLLECTED" % [n_seen, rotors.size()], 100.0, w - 10.0, 23.0)
	var margin := 18.0
	var cols := 2
	var gap := 10.0
	var cw := (w - 2.0 * margin - gap) / 2.0
	var chh := 108.0
	var gtop := 84.0
	var per_page := 6
	var start_idx := museum_page * per_page
	for k in range(per_page):
		var ri := start_idx + k
		if ri >= rotors.size():
			break
		var r: Dictionary = rotors[ri]
		var col := k % cols
		var row := k / cols
		var rect := Rect2(margin + float(col) * (cw + gap), gtop + float(row) * (chh + 8.0), cw, chh)
		var open := _rotor_unlocked(r)
		buttons["rotor:" + str(ri)] = rect
		_panel(rect, WOOD if open else Color(BG2, 0.8), WOOD_HI2 if open else Color(WOOD_HI, 0.5), 1.0)
		if open:
			# small wheel icon
			var cc := Vector2(rect.position.x + 30.0, rect.position.y + 32.0)
			draw_circle(cc, 19.0, BRASS_DK)
			draw_circle(cc, 15.0, WOOD)
			draw_arc(cc, 19.0, 0.0, TAU, 28, BRASS, 1.5, true)
			draw_string(font_display, Vector2(cc.x - 14.0, cc.y + 5.0), str(r.get("id", "")).substr(0, 2), HORIZONTAL_ALIGNMENT_CENTER, 28.0, 11, BRASS_HI)
			var dn := str(r.get("name", ""))
			if dn.begins_with("THE "):
				dn = dn.substr(4)
			draw_string(font_bold, Vector2(rect.position.x + 56.0, rect.position.y + 26.0), dn, HORIZONTAL_ALIGNMENT_LEFT, cw - 60.0, 10.5, CREAM)
			draw_string(font_mono, Vector2(rect.position.x + 56.0, rect.position.y + 41.0), "RING " + str(r.get("ring", "A")), HORIZONTAL_ALIGNMENT_LEFT, cw - 62.0, 7.5, BRASS)
			draw_string(font_mono, Vector2(rect.position.x + 10.0, rect.position.y + 70.0), str(r.get("bench", "")).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, cw - 20.0, 7.5, MUTED)
			draw_string(font_mono, Vector2(rect.position.x + 10.0, rect.position.y + 94.0), "TAP TO OPEN  >" , HORIZONTAL_ALIGNMENT_LEFT, cw - 20.0, 7.5, BRASS)
		else:
			var cc2 := Vector2(rect.position.x + 30.0, rect.position.y + 32.0)
			draw_circle(cc2, 19.0, Color(WOOD_HI, 0.8))
			draw_arc(cc2, 19.0, 0.0, TAU, 28, Color(DIM, 0.7), 1.5, true)
			draw_string(font_display, Vector2(cc2.x - 14.0, cc2.y + 5.0), str(r.get("id", "")), HORIZONTAL_ALIGNMENT_CENTER, 28.0, 10, DIM)
			draw_string(font_bold, Vector2(rect.position.x + 56.0, rect.position.y + 30.0), "UNSEEN", HORIZONTAL_ALIGNMENT_LEFT, cw - 62.0, 11, DIM)
			draw_string(font_mono, Vector2(rect.position.x + 10.0, rect.position.y + 72.0), "SOLVE AN INTERCEPT", HORIZONTAL_ALIGNMENT_LEFT, cw - 20.0, 7, DIM)
			draw_string(font_mono, Vector2(rect.position.x + 10.0, rect.position.y + 86.0), "CARRYING THIS ROTOR", HORIZONTAL_ALIGNMENT_LEFT, cw - 20.0, 7, DIM)
	var pag_y := gtop + 3.0 * (chh + 8.0) + 4.0
	_button("museum_prev", Rect2(margin, pag_y, 74.0, 30.0), "< PREV", "ghost", 8.5, true)
	draw_string(font_mono, Vector2(0, pag_y + 19.0), "PLATE %d / 2" % (museum_page + 1), HORIZONTAL_ALIGNMENT_CENTER, w, 8.5, MUTED)
	_button("museum_next", Rect2(w - margin - 74.0, pag_y, 74.0, 30.0), "NEXT >", "ghost", 8.5, true)
	var by := minf(h - 60.0, pag_y + 44.0)
	_button("title", Rect2(42.0, by, w - 84.0, 34.0), "TITLE", "secondary", 9, true)


func _draw_rotor_detail(w: float, h: float, ri: int) -> void:
	var r: Dictionary = rotors[ri]
	_draw_small_back("museum_list", "< MUSEUM", 16.0, 14.0)
	_draw_title_header(w, str(r.get("name", "")), "ROTOR %s / RING %s / %s" % [str(r.get("id", "")), str(r.get("ring", "A")), str(r.get("bench", "")).to_upper()], 100.0, w - 10.0, 21.0)
	var margin := 22.0
	var card := Rect2(margin, 84.0, w - 2.0 * margin, minf(h - 200.0, 380.0))
	_panel(card, WOOD, WOOD_HI2, 1.0)
	var cc := Vector2(w * 0.5, card.position.y + 100.0)
	draw_circle(cc, 68.0, BRASS_DK)
	draw_circle(cc, 58.0, WOOD)
	draw_arc(cc, 68.0, 0.0, TAU, 56, BRASS_HI, 2.2, true)
	draw_arc(cc, 52.0, 0.0, TAU, 48, Color(BRASS, 0.6), 1.2, true)
	for t in range(26):
		var a := TAU * float(t) / 26.0
		draw_line(cc + Vector2(cos(a), sin(a)) * 54.0, cc + Vector2(cos(a), sin(a)) * 64.0, Color(BRASS_HI if t % 2 == 0 else BRASS, 0.85), 1.4)
	draw_string(font_display, Vector2(cc.x - 40.0, cc.y + 18.0), str(r.get("id", "")), HORIZONTAL_ALIGNMENT_CENTER, 80.0, 42, BRASS_HI)
	draw_string(font_mono, Vector2(cc.x - 40.0, cc.y + 38.0), "RING " + str(r.get("ring", "A")), HORIZONTAL_ALIGNMENT_CENTER, 80.0, 8, MUTED)
	var x := card.position.x + 18.0
	var max_w := card.size.x - 36.0
	var y := cc.y + 92.0
	draw_string(font_mono, Vector2(x, y), "WIRING ALPHABET", HORIZONTAL_ALIGNMENT_LEFT, max_w, 8, BRASS)
	y += 16.0
	draw_rect(Rect2(x, y - 2.0, max_w, 24.0), Color(PAPER, 0.92), true)
	draw_string(font_mono, Vector2(x + 5.0, y + 14.0), str(r.get("wiring", "")), HORIZONTAL_ALIGNMENT_CENTER, max_w - 10.0, 12, INK)
	y += 38.0
	draw_string(font_mono, Vector2(x, y), "PROVENANCE", HORIZONTAL_ALIGNMENT_LEFT, max_w, 8, BRASS)
	y += 15.0
	_draw_wrapped(str(r.get("note", "")), Vector2(x, y), font_body, 11, CREAM, max_w, 15.5)
	var by := h - 88.0
	_button("museum_list", Rect2(42.0, by, w - 84.0, 36.0), "BACK TO MUSEUM", "primary", 11, false)
	_button("title", Rect2(42.0, by + 44.0, w - 84.0, 30.0), "TITLE", "ghost", 9, true)


# ------------------------------------------------------------------ settings
func _draw_settings(w: float, h: float) -> void:
	_draw_bg(w, h)
	_draw_small_back("back_settings", "< TITLE", 16.0, 14.0)
	_draw_title_header(w, "SETTINGS", "ONE SMALL ROOM ABOVE THE CAFE")
	var margin := 22.0
	var card := Rect2(margin, 86.0, w - 2.0 * margin, 250.0)
	_panel(card, WOOD, WOOD_HI2, 1.0)
	var y := card.position.y + 20.0
	_button("sound", Rect2(card.position.x + 16.0, y, card.size.x - 32.0, 38.0), "SOUND / " + ("ON" if _sound_on() else "OFF"), "secondary", 10, true)
	y += 50.0
	if reset_armed_t > 0.0:
		_button("erase", Rect2(card.position.x + 16.0, y, card.size.x - 32.0, 38.0), "TAP AGAIN TO ERASE EVERYTHING", "danger", 9.5, true)
	else:
		_button("erase", Rect2(card.position.x + 16.0, y, card.size.x - 32.0, 38.0), "ERASE PROGRESS", "ghost", 9.5, true)
	y += 50.0
	draw_string(font_mono, Vector2(card.position.x + 16.0, y), "SAVE DATA STAYS ON THIS DEVICE", HORIZONTAL_ALIGNMENT_LEFT, card.size.x - 32.0, 8, BRASS)
	y += 16.0
	_draw_wrapped("Your ledger, daily telegrams and rotor museum are stored in one local file. Erasing cannot be undone.", Vector2(card.position.x + 16.0, y), font_body, 10, MUTED, card.size.x - 32.0, 14.0)
	var info := Rect2(margin, card.position.y + card.size.y + 14.0, w - 2.0 * margin, 150.0)
	_panel(info, Color(WOOD, 0.65), WOOD_HI2, 1.0)
	var iy := info.position.y + 20.0
	draw_string(font_mono, Vector2(info.position.x + 14.0, iy), "THREE PAGES / VERSION 1.0", HORIZONTAL_ALIGNMENT_LEFT, info.size.x - 28.0, 8.5, BRASS_HI)
	iy += 18.0
	iy += _draw_wrapped("Every dispatch, rotor, cafe and courier in this app is original fiction. No real organizations, persons or cipher machines are depicted.", Vector2(info.position.x + 14.0, iy), font_body, 10, MUTED, info.size.x - 28.0, 14.5)
	iy += 8.0
	draw_string(font_mono, Vector2(info.position.x + 14.0, iy), "OFFLINE / NO ADS / NO ACCOUNTS", HORIZONTAL_ALIGNMENT_LEFT, info.size.x - 28.0, 7.5, DIM)
	iy += 14.0
	draw_string(font_mono, Vector2(info.position.x + 14.0, iy), "NO ANALYTICS / NO PURCHASES", HORIZONTAL_ALIGNMENT_LEFT, info.size.x - 28.0, 7.5, DIM)
	draw_string(font_mono, Vector2(0, h - 24.0), "COMPILE ERRORS: THREE PAGES", HORIZONTAL_ALIGNMENT_CENTER, w, 8, DIM)


func _roman(n: int) -> String:
	var vals := ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI", "XII"]
	if n >= 1 and n <= vals.size():
		return vals[n - 1]
	return str(n)