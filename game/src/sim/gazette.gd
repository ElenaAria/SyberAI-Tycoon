class_name Gazette
extends RefCounted
## The weekly paper. Every story comes from something that really happened
## between two issues; a quiet week makes a quiet paper.

const KEEP := 45
## weight: how much it belongs on the front page. tone: good, bad or neither for us. own: about our company.
const STORIES := {
	"stage": {"w": 9.0, "tone": 1, "own": true, "heads": ["{company} has grown up", "From small to large: {company}"], "text": "Whoever walked past a few years ago saw a light in one window. Now it says {stage} in the register, and the neighbours ask about parking spaces."},
	"model_best": {"w": 8.5, "tone": 1, "own": true, "heads": ["{model} is the best there is", "The cleverest machine lives at {company}"], "text": "No other model scores higher. \"We are happy,\" says {founder}, who looks as if they hadn't slept since spring."},
	"model": {"w": 5.0, "tone": 1, "own": true, "heads": ["{company} presents {model}", "A new model from {company}"], "text": "It counts better, it writes better, and it apologises less. Whether it is good enough, others will decide."},
	"launch": {"w": 5.5, "tone": 1, "own": true, "heads": ["{product} is here", "What does {product} want from us?"], "text": "{company} has a new product. The first users say it is quick. The second ones ask where the button is."},
	"boom": {"w": 6.5, "tone": 1, "own": true, "heads": ["Everybody wants {company}", "{n} more customers in one week"], "text": "The telephone doesn't stop. Somebody in customer support has learned to eat soup with one hand."},
	"loss": {"w": 6.8, "tone": -1, "own": true, "heads": ["Customers walk away from {company}", "{n} fewer customers in one week"], "text": "Some say it is the price, some say it is the others. {founder} says it is a phase."},
	"round": {"w": 7.0, "tone": 1, "own": true, "heads": ["{n} people use {company}", "One in every street: {n} customers"], "text": "It is a number with many zeros, and behind each of them somebody presses a button in the morning."},
	"outage": {"w": 6.0, "tone": -1, "own": true, "heads": ["Silence from {name}", "{name} was down, and so was the mood"], "text": "For hours, nothing answered. In some offices, people talked to each other. Two weddings are expected."},
	"broke": {"w": 9.5, "tone": -1, "own": true, "heads": ["Is {company} out of money?", "Red figures at {company}"], "text": "Suppliers whisper, banks don't call back. Inside, somebody has written on the coffee machine: one cup each."},
	"hired": {"w": 4.0, "tone": 1, "own": true, "heads": ["{n} new faces at {company}", "{company} is hiring, and how"], "text": "On Monday there was a queue at the reception. By noon everybody had a card, and nobody a chair."},
	"left": {"w": 5.0, "tone": -1, "own": true, "heads": ["Why do people leave {company}?", "{n} farewells at {company}"], "text": "There was cake. There has been a lot of cake lately, says somebody who would like to stay unnamed."},
	"topic": {"w": 3.6, "tone": 1, "own": true, "heads": ["Something was found at {company}", "{topic}, explained by people who know it"], "text": "The laboratory of {company} understands {topic} now. The rest of us need another week."},
	"award": {"w": 3.2, "tone": 1, "own": true, "heads": ["A cup for {company}", "Well done, {company}"], "text": "It is called \"{award}\". The shelf in the hall gets fuller, says the cleaner, who has to dust it."},
	"site": {"w": 4.6, "tone": 1, "own": true, "heads": ["A hall that hums", "{place}: where the machines live"], "text": "It is as large as four football fields of doubt. From outside you hear a deep tone, and the cows don't mind."},
	"show_good": {"w": 6.2, "tone": 1, "own": true, "heads": ["They stood on the chairs", "An evening nobody will forget"], "text": "The hall was full, and at the end it was loud. {company} knows how to turn off the light, and when to turn it on again."},
	"show_bad": {"w": 6.4, "tone": -1, "own": true, "heads": ["An evening somebody would like to forget", "The hall was cold, and so were the hands"], "text": "It began late, and it didn't end early enough. {company} has the better product. The better evening is still to come."},
	"kicked": {"w": 5.2, "tone": -1, "own": true, "heads": ["Shown the door at {rival}", "Too curious: {founder} at {rival}"], "text": "The guest asked and asked. In the end the guide asked too: \"Would you please leave?\""},
	"visit": {"w": 3.4, "tone": 1, "own": true, "heads": ["Coffee with the competition", "{founder} was seen at {rival}"], "text": "They walked through the halls, they nodded, they praised the plants. What was really said, nobody tells us."},
	"star": {"w": 4.8, "tone": 1, "own": true, "heads": ["{persona} has done it again", "Our favourite this week: {persona}"], "text": ""},
	"machines": {"w": 3.8, "tone": -1, "own": true, "heads": ["A colleague made of numbers", "What a machine did at {company}"], "text": ""},
	"ill": {"w": 7.4, "tone": -1, "own": true, "heads": ["Where is {founder}?", "{founder} has to rest"], "text": "The doctor says three weeks. The company says everything goes on as planned. The plan was in the founder's head."},
	"quake": {"w": 9.2, "tone": 0, "own": false, "heads": ["The earth shook", "Twelve seconds"], "text": "Glasses fell, lamps swung, and then it was very quiet. {company} counts its broken things, like everybody here."},
	"flood": {"w": 9.0, "tone": 0, "own": false, "heads": ["The water came at night", "Boots, buckets and a boat"], "text": "Where the car park was, there is a lake. At {company} people carry boxes up the stairs and sing, so as not to swear."},
	"rival_first": {"w": 6.6, "tone": 0, "own": false, "heads": ["{rival} takes the lead", "{model} beats them all"], "text": "With {model}, {rival} has the best model in the world. In other companies the meetings are longer than usual."},
	"rival_gone": {"w": 7.6, "tone": 0, "own": false, "heads": ["{rival} closes its doors", "The light goes out at {rival}"], "text": "The chairs are for sale, the plants can be taken for nothing. Once they wanted to change the world."},
	"rival_new": {"w": 4.4, "tone": 0, "own": false, "heads": ["Somebody new: {rival}", "{rival} wants to join in"], "text": "They have a name, a logo and a coffee machine. The rest, they say, will come."},
	"world": {"w": 5.4, "tone": 0, "own": false, "heads": ["{event}", "The world this week: {event}"], "text": ""},
	"daughter": {"w": 3.7, "tone": 1, "own": true, "heads": ["{name}: small, young, noisy", "The daughter of {company} is learning to walk"], "text": "{name} has a director, four desks and a great deal of confidence. The parents pay the rent."},
	"daughter_gone": {"w": 4.9, "tone": -1, "own": true, "heads": ["{name} is no more", "The end of {name}"], "text": "It had good ideas and no money. {founder} says the family stays together, even when it gets smaller."},
	"cat": {"w": 1.6, "tone": 1, "own": true, "heads": ["The cat that owns {company}", "{cat} doesn't give interviews"], "text": "{cat} sleeps on the warmest server. When we rang, somebody whispered: \"Not now. It has just sat down.\""},
	"quiet_1": {"w": 1.0, "tone": 0, "own": false, "heads": ["Nothing happened", "A week without news"], "text": "We looked everywhere. We called people. Everybody is well, everything works, and we have a page to fill."},
	"quiet_2": {"w": 1.05, "tone": 0, "own": false, "heads": ["Do machines dream?", "Can a machine like soup?"], "text": "We asked six experts and got nine answers. The most honest one: \"I would have to ask it.\""},
	"quiet_3": {"w": 1.1, "tone": 0, "own": false, "heads": ["The price of coffee", "Coffee dearer, programmers sadder"], "text": "It rises again. In offices all over the country, people now count the beans, and somebody has written a program for it."},
	"quiet_4": {"w": 1.15, "tone": 0, "own": false, "heads": ["Grandmother writes with a computer", "She is 91 and has a question"], "text": "She wanted to know how to get a stain out. Now she writes a novel. The computer, she says, is patient, but it has no idea of love."},
	"quiet_5": {"w": 1.2, "tone": 0, "own": false, "heads": ["The longest queue in town", "Why everybody waits"], "text": "Nobody at the end of the queue knew what was at its front. It was the tax office."},
	"quiet_6": {"w": 1.0, "tone": 0, "own": false, "heads": ["A thief brings a bicycle back", "Stolen, and returned with a note"], "text": "It has a new bell, and air in the tyres. The police are looking for him, to say thank you."},
	"quiet_7": {"w": 1.0, "tone": 0, "own": false, "heads": ["He read the whole contract", "Man understands what he signed"], "text": "All 84 pages, with a pencil. He knows now that he has bought the same washing machine twice."},
	"quiet_8": {"w": 1.0, "tone": 0, "own": false, "heads": ["112 pigeons on the town hall", "The mayor counts his pigeons"], "text": "He does it himself, every morning, before the first meeting. It is the part of the day he likes best."},
	"quiet_9": {"w": 1.0, "tone": 0, "own": false, "heads": ["A parrot says the password", "The bird knew everything"], "text": "It belongs to somebody who works in a bank. The bank has changed all the locks, and offered the parrot a contract."},
	"quiet_10": {"w": 1.0, "tone": 0, "own": false, "heads": ["Homework from the machine", "The computer asked back"], "text": "A school class wanted a finished essay. The machine asked whether they had tried it themselves. Two children cried, and one wrote."},
	"quiet_11": {"w": 1.0, "tone": 0, "own": false, "heads": ["The oldest telephone in town", "It still rings"], "text": "Its owner is 84 and never answers. \"Whoever needs me,\" she says, \"knows where the garden is.\""},
	"quiet_12": {"w": 1.0, "tone": 0, "own": false, "heads": ["Chess player loses to his fridge", "Cold, and three moves ahead"], "text": "It has a small screen and a lot of time. He asks for a second game, and has taken out the milk."},
	"rival_model": {"w": 2.4, "tone": 0, "own": false, "heads": ["{rival} has something new", "{model}: worth a look?"], "text": "{rival} sends out {model}. We tried it. It is friendly, it is quick, and it thinks our town is in another country."},
	"deal": {"w": 3.0, "tone": 1, "own": true, "heads": ["A handshake with {client}", "{company} works for {client}"], "text": "The ink is dry. Both sides smile for the picture, and both wonder what exactly is written on page 31."},
	"share": {"w": 2.2, "tone": 0, "own": false, "heads": ["Who is in front? {rival}", "The race goes on, and {rival} leads"], "text": "{part} of all customers are with {rival}. The others say that figures aren't everything. They say it often."},
}
const LETTERS := [
	"I read your paper every week. Could you print larger letters, or shorter words?", "In my day, machines did what they were told. My husband too.", "Your puzzle was wrong again. 7 down can't be \"giraffe\".",
	"I asked {company} a question, and it answered politely. My son should take a course there.", "Why is there never anything about pigeons?", "My neighbour works at {company}. He doesn't tell me anything. Does he tell you?",
	"The picture on page 4 was upside down. It looked better that way.", "If robots do all the work, who complains about it? I would apply.", "Thank you for the recipe. The kitchen will be repainted in May.",
	"I have found a mistake in every issue since 1998. This is a letter of love.", "Is {founder} married? I ask for a friend.", "Please less about computers and more about dancing.",
]
const CARTOONS := {
	"fire": "\"Have you tried to switch it off and on again?\"", "cat": "The new head of research.", "ladder": "It goes up. Nobody asks who is holding the ladder.", "robot": "It wants to know whether you need any help.",
	"rain": "The weather, and our mood.", "rope": "They agree about everything, except who was first.", "chair": "The founder is on holiday. The chair is doing very well.", "moon": "\"The rent is lower here. The way to work is long.\"",
}
const ANSWERS := {
	"thank": {"name": "Say thank you", "text": "Friendly, short and forgotten by Tuesday."},
	"explain": {"name": "Explain it", "text": "With figures. It helps when something went wrong."},
	"joke": {"name": "Make a joke", "text": "Everybody will quote it. For one reason or the other."},
}

static func fresh() -> Dictionary:
	return {"issues": [], "n": 0, "was": {}, "read": 0, "answers": 0}

static func of(w: Dictionary) -> Dictionary:
	return w.get_or_add("gazette", fresh())

## What the paper remembers from one week to the next.
static func _look(w: Dictionary) -> Dictionary:
	var rivals := {}
	for r in w.rivals:
		rivals[r.id] = [r.models[-1].day if r.models else 0, r.alive]
	return {"customers": Products.customers(w), "stage": int(w.co.stage), "staff": w.staff.size(), "left": int(w.stats.get("left", 0)), "models": w.models.size(), "products": Products.live(w).map(func(p): return int(p.id)),
		"topics": w.rnd.done.size(), "awards": w.awards.size(), "sites": Centre.open(w).size(), "rivals": rivals, "broke": w.fin.cash < 0.0, "events": w.events.map(func(e): return e.get("id", 0)), "shows": w.promo.shows.size() if w.has("promo") else 0}

## Everything that happened since then: [{id, vars}], the weightiest first.
static func collect(w: Dictionary, was: Dictionary) -> Array:
	var out := []
	var base := {"company": w.co.name, "founder": w.co.founder}
	var add := func(id: String, vars := {}, more := 0.0) -> void:
		out.append({"id": id, "vars": base.merged(vars), "w": STORIES[id].w + more})
	var since := int(w.day) - 7
	if int(w.co.stage) > int(was.stage):
		add.call("stage", {"stage": "=" + C.STAGES[int(w.co.stage)].name})
	if w.models.size() > int(was.models):
		var m: Dictionary = w.models[-1]
		var top: bool = w.rivals.all(func(r): return not r.alive or r.cap < m.capability)
		add.call("model_best" if top else "model", {"model": Models.full_name(m)})
	for p in Products.live(w):
		if not int(p.id) in was.products:
			add.call("launch", {"product": p.name})
	var now := Products.customers(w)
	var change: float = now - was.customers
	if was.customers > 60.0 and change > was.customers * 0.07:
		add.call("boom", {"n": T.num(change)}, minf(1.5, change / was.customers * 3.0))
	elif was.customers > 200.0 and change < -was.customers * 0.05:
		add.call("loss", {"n": T.num(-change)}, minf(2.0, -change / was.customers * 6.0))
	for n in [1e3, 1e4, 1e5, 1e6, 1e7, 1e8, 1e9]:
		if was.customers < n and now >= n:
			add.call("round", {"n": T.num(n)})
	for o in w.outages:
		if int(o.get("day", -999)) >= since and not out.any(func(x): return x.id == "outage"):
			add.call("outage", {"name": o.name}, minf(1.5, o.get("lost", 0.0) / 1e6))
	if w.fin.cash < 0.0 and not was.broke:
		add.call("broke")
	var more: int = w.staff.size() - int(was.staff)
	if more >= 3 and more > int(was.staff) * 0.09:
		add.call("hired", {"n": more})
	var gone: int = int(w.stats.get("left", 0)) - int(was.left)
	if gone >= 2 and gone > int(was.staff) * 0.06:
		add.call("left", {"n": gone}, minf(2.0, gone / 4.0))
	if w.rnd.done.size() > int(was.topics):
		add.call("topic", {"topic": "=" + C.TOPICS[w.rnd.done[-1]].name})
	if w.awards.size() > int(was.awards):
		var id: String = w.awards.keys()[-1]
		if C.ACHIEVEMENTS.has(id):
			add.call("award", {"award": "=" + C.ACHIEVEMENTS[id].name})
	if Centre.open(w).size() > int(was.sites):
		add.call("site", {"place": Centre.title(w, int(Centre.open(w)[-1].id))})
	if w.has("promo") and w.promo.shows and int(w.promo.shows[0].get("day", -999)) >= since:
		add.call("show_good" if w.promo.shows[0].get("points", 50.0) >= 50.0 else "show_bad")
	var v: Array = w.get("visits", {}).get("log", [])
	if v and int(v[0].day) >= since:
		add.call("kicked" if v[0].out else "visit", {"rival": Rivals.info(v[0].rival).get("name", "")})
	if Persona.active(w) and w.persona.log and int(w.persona.log[0].day) >= since:
		add.call("star", {"persona": w.persona.name, "text": w.persona.log[0].text, "name": w.persona.name})
	var c: Array = w.get("crew", {}).get("log", [])
	if c and int(c[0].day) >= since:
		add.call("machines", {"text": c[0].text, "ai": c[0].ai})
	if w.has("founder") and int(w.founder.down) > int(w.day) + 14:
		add.call("ill")
	for x in w.get("nature", {}).get("log", []):
		if int(x.day) >= since and STORIES.has(x.kind):
			add.call(x.kind, {}, x.get("force", 0.5))
	for d in w.get("daughters", {}).get("list", []):
		if int(d.founded) >= since:
			add.call("daughter", {"name": d.name})
	for d in w.get("daughters", {}).get("past", []):
		if int(d.to) >= since and d.how != "sold":
			add.call("daughter_gone", {"name": d.name})
	for r in w.rivals:
		var had: Array = was.rivals.get(r.id, [])
		if had.is_empty():
			add.call("rival_new", {"rival": r.name})
		elif had[1] and not r.alive:
			add.call("rival_gone", {"rival": r.name})
		elif r.alive and r.models and int(r.models[-1].day) > int(had[0]) and r.cap >= Rnd.best_capability(w) and w.rivals.all(func(q): return q == r or not q.alive or q.cap <= r.cap):
			add.call("rival_first", {"rival": r.name, "model": "%s %s" % [r.models[-1].name, r.models[-1].version]})
		elif r.alive and r.models and int(r.models[-1].day) > int(had[0]):
			add.call("rival_model", {"rival": r.name, "model": "%s %s" % [r.models[-1].name, r.models[-1].version]}, r.cap / 200.0)
	for x in w.transactions:
		if x.get("text", "") == "{client} signed a contract worth {value}." and int(x.day) >= since:
			add.call("deal", {"client": x.vars.client})
			break
	if int(w.day) / 7 % 11 == 7:
		var top := {}
		var most := Market.player_share(w)
		for r in w.rivals:
			var part: float = Market.rival_income(r) / maxf(1.0, Market.world_income(w)) if r.alive else 0.0
			if part > most:
				most = part
				top = r
		if top:
			add.call("share", {"rival": top.name, "part": T.pct(most)})
	for e in w.events:
		if not e.get("id", 0) in was.events:
			var d := Events.info(e)
			add.call("world", {"event": "=" + d.name, "text": d.text})
	if w.get("life", {}).get("cat", {}) and int(w.day) / 7 % 9 == 4:
		add.call("cat", {"cat": w.life.cat.name})
	out.sort_custom(func(a, b): return a.w > b.w)
	return out

static func weekly(w: Dictionary) -> void:
	var g := of(w)
	var was: Dictionary = g.was
	g.was = _look(w)
	if was.is_empty():
		return
	var list := collect(w, was)
	var used := {}
	var pages := []
	for s in list:
		if not used.has(s.id) and pages.size() < 4:
			used[s.id] = true
			pages.append(s)
	for k in 3: # a quiet week still has pages to fill
		if pages.size() < 3:
			g["quiet"] = int(g.get("quiet", int(w.seed) % 12)) + 1
			pages.append({"id": "quiet_%d" % (int(g.quiet) * 5 % 12 + 1), "vars": {"company": w.co.name, "founder": w.co.founder}, "w": 1.0})
	var seen := {}
	var clean := []
	for s in pages:
		if not seen.has(s.id):
			seen[s.id] = true
			clean.append({"id": s.id, "vars": s.vars, "v": (int(g.n) + clean.size()) % 2})
	var brief := []
	for n in w.news:
		if int(n.day) < int(w.day) - 7 or brief.size() >= 6:
			break
		if not brief.any(func(x): return x.text == n.text):
			brief.append({"day": int(n.day), "text": n.text, "vars": n.vars})
	g.n = int(g.n) + 1
	var first := Rnd.best_capability(w)
	var who: String = w.co.name
	for r in w.rivals:
		if r.alive and r.cap > first:
			first = r.cap
			who = r.name
	g.issues.push_front({"n": int(g.n), "day": int(w.day), "pages": clean, "brief": brief, "letters": [(int(g.n) * 5) % LETTERS.size(), (int(g.n) * 5 + 7) % LETTERS.size()], "cartoon": _cartoon(w, clean), "answer": "", "won": 0.0,
		"facts": {"best": who, "cap": snappedf(first, 0.1), "share": snappedf(Market.player_share(w), 0.001), "customers": roundf(Products.customers(w)), "weather": Energy.weather(w.co.region, int(w.day)), "temp": roundf(Energy.outside(w.co.region, int(w.day)))}})
	if g.issues.size() > KEEP:
		g.issues.pop_back()

static func _cartoon(w: Dictionary, pages: Array) -> String:
	var ids := pages.map(func(p): return p.id)
	for x in [["outage", "fire"], ["ill", "chair"], ["boom", "ladder"], ["round", "ladder"], ["machines", "robot"], ["star", "robot"], ["rival_first", "rope"], ["loss", "rain"], ["left", "rain"], ["flood", "rain"], ["cat", "cat"], ["site", "moon"]]:
		if x[0] in ids.slice(0, 2):
			return x[1]
	return CARTOONS.keys()[int(of(w).n) * 3 % CARTOONS.size()]

static func headline(p: Dictionary) -> Array:
	var h: Array = STORIES[p.id].heads
	return [h[int(p.v) % h.size()], p.vars]

## The words below a headline. Some stories quote what somebody else wrote.
static func body(p: Dictionary) -> Array:
	return [p.vars.text if p.vars.has("text") else STORIES[p.id].text, p.vars]

## A letter to the editor about the front page of the newest issue.
static func answer(w: Dictionary, how: String) -> String:
	var g := of(w)
	if g.issues.is_empty() or not ANSWERS.has(how):
		return "There is no paper yet."
	var i: Dictionary = g.issues[0]
	if i.answer != "":
		return "You already wrote to them this week."
	var s: Dictionary = STORIES[i.pages[0].id]
	if not s.own:
		return "The front page isn't about you."
	var x := 0.0
	match how:
		"thank": x = 0.5 if s.tone > 0 else -0.3
		"explain": x = 0.15 if s.tone > 0 else 0.9
		"joke":
			var lucky := R.chance(w, 0.62 if s.tone > 0 else 0.38)
			x = (1.1 if s.tone > 0 else 1.3) if lucky else -1.0
	i.answer = how
	i.won = x
	g.answers = int(g.answers) + 1
	World.fame(w, x)
	Social._mood(w, x * 1.5)
	if g.answers >= 10:
		Progress.award(w, "dear_editor")
	return ""
