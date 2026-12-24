class_name T
extends RefCounted
## Words and numbers in the player's language. English text is its own key;
## res://data/locale/<language>.json maps it to the other language.

const LANGUAGES := {"en": "English", "tr": "Türkçe"}
static var lang := "en"
static var table := {}
static var watch: Variant = null # the tests put a dictionary here to collect texts without a translation

static func use(code: String) -> void:
	lang = code if LANGUAGES.has(code) else "en"
	table = {}
	if lang != "en":
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/locale/%s.json" % lang))
		if parsed is Dictionary:
			table = parsed

## {name} takes a value from vars; a value that starts with "=" is translated too.
static func t(text: String, vars: Dictionary = {}) -> String:
	var s: String = table.get(text, text)
	if watch != null and not table.has(text):
		watch[text] = true
	for k in vars:
		var v := str(vars[k])
		if v.begins_with("="):
			v = t(v.substr(1))
		s = s.replace("{%s}" % k, v)
	if lang == "en" and (s.begins_with("1 ") or s.contains(" 1 ")):
		for one in ["month", "day", "unit", "year", "product", "room", "desk", "epoch", "researcher", "offer", "version", "outage", "card", "setback", "bay"]:
			s = s.replace("1 %ss" % one, "1 " + one) if s.begins_with("1 ") or s.contains(" 1 " + one) else s
	return s

static func _point(s: String) -> String:
	return s.replace(".", ",") if lang == "tr" else s

static func short(n: float, digits := 1) -> String:
	var a := absf(n)
	for u in [[1e12, "T"], [1e9, "B" if lang == "en" else "Mr"], [1e6, "M" if lang == "en" else "Mn"], [1e3, "K" if lang == "en" else "B"]]:
		if a >= u[0] * 0.9995:
			var v: float = n / u[0]
			return _point(("%." + str(digits if absf(v) < 100.0 else 0) + "f") % v) + u[1]
	return _point("%.0f" % n if a >= 10.0 or a == floorf(a) else "%.1f" % n)

## Fictional credits.
static func money(n: float) -> String:
	return ("–" if n < 0.0 and roundf(n) != 0.0 else "") + short(absf(n), 2 if absf(n) >= 1e6 else 1) + " " + C.CURRENCY

## A small amount to the hundredth: the price of a share.
static func price(n: float) -> String:
	return money(n) if absf(n) >= 1000.0 else dec(n, 2) + " " + C.CURRENCY

static func num(n: float) -> String:
	var s := str(int(roundf(absf(n))))
	var out := ""
	for i in s.length():
		if i > 0 and (s.length() - i) % 3 == 0:
			out += "." if lang == "tr" else ","
		out += s[i]
	return ("–" if n <= -0.5 else "") + out

static func dec(n: float, digits := 1) -> String:
	return _point(("%." + str(digits) + "f") % n)

static func pct(part: float, digits := 0) -> String:
	var s := _point(("%." + str(digits) + "f") % (part * 100.0))
	return "%" + s if lang == "tr" else s + "%"

const MONTHS := ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]

static func day(d: int, first := 0) -> String:
	var x := World.date(d, first)
	return "%d %s %d" % [x.day, t(MONTHS[x.month - 1]), x.year]

static func month(d: int) -> String:
	var x := World.date(d)
	return "%s %d" % [t(MONTHS[x.month - 1]), x.year]

## Memory, given in the measures of 2027 and shown as it was called on that day.
static func gb(n: float) -> String:
	if Era.size == 1.0:
		return num(n) + " GB"
	n /= Era.size
	for u in [[1e6, "PB"], [1e3, "TB"], [1.0, "GB"], [1e-3, "MB"]]:
		if n >= u[0] * 0.95:
			var x: float = n / u[0]
			return "%s %s" % [dec(x, 1) if x < 9.95 and absf(x - roundf(x)) > 0.05 else num(x), u[1]]
	return num(n * 1e6) + " KB"

static func tb(n: float, digits := 0) -> String:
	return (num(n) if digits == 0 else dec(n, digits)) + " TB" if Era.size == 1.0 else gb(n * 1000.0)

static func kw(n: float) -> String:
	return "0" if n == 0.0 else (dec(n, 1) if n < 100.0 else num(n))

static func degrees(n: float) -> String:
	return "%s °C" % dec(n, 0)

static func bytes(n: float) -> String:
	for u in [[1e9, "GB"], [1e6, "MB"], [1e3, "KB"]]:
		if n >= u[0]:
			return _point("%.1f" % (n / u[0])) + " " + u[1]
	return "%d B" % int(n)
