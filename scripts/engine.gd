extends RefCounted
## Pure rules for Compile Errors: Three Pages.
## Three brass rotors decode three pages in a ladder: page I through rotor I,
## page II through rotors I-II, page III through rotors I-II-III.

const ALPHABET := "ABCDEFGHIJKLMNOPQRSTUVWXYZ"


static func char_index(c: String) -> int:
	return c.unicode_at(0) - 65


static func index_char(i: int) -> String:
	return ALPHABET.substr(posmod(i, 26), 1)


static func rotor_defs_for(level: Dictionary, rotors_by_id: Dictionary) -> Array:
	var defs: Array = []
	for rid in level.get("rotor_ids", []):
		defs.append(rotors_by_id.get(str(rid), {}))
	return defs


static func decrypt_through(text: String, defs: Array, starts: Array, count: int) -> String:
	var out := PackedStringArray()
	var k := 0
	for i in range(text.length()):
		var ch: String = text.substr(i, 1)
		if ch == " ":
			out.append(" ")
			continue
		var x: int = char_index(ch)
		for r in range(count - 1, -1, -1):
			var def: Dictionary = defs[r]
			var inv: String = str(def.get("inv", ALPHABET))
			var ring_idx: int = char_index(str(def.get("ring", "A")))
			var s: int = int(starts[r])
			var w: int = (s + ring_idx + k) % 26
			var t: int = char_index(inv.substr((x + w) % 26, 1))
			x = posmod(t - w, 26)
		out.append(index_char(x))
		k += 1
	return "".join(out)


static func encrypt_through(text: String, defs: Array, starts: Array, count: int) -> String:
	## Forward path used by tests to prove cipher/plain consistency.
	var out := PackedStringArray()
	var k := 0
	for i in range(text.length()):
		var ch: String = text.substr(i, 1)
		if ch == " ":
			out.append(" ")
			continue
		var x: int = char_index(ch)
		for r in range(count):
			var def: Dictionary = defs[r]
			var wiring: String = str(def.get("wiring", ALPHABET))
			var ring_idx: int = char_index(str(def.get("ring", "A")))
			var s: int = int(starts[r])
			var w: int = (s + ring_idx + k) % 26
			var y: int = char_index(wiring.substr((x + w) % 26, 1)) - w
			x = posmod(y, 26)
		out.append(index_char(x))
		k += 1
	return "".join(out)


static func decrypt_page(cipher_text: String, defs: Array, starts: Array, page_index: int) -> String:
	return decrypt_through(cipher_text, defs, starts, page_index + 1)


static func decrypt_pages(level: Dictionary, rotors_by_id: Dictionary, starts: Array) -> Array:
	var defs: Array = rotor_defs_for(level, rotors_by_id)
	var cipher_pages: Array = level.get("cipher", [])
	var result: Array = []
	for m in range(3):
		var ct: String = str(cipher_pages[m]) if m < cipher_pages.size() else ""
		result.append(decrypt_page(ct, defs, starts, m))
	return result


static func pages_match_plain(level: Dictionary, rotors_by_id: Dictionary, starts: Array) -> bool:
	var plain: Array = level.get("pages", [])
	var got: Array = decrypt_pages(level, rotors_by_id, starts)
	for m in range(3):
		if m >= plain.size() or m >= got.size():
			return false
		if str(got[m]) != str(plain[m]):
			return false
	return true


static func starts_string(starts: Array) -> String:
	var s := ""
	for v in starts:
		s += index_char(int(v))
	return s


static func is_solution(level: Dictionary, starts: Array) -> bool:
	return starts_string(starts) == str(level.get("solution", ""))


static func initial_starts() -> Array:
	return [0, 0, 0]


static func step_rotor(starts: Array, rotor_index: int, delta: int) -> void:
	if rotor_index < 0 or rotor_index >= starts.size():
		return
	starts[rotor_index] = posmod(int(starts[rotor_index]) + delta, 26)


static func bombe_reveal(level: Dictionary, starts: Array) -> int:
	## Set the first wrong rotor to its true window letter; return its index or -1.
	var sol: String = str(level.get("solution", "AAA"))
	for i in range(3):
		if int(starts[i]) != char_index(sol.substr(i, 1)):
			starts[i] = char_index(sol.substr(i, 1))
			return i
	return -1


static func rating(clean: bool) -> String:
	return "CLEAN READ" if clean else "ASSISTED READ"


static func rating_rank(r: String) -> int:
	if r == "CLEAN READ":
		return 2
	if r == "ASSISTED READ":
		return 1
	return 0


static func first_unsolved(levels: Array, solved: Dictionary) -> int:
	for i in range(levels.size()):
		var lv: Dictionary = levels[i]
		if not bool(solved.get(str(int(lv.get("id", i))), false)):
			return i
	return 0


static func first_unsolved_in_chapter(levels: Array, solved: Dictionary, chapter: int) -> int:
	var first_in_ch := -1
	for i in range(levels.size()):
		var lv: Dictionary = levels[i]
		if int(lv.get("chapter", -1)) != chapter:
			continue
		if first_in_ch < 0:
			first_in_ch = i
		if not bool(solved.get(str(int(lv.get("id", i))), false)):
			return i
	return first_in_ch if first_in_ch >= 0 else 0


static func level_by_id(levels: Array, id: int) -> int:
	for i in range(levels.size()):
		if int((levels[i] as Dictionary).get("id", -1)) == id:
			return i
	return -1


static func count_solved(levels: Array, solved: Dictionary) -> int:
	var n := 0
	for lv in levels:
		if bool(solved.get(str(int((lv as Dictionary).get("id", -1))), false)):
			n += 1
	return n


static func format_cipher(ct: String) -> String:
	var letters := ""
	for i in range(ct.length()):
		var ch: String = ct.substr(i, 1)
		if ch != " ":
			letters += ch
	var groups := PackedStringArray()
	var pos := 0
	while pos < letters.length():
		groups.append(letters.substr(pos, 5))
		pos += 5
	return " ".join(groups)


static func page_label(page_index: int) -> String:
	if page_index == 0:
		return "PAGE I"
	if page_index == 1:
		return "PAGE II"
	return "PAGE III"


static func word_contains(text: String, word: String) -> bool:
	if word == "":
		return false
	var i := text.find(word)
	while i >= 0:
		var left_ok: bool = i == 0 or text.substr(i - 1, 1) == " "
		var end_i: int = i + word.length()
		var right_ok: bool = end_i >= text.length() or text.substr(end_i, 1) == " "
		if left_ok and right_ok:
			return true
		i = text.find(word, i + 1)
	return false