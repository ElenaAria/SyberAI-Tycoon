class_name Chat
extends RefCounted
## A conversation with one of the company's models, next to what the strongest
## rival would say.

static func talk(app: App, w: Dictionary, id: int) -> Control:
	var m := Rnd.model(w, id)
	if m.is_empty() or m.retired:
		return Studio.registry(app, w)
	var logs: Dictionary = app.ui_state.get_or_add("chat", {})
	var log: Array = logs.get_or_add(id, [])
	var name := Models.full_name(m)
	var page := Ui.col([Screens.head("A conversation with {model}", "Ask it something. You will hear how good it has become, and sometimes you hear a fault before your customers do.", [Ui.button("About this model", func(): app.go("model", id))], {"model": name})], 16)
	var asks := []
	for k in Talk.ASKS:
		var seen: bool = k in m.get("asked", [])
		var b := Ui.button(Talk.ASKS[k].ask, func():
			var a := Talk.ask(w, id, k)
			log.append({"ask": k, "text": a.text, "vars": a.vars, "level": a.level, "slip": a.slip, "born": Time.get_ticks_msec(), "rival": {}})
			if Persona.active(w): app._sounds.speak(w.persona.pitch, w.persona.temper, clampi(a.text.length() / 5, 5, 20))
			if log.size() > 30: log.pop_front()
			Game.changed.emit())
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 14)
		if seen:
			b.add_theme_color_override("font_color", Ui.SOFT)
		asks.append(b)
	var o := Talk.of(w)
	var left := Ui.section("Questions", [Ui.meter("Judged answers", "%d / %d" % [int(o.rated), Talk.RATINGS], float(o.rated) / Talk.RATINGS, Ui.SERIES[2]), Ui.soft("Say whether an answer was good. {n} judged answers make a small dataset.", {"n": Talk.RATINGS}, 13)] + asks)
	var lines := []
	if log.is_empty():
		lines.append(Ui.soft("It waits. Choose a question."))
	for i in range(log.size() - 1, -1, -1): # the newest on top
		lines.append(_pair(app, w, m, log, log[i]))
	page.add_child(Screens.two(left, Ui.section("Conversation", lines), 0.62))
	return page

static func _bubble(who: Control, name: String, text: Control, color: Color, right := false) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.box(color, 12, Color.TRANSPARENT, Vector2(14, 10)))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_stretch_ratio = 5.0
	p.add_child(Ui.col([Ui.soft(name, {}, 12), text], 2))
	who.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var gap := Ui.grow(Control.new(), 1.0)
	return Ui.row([gap, p, who] if right else [who, p, gap], 10)

static func _pair(app: App, w: Dictionary, m: Dictionary, log: Array, x: Dictionary) -> Control:
	var boss: Dictionary = w.staff.filter(func(e): return e.role == "ceo")[0] if w.staff.any(func(e): return e.role == "ceo") else w.staff[0]
	var out := [_bubble(Ui.face(int(boss.look), 34.0), w.co.founder, Ui.para(Talk.ASKS[x.ask].ask, {}, 15), Color("1d3349"), true),
		_answer(w, m, x)]
	if x.rival:
		out.append(_bubble(Ui.mark(int(x.rival.mark), Color(x.rival.color), 34.0), x.rival.name, Typed.of(T.t(x.rival.text, x.rival.vars), int(x.rival.born)), Color("141a24")))
	var tools := []
	if x == log[-1]:
		if not Talk.rated(m, x.ask):
			for good in [true, false]:
				tools.append(Ui.button("A good answer" if good else "A bad answer", func(): Game.act(Talk.rate(w, int(m.id), x.ask, good), "Noted.")))
		else:
			tools.append(Ui.chip("Judged", Ui.SOFT))
		if x.rival.is_empty():
			tools.append(Ui.button("Ask the strongest rival", func():
				var best := {}
				for r in w.rivals:
					if r.alive and r.models and (best.is_empty() or r.cap > best.cap):
						best = r
				if best:
					var a := Talk.answer(w, best.models[-1], x.ask)
					x.rival = {"name": "%s, %s" % [best.models[-1].name, best.name], "text": a.text, "vars": {"model": best.models[-1].name, "company": best.name}, "born": Time.get_ticks_msec(), "mark": (C.RIVALS + C.GIANTS).find(Rivals.info(best.id)) % 6, "color": Rivals.info(best.id).color}
					Game.changed.emit(), "link"))
		if x.slip:
			tools.append(Ui.chip("That was a fault", Ui.BAD))
		out.append(Ui.row([Ui.gap(0), Ui.flow(tools, 8)], 44))
	return Ui.col(out, 8)

## The model answers: with the character's face and manner, if there is one.
static func _answer(w: Dictionary, m: Dictionary, x: Dictionary) -> Control:
	var text := T.t(x.text, x.vars)
	if not Persona.active(w):
		return _bubble(Ui.mark(int(w.co.mark), Color(w.co.color), 34.0), Models.full_name(m), Typed.of(text, int(x.born)), Color("17212e"))
	if int(x.level) >= 2 and not x.slip: # who can hardly speak has no manner yet
		text = T.t(Persona.opening(w, x.ask)) + " " + text
	var face := Mask.of(w.persona, 46.0)
	face.talking = maxf(0.0, text.length() / 38.0 - (Time.get_ticks_msec() - int(x.born)) / 1000.0)
	return _bubble(face, "%s, %s" % [w.persona.name, Models.full_name(m)], Typed.of(text, int(x.born)), Color("17212e"))
