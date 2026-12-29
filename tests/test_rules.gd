extends SceneTree
## Rules and content verification for Compile Errors: Three Pages.
## Run: godot --headless --path . --script tests/test_rules.gd

const E = preload("res://scripts/engine.gd")
const DATA_PATH := "res://data/levels.json"

var checks := 0
var fails := 0


func check(cond: bool, label: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		if fails <= 30:
			printerr("FAIL ", label)


func _initialize() -> void:
	var f := FileAccess.open(DATA_PATH, FileAccess.READ)
	check(f != null, "data file opens")
	if f == null:
		_finish()
		return
	var parsed = JSON.parse_string(f.get_as_text())
	check(typeof(parsed) == TYPE_DICTIONARY, "data parses")
	var data: Dictionary = parsed
	var rotors: Array = data.get("rotors", [])
	var chapters: Array = data.get("chapters", [])
	var levels: Array = data.get("levels", [])
	var daily: Array = data.get("daily", [])
	var rotors_by_id: Dictionary = {}
	for r in rotors:
		rotors_by_id[str((r as Dictionary).get("id", ""))] = r

	check(rotors.size() == 12, "12 rotors")
	check(chapters.size() == 6, "6 chapters")
	check(levels.size() == 60, "60 campaign intercepts")
	check(daily.size() == 366, "366 daily telegrams")
	check(data.get("meta", {}).get("levels", 0) == 60, "meta levels")
	check(data.get("meta", {}).get("daily", 0) == 366, "meta daily")
	check(data.get("meta", {}).get("rotors", 0) == 12, "meta rotors")

	# Rotor museum integrity
	var used_ids: Dictionary = {}
	var rot_bench: Dictionary = {}
	for r0 in rotors:
		var r: Dictionary = r0
		var rid := str(r.get("id", ""))
		check(rid != "", "rotor id present")
		check(not used_ids.has(rid), "rotor id unique " + rid)
		used_ids[rid] = true
		rot_bench[rid] = str(r.get("bench", ""))
		var wiring := str(r.get("wiring", ""))
		var inv := str(r.get("inv", ""))
		check(wiring.length() == 26, "wiring length " + rid)
		check(inv.length() == 26, "inv length " + rid)
		for i in range(26):
			var ch := wiring.substr(i, 1)
			check(ch >= "A" and ch <= "Z", "wiring char " + rid + " " + str(i))
			check(inv.substr(E.char_index(ch), 1) == E.index_char(i), "inverse consistent " + rid + " " + str(i))
		check(wiring != "ABCDEFGHIJKLMNOPQRSTUVWXYZ", "wiring nontrivial " + rid)
		var ring := str(r.get("ring", ""))
		check(ring.length() == 1 and ring >= "A" and ring <= "Z", "ring letter " + rid)
		check(str(r.get("name", "")) != "", "rotor name " + rid)
		check(str(r.get("note", "")).length() >= 30, "rotor note " + rid)

	# Chapters each hold ten consecutive levels
	for ci in range(chapters.size()):
		var ch: Dictionary = chapters[ci]
		var lv_ids: Array = ch.get("levels", [])
		check(lv_ids.size() == 10, "chapter size " + str(ci))
		for k in range(lv_ids.size()):
			check(int(lv_ids[k]) == ci * 10 + k, "chapter level order " + str(ci) + " " + str(k))
		check(str(ch.get("name", "")) != "", "chapter name " + str(ci))
		check(str(ch.get("subtitle", "")) != "", "chapter subtitle " + str(ci))

	# Campaign dispatches
	for i in range(levels.size()):
		var lv: Dictionary = levels[i]
		check(int(lv.get("id", -1)) == i, "level id " + str(i))
		check(int(lv.get("chapter", -1)) == i / 10, "level chapter " + str(i))
		check(int(lv.get("number", -1)) == i % 10 + 1, "level number " + str(i))
		_validate_puzzle(lv, rotors_by_id, "campaign " + str(i), true)
		for rid in lv.get("rotor_ids", []):
			used_ids[str(rid) + ":campaign"] = true
	# all 12 rotors appear in campaign
	for rid in used_ids.keys():
		if str(rid).ends_with(":campaign"):
			continue
		var present := false
		for lv0 in levels:
			if (lv0 as Dictionary).get("rotor_ids", []).has(rid):
				present = true
		check(present, "rotor appears in campaign " + rid)

	# Daily telegrams
	var keys: Dictionary = {}
	var seen_triples: Dictionary = {}
	for di in range(daily.size()):
		var dv: Dictionary = daily[di]
		var key := str(dv.get("key", ""))
		check(key.length() == 5 and key.substr(2, 1) == "-", "daily key format " + str(di))
		check(not keys.has(key), "daily key unique " + key)
		keys[key] = true
		check(str(dv.get("kind", "")) == "daily", "daily kind " + key)
		var triple := str(dv.get("pages", []))
		check(not seen_triples.has(triple), "daily text unique " + key)
		seen_triples[triple] = true
		_validate_puzzle(dv, rotors_by_id, "daily " + key, false)
	check(keys.has("02-29"), "leap day present")
	check(keys.has("01-01"), "jan 1 present")
	check(keys.has("12-31"), "dec 31 present")

	# Engine helpers
	var st := [0, 0, 0]
	E.step_rotor(st, 0, 1)
	check(int(st[0]) == 1, "step up")
	E.step_rotor(st, 0, -1)
	check(int(st[0]) == 0, "step down")
	E.step_rotor(st, 1, -1)
	check(int(st[1]) == 25, "step wraps negative")
	E.step_rotor(st, 1, 1)
	check(int(st[1]) == 0, "step wraps positive")
	var lv0: Dictionary = levels[0]
	var sol0 := str(lv0.get("solution", "AAA"))
	var hint_starts := E.initial_starts()
	if E.starts_string(hint_starts) == sol0:
		E.step_rotor(hint_starts, 0, 1)
	check(E.rating(true) == "CLEAN READ", "rating clean")
	check(E.rating(false) == "ASSISTED READ", "rating assisted")
	check(E.rating_rank("CLEAN READ") > E.rating_rank("ASSISTED READ"), "rating rank clean > assisted")
	check(E.rating_rank("ASSISTED READ") > E.rating_rank(""), "rating rank assisted > none")
	var revealed: int = E.bombe_reveal(lv0, hint_starts)
	check(revealed >= 0 and revealed <= 2, "bombe reveals a rotor")
	check(E.char_index(sol0.substr(revealed, 1)) == int(hint_starts[revealed]), "bombe sets solution letter")
	E.bombe_reveal(lv0, hint_starts)
	E.bombe_reveal(lv0, hint_starts)
	check(E.starts_string(hint_starts) == sol0, "three bombe presses solve")
	check(E.bombe_reveal(lv0, hint_starts) == -1, "bombe no-op when solved")
	check(E.format_cipher("HE LL O") == "HELLO", "format cipher groups")
	check(E.format_cipher("ABCDEFGHIJ") == "ABCDE FGHIJ", "format cipher 10")
	check(E.format_cipher("ABCDEFGHIJK") == "ABCDE FGHIJ K", "format cipher 11")
	check(E.page_label(0) == "PAGE I" and E.page_label(1) == "PAGE II" and E.page_label(2) == "PAGE III", "page labels")
	check(E.word_contains("AT THE CAFE", "CAFE"), "word_contains true")
	check(not E.word_contains("AT THE CAFETERIA", "CAFE"), "word_contains boundary")
	check(E.first_unsolved(levels, {}) == 0, "first unsolved empty")
	check(E.first_unsolved(levels, {"0": true}) == 1, "first unsolved skips solved")
	check(E.first_unsolved_in_chapter(levels, {}, 3) == 30, "first unsolved in chapter 3")
	var s_all: Dictionary = {}
	for i in range(60):
		s_all[str(i)] = true
	check(E.count_solved(levels, s_all) == 60, "count solved 60")
	check(E.level_by_id(levels, 42) == 42, "level_by_id")

	_finish()


func _validate_puzzle(lv: Dictionary, rotors_by_id: Dictionary, tag: String, full_alt: bool) -> void:
	var pages: Array = lv.get("pages", [])
	var cipher: Array = lv.get("cipher", [])
	var rids: Array = lv.get("rotor_ids", [])
	var sol := str(lv.get("solution", ""))
	check(pages.size() == 3, tag + " three pages")
	check(cipher.size() == 3, tag + " three cipher pages")
	check(rids.size() == 3, tag + " three rotors")
	check(sol.length() == 3, tag + " solution length")
	for ch in sol:
		check(ch >= "A" and ch <= "Z", tag + " solution letter")
	for m in range(3):
		var p := str(pages[m]) if m < pages.size() else ""
		var c := str(cipher[m]) if m < cipher.size() else ""
		check(p.length() >= 5, tag + " page length " + str(m))
		check(c.length() == p.length(), tag + " cipher length " + str(m))
		check(p == p.to_upper(), tag + " page upper " + str(m))
		var pl := 0
		for i in range(p.length()):
			var ch := p.substr(i, 1)
			if ch == " ":
				check(c.substr(i, 1) == " ", tag + " space kept " + str(m))
			else:
				check(ch >= "A" and ch <= "Z", tag + " page letter " + str(m))
				pl += 1
				var cc := c.substr(i, 1)
				check(cc >= "A" and cc <= "Z", tag + " cipher letter " + str(m))
		check(pl >= 6, tag + " page letters " + str(m))
		check(p != c, tag + " not plaintext " + str(m))
	check(str(lv.get("crib", "")).length() >= 3, tag + " crib length")
	var cp := int(lv.get("crib_page", -1))
	check(cp >= 0 and cp <= 2, tag + " crib page index")
	if cp >= 0 and cp <= 2:
		check(E.word_contains(str(pages[cp]), str(lv.get("crib", ""))), tag + " crib in named page")
	var defs: Array = E.rotor_defs_for(lv, rotors_by_id)
	for d in defs:
		check(not (d as Dictionary).is_empty(), tag + " rotor def exists")
	var sol_starts: Array = [E.char_index(sol.substr(0, 1)), E.char_index(sol.substr(1, 1)), E.char_index(sol.substr(2, 1))]
	# Forward encryption matches stored cipher and decrypt returns plain.
	for m in range(3):
		var enc := E.encrypt_through(str(pages[m]), defs, sol_starts, m + 1)
		check(enc == str(cipher[m]), tag + " encrypt page " + str(m))
		var dec := E.decrypt_page(str(cipher[m]), defs, sol_starts, m)
		check(dec == str(pages[m]), tag + " decrypt page " + str(m))
	var all_dec: Array = E.decrypt_pages(lv, rotors_by_id, sol_starts)
	for m in range(3):
		check(str(all_dec[m]) == str(pages[m]), tag + " pages_match " + str(m))
	check(E.pages_match_plain(lv, rotors_by_id, sol_starts), tag + " solved at solution")
	check(E.is_solution(lv, sol_starts), tag + " is_solution")
	# Rotor ladder property: rotor r only touches pages r..2.
	for r in range(3):
		var alt_sol: Array = sol_starts.duplicate()
		alt_sol[r] = posmod(int(sol_starts[r]) + 1, 26)
		var alt_dec: Array = E.decrypt_pages(lv, rotors_by_id, alt_sol)
		for m in range(3):
			if m < r:
				check(str(alt_dec[m]) == str(pages[m]), tag + " upstream rotor " + str(r) + " leaves page " + str(m))
			else:
				check(str(alt_dec[m]) != str(pages[m]), tag + " rotor " + str(r) + " changes page " + str(m))
		check(not E.pages_match_plain(lv, rotors_by_id, alt_sol), tag + " wrong rotor " + str(r) + " fails")
		if full_alt:
			for dlt in range(2, 26):
				var probe: Array = sol_starts.duplicate()
				probe[r] = posmod(int(sol_starts[r]) + dlt, 26)
				var pd: Array = E.decrypt_pages(lv, rotors_by_id, probe)
				var page_changed := false
				for m in range(r, 3):
					if str(pd[m]) != str(pages[m]):
						page_changed = true
				check(page_changed, tag + " unused offset " + str(r) + ":" + str(dlt))


func _finish() -> void:
	print("RESULT checks=%d fails=%d" % [checks, fails])
	quit(1 if fails > 0 else 0)