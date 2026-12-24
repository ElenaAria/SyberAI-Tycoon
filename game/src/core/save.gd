class_name Saves
extends RefCounted
## Saved games: one SQLite file per game. Business data goes into real tables
## (employees, products, monthly_reports...), so it can be queried with any
## SQLite tool; each row also keeps the full, exact record in `data`.
##
## A save is written to a new file, checked, and only then put in place. The
## files before it stay as backups; a damaged save falls back to the newest
## good backup.

const KEEP := 6
const SCHEMA := 2
## world key -> [table, extra columns]
const LISTS := {
	"staff": ["employees", ["name", "role", "dept", "level", "salary", "morale", "performance"]],
	"candidates": ["candidates", ["name", "role", "level", "ask"]],
	"vacancies": ["vacancies", ["role", "level"]],
	"programs": ["model_programmes", ["name", "version", "size", "stage", "work_done", "compute_done"]],
	"models": ["models", ["name", "version", "size", "params", "category", "arch", "method", "capability", "total", "rep", "day"]],
	"datasets": ["datasets", ["name", "version", "made", "tokens", "accuracy", "diversity", "clean", "labels", "licence", "cost", "archived"]],
	"data_jobs": ["dataset_jobs", ["kind", "set", "work", "done", "money"]],
	"data_offers": ["dataset_offers", ["seller", "tokens", "price"]],
	"runs": ["training_history", ["name", "version", "state", "method", "params", "started", "ended", "cost", "loss", "capability"]],
	"benchmarks": ["benchmark_results", ["model", "name", "version", "day", "kind", "average"]],
	"deployments": ["deployments", ["model", "name", "tier", "speed", "limit", "mode", "cu", "uptime", "latency", "requests"]],
	"outages": ["outages", ["name", "cause", "day", "state", "share", "ended"]],
	"api_stats": ["api_statistics", ["day", "requests", "tokens", "income", "cost", "customers", "uptime", "latency"]],
	"transactions": ["transactions", ["day", "cat", "amount", "text"]],
	"products": ["products", ["name", "segment", "stage", "price", "customers", "satisfaction", "tokens", "income"]],
	"contracts": ["contracts", ["client", "kind", "stage", "value", "due"]],
	"rivals": ["competitors", ["name", "alive", "cash", "staff", "cap", "valuation"]],
	"events": ["world_events", ["kind", "day", "ends"]],
	"news": ["news", ["day", "kind", "text"]],
	"timeline": ["timeline", ["day", "text"]],
	"weeks": ["weekly_figures", ["day", "cash", "mrr", "customers", "share"]],
}
const MAPS := {"depts": ["departments", ["open", "budget", "performance"]], "market": ["market_segments", ["accounts", "unserved", "demand"]]}
## Written for reading with other tools; the game itself keeps these figures in `state`.
const VIEWS := {"hardware": ["hardware_inventory", ["kind", "name", "count", "broken"]], "topics": ["research_progress", ["topic", "state", "points", "day"]], "rooms": ["building_rooms", ["building", "kind", "floor", "team", "m2"]], "furniture": ["building_furniture", ["building", "kind", "floor", "x", "z", "turn", "user"]], "rival_models": ["competitor_models", ["company", "name", "version", "params", "capability", "day"]]}
const REPORTS := ["label", "income", "costs", "profit", "cash", "mrr", "customers", "staff", "valuation"]

static var root := "user://saves"

static func path_of(slot: String) -> String:
	return root + "/" + slot + ".db"

static func slot_name(name: String) -> String:
	var out := ""
	for ch in name.to_lower():
		if ch >= "a" and ch <= "z" or ch >= "0" and ch <= "9":
			out += ch
		elif not out.ends_with("-") and out != "":
			out += "-"
	return out.trim_suffix("-").left(32) if out.trim_suffix("-") != "" else "company"

## Exact to the last digit (JSON text rounds), and unable to carry objects or code.
static func pack(v: Variant) -> PackedByteArray:
	return var_to_bytes(v)

static func unpack(b: Variant) -> Variant:
	return bytes_to_var(b) if b is PackedByteArray else null

static func _open(file: String, read_only := false) -> SQLite:
	var db := SQLite.new()
	db.path = file
	db.verbosity_level = SQLite.QUIET
	db.read_only = read_only
	return db if db.open_db() else null

static func write(slot: String, w: Dictionary, note := "") -> String:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(root + "/backups"))
	var tmp := root + "/" + slot + ".writing.db"
	_remove(tmp)
	var db := _open(tmp)
	if db == null:
		return "The game couldn't be saved: the file can't be written."
	var ok := db.query("BEGIN")
	ok = ok and db.query("CREATE TABLE meta(key TEXT PRIMARY KEY, value TEXT)")
	var d := {"schema": SCHEMA, "world_version": w.version, "company": w.co.name, "day": w.day, "stage": w.co.stage, "cash": w.fin.cash, "valuation": w.co.valuation, "color": w.co.color, "saved_at": Time.get_datetime_string_from_system(true), "note": note, "start": w.cfg.get("start", Era.LAST)}
	for k in d:
		ok = ok and db.query_with_bindings("INSERT INTO meta VALUES(?,?)", [k, str(d[k])])
	ok = ok and db.query("CREATE TABLE state(key TEXT PRIMARY KEY, data BLOB)")
	for k in w:
		if LISTS.has(k) or MAPS.has(k):
			continue
		var v: Variant = w[k]
		if k == "fin":
			v = w.fin.duplicate()
			v.erase("history")
		ok = ok and db.query_with_bindings("INSERT INTO state VALUES(?,?)", [k, pack(v)])
	for k in LISTS:
		ok = ok and _table(db, LISTS[k][0], LISTS[k][1], w[k])
	for k in MAPS:
		ok = ok and _table(db, MAPS[k][0], MAPS[k][1], w[k].values())
	ok = ok and _table(db, "monthly_reports", REPORTS, w.fin.history)
	for k in VIEWS:
		ok = ok and _table(db, VIEWS[k][0], VIEWS[k][1], _view(k, w))
	ok = ok and db.query("COMMIT")
	db.close_db()
	if not ok or _check(tmp) != "":
		_remove(tmp)
		return "The game couldn't be saved. The earlier save is untouched."
	if FileAccess.file_exists(path_of(slot)):
		var stamp := Time.get_datetime_string_from_system().replace(":", "").replace("-", "")
		var back := "%s/backups/%s.%s-%03d.db" % [root, slot, stamp, Time.get_ticks_msec() % 1000]
		if not _move(path_of(slot), back):
			_remove(tmp)
			return "The game couldn't be saved. The earlier save is untouched."
	if not _move(tmp, path_of(slot)):
		return "The game couldn't be saved: the file can't be written."
	var olds := backups(slot)
	for i in range(KEEP, olds.size()):
		_remove(olds[i])
	return ""

static func _view(kind: String, w: Dictionary) -> Array:
	var out := []
	match kind:
		"hardware":
			for k in w.infra.gpus:
				out.append({"kind": "card", "name": C.GPUS[k].name, "count": w.infra.gpus[k], "broken": w.infra.broken.get(k, 0)})
			for k in w.infra.servers:
				out.append({"kind": "server", "name": Ai.SERVERS[k].name, "count": w.infra.servers[k], "broken": 0})
			for s in w.infra.sites:
				out.append({"kind": "building", "name": Ai.SITES[s.kind].name, "count": 1, "broken": 0})
			for x in [["rack", w.infra.racks], ["memory (GB)", w.infra.ram], ["storage (TB)", w.infra.storage], ["fast storage (TB)", w.infra.flash], ["rented computing (CU)", w.infra.cloud], ["reserved computing (CU)", Infra.reserved_cu(w)], ["hosting capacity (CU)", w.infra.edge]]:
				out.append({"kind": x[0], "name": x[0], "count": x[1], "broken": 0})
		"topics":
			for k in w.rnd.progress:
				out.append({"topic": C.TOPICS[k].name, "state": "done" if w.rnd.done.has(k) else ("active" if w.rnd.active == k else "waiting"), "points": w.rnd.progress[k], "day": w.rnd.done_days.get(k, -1)})
		"rooms":
			for b in [[Infra.office(w).name, w.campus]] + w.infra.sites.filter(func(s): return s.has("plan")).map(func(s): return [Ai.SITES[s.kind].name, s.plan]): for r in b[1].rooms:
				out.append({"building": b[0], "kind": Build.ROOMS[r.kind].name, "floor": int(r.floor), "team": r.team, "m2": r.cells.size()})
		"furniture":
			for b in [[Infra.office(w).name, w.campus]] + w.infra.sites.filter(func(s): return s.has("plan")).map(func(s): return [Ai.SITES[s.kind].name, s.plan]): for i in b[1].items:
				out.append({"building": b[0], "kind": Build.ITEMS[i.kind].name, "floor": int(i.floor), "x": i.x, "z": i.z, "turn": i.rot, "user": i.user})
		"rival_models":
			for r in w.rivals:
				for m in r.models:
					out.append({"company": r.name, "name": m.name, "version": m.version, "params": m.params, "capability": m.capability, "day": m.day})
	return out

static func _table(db: SQLite, table: String, cols: Array, rows: Array) -> bool:
	var defs := cols.map(func(c): return "\"%s\"" % c) # quoted: some names are SQL words
	if not db.query("CREATE TABLE %s(ord INTEGER PRIMARY KEY%s, data BLOB)" % [table, ", " + ", ".join(defs) if defs else ""]):
		return false
	var marks: Array = []
	marks.resize(cols.size() + 2)
	marks.fill("?")
	var sql := "INSERT INTO %s VALUES(%s)" % [table, ",".join(marks)]
	for i in rows.size():
		var row: Array = [i]
		for c in cols:
			var v: Variant = rows[i].get(c)
			row.append(int(v) if v is bool else v)
		row.append(pack(rows[i]))
		if not db.query_with_bindings(sql, row):
			return false
	return true

## Another program (a virus scanner, a backup tool) may hold a new file for a moment: try again.
static func _move(from: String, to: String) -> bool:
	for i in 12:
		if DirAccess.rename_absolute(ProjectSettings.globalize_path(from), ProjectSettings.globalize_path(to)) == OK:
			return true
		OS.delay_msec(25)
	return false

static func _remove(file: String) -> void:
	if FileAccess.file_exists(file):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file))

## "" when the file is a whole, readable save.
static func _check(file: String) -> String:
	return _sure(file).error

## A good file can be read wrongly once, by a busy disk or an unsteady
## processor: only a file that fails every time counts as damaged.
static func _sure(file: String) -> Dictionary:
	var got := {}
	for i in 4:
		got = _read(file)
		if got.error == "" or got.error == "missing":
			break
		OS.delay_msec(40 * (i + 1))
	return got

static func _read(file: String) -> Dictionary:
	var f := FileAccess.open(file, FileAccess.READ)
	if f == null:
		return {"error": "missing"}
	var head := f.get_buffer(15).get_string_from_ascii()
	f.close()
	if head != "SQLite format 3":
		return {"error": "not a saved game"}
	var db := _open(file, true)
	if db == null:
		return {"error": "unreadable"}
	var out := {"error": "", "w": {}}
	if not db.query("PRAGMA quick_check") or db.query_result.is_empty() or db.query_result[0].values()[0] != "ok":
		db.close_db()
		return {"error": "damaged"}
	var w := {}
	if not db.query("SELECT key, data FROM state"):
		db.close_db()
		return {"error": "damaged"}
	for r in db.query_result:
		w[r.key] = unpack(r.data)
	var tables := {}
	if db.query("SELECT name FROM sqlite_master WHERE type = 'table'"):
		for r in db.query_result:
			tables[r.name] = true
	for k in LISTS:
		if tables.has(LISTS[k][0]): # an older save doesn't have every table
			w[k] = _rows(db, LISTS[k][0])
	for k in MAPS:
		w[k] = {}
		for r in _rows(db, MAPS[k][0]):
			if r is Dictionary and r.has("id"):
				w[k][r.id] = r
	if w.get("fin") is Dictionary:
		w.fin.history = _rows(db, "monthly_reports")
	db.close_db()
	for k in w:
		if w[k] == null or (w[k] is Array and w[k].has(null)):
			return {"error": "damaged"}
	var wrong := World.validate(w)
	if wrong != "":
		return {"error": wrong}
	out.w = w
	return out

static func _rows(db: SQLite, table: String) -> Array:
	var out := []
	if db.query("SELECT data FROM %s ORDER BY ord" % table):
		for r in db.query_result:
			out.append(unpack(r.data))
	return out

## {w, error, restored}: restored names the backup that was used instead of a damaged save.
static func read(slot: String) -> Dictionary:
	var got := _sure(path_of(slot))
	if got.error == "":
		return {"w": World.migrate(got.w), "error": "", "restored": ""}
	for b in backups(slot):
		var old := _sure(b)
		if old.error == "":
			if FileAccess.file_exists(path_of(slot)):
				DirAccess.rename_absolute(ProjectSettings.globalize_path(path_of(slot)), ProjectSettings.globalize_path(path_of(slot) + ".damaged"))
			DirAccess.copy_absolute(ProjectSettings.globalize_path(b), ProjectSettings.globalize_path(path_of(slot)))
			return {"w": World.migrate(old.w), "error": "", "restored": b.get_file()}
	return {"w": {}, "error": got.error, "restored": ""}

static func meta(file: String) -> Dictionary:
	var db := _open(file, true) if FileAccess.file_exists(file) else null
	if db == null:
		return {}
	var out := {}
	if db.query("SELECT key, value FROM meta"):
		for r in db.query_result:
			out[r.key] = r.value
	db.close_db()
	return out

## Every saved game, the latest first: [{slot, company, day, stage, ...}]
static func list() -> Array:
	var out := []
	var dir := DirAccess.open(root)
	if dir == null:
		return out
	for f in dir.get_files():
		if f.ends_with(".db") and not f.ends_with(".writing.db"):
			var m := meta(root + "/" + f)
			m["slot"] = f.trim_suffix(".db")
			m["time"] = FileAccess.get_modified_time(root + "/" + f)
			out.append(m)
	out.sort_custom(func(a, b): return a.time > b.time)
	return out

static func backups(slot: String) -> Array:
	var out := []
	var dir := DirAccess.open(root + "/backups")
	if dir != null:
		for f in dir.get_files():
			if f.begins_with(slot + ".") and f.ends_with(".db"):
				out.append(root + "/backups/" + f)
	out.sort()
	out.reverse()
	return out

static func restore(slot: String, backup: String) -> String:
	var got := _sure(backup)
	if got.error != "":
		return "That backup is damaged."
	return write(slot, World.migrate(got.w), "restored")

static func remove(slot: String) -> void:
	DirAccess.rename_absolute(ProjectSettings.globalize_path(path_of(slot)), ProjectSettings.globalize_path(root + "/backups/" + slot + ".deleted.db"))
