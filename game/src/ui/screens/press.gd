class_name Press
extends RefCounted
## The weekly paper, printed on something that looks like paper.

const PAPER := Color("efe8d8")
const INK := Color("241f18")
const PALE := Color("6d6454")

static var _serif: Font
static var _heavy: Font

static func _fonts() -> void:
	if _serif != null:
		return
	for k in 2:
		var f := SystemFont.new()
		f.font_names = PackedStringArray(["Georgia", "Cambria", "Noto Serif", "Liberation Serif", "Times New Roman", "serif"])
		f.font_weight = [400, 700][k]
		f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
		if k == 0: _serif = f
		else: _heavy = f

static func _say(s: String, vars := {}, size := 15, color := INK, heavy := false) -> Label:
	var l := Ui.para(s, vars, size, color)
	l.add_theme_font_override("font", _heavy if heavy else _serif)
	return l

static func _line(thick := 1.0) -> ColorRect:
	var r := ColorRect.new()
	r.color = INK
	r.custom_minimum_size.y = thick
	return r

static func _post() -> ColorRect: # between two columns
	var r := ColorRect.new()
	r.color = Color(INK, 0.35)
	r.custom_minimum_size.x = 1
	r.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return r

static func paper(app: App, w: Dictionary) -> Control:
	_fonts()
	var g := Gazette.of(w)
	var page := Ui.col([Screens.head("The paper", "Every Sunday in the letter box. It writes about what really happened to you and to the others.")], 16)
	if g.issues.is_empty():
		page.add_child(Ui.section("The first issue is being printed", [Ui.para("It comes at the end of the week.")]))
		return page
	var at: int = clampi(int(app.ui_state.get("issue", 0)), 0, g.issues.size() - 1)
	g.read = maxi(int(g.read), int(g.issues[0].n))
	var i: Dictionary = g.issues[at]
	var sheet := PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", Ui.box(PAPER, 3, Color("cfc5ae"), Vector2(30, 22)))
	sheet.add_child(_sheet(app, w, i, at == 0))
	var older := []
	for k in g.issues.size():
		var x: Dictionary = g.issues[k]
		var h := Gazette.headline(x.pages[0])
		var b := Ui.button(T.t(h[0], h[1]), func(): app.ui_state["issue"] = k; app.redraw(), "main" if k == at else "")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 13)
		b.custom_minimum_size.x = 190
		older.append(Ui.col([Ui.soft(T.day(int(x.day)), {}, 12), b], 2))
	var stack := Ui.section("Earlier issues", older.slice(0, 14))
	stack.custom_minimum_size.x = 236
	stack.size_flags_horizontal = Control.SIZE_SHRINK_END
	stack.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	page.add_child(Ui.row([Ui.grow(sheet), stack], 16))
	return page

static func _sheet(app: App, w: Dictionary, i: Dictionary, newest: bool) -> Control:
	var out := []
	var name := _say("The Weekly Lantern", {}, 46, INK, true)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	out.append(name)
	var top := Ui.row([_say("No. {n}", {"n": int(i.n)}, 13, PALE), _mid(T.day(int(i.day))), _right("Two credits, or a good story")], 10)
	out.append(_line(2.0))
	out.append(top)
	out.append(_line(1.0))
	# the front page story, with the drawing beside it
	var lead: Dictionary = i.pages[0]
	var h := Gazette.headline(lead)
	var b := Gazette.body(lead)
	out.append(_say(h[0], h[1], 34, INK, true))
	var draw := Ui.col([Cartoon.of(i.cartoon), _say(Gazette.CARTOONS[i.cartoon], {}, 13, PALE)], 5)
	out.append(Ui.row([Ui.grow(Ui.col([_say(b[0], b[1], 17), _answer(app, w, i, newest)], 14), 1.15), Ui.grow(draw)], 24))
	out.append(_line())
	# two or three more stories, and what else there was
	var cols := []
	for p in i.pages.slice(1):
		var t := Gazette.headline(p)
		var x := Gazette.body(p)
		cols.append(Ui.grow(Ui.col([_say(t[0], t[1], 19, INK, true), _say(x[0], x[1], 14)], 7)))
	var brief := [_say("In brief", {}, 19, INK, true)]
	for n in i.brief:
		brief.append(_say(n.text, n.vars, 13))
	if i.brief.is_empty():
		brief.append(_say("Nothing. We checked twice.", {}, 13))
	cols.append(Ui.grow(Ui.col(brief, 7), 1.1))
	var row := []
	for k in cols.size():
		if k > 0: row.append(_post())
		row.append(cols[k])
	out.append(Ui.row(row, 16))
	out.append(_line())
	var f: Dictionary = i.facts
	var mail := [_say("Letters to the editor", {}, 17, INK, true)]
	for k in i.letters:
		mail.append(_say("\"" + T.t(Gazette.LETTERS[int(k)], {"company": w.co.name, "founder": w.co.founder}) + "\"", {}, 14))
	var facts := [_say("In figures", {}, 17, INK, true), _say("Best model: {who} with {n} points", {"who": f.best, "n": T.dec(f.cap, 1)}, 14), _say("{company}: {n} customers, {part} of the market", {"company": w.co.name, "n": T.num(f.customers), "part": T.pct(f.share, 1)}, 14),
		_say("The weather: {what}, {t}", {"what": "=" + Site.SKY.get(f.weather, "Cloudy"), "t": T.degrees(f.temp)}, 14)]
	out.append(Ui.row([Ui.grow(Ui.col(mail, 8), 1.5), _post(), Ui.grow(Ui.col(facts, 6))], 18))
	return Ui.col(out, 12)

static func _mid(s: String) -> Label:
	var l := _say(s, {}, 13, PALE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

static func _right(s: String) -> Label:
	var l := _say(s, {}, 13, PALE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return l

## The player may write to the editor when the front page is about them.
static func _answer(_app: App, w: Dictionary, i: Dictionary, newest: bool) -> Control:
	var s: Dictionary = Gazette.STORIES[i.pages[0].id]
	if not s.own or i.pages[0].id == "cat":
		return Ui.gap(1)
	if i.answer != "":
		var good: bool = i.won > 0.0
		return _say("You wrote to them: {how}. {result}", {"how": "=" + Gazette.ANSWERS[i.answer].name, "result": "=" + ("People liked it." if good else "It would have been better to say nothing.")}, 13, Color("2f6b45") if good else Color("9c3626"))
	if not newest:
		return Ui.gap(1)
	var acts := []
	for k in Gazette.ANSWERS:
		var b := Ui.button(Gazette.ANSWERS[k].name, func(): Game.act(Gazette.answer(w, k), "Your letter is in the post."))
		b.tooltip_text = T.t(Gazette.ANSWERS[k].text)
		acts.append(b)
	return Ui.col([_say("Write to the editor", {}, 13, PALE), Ui.flow(acts, 6)], 6)
