class_name Chooser
extends RefCounted
## Choosing a model. A company soon has dozens of versions, so nothing shows
## them all in one list: each family is one line with its best version, the
## most suitable first, and older versions appear only when asked for.

## A field that shows the model in use and opens the choice.
## opt: {segment: market it is for, "" for none; list: models to choose from; none: text for "nobody"; title;
## rate: what makes a model good here, as a function that gives points; says: what these points mean}
static func field(app: App, w: Dictionary, label: String, now: int, opt: Dictionary, done: Callable, help := "") -> Control:
	var m := Rnd.model(w, now)
	var seg: Variant = opt.get("rate", opt.get("segment", ""))
	var b := Ui.button(opt.get("none", "Choose a model") if m.is_empty() else "%s   %s" % [Models.full_name(m), T.dec(worth(m, seg), 0)], func(): open(app, w, now, opt, done))
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text = true
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.set_meta("chooser", label)
	b.draw.connect(func(): Icons.draw(b, "down", Vector2(b.size.x - 27.0, (b.size.y - 18.0) / 2.0), 18.0, Ui.SOFT))
	var out := [Ui.field(label, b, help)]
	var top := best(opt.get("list", usable(w)), seg)
	if (seg is Callable or seg != "") and not m.is_empty() and not top.is_empty() and int(top.id) != now and worth(top, seg) > worth(m, seg) + 0.5:
		out.append(Ui.button("Use {name} instead: +{n}", func(): done.call(int(top.id)), "link", {"name": Models.full_name(top), "n": T.dec(worth(top, seg) - worth(m, seg), 0)}))
	return Ui.col(out, 2)

static func usable(w: Dictionary) -> Array:
	return w.models.filter(func(m): return not m.retired)

static func worth(m: Dictionary, seg: Variant) -> float:
	if seg is Callable:
		return seg.call(m)
	return Models.fit(m, seg) if seg != "" else m.capability

static func best(list: Array, seg: Variant) -> Dictionary:
	var top := {}
	for m in list:
		if top.is_empty() or worth(m, seg) >= worth(top, seg):
			top = m
	return top

## [{name, best, others: the rest, newest first}], the most suitable family first
static func families(list: Array, seg: Variant) -> Array:
	var by := {}
	for m in list:
		by.get_or_add(m.name, []).append(m)
	var out := []
	for name in by:
		var top := best(by[name], seg)
		var rest: Array = by[name].filter(func(m): return int(m.id) != int(top.id))
		rest.reverse()
		out.append({"name": name, "best": top, "others": rest})
	out.sort_custom(func(a, b): return worth(a.best, seg) > worth(b.best, seg))
	return out

static func open(app: App, w: Dictionary, now: int, opt: Dictionary, done: Callable) -> void:
	app.ui_state["chooser"] = ""
	if app._overlay == null:
		app.dialog(opt.get("title", "Choose a model"), func(a: App, b: VBoxContainer): _list(a, w, now, opt, b, func(id): a.close_dialog(); done.call(id)), 780.0)
	else: # from inside a form: the form comes back afterwards
		var form: Callable = app._dialog_build
		app._dialog_build = func(a: App, b: VBoxContainer):
			b.add_child(Ui.button("Back to the form", func(): a._dialog_build = form; a.redraw_dialog(), "link"))
			_list(a, w, now, opt, b, func(id): a._dialog_build = form; done.call(id); a.redraw_dialog())
		app.redraw_dialog()

static func _list(app: App, w: Dictionary, now: int, opt: Dictionary, b: VBoxContainer, take: Callable) -> void:
	var seg: Variant = opt.get("rate", opt.get("segment", ""))
	var list: Array = opt.get("list", usable(w))
	if opt.has("says"):
		b.add_child(Ui.soft(opt.says, {}, 13))
	elif seg is String and seg != "":
		b.add_child(Ui.soft("How well each model suits the market {market}. Customers there expect at least {n}.", {"market": "=" + C.SEGMENTS[seg].name, "n": T.dec(C.SEGMENTS[seg].tech, 0)}, 13))
	if opt.has("none"):
		b.add_child(Ui.button(opt.none, func(): take.call(0), "link"))
	if list.is_empty():
		b.add_child(Ui.para("No model has passed evaluation yet."))
		return
	var all := families(list, seg)
	var newest := 0
	for m in list:
		newest = maxi(newest, int(m.id))
	var most: float = maxf(20.0, worth(all[0].best, seg))
	var rows := Ui.col([], 8)
	for k in all.size():
		var f: Dictionary = all[k]
		var open_: bool = app.ui_state.get("chooser", "") == f.name
		var lines := [_line(w, f.best, seg, now, most, take, "Best choice" if k == 0 else "", int(f.best.id) == newest)]
		if f.others:
			lines.append(Ui.button("Hide older versions" if open_ else "Other versions: {n}", func(): app.ui_state["chooser"] = "" if open_ else f.name; app.redraw_dialog(), "link", {"n": f.others.size()}))
			if open_:
				for m in f.others:
					lines.append(_line(w, m, seg, now, most, take, "", int(m.id) == newest))
		rows.add_child(Ui.panel(lines, 12, 6, Ui.RAISED if k == 0 else Ui.CARD))
	var roll := Ui.scroll(rows)
	roll.custom_minimum_size.y = minf(app.size.y - 260.0, 86.0 * all.size() + 40.0 * (12.0 if app.ui_state.get("chooser", "") != "" else 0.0))
	b.add_child(roll)

static func _line(w: Dictionary, m: Dictionary, seg: Variant, now: int, most: float, take: Callable, mark: String, newest: bool) -> Control:
	var v := worth(m, seg)
	var name := Ui.row([Ui.strong(Models.full_name(m), {}, 15)], 8)
	name.get_child(0).size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	for x in [[mark, Ui.GOOD], ["Newest" if newest else "", Ui.SERIES[1]], ["In use" if int(m.id) == now and seg is String else ("Chosen" if int(m.id) == now else ""), Ui.ACCENT], ["Has a fault" if m.get("known", false) else "", Ui.BAD]]:
		if x[0] != "":
			name.add_child(Ui.chip(x[0], x[1]))
	name.add_child(Ui.space())
	var what := Ui.soft("{kind}, {params}, {date}. {n} units for 1,000 customers.", {"kind": "=" + Ai.CATEGORIES[m.category].name, "params": Models.label_params(m.params), "date": T.day(int(m.day)), "n": T.dec(Models.serve_cost(m), 2)}, 12)
	return Ui.row([Ui.grow(Ui.col([name, what], 0), 2.2), Ui.grow(Ui.meter("", T.dec(v, 0), v / most, Ui.score_color(v / most * 90.0))), Ui.disabled(Ui.button("Use", func(): take.call(int(m.id)), "main" if mark != "" and int(m.id) != now else ""), "That model is already in use." if int(m.id) == now else "")], 12)
