extends Node
## The running game: the clock, the open company and its saves.

signal ticked ## a day passed
signal changed ## something changed: the screens redraw
signal said(text: String, bad: bool) ## a short message for the player
signal opened ## a company was started or loaded
signal alert(news: Dictionary) ## news worth showing at once

const DAYS_PER_SECOND := [0.0, 0.0134, 0.35, 1.0, 3.0] # the first is slow enough to watch a working day
const PACE := {"calm": 0.55, "normal": 1.0, "quick": 2.3} # how fast years pass, from the settings
const LOUD := ["alert", "award", "company", "models", "products", "finance", "research", "data"]

var w := {}
var slot := ""
var speed := 0
var last_speed := 2
var settings := {"lang": "", "autosave": true, "sounds": true, "motion": true, "edge": true, "scale": 0.0, "graphics": "high", "guided": false, "pace": "normal", "music": 0.5, "ambience": 0.6, "folded": [], "nights": true, "stars": [], "all_pages": false}
var data_dir := ""
var _time := 0.0
var _last_news := 0

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--data-dir="):
			data_dir = a.substr(11)
	if data_dir != "":
		Saves.root = data_dir + "/saves"
	else:
		data_dir = OS.get_user_data_dir()
	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(_settings_file())) if FileAccess.file_exists(_settings_file()) else null
	if saved is Dictionary:
		settings.merge(saved, true)
	if settings.lang == "":
		settings.lang = "tr" if OS.get_locale_language() == "tr" else "en"
	T.use(settings.lang)
	if "--check" in OS.get_cmdline_user_args():
		_check.call_deferred()

## SyberAI-Tycoon.exe -- --check --data-dir=<folder>
## Plays two months, saves, loads and compares; writes check.txt and check.png there.
func _check() -> void:
	var out := []
	settings.sounds = false
	var a := World.create({"name": "Check", "seed": 3})
	for i in 60:
		World.tick(a)
	var err := Saves.write("check", a)
	var got := Saves.read("check")
	out.append("save: " + ("ok" if err == "" else err))
	out.append("load: " + ("ok" if got.error == "" and got.w == a else "different"))
	T.use("tr")
	out.append("words: " + ("ok" if T.t("Cash") == "Nakit" else "missing"))
	T.use(settings.lang)
	for i in 20:
		await get_tree().process_frame
	if DisplayServer.get_name() != "headless":
		get_viewport().get_texture().get_image().save_png(data_dir + "/check.png")
	var f := FileAccess.open(data_dir + "/check.txt", FileAccess.WRITE)
	f.store_string("\n".join(out) + "\n")
	f.close()
	get_tree().quit()

func _settings_file() -> String:
	return data_dir + "/settings.json"

func save_settings() -> void:
	DirAccess.make_dir_recursive_absolute(data_dir)
	var f := FileAccess.open(_settings_file(), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(settings, "  "))

func running() -> bool:
	return not w.is_empty()

const BUDGET := [0, 3000, 4000, 5000, 7000] # microseconds of each picture that may go into the simulation, by speed
const REST := 25000 # milliseconds between two automatic saves: at full speed a month is over in seconds

var _today := [] # what is still to be done today
var _next := 0
var _saved := -99999 # when the last automatic save began
var _writer: Thread # writes it, while the game goes on

func _process(delta: float) -> void:
	_written(false)
	if speed == 0 or w.is_empty():
		return
	# a slow computer gets slower days, never a picture that stands still and then jumps
	_time = minf(_time + minf(delta, 0.1) * DAYS_PER_SECOND[speed] * (PACE.get(settings.pace, 1.0) if speed > 1 else 1.0), 1.5)
	var until := Time.get_ticks_usec() + int(BUDGET[speed])
	while true:
		if _today.is_empty():
			if _time < 1.0:
				break
			_time -= 1.0
			_today = World.steps(w)
			_next = 0
		if _go_on(until):
			_evening()
			ticked.emit()
		if speed == 0 or Time.get_ticks_usec() >= until:
			break

## Does what is left of today, until the time is up. True when the day is over.
func _go_on(until := 0) -> bool:
	while _next < _today.size():
		_today[_next].call(w)
		_next += 1
		if until > 0 and Time.get_ticks_usec() >= until and _next < _today.size():
			return false
	_today = []
	_next = 0
	return true

## Nobody sees or saves half a day.
func finish_day() -> void:
	if not _today.is_empty() and running():
		_go_on()
		_evening()

func step() -> void:
	finish_day()
	_today = World.steps(w)
	_next = 0
	_go_on()
	_evening()

func _evening() -> void:
	_announce()
	if w.co.over != "":
		set_speed(0)
	elif settings.autosave and World.is_month_end(int(w.day)) and Time.get_ticks_msec() - _saved > REST:
		_save_quietly()

## An automatic save is written from a copy, beside the game.
func _save_quietly() -> void:
	_written(true)
	_saved = Time.get_ticks_msec()
	var copy: Dictionary = w.duplicate(true)
	_writer = Thread.new()
	_writer.start(Saves.write.bind(slot, copy, "autosave"))

func _written(wait: bool) -> void:
	if _writer != null and (wait or not _writer.is_alive()):
		var err: String = _writer.wait_to_finish()
		_writer = null
		if err != "":
			said.emit(T.t(err), true)

func _announce() -> void:
	var fresh := []
	for n in w.news:
		if int(n.id) <= _last_news:
			break
		fresh.append(n)
	if fresh:
		_last_news = int(fresh[0].id)
	for n in fresh:
		if n.kind in LOUD:
			alert.emit(n)

func set_speed(s: int) -> void:
	speed = clampi(s, 0, 4)
	if speed > 0:
		last_speed = speed
	if running() and w.co.over != "":
		speed = 0
	changed.emit()

## Runs a command's answer: "" worked, anything else says why not.
func act(err: String, done := "") -> bool:
	if err != "":
		said.emit(T.t(err), true)
	elif done != "":
		said.emit(T.t(done), false)
	if running():
		_announce()
	changed.emit()
	return err == ""

func start(opts: Dictionary) -> void:
	w = World.create(opts)
	if w.guide.on:
		Guide.begin(w)
	slot = Saves.slot_name(w.co.name)
	var base := slot
	var n := 2
	while FileAccess.file_exists(Saves.path_of(slot)):
		slot = "%s-%d" % [base, n]
		n += 1
	_begin()
	act(save())

func open(name: String) -> bool:
	_written(true)
	var got := Saves.read(name)
	if got.error != "":
		said.emit(T.t("This game can't be opened, and it has no good backup."), true)
		return false
	w = got.w
	slot = name
	_begin()
	if got.restored != "":
		said.emit(T.t("The save was damaged. The game continues from its latest good backup."), true)
	return true

func _begin() -> void:
	speed = 0
	_time = 0.0
	_today = []
	_next = 0
	_saved = Time.get_ticks_msec()
	_last_news = int(w.news[0].id) if w.news else 0
	opened.emit()
	changed.emit()

func save(note := "") -> String:
	_written(true)
	finish_day()
	return Saves.write(slot, w, note) if running() else ""

func leave() -> void:
	if running():
		act(save())
	w = {}
	slot = ""
	speed = 0
	_today = []
	_next = 0

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if running():
			save()
		get_tree().quit()
