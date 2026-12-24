class_name Social
extends RefCounted
## What people write about the company, and what it answers. The posts are
## prepared sentences about things that really happened in this company.

const LIFE := 25 # days a post can be answered
const MOST := 40
const NAMES := ["mia_types", "NightOwl42", "grandpa_kemal", "the_real_otto", "lena.codes", "coffee_first", "ByteAndSwitch", "Selin K.", "professor_moss", "ordinary_ali", "tomato_tom", "quietly_angry", "Yuki_draws", "bus_driver_7", "opinion_machine", "Ece from accounting", "sleepy_sam", "one_star_rita", "PixelBaker", "nobody_important"]
## fit: how well each kind of answer suits this post, from -1 to 1
const KINDS := {
	"happy": {"tone": 1, "fit": {"kind": 0.8, "facts": 0.0, "joke": 0.6, "sorry": -0.7}, "texts": ["{product} did my homework, and then explained why I should have done it myself.", "I showed {product} to my mother. Now she shows it to me.", "Three weeks with {product}. I have hobbies again."]},
	"bad": {"tone": -1, "fit": {"kind": 0.3, "facts": 0.3, "joke": -0.6, "sorry": 0.9}, "texts": ["{product} told me to restart my toaster. I asked about taxes.", "Is it only me, or was {product} better last month?", "I pay for {product} and get answers like from my cousin."]},
	"price": {"tone": -1, "fit": {"kind": 0.2, "facts": 0.8, "joke": -0.5, "sorry": 0.1}, "texts": ["{product} costs more than my first car. A month.", "Dear {company}, some of us also eat."]},
	"outage": {"tone": -1, "fit": {"kind": 0.0, "facts": 0.6, "joke": -0.8, "sorry": 1.0}, "texts": ["{product} is down. I had to talk to my colleagues.", "Day one without {product}. We have started to draw on the walls."]},
	"launch": {"tone": 1, "fit": {"kind": 0.5, "facts": 0.7, "joke": 0.4, "sorry": -0.8}, "texts": ["So {company} has something new: {product}. Has anybody tried to break it?", "{product} is out. My weekend is gone."]},
	"rival": {"tone": -1, "fit": {"kind": 0.4, "facts": 0.5, "joke": 0.7, "sorry": -0.6}, "texts": ["{rival} does the same as {company}, only with a nicer logo.", "Who is ahead now, {company} or {rival}? Wrong answers only."]},
	"lead": {"tone": 1, "fit": {"kind": 0.7, "facts": 0.2, "joke": 0.5, "sorry": -0.9}, "texts": ["Say what you want, nobody comes near {company} at the moment."]},
	"boss": {"tone": 0, "fit": {"kind": 0.4, "facts": -0.2, "joke": 0.9, "sorry": -0.3}, "texts": ["I sat next to {founder} on the train. They were asleep on a laptop.", "Does {founder} ever go home?"]},
	"cat": {"tone": 1, "fit": {"kind": 0.7, "facts": -0.4, "joke": 1.0, "sorry": -0.8}, "texts": ["More pictures of {cat}, fewer press releases.", "I don't understand what {company} does, but I would give {cat} my savings."]},
	"robot": {"tone": -1, "fit": {"kind": 0.2, "facts": 0.6, "joke": 0.1, "sorry": 0.7}, "texts": ["My {robot} alphabetised the fridge. The milk is under M. So is the meat.", "Our {robot} said good night to the vacuum cleaner."]},
	"leaver": {"tone": -1, "fit": {"kind": 0.9, "facts": -0.5, "joke": -0.7, "sorry": 0.4}, "texts": ["I used to work at {company}. Ask me anything.", "{name} left {company}. That says a lot, I think."]},
	"hack": {"tone": -1, "fit": {"kind": 0.0, "facts": 0.9, "joke": -1.0, "sorry": 0.8}, "texts": ["Changed my password because of {company}. It is now the name of my dog, like everywhere.", "How safe is my data at {company}? Asking for eleven million friends."]},
	"power": {"tone": -1, "fit": {"kind": 0.1, "facts": 0.9, "joke": -0.4, "sorry": 0.3}, "texts": ["How much electricity does {company} need, and is some left for my kettle?"]},
	"office": {"tone": 1, "fit": {"kind": 0.8, "facts": 0.1, "joke": 0.6, "sorry": -0.7}, "texts": ["Walked past {company} at midnight. The light was on, and somebody waved.", "The new building of {company} looks like a very expensive shoe box. I like it."]},
	"fear": {"tone": -1, "fit": {"kind": 0.6, "facts": 0.7, "joke": -0.7, "sorry": 0.0}, "texts": ["In ten years {company} will do my job. In eleven it will complain about it.", "Everybody is fine with this, yes? Just checking."]},
}
const ANSWERS := {
	"kind": {"name": "Friendly", "lines": ["Thank you, that made somebody here smile.", "Write to us, we would like to hear more.", "We read this aloud in the kitchen."]},
	"facts": {"name": "With facts", "lines": ["Here is how it works, and what it costs, in four sentences.", "Good question. The numbers are on our page, and here are the three that matter.", "We checked: you are partly right. This is what happened."]},
	"joke": {"name": "Funny", "lines": ["Our lawyers asked us not to answer. So: hello.", "We asked the machine. It is still laughing.", "That is a feature. We decided so just now."]},
	"sorry": {"name": "Sorry", "lines": ["You are right, and we are sorry. We are working on it.", "That shouldn't have happened. It is our fault, not yours.", "Sorry. No excuse, only a date: we fix it this week."]},
}
const OWN := {
	"news": {"name": "Talk about a product", "good": 0.62, "reach": 0.05, "text": "Solid. Nobody is excited by it, and nobody is annoyed."},
	"photo": {"name": "A picture from the office", "good": 0.75, "reach": 0.03, "text": "People like to see where things are made. A nice building helps."},
	"cat": {"name": "The cat", "good": 0.9, "reach": 0.07, "text": "It works every time. It is a little embarrassing how well."},
	"joke": {"name": "A joke", "good": 0.5, "reach": 0.11, "text": "Either everybody shares it, or everybody explains it to you."},
	"view": {"name": "An opinion", "good": 0.45, "reach": 0.16, "text": "Half of them love you for it. The other half write longer."},
}
const OWN_WAIT := 6

static func fresh() -> Dictionary:
	return {"followers": 0.0, "mood": 55.0, "posts": [], "sent": -99, "auto": false, "history": [], "best": 0}

static func of(w: Dictionary) -> Dictionary:
	return w.get_or_add("social", fresh())

## How many people write and read there in this year.
static func crowd() -> float:
	return clampf((Era.year - 2004.0) / 10.0, 0.0, 1.0)

## As many as could care about a company like this.
static func most(w: Dictionary) -> float:
	return maxf(500.0, (Products.customers(w) * 0.7 + w.co.reputation * 2600.0) * crowd())

## New followers: the more of them are here already, the fewer are left.
static func _gain(w: Dictionary, n: float) -> void:
	var s := of(w)
	s.followers += n * clampf(1.0 - s.followers / most(w), 0.0, 1.0)

## What it does to the number of customers: a few percent up or down.
static func pull(w: Dictionary) -> float:
	var s: Dictionary = w.get("social", {})
	if s.is_empty() or s.followers < 1.0:
		return 1.0
	return 1.0 + (s.mood - 50.0) / 50.0 * 0.06 * s.followers / (s.followers + 60000.0)

# ---------- what people write ----------

## Things that are worth a post today: [[kind, weight, vars]]
static func topics(w: Dictionary) -> Array:
	var out := []
	var live := Products.live(w)
	if live.is_empty():
		return out
	var p: Dictionary = live[int(w.day) % live.size()]
	var v := {"company": w.co.name, "product": p.name, "founder": w.co.founder}
	out.append(["happy" if p.satisfaction > 62.0 else "bad", 3.0, v])
	if p.satisfaction < 50.0:
		out.append(["bad", 3.0, v])
	if p.price > C.SEGMENTS[p.segment].price * Era.price * 1.25:
		out.append(["price", 3.0, v])
	if int(w.day) - int(p.get("launched", -999)) < 40:
		out.append(["launch", 5.0, v])
	if w.outages.any(func(o): return o.state == "open"):
		out.append(["outage", 12.0, v])
	var alive: Array = w.rivals.filter(func(r): return r.alive)
	if alive:
		var mine := Rnd.best_capability(w)
		if mine >= Market.best_rival_capability(w):
			out.append(["lead", 2.0, v])
		else:
			out.append(["rival", 2.0, v.merged({"rival": alive[int(w.day) % alive.size()].name})])
	out.append(["boss", 0.6 + Founder.of(w).fame / 30.0, v])
	if Life.of(w).cat:
		out.append(["cat", 1.4, v.merged({"cat": Life.of(w).cat.name})])
	for r in Robots.of(w).made:
		if r.sold > 0 and r.flaw:
			out.append(["robot", 4.0, v.merged({"robot": r.name})])
	var gone := Alumni.all(w).filter(func(a): return int(w.day) - int(a.day) < 60 and a.bond < 45.0)
	if gone:
		out.append(["leaver", 3.0, v.merged({"name": gone[-1].name})])
	if int(w.day) - int(Guard.of(w).hit) < 50:
		out.append(["hack", 8.0, v])
	if Infra.cards(w) > 500:
		out.append(["power", 1.0, v])
	if int(w.co.stage) >= 2:
		out.append(["office", 0.8, v])
	if Era.year > 2022.0:
		out.append(["fear", 1.0, v])
	return out

static func write(w: Dictionary, kind := "", vars := {}) -> Dictionary:
	var list := topics(w)
	if kind == "":
		if list.is_empty():
			return {}
		var sum := 0.0
		for x in list: sum += x[1]
		var at := R.f(w) * sum
		for x in list:
			at -= x[1]
			if at <= 0.0:
				kind = x[0]
				vars = x[2]
				break
	var s := of(w)
	var k: Dictionary = KINDS[kind]
	var post := {"id": World.id(w), "day": int(w.day), "kind": kind, "who": R.pick(w, NAMES), "look": R.integer(w, 0, 9999), "text": R.pick(w, k.texts), "vars": vars, "likes": int(3.0 + (s.followers + 400.0) * pow(R.f(w), 3.0) * 0.12), "answer": "", "line": "", "by": "", "end": "", "own": ""}
	s.posts.push_front(post)
	if s.posts.size() > MOST:
		s.posts.pop_back()
	return post

# ---------- what the company answers ----------

static func find(w: Dictionary, id: int) -> Dictionary:
	for p in of(w).posts:
		if int(p.id) == id:
			return p
	return {}

static func open(w: Dictionary, p: Dictionary) -> bool:
	return p.own == "" and p.answer == "" and int(w.day) - int(p.day) <= LIFE

static func _happy(w: Dictionary) -> float:
	var live := Products.live(w)
	return live.reduce(func(a, p): return a + p.satisfaction, 0.0) / live.size() if live else 60.0

## Who writes for the company: the best of marketing and support, or the founder.
static func voice(w: Dictionary) -> Dictionary:
	var best := Founder.person(w)
	var top: float = best.get("skills", {}).get("marketing", 20.0) + Founder.fx(w, "speech") if best else 0.0
	for e in w.staff:
		if e.dept in ["marketing", "support"]:
			var x: float = maxf(e.skills.get("marketing", 0.0), e.skills.get("support", 0.0) * 0.9)
			if x > top:
				top = x
				best = e
	return {"who": best, "skill": top}

static func answer(w: Dictionary, id: int, how: String, by_team := false) -> String:
	var p := find(w, id)
	if p.is_empty() or not open(w, p) or not ANSWERS.has(how):
		return "Nobody reads that any more."
	var s := of(w)
	var v := voice(w)
	var luck: float = KINDS[p.kind].fit[how] + (v.skill - 45.0) / 110.0 + R.normal(w) * (0.32 if how != "joke" else 0.55)
	p.answer = how
	p.line = R.pick(w, ANSWERS[how].lines)
	p.by = v.who.get("name", w.co.founder)
	var loud: float = 0.6 + minf(1.6, p.likes / (s.followers + 500.0) * 8.0)
	if luck > 1.0:
		p.end = "great"
		_mood(w, 5.0 * loud)
		_gain(w, (s.followers * 0.05 + 150.0) * loud * crowd())
		p.likes = int(p.likes * 4.0) + 40
		World.fame(w, 0.4 * loud)
	elif luck > 0.12:
		p.end = "good"
		_mood(w, 1.8 * loud)
		_gain(w, (s.followers * 0.008 + 20.0) * crowd())
	elif luck > -0.45:
		p.end = "flat"
	else:
		p.end = "storm"
		_mood(w, -7.0 * loud)
		_gain(w, s.followers * 0.02)
		p.likes = int(p.likes * 6.0) + 90
		World.fame(w, -1.2 * loud)
		if not by_team:
			World.news(w, "alert", "Everybody talks about our answer, and not kindly.", {})
	return ""

static func _mood(w: Dictionary, x: float) -> void:
	var s := of(w)
	x *= 1.7 * (100.0 - s.mood) / 100.0 if x > 0.0 else 1.7 * s.mood / 100.0 # the last fans are the hardest to win
	s.mood = clampf(s.mood + x, 2.0, 98.0)

static func set_auto(w: Dictionary, on: bool) -> String:
	if on and Staff.members(w, "marketing").is_empty() and Staff.members(w, "support").is_empty():
		return "Nobody in marketing or support could do that."
	of(w).auto = on
	return ""

static func why_not(w: Dictionary, kind: String) -> String:
	var s := of(w)
	if Products.live(w).is_empty():
		return "Nobody knows you yet. Sell something first."
	if int(w.day) - int(s.sent) < OWN_WAIT:
		return "You wrote not long ago. Nobody likes those who write all the time."
	if kind == "cat" and Life.of(w).cat.is_empty():
		return "There is no cat."
	return ""

## Something the company writes itself.
static func send(w: Dictionary, kind: String) -> String:
	if not OWN.has(kind):
		return "Choose something to do."
	var err := why_not(w, kind)
	if err != "":
		return err
	var s := of(w)
	var o: Dictionary = OWN[kind]
	s.sent = int(w.day)
	var v := voice(w)
	var nice: float = (w.campus.fx.get("comfort", 50.0) - 50.0) / 250.0 + Style.beauty(w) * 0.2 if kind == "photo" else 0.0
	var good := R.chance(w, clampf(o.good + (v.skill - 45.0) / 200.0 + nice, 0.08, 0.96))
	var post := write(w, "happy", {})
	var p: Dictionary = R.pick(w, Products.live(w))
	post.merge({"own": kind, "who": w.co.name, "text": {"news": "This week {product} learned something new.", "photo": "The light over our desks at six in the evening.", "cat": "{cat} has approved the new version.", "joke": "Two models walk into a bar. The third one is still training.", "view": "Machines should say that they are machines. Always."}[kind], "vars": {"product": p.name, "cat": Life.of(w).cat.get("name", "")}, "end": "great" if good and R.chance(w, 0.35) else ("good" if good else "storm" if kind in ["joke", "view"] else "flat")}, true)
	var by: float = (s.followers * o.reach + 60.0) * R.between(w, 0.6, 1.5) * crowd()
	_gain(w, by * ({"great": 2.4, "good": 1.0, "flat": 0.2, "storm": 0.9}[post.end]))
	_mood(w, {"great": 5.0, "good": 1.6, "flat": 0.0, "storm": -6.0}[post.end])
	post.likes = int(by * {"great": 9.0, "good": 3.0, "flat": 0.4, "storm": 5.0}[post.end]) + 2
	if post.end == "great" and post.likes > 5000:
		Progress.award(w, "viral")
	return ""

# ---------- time passes ----------

static func daily(w: Dictionary) -> void:
	if crowd() <= 0.0 or Products.live(w).is_empty():
		return
	var s := of(w)
	var goal: float = (Products.customers(w) * 0.09 + w.co.reputation * 60.0) * crowd()
	s.followers = maxf(0.0, s.followers + (goal - s.followers) * (0.012 if goal > s.followers else 0.0012))
	s.mood += (50.0 + (_happy(w) - 60.0) * 0.4 - s.mood) * 0.011 # people forget, the good and the bad
	if R.chance(w, (0.07 + minf(0.23, s.followers / 90000.0)) * crowd()):
		var p := write(w)
		if p and s.auto:
			var best := "kind"
			for k in ANSWERS:
				if KINDS[p.kind].fit[k] > KINDS[p.kind].fit[best]:
					best = k
			answer(w, int(p.id), best if R.chance(w, 0.55) else R.pick(w, ["kind", "facts"]), true) # they do their best
	for p in s.posts:
		if p.own == "" and p.answer == "" and int(w.day) - int(p.day) == LIFE and KINDS[p.kind].tone < 0:
			_mood(w, -0.8) # nobody answered
	if int(w.day) % 30 == 0:
		s.history.append([int(w.day), s.followers, s.mood])
		if s.history.size() > 60:
			s.history.pop_front()
