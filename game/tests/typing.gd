extends "res://tests/play.gd"
## Whatever is typed or chosen stays: on another page, after a closed dialog,
## while time runs, and without pressing Enter.

func _ready() -> void:
	_options()
	await _founded()
	Game.said.connect(func(x, bad): if bad: print("  said  ", x))
	Game.w.fin.cash = 5e6
	# --- the model form
	await _click("Model development")
	await _click("New model programme")
	await _type(0, "Syber-TrAs")
	Game.w.fin.cash = 5e6
	app.ui_state.design.version = "0.5"
	app.ui_state.design.focus = "education" if Products.segment_open(Game.w, "education") else app.ui_state.design.focus
	var focus: String = app.ui_state.design.focus
	await _click("Dataset studio")
	await _click("Model development")
	await _shot("typing-1-models")
	ok(_all(_root(), []).any(func(n): return n is Button and n.text == "Go on with it"), "the page of the models shows the design that waits")
	await _click("Go on with it")
	ok(_box(0).text == "Syber-TrAs", "the model's name is still there after a look at another page: '%s'" % _box(0).text)
	ok(app.ui_state.design.version == "0.5" and app.ui_state.design.focus == focus, "and so are the choices")
	await _shot("typing-2-design")
	await _write("Longest training, in days", "340")
	await _click("Hiring")
	ok(app.screen == "hiring", "one click leaves the page, even while a number is being typed")
	await _click("Model development")
	await _click("New model programme")
	ok(_box_under("Longest training, in days").text == "340", "a number typed without Enter stays: '%s'" % _box_under("Longest training, in days").text)
	ok(_box(0).text == "Syber-TrAs", "with the name: '%s'" % _box(0).text)
	await _write("Longest training, in days", "360")
	await _click("Start the programme")
	ok(Game.w.programs.size() == 1 and Game.w.programs[0].name == "Syber-TrAs", "one click starts the programme")
	ok(Game.w.programs.size() == 1 and int(Game.w.programs[0].design.max_days) == 360, "with the number typed last")
	await _click("Model development")
	await _click("New model programme")
	ok(_box(0).text == "", "the next model begins with an empty form: '%s'" % _box(0).text)
	await _write(0, "Deneme")
	await _click("Start over")
	ok(_box(0).text == "", "starting over empties the form")
	await _write("Longest training, in days", "200")
	_press(KEY_ENTER)
	await _frames(4)
	_press(KEY_SPACE)
	await _frames(4)
	ok(int(app.ui_state.design.max_days) == 200 and Game.speed > 0, "after Enter the keyboard belongs to the game again")
	Game.set_speed(0)
	await _click("Start over")
	# --- numbers on other pages
	await _click("Finance")
	await _write("Amount", "150000")
	await _click("Dashboard")
	await _click("Finance")
	ok(_box_under("Amount").text == "150000", "the amount of the loan stays: '%s'" % _box_under("Amount").text)
	var debt: int = Game.w.fin.loans.size()
	await _write("Amount", "120.000")
	await _click("Take the loan")
	ok(Game.w.fin.loans.size() == debt + 1 and absf(Game.w.fin.loans[-1].left - 120000.0) < 1.0, "one click borrows what was typed")
	await _click("Hardware")
	await _write("Units rented from the cloud", "7")
	await _click("Dashboard")
	ok(absf(Game.w.infra.cloud - 7.0) < 0.01, "the rented computing is taken over when the page is left: %s" % Game.w.infra.cloud)
	# --- while the game goes on
	await _click("Finance")
	Game.set_speed(3)
	await _write("Amount", "31")
	for i in 5:
		Game.changed.emit()
		await _frames(25)
	ok(_box_under("Amount").text == "31" and _box_under("Amount").has_focus(), "a half-typed number survives while time runs: '%s'" % _box_under("Amount").text)
	await _keys("0000")
	ok(_box_under("Amount").text == "310000", "and typing goes on where it was: '%s'" % _box_under("Amount").text)
	Game.set_speed(0)
	await _click("Model development")
	await _click("New model programme")
	await _write(0, "Kiv")
	Game.changed.emit()
	await _frames(4)
	await _keys("i")
	ok(_box(0).text == "Kivi", "a name as well: '%s'" % _box(0).text)
	# --- dialogs
	await _click("Settings")
	await _frames(5)
	var frame: Control = app._dialog_body.get_parent().get_parent().get_parent()
	ok(get_viewport().get_visible_rect().encloses(frame.get_global_rect()), "the longest dialog fits into the window: %s" % frame.get_global_rect())
	await _shot("typing-4-settings")
	await _click("Close")
	await _click("Dataset studio")
	await _click("New dataset")
	await _write(0, "Ders notları")
	await _click("Close")
	await _click("Dataset studio")
	await _click("New dataset")
	ok(_box(0).text == "Ders notları", "a closed dialog remembers its text: '%s'" % _box(0).text)
	await _write("Size in billion tokens", "3")
	_key(KEY_ESCAPE)
	await _frames(4)
	if app._overlay != null:
		_key(KEY_ESCAPE)
		await _frames(4)
	await _click("New dataset")
	ok(_box_under("Size in billion tokens").text == "3", "also after Escape: '%s'" % _box_under("Size in billion tokens").text)
	await _shot("typing-3-dialog")
	await _click("Start the work")
	ok(Game.w.data_jobs.size() >= 1 and app._overlay == null, "the work starts")
	await _click("New dataset")
	ok(_box(0).text == "", "and the next dataset begins empty: '%s'" % _box(0).text)
	await _click("Close")
	print("every step worked" if failed == 0 else "%d steps failed" % failed)
	get_tree().quit(1 if failed else 0)

func _box(index: int) -> LineEdit:
	var list := _all(_root(), []).filter(func(n): return n is LineEdit and n.name != "Search" and n.is_visible_in_tree())
	return list[index] if index < list.size() else LineEdit.new()

func _box_under(name: String) -> LineEdit:
	for n in _all(_root(), []):
		if n is Label and n.text == T.t(name) and n.is_visible_in_tree():
			for x in _all(n.get_parent(), []):
				if x is LineEdit:
					return x
	return LineEdit.new()

## Clicks into a box, replaces what is there, and doesn't press Enter.
func _write(where: Variant, text: String) -> void:
	var find := func() -> LineEdit: return _box_under(where) if where is String else _box(where)
	await _frames(3)
	var box: LineEdit = find.call()
	if not box.is_inside_tree():
		ok(false, "no box: %s" % where)
		return
	if app._scroll != null and app._scroll.is_ancestor_of(box):
		app._scroll.ensure_control_visible(box)
		await _frames(3)
		box = find.call() # the screen may have been drawn again
	await _at(box.get_global_rect().get_center())
	await _frames(10)
	find.call().select_all()
	await _keys(text)

func _press(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.unicode = 32 if code == KEY_SPACE else 0
		e.pressed = down
		Input.parse_input_event(e)

func _keys(text: String) -> void:
	for c in text:
		var k := InputEventKey.new()
		k.unicode = c.unicode_at(0)
		k.pressed = true
		Input.parse_input_event(k)
		await _frames(1)
	await _frames(2)
