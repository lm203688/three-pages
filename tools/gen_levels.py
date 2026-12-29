"""Generate all content for Compile Errors: Three Pages.

Deterministic, stdlib only. Produces data/levels.json with:
- 12 fictional brass rotors (wiring permutations, fixed ring letters, museum notes)
- 6 chapters x 10 intercepts = 60 campaign dispatches
- 366 daily telegrams keyed MM-DD (including 02-29)

Cipher: each dispatch has three pages. Page m is passed forward through
rotors 0..m. A rotor with wiring W, fixed ring offset g and window start s
encrypts the k-th letter of a page (0-based, spaces do not advance k) as:
    w = (s + g + k) mod 26
    y = (W[(x + w) mod 26] - w) mod 26
Decryption reverses the rotor order and uses the inverse wiring.
"""
import datetime
import json
import random
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "data" / "levels.json"
ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"

ROTOR_SPECS = [
    ("I", "THE SAUCER", "K", "Cafe table", "A shallow brass wheel rescued from a saucer. Its teeth were cut on a kitchen table and still spin with a faint wobble."),
    ("II", "THE DRAWER WIRE", "D", "Drawer bench", "Folded from a drawer spring. A thin copper key rides every second pin and makes its letters lean."),
    ("III", "THE SUGAR BOWL", "R", "Cafe table", "Hidden under a sugar bowl for one winter. Its ring is worn smooth where a thumb turned it every morning."),
    ("IV", "THE SEVEN MARK COIN", "H", "Coin bench", "Seven punch marks set the wiring. The seventh mark is a check pin that no copyist could agree on."),
    ("V", "THE LEDGER RIBBON", "M", "Archive room", "Cut from a ledger's binding ribbon. Its wheel turns a little heavy and rewards a slow hand."),
    ("VI", "THE COLD CUP", "T", "Window table", "A cup ring rusted one contact. The flaw became a feature: every sixteenth letter takes a detour."),
    ("VII", "THE NYHAVN BELL", "B", "Harbour wall", "Salvaged from a harbor bell box. Its contacts ring in pairs, so no two neighboring letters share a path."),
    ("VIII", "THE PAPERCLIP", "G", "Copy desk", "Bent from a copyist's paperclip. The lightest wheel on the bench and the quickest to hide a vowel."),
    ("IX", "THE MATCHBOX", "P", "Cafe table", "Stored in a matchbox through the wet months. Its letters are plain at the rim and strange in the middle."),
    ("X", "THE THERMOS", "W", "Harbour wall", "Wrapped in a flask sleeve for the night watch. It turns the alphabet half a step ahead of the others."),
    ("XI", "THE COPYIST", "F", "Copy desk", "Rebuilt from three broken wheels by a patient hand. No two pins came from the same machine."),
    ("XII", "THE WINDOW TABLE", "N", "Window table", "The last wheel in the museum and the quietest. Its wiring looks almost orderly until the fifth letter."),
]

CHAPTERS = [
    ("THE CAFE TABLE", "Short lines on a marble tabletop."),
    ("THE DRAWER WIRE", "The table hides a drawer, and the drawer hides a key."),
    ("THE SUGAR BOWL", "Notes folded small and tucked under porcelain."),
    ("THE SEVEN MARKS", "A coin carries the password across the room."),
    ("THE ARCHIVE ROOM", "Ledgers, shelves and the copyist's quiet hand."),
    ("THE LAST DISPATCH", "Three pages that turn a convoy north."),
]

# 60 hand-written dispatches, three pages each, ten per chapter.
DISPATCHES = [
    # Chapter 1 - The Cafe Table
    ("MEET ME", "AT THE CAFE", "AT NINE"),
    ("THE DRAWER", "IS OPEN", "TONIGHT"),
    ("BRING THE", "THREE PAGES", "TO NYHAVN"),
    ("COFFEE FIRST", "THEN THE NOTE", "UNDER THE CUP"),
    ("THE WIRE", "HOLDS A KEY", "IN THE DRAWER"),
    ("READ PAGE ONE", "BEFORE THE BELL", "LEAVE AT ONCE"),
    ("THE SUGAR BOWL", "HAS A NOTE", "FOR THE BOY"),
    ("THE BELL RINGS", "AT HALF PAST", "FIVE TONIGHT"),
    ("KEEP THE CUP", "UPSIDE DOWN", "ON THE SAUCER"),
    ("THREE PAGES", "MORE BEFORE", "MIDNIGHT TRAIN"),
    # Chapter 2 - The Drawer Wire
    ("THE DRAWER WIRE", "IS NOT BROKEN", "IT IS A KEY"),
    ("COUNT THE COFFEE", "CUPS ON THE SHELF", "THERE ARE SEVEN"),
    ("THE COURIER WAITS", "BY THE HARBOUR", "WITH A BLUE COAT"),
    ("FOLD PAGE TWO", "INTO FOUR PARTS", "AND LEAVE IT"),
    ("A SAUCER MARKS", "THE SECOND TABLE", "NEAR THE WINDOW"),
    ("DO NOT SPEAK", "UNTIL THE BELL", "RINGS TWICE"),
    ("THE WHITE PAPER", "WAS TYPED IN", "A SINGLE NIGHT"),
    ("CHECK THE CLOCK", "BEHIND THE BAR", "IT RUNS EARLY"),
    ("KEEP THIS COPY", "UNDER YOUR HAT", "UNTIL NOON"),
    ("THE NEXT TABLE", "HAS A FOLDED", "NEWSPAPER WAITING"),
    # Chapter 3 - The Sugar Bowl
    ("THE SUGAR BOWL", "HOLDS A THIN NOTE", "UNDER THE SPOON"),
    ("STIR THE COFFEE", "TWICE AND COUNT", "THE BUBBLES"),
    ("A GREY BICYCLE", "STOPS BY THE DOOR", "AT SEVEN SHARP"),
    ("THE BOY CARRIES", "A CUP TO TABLE", "FOUR AND WAITS"),
    ("RAIN ON NYHAVN", "COVERS THE SOUND", "OF A TURNED KEY"),
    ("PAGE TWO SAYS", "THE LEDGER MOVES", "AFTER DARK"),
    ("A COAT ON THE", "HOOK BY THE BAR", "HAS A SUGAR NOTE"),
    ("TURN THE CUP", "SO THE HANDLE", "POINTS TO THE DOOR"),
    ("THE WAITER KNOWS", "BUT HE SAYS", "NOTHING AT ALL"),
    ("LEAVE A COIN", "WITH SEVEN MARKS", "ON THE COUNTER"),
    # Chapter 4 - The Seven Marks
    ("THE SEVEN MARK COIN", "IS A PASSWORD", "NOT A PAYMENT"),
    ("THE ARCHIVIST COUNTS", "SEVEN BRASS WHEELS", "ON THE SHELF"),
    ("COPY THE WIRING", "BY CANDLELIGHT", "THEN CHECK TWICE"),
    ("A RED PENCIL", "MARKS THE THIRD", "LINE OF PAGE TWO"),
    ("THE MORNING BOAT", "WAITS PAST THE PIER", "FOR A LAMPLIGHT"),
    ("DO NOT TRUST", "THE LOUD VOICES", "NEAR THE HARBOUR"),
    ("THREE SMALL PAGES", "THREE QUIET TURNS", "ONE CLEAR SENTENCE"),
    ("THE CUP IS COLD", "THE NOTE IS WARM", "THE WHEEL IS TRUE"),
    ("CHECK THE LEDGER", "UNDER THE DATE", "MICHAELMAS EVE"),
    ("SIGN WITH A COIN", "NOT WITH A NAME", "AND WALK SLOWLY"),
    # Chapter 5 - The Archive Room
    ("THE ARCHIVE STOREROOM", "SMELLS OF OLD GLUE", "AND CEDAR WOOD"),
    ("A BLUE LEDGER SITS", "BETWEEN TWO ATLASES", "WITH A CRACKED SPINE"),
    ("THE THIRD DRAWER", "HOLDS A COPY OF", "THE WIRING SHEET"),
    ("COUNT THE BRASS RINGS", "FROM LEFT TO RIGHT", "AND WRITE THEM DOWN"),
    ("A CARDBOARD BOX", "MARKED WITH A STAR", "HIDES THE SECOND KEY"),
    ("THE LAMPLIGHT MOVES", "ALONG THE WALL", "AND STOPS AT THREE"),
    ("READ THE MARGIN", "OF THE LEDGER PAGE", "BEFORE THE SEAL"),
    ("THE HARBOUR BELL", "RINGS WHEN THE WIND", "TURNS TO THE NORTH"),
    ("KEEP THE WHEELS", "OILED AND QUIET", "UNTIL THE MORNING"),
    ("THE COPYIST LEAVES", "BY THE BACK STAIRS", "BEFORE THE BELL"),
    # Chapter 6 - The Last Dispatch
    ("THE LAST DISPATCH ARRIVES", "BY THE NORTH HARBOUR", "AT FIRST LIGHT"),
    ("EVERY PAGE IS READ", "EVERY WHEEL IS TRUE", "THE NOISE IS GONE"),
    ("THE CONVOY TURNS NORTH", "AND THE HARBOUR SINGS", "WITH THREE SHORT BELLS"),
    ("KEEP THE CAFE LAMPS", "BURNING TILL DAWN", "FOR THE ONES WHO RETURN"),
    ("A SMALL BRASS WHEEL", "AND A STEADY HAND", "TURN NOISE INTO MEANING"),
    ("THE WIRE IS QUIET", "THE COFFEE IS WARM", "THE DOOR IS OPEN"),
    ("THANK THE SMALL HANDS", "THAT COPIED THREE PAGES", "BEFORE THE WORLD WOKE"),
    ("SET ALL THREE WHEELS", "TO THE MORNING LIGHT", "AND READ IT HOME"),
    ("THE WINDOW TABLE", "IS SET FOR THREE", "WITH ONE BLUE CUP"),
    ("READ THE THREE PAGES", "KEEP THE CALL SIGN", "TILL MORNING COMES"),
]

OPENERS = [
    "THE CAFE IS OPEN", "A NOTE WAITS", "THE WIRE IS QUIET", "THREE PAGES ARRIVED",
    "THE BELL HAS RUNG", "THE COFFEE IS WARM", "THE DRAWER IS SHUT", "A CUP SITS HERE",
    "THE LAMP IS LIT", "THE RAIN HAS STOPPED", "THE BOAT IS EARLY", "THE LEDGER IS CLOSED",
    "A COIN ON THE TABLE", "THE BOY IS WAITING", "THE CLOCK RUNS FAST", "THE DOOR IS OPEN",
    "THREE WHEELS ARE SET", "A LETTER CAME TODAY", "THE WINDOW IS FOGGED", "THE MORNING IS GRAY",
]
MIDS = [
    "UNDER THE SUGAR BOWL", "BEHIND THE OLD DRAWER", "BESIDE THE BLUE CUP", "INSIDE THE LEDGER",
    "NEAR THE HARBOUR BELL", "PAST THE CORNER HOUSE", "ON THE WINDOW TABLE", "UNDER THE SAUCER",
    "IN THE COAT POCKET", "BY THE BACK STAIRS", "AT THE NORTH PIER", "BETWEEN TWO PAGES",
    "ON THE BRASS TRAY", "UNDER THE NEWSPAPER", "IN THE ARCHIVE ROOM", "BY THE CLOCK TOWER",
    "AT THE CORNER CAFE", "UNDER THE LAMPLIGHT", "IN THE SMALL TIN", "BEHIND THE MIRROR",
]
CLOSERS = [
    "READ IT TWICE", "KEEP IT SAFE", "LEAVE BEFORE NOON", "ACT WITH CARE",
    "REPLY TOMORROW", "WAIT FOR THE BELL", "BRING THREE COPIES", "TELL NO ONE ELSE",
    "COME AT DUSK", "STAY BY THE DOOR", "CHECK EVERY WORD", "FOLD IT SMALL",
    "TURN THE WHEEL", "KEEP THE SIGN", "WALK HOME SLOWLY", "MEET AT SEVEN",
    "SPEAK TO THE BOY", "COUNT TO THREE", "LOOK TO THE NORTH", "TRUST THE PAGES",
]


def cipher_page(text, rotors, solution, page_index):
    """Encrypt one page forward through rotors 0..page_index."""
    out = []
    k = 0
    for ch in text:
        if ch == " ":
            out.append(" ")
            continue
        x = ord(ch) - 65
        for r in range(page_index + 1):
            wiring = rotors[r]["wiring"]
            ring = ord(rotors[r]["ring"]) - 65
            s = ord(solution[r]) - 65
            w = (s + ring + k) % 26
            y = (ord(wiring[(x + w) % 26]) - 65 - w) % 26
            x = y
        out.append(chr(65 + x))
        k += 1
    return "".join(out)


def words_of(text):
    return [w for w in text.split(" ") if w]


def pick_crib(pages, page_index):
    words = words_of(pages[page_index])
    good = [w for w in words if len(w) >= 4]
    if not good:
        good = words
    good.sort(key=lambda w: (-len(w), w))
    return good[0]


def main():
    rng = random.Random(20261229)
    # Rotor wiring permutations: deterministic shuffles, no letter maps to itself.
    rotors = []
    for rid, name, ring, bench, note in ROTOR_SPECS:
        while True:
            perm = list(ALPHABET)
            rng.shuffle(perm)
            if all(perm[i] != ALPHABET[i] for i in range(26)):
                break
        wiring = "".join(perm)
        inv = [""] * 26
        for t, ch in enumerate(wiring):
            inv[ord(ch) - 65] = ALPHABET[t]
        rotors.append({"id": rid, "name": name, "ring": ring, "bench": bench,
                       "wiring": wiring, "inv": "".join(inv), "note": note})

    levels = []
    for idx, pages in enumerate(DISPATCHES):
        assert len(pages) == 3
        for p in pages:
            assert all(("A" <= c <= "Z") or c == " " for c in p), p
        ch = idx // 10
        in_ch = idx % 10
        base = idx % 12
        picks = [(base + 0) % 12, (base + 5) % 12, (base + 9) % 12]
        defs = [rotors[p] for p in picks]
        sol = "".join(ALPHABET[rng.randrange(26)] for _ in range(3))
        cipher = [cipher_page(pages[m], defs, sol, m) for m in range(3)]
        crib_page = min(ch // 2, 2)
        crib = pick_crib(pages, crib_page)
        levels.append({
            "id": idx,
            "kind": "campaign",
            "chapter": ch,
            "number": in_ch + 1,
            "pages": pages,
            "cipher": cipher,
            "rotor_ids": [d["id"] for d in defs],
            "solution": sol,
            "crib": crib,
            "crib_page": crib_page,
        })

    # Daily telegrams: 366 unique triples from curated phrase banks.
    seen = set()
    combos = []
    i = 0
    while len(combos) < 366:
        a = (i * 7 + 3) % len(OPENERS)
        b = (i * 11 + i // 20 + 5) % len(MIDS)
        c = (i * 13 + i // 7 + 9) % len(CLOSERS)
        key = (a, b, c)
        if key not in seen:
            seen.add(key)
            combos.append(key)
        i += 1

    date_keys = []
    d = datetime.date(2026, 1, 1)
    while d.year == 2026:
        date_keys.append(d.strftime("%m-%d"))
        d += datetime.timedelta(days=1)
    date_keys.append("02-29")
    date_keys.sort()
    assert len(date_keys) == 366 and len(set(date_keys)) == 366

    daily = []
    drng = random.Random(19410316)
    for di, key in enumerate(date_keys):
        a, b, c = combos[di]
        pages = [OPENERS[a], MIDS[b], CLOSERS[c]]
        base = (di * 5 + 2) % 12
        picks = [(base + 0) % 12, (base + 4) % 12, (base + 8) % 12]
        defs = [rotors[p] for p in picks]
        sol = "".join(ALPHABET[drng.randrange(26)] for _ in range(3))
        cipher = [cipher_page(pages[m], defs, sol, m) for m in range(3)]
        crib_page = di % 3
        crib = pick_crib(pages, crib_page)
        daily.append({
            "id": "daily-" + key,
            "key": key,
            "kind": "daily",
            "pages": pages,
            "cipher": cipher,
            "rotor_ids": [d_["id"] for d_ in defs],
            "solution": sol,
            "crib": crib,
            "crib_page": crib_page,
        })

    data = {
        "meta": {
            "title": "Compile Errors: Three Pages",
            "version": "1.0",
            "date": "2026-12-29",
            "levels": len(levels),
            "daily": len(daily),
            "rotors": len(rotors),
            "chapters": len(CHAPTERS),
        },
        "rotors": rotors,
        "chapters": [{"id": i, "name": n, "subtitle": s,
                      "levels": [l["id"] for l in levels if l["chapter"] == i]}
                     for i, (n, s) in enumerate(CHAPTERS)],
        "levels": levels,
        "daily": daily,
    }
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(json.dumps(data, ensure_ascii=True, separators=(",", ":")), encoding="utf-8", newline="\n")
    print("wrote", OUT, OUT.stat().st_size, "bytes")
    print("levels", len(levels), "daily", len(daily), "rotors", len(rotors))
    print("sample", levels[0]["pages"], levels[0]["solution"], levels[0]["cipher"])


if __name__ == "__main__":
    main()