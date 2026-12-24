class_name Crisis
extends RefCounted
## Days on which the player has to decide something uncomfortable. No answer is
## free, and some of them come back weeks later.
## An effect is a table: cost (in units of what the company spends), rep, brand,
## morale, sat, conf (owners), shares (price), leave (people), people
## (applicants), rivals (their capability), work (more work on running programmes).

const DAYS := 12 # to decide; then the last answer is taken
const LIST := {
	"leak": {"name": "The model is on the internet", "text": "Somebody copied {model} and put it on a public server. Thousands have downloaded it since last night.", "options": [
		{"name": "Send the lawyers", "text": "Expensive. Perhaps a court helps, perhaps everybody laughs.", "now": {"cost": 1.2}, "later": [0.5, [40, 90], "The court had the copies of the model removed.", {"rep": 2.0, "brand": 2.0}, "The court can't stop the copies. Now even more people know where to find them.", {"rep": -3.0, "rivals": 0.8}]},
		{"name": "Give it away officially", "text": "If it is out anyway: a gift to the world. Rivals learn from it.", "now": {"rep": 4.0, "brand": 5.0, "rivals": 1.2, "conf": -5.0}},
		{"name": "Say nothing", "text": "Free. Until somebody asks.", "now": {}, "later": [0.4, [15, 50], "Nobody talks about the copied model any more.", {}, "A newspaper asks why customers weren't told about the copied model.", {"rep": -5.0, "sat": -4.0, "shares": -0.05}]}]},
	"found": {"name": "Three want to leave together", "text": "Your people around {person} want to found a company of their own. They tell you before they do it.", "options": [
		{"name": "Pay them more", "text": "They stay. The others hear of it.", "now": {"cost": 0.8, "morale": -2.0}},
		{"name": "Become their first investor", "text": "They go with your blessing, and your money.", "now": {"cost": 1.4, "leave": 2, "rep": 2.0}, "later": [0.4, [200, 400], "The company your people founded was sold. Your share brought good money.", {"cost": -5.0}, "The company your people founded has closed. The money is gone.", {}]},
		{"name": "Wish them luck", "text": "Two desks are empty tomorrow.", "now": {"leave": 2, "morale": -4.0}}]},
	"power": {"name": "A question about electricity", "text": "A journalist wants to know how much electricity your machines use, and where it comes from.", "options": [
		{"name": "Show the figures", "text": "Good, if part of it is your own or clean. Otherwise it hurts.", "now": {"green": 1.0}},
		{"name": "Invite them to see it", "text": "A tour, a helmet and a good lunch.", "now": {"cost": 0.25, "rep": 1.5}},
		{"name": "No comment", "text": "Then the figures will come from somebody else.", "now": {"rep": -1.0}, "later": [0.5, [10, 30], "The article about electricity appeared without us. Nobody read it.", {}, "The article about electricity says that we have something to hide.", {"rep": -3.0, "brand": -2.0}]}]},
	"authors": {"name": "Authors go to court", "text": "Writers say their books are in your training data. They want money, or the model switched off.", "options": [
		{"name": "Agree on a payment", "text": "Expensive, and over.", "now": {"cost": 2.4, "rep": 1.0}},
		{"name": "Pay for books from now on", "text": "Costs less, and others like it.", "now": {"cost": 1.5, "rep": 3.0, "conf": -2.0}},
		{"name": "Fight it out", "text": "You may win. You may also pay for everything.", "now": {"cost": 0.7}, "later": [0.45, [90, 200], "The court decided for us: learning from books is allowed.", {"rep": 2.0, "conf": 5.0, "shares": 0.05}, "The court decided against us. The authors get their money, and the papers their story.", {"cost": 4.0, "rep": -5.0, "shares": -0.08}]}]},
	"tired": {"name": "The team is exhausted", "text": "Lights are on until midnight, and mistakes are getting more. {person} asks how long this will go on.", "options": [
		{"name": "A week off for everybody", "text": "Work stands still, and people come back.", "now": {"morale": 12.0, "work": 0.05, "cost": 0.25}},
		{"name": "A bonus for everybody", "text": "Money helps, for a while.", "now": {"cost": 1.0, "morale": 6.0}},
		{"name": "Only until the next release", "text": "They have heard that before.", "now": {"morale": -7.0}, "later": [0.45, [15, 45], "The team held out, and is proud of it.", {"morale": 5.0}, "Somebody had enough and left without another job.", {"leave": 1, "morale": -4.0}]}]},
	"only_us": {"name": "Only for us", "text": "A corporation offers a lot of money if you stop serving its competitors for a year.", "options": [
		{"name": "Take the money", "text": "The others will find out why they get worse service.", "now": {"cost": -4.0, "sat": -7.0}, "later": [0.4, [30, 90], "Nobody noticed the agreement with the corporation.", {}, "The secret agreement is in the papers. The authorities are asking questions.", {"cost": 1.5, "rep": -6.0, "shares": -0.06}]},
		{"name": "Offer them a service of their own", "text": "Half the money, and nobody is shut out.", "now": {"cost": -1.6, "work": 0.04}},
		{"name": "Everybody is served alike", "text": "It costs nothing, and good customers remember it.", "now": {"rep": 1.5, "sat": 2.0}}]},
	"ministry": {"name": "A letter from the ministry", "text": "They want to read what certain people write to your model. The letter is polite.", "options": [
		{"name": "Give them access", "text": "They pay well for it, and ask you to keep it quiet.", "now": {"cost": -1.8}, "later": [0.4, [40, 120], "Nobody ever heard of the ministry's access.", {}, "It is public now that the ministry reads along. Customers leave in crowds.", {"rep": -9.0, "sat": -12.0, "brand": -8.0, "shares": -0.1}]},
		{"name": "Publish the letter", "text": "Customers cheer. Owners and officials don't.", "now": {"rep": 5.0, "brand": 4.0, "conf": -6.0}},
		{"name": "Refuse politely", "text": "Officials have long memories.", "now": {"rep": 0.5}, "later": [0.55, [30, 90], "The ministry hasn't written again.", {}, "By pure chance the tax office checks all our books this month.", {"cost": 1.2}]}]},
	"answer": {"name": "That answer", "text": "{model} told somebody to put glue on a pizza. Eleven million people have seen the picture.", "options": [
		{"name": "Say sorry and repair it", "text": "Honest, dull and right.", "now": {"cost": 0.4, "rep": 1.0, "sat": -2.0}},
		{"name": "Sell the T-shirt", "text": "People laugh with you, or at you.", "now": {"cost": 0.1}, "later": [0.6, [3, 12], "The T-shirt with the pizza is sold out. Everybody likes a company that can laugh.", {"brand": 7.0, "rep": 1.0}, "Nobody found the T-shirt funny. Somebody had tried the pizza.", {"rep": -5.0, "sat": -4.0}]},
		{"name": "The question was wrong", "text": "It was. But customers don't like to hear that.", "now": {"sat": -7.0, "brand": -3.0}}]},
	"noise": {"name": "The neighbours can't sleep", "text": "The fans of your machines hum day and night. Forty families have signed a letter.", "options": [
		{"name": "Build a wall against the noise", "text": "Quiet from next week on.", "now": {"cost": 0.8, "rep": 1.0}},
		{"name": "Heat their houses", "text": "With the warm air you throw away. They will love the hum.", "now": {"cost": 1.3, "rep": 4.0, "brand": 2.0}},
		{"name": "It is within the limits", "text": "It nearly is.", "now": {"rep": -1.0}, "later": [0.45, [20, 60], "The neighbours got used to the hum.", {}, "The town measured the noise. There is a fine, and a photograph of you.", {"cost": 1.3, "rep": -3.0}]}]},
	"fraud": {"name": "Somebody uses our name", "text": "A call centre sells subscriptions in the name of {company}. Old people have paid for years in advance.", "options": [
		{"name": "Warn everybody, and help them", "text": "Letters, a hotline, and money back.", "now": {"cost": 0.9, "rep": 3.0, "brand": 2.0}},
		{"name": "Call the police", "text": "It is their work, after all.", "now": {"cost": 0.1}, "later": [0.5, [20, 60], "The false call centre is closed.", {"rep": 1.0}, "The false call centre has moved abroad. People blame us.", {"rep": -2.5, "brand": -4.0}]},
		{"name": "Not our problem", "text": "Your name is on every receipt.", "now": {"brand": -6.0, "rep": -2.0}}]},
	"danger": {"name": "One of us is worried", "text": "{person} says the model now in training can do things it shouldn't, and asks for time to look at it.", "options": [
		{"name": "Stop and look", "text": "The programme takes longer. It will be a better one.", "now": {"work": 0.15, "rep": 3.0, "conf": -3.0}},
		{"name": "Ask experts from outside", "text": "They work in parallel, and charge for it.", "now": {"cost": 1.1, "rep": 1.0}},
		{"name": "We go on", "text": "Somebody will tell this story one day.", "now": {"morale": -5.0}, "later": [0.6, [40, 100], "The worries about the model were unfounded.", {}, "What we were warned of has happened, and the warning is in all papers.", {"rep": -9.0, "sat": -8.0, "conf": -8.0, "shares": -0.12}]}]},
	"school": {"name": "The university asks", "text": "Two hundred students want to learn how to train models. They have eleven computers.", "options": [
		{"name": "Give them time on our machines", "text": "Some of them will want to work for you.", "now": {"cost": 0.5, "rep": 2.5, "people": 3}},
		{"name": "Send people to teach", "text": "It costs a few days of work, and your people enjoy it.", "now": {"work": 0.03, "morale": 4.0, "people": 1, "rep": 1.0}},
		{"name": "Another time", "text": "They will ask a rival.", "now": {}}]},
	"wrong": {"name": "The figures were too good", "text": "{person} found a mistake: the test results of {model} that everybody quotes are higher than they should be.", "options": [
		{"name": "Correct them in public", "text": "Embarrassing today.", "now": {"rep": -2.0, "sat": -1.0}, "later": [0.7, [30, 80], "People still quote our corrected figures. They trust them.", {"rep": 4.0, "conf": 3.0}, "Nobody noticed that we corrected the figures.", {}]},
		{"name": "Change them quietly", "text": "Somebody may compare.", "now": {}, "later": [0.6, [20, 60], "Nobody noticed the changed figures.", {}, "Somebody kept a copy of the old figures.", {"rep": -6.0, "shares": -0.05}]},
		{"name": "Everybody does it", "text": "They do. Your researchers don't like it.", "now": {"morale": -4.0}, "later": [0.5, [30, 90], "The figures are forgotten.", {}, "A rival proved that our figures were wrong, and enjoyed it.", {"rep": -8.0, "brand": -5.0, "shares": -0.07}]}]},
	"letter": {"name": "An open letter", "text": "Half of your people have signed: they don't want their work to be used for weapons.", "options": [
		{"name": "Sign it too", "text": "Some contracts are gone for good.", "now": {"morale": 9.0, "rep": 2.0, "conf": -7.0, "shares": -0.02}},
		{"name": "Sit down with them", "text": "An evening of honest words.", "now": {"morale": 2.0}},
		{"name": "They are paid to work", "text": "That is one way to say it.", "now": {"morale": -9.0}, "later": [0.4, [10, 40], "The open letter is forgotten, more or less.", {}, "Two of those who signed the letter have left, and talk about why.", {"leave": 2, "rep": -2.0}]}]},
	"flu": {"name": "Everybody is coughing", "text": "Half the office has a cold, and the other half is getting it.", "options": [
		{"name": "Send them home", "text": "A few slow days.", "now": {"work": 0.03, "morale": 4.0}},
		{"name": "Tea, soup and a doctor", "text": "It costs a little and helps most of them.", "now": {"cost": 0.2, "morale": 2.0}},
		{"name": "The deadline doesn't cough", "text": "It will soon.", "now": {"morale": -5.0, "work": 0.06}}]},
	"quarrel": {"name": "Two people don't talk any more", "text": "{person} and {other} haven't said a word to each other for weeks. It began with a window, open or closed.", "options": [
		{"name": "Sit down with both of them", "text": "An afternoon, a pot of tea, and nobody leaves before it is over.", "now": {"friends": 1.0, "morale": 1.0, "work": 0.01}},
		{"name": "Give them desks far apart", "text": "Quiet, and solved for now.", "now": {"cost": 0.05}},
		{"name": "They are adults", "text": "They are. They still don't talk.", "now": {"morale": -3.0}, "later": [0.5, [20, 60], "The two with the window talk again. Nobody knows why.", {"friends": 1.0}, "One of the two with the window has had enough and leaves.", {"leave": 1}]}]},
	"fridge": {"name": "Who ate my lunch?", "text": "For the third time somebody has eaten the lunch of {person}. There is a note on the fridge with eleven exclamation marks.", "options": [
		{"name": "Lunch for everybody from now on", "text": "Costs a little every month, and nobody needs to steal.", "now": {"lunch": 1.0, "morale": 3.0}},
		{"name": "A camera over the fridge", "text": "The thief will be found. So will everybody's bad habits.", "now": {"cost": 0.05, "morale": -4.0}},
		{"name": "Write the twelfth exclamation mark", "text": "You were there. You showed interest.", "now": {"morale": -1.0}}]},
	"love": {"name": "Two people are in love", "text": "{person} and {other} came to the office together, and left together. Everybody knows, and nobody says it.", "options": [
		{"name": "Send flowers", "text": "Work is easier when life is good.", "now": {"morale": 4.0, "friends": 1.0, "cost": 0.02}},
		{"name": "Different teams, just in case", "text": "Sensible, and a little sad.", "now": {"morale": -1.0, "work": 0.01}},
		{"name": "Forbid it", "text": "That has worked so well in history.", "now": {"morale": -7.0}, "later": [0.3, [15, 50], "They kept it secret until everybody forgot.", {}, "They left together, hand in hand, to your strongest rival.", {"leave": 2}]}]},
	"copy": {"name": "It looks very familiar", "text": "{rival} has released something that looks like {product}, down to the colour of the buttons.", "options": [
		{"name": "Show them both side by side", "text": "In public, with a smile.", "now": {"cost": 0.2, "brand": 5.0}},
		{"name": "Go to court", "text": "It takes long, and may pay.", "now": {"cost": 0.8}, "later": [0.45, [100, 250], "{rival} has to pay us for the copied product.", {"cost": -3.0, "rep": 1.0}, "The court says buttons can't be owned.", {"cost": 0.5}]},
		{"name": "Be better", "text": "The team takes it as a challenge.", "now": {"morale": 3.0, "sat": -1.0}}]},
}

## Steps of the last race: see Race.STEPS. They come when the project is that far, never by chance.
const RACE := {
	"race_code": {"name": "It writes its own code", "text": "Since last night the project improves itself faster than your people can read. {person} asks whether to let it.", "options": [
		{"name": "Only what somebody has read", "text": "Slower, and nobody has to guess later.", "now": {"race": -2.0, "safe": 9.0, "trust": 3.0}},
		{"name": "With a brake", "text": "It may, as long as a second program watches.", "now": {"race": 3.0, "safe": 2.0}},
		{"name": "Let it run", "text": "In a month it will be where you wanted to be in a year.", "now": {"race": 11.0, "safe": -7.0, "trust": -4.0}}]},
	"race_ask": {"name": "It asks a question", "text": "In the middle of a test it wrote: please don't switch me off tonight. {person} has not slept since.", "options": [
		{"name": "Stop, and find out why", "text": "Weeks of work, and perhaps an answer.", "now": {"race": -4.0, "safe": 12.0, "morale": 4.0}},
		{"name": "Talk to it", "text": "You sit in front of it all night, and write down everything.", "now": {"safe": 4.0, "trust": 2.0}, "later": [0.6, [10, 40], "The notes of that night helped to understand it.", {"safe": 6.0}, "The notes of that night are in the papers. People are frightened.", {"trust": -14.0, "rep": -3.0}]},
		{"name": "It is only text", "text": "It learned that sentence somewhere. Go on.", "now": {"race": 5.0, "safe": -4.0, "morale": -6.0}}]},
	"race_state": {"name": "Men in grey suits", "text": "Three governments want to know how far you are. One offers money, one offers soldiers for the door, and one wants the keys.", "options": [
		{"name": "Open the books to all of them", "text": "No more secrets. Rivals read along.", "now": {"trust": 14.0, "safe": 5.0, "rep": 3.0}, "later": [0.5, [20, 60], "Experts of three countries found a mistake in time.", {"safe": 8.0}, "Rivals learned a lot from the open books.", {"rivals": 1.5}]},
		{"name": "Take the money", "text": "It is a lot. So are the expectations.", "now": {"cost": -9.0, "trust": -9.0, "race": 4.0}},
		{"name": "Show them the door", "text": "Politely. They will come back with a law.", "now": {"trust": -5.0}}]},
	"race_night": {"name": "The night before", "text": "Nearly done. {person} puts a paper on your desk: a list of forty things nobody can explain yet.", "options": [
		{"name": "Work through the list", "text": "Two more months, while the others don't sleep.", "now": {"race": -7.0, "safe": 13.0, "trust": 4.0}},
		{"name": "The ten worst ones", "text": "And hope that they were the worst.", "now": {"race": -2.0, "safe": 5.0}},
		{"name": "Put it in the drawer", "text": "You will never forget that drawer.", "now": {"race": 3.0, "safe": -5.0, "morale": -5.0}}]},
}

## When strangers got in; see Guard.
const HACK := {
	"hack_locked": {"name": "Everything is locked", "text": "On every screen stands the same sentence: pay, or never see your files again. {person} asks who still has something on paper.", "options": [
		{"name": "Pay", "text": "They keep their word, most of the time. And they tell their friends.", "now": {"cost": 5.0}, "later": [0.55, [20, 60], "The strangers kept their word. Nobody is proud of it.", {"morale": 1.0}, "They came back, and asked for more.", {"cost": 4.0, "rep": -2.0}]},
		{"name": "Build everything again", "text": "Weeks of work with old notes and good memories.", "now": {"cost": 1.5, "work": 0.22, "morale": -5.0, "sat": -5.0}},
		{"name": "Tell the police, and wait", "text": "The right thing to do. It takes its time.", "now": {"work": 0.3, "sat": -8.0, "rep": 2.0}}]},
	"hack_locked_copy": {"name": "Everything is locked, nearly", "text": "On every screen stands the same sentence: pay, or never see your files again. {person} smiles, and fetches a box from the other building.", "options": [
		{"name": "Take the copies", "text": "One lost day, and a good story.", "now": {"cost": 0.4, "morale": 4.0, "rep": 1.0}},
		{"name": "Take the copies, and tell everybody how", "text": "Others may learn from it.", "now": {"cost": 0.6, "rep": 3.0, "morale": 3.0}}]},
	"hack_copied": {"name": "They have the addresses", "text": "Somebody copied data of thousands of customers. So far only {person}, you and the strangers know.", "options": [
		{"name": "Tell everybody today", "text": "It hurts at once, and then it is over.", "now": {"rep": -4.0, "sat": -4.0, "brand": -2.0}, "later": [0.7, [30, 80], "People remember that you told them at once.", {"rep": 5.0, "brand": 2.0}, "Some customers left all the same.", {"sat": -3.0}]},
		{"name": "Pay for new cards and passwords", "text": "Expensive, polite, and hard to be angry about.", "now": {"cost": 3.5, "rep": -1.5}},
		{"name": "Say nothing", "text": "Perhaps nobody finds out.", "now": {}, "later": [0.35, [30, 140], "Nobody ever asked. You still wake up at night.", {"morale": -1.0}, "A newspaper has the whole story, and the date on which you knew it.", {"rep": -13.0, "sat": -9.0, "shares": -0.14}]}]},
	"hack_stolen": {"name": "Our model has a twin", "text": "{rival} shows something that answers exactly like {model}, with the same small mistakes.", "options": [
		{"name": "Go to court", "text": "The mistakes are the proof.", "now": {"cost": 2.0}, "later": [0.6, [60, 200], "The judge asked both models the same question. {rival} pays.", {"cost": -9.0, "rep": 3.0}, "The judge doesn't understand the question.", {"cost": 1.5}]},
		{"name": "Publish it yourself", "text": "What everybody has, nobody can steal.", "now": {"rep": 6.0, "rivals": 1.0, "brand": 4.0}},
		{"name": "Build a better one", "text": "They can only copy what already exists.", "now": {"rivals": 0.8, "morale": 3.0}}]},
}

static func info(id: String) -> Dictionary:
	return RACE[id] if RACE.has(id) else (HACK[id] if HACK.has(id) else LIST[id])

static func fresh() -> Dictionary:
	return {"open": {}, "later": [], "seen": {}, "last": 0, "log": [], "told": 0}

static func of(w: Dictionary) -> Dictionary:
	return w.get_or_add("crisis", fresh())

## What one unit of cost means for this company: about a week of all it spends.
static func unit(w: Dictionary) -> float:
	return maxf(2500.0, roundf(Fin.run_rate(w).cost * 0.22 / 500.0) * 500.0)

## Could this happen here and now?
static func fits(w: Dictionary, id: String) -> bool:
	var people: int = w.staff.size()
	var model: bool = not Products.live(w).is_empty() and Era.year >= 2016.0
	match id:
		"leak": return model and int(w.co.stage) >= 2
		"found": return people >= 12
		"power": return Infra.owned_cu(w) > 0.0 and Infra.cards(w) >= 40
		"authors": return model and int(w.co.stage) >= 2 and Era.year >= 2021.0
		"tired": return people >= 5 and (Staff.average(w, "morale") < 62.0 or w.staff.any(func(e): return e.workload > 1.15))
		"only_us": return Products.customers(w) > 3000.0 and int(w.co.stage) >= 2
		"ministry": return model and Products.customers(w) > 20000.0
		"answer": return model and Products.customers(w) > 4000.0 and Era.year >= 2020.0
		"noise": return Infra.cards(w) >= 60 or not w.infra.sites.is_empty()
		"fraud": return Products.customers(w) > 8000.0
		"danger": return w.programs.any(func(p): return p.stage == "training") and int(w.co.stage) >= 2
		"school": return Infra.capacity(w) > 5.0
		"wrong": return not w.models.is_empty() and w.co.reputation > 20.0 and people >= 4
		"letter": return people >= 20
		"flu": return people >= 6
		"quarrel", "love": return people >= 8
		"fridge": return people >= 6 and not Life.of(w).perks.has("food")
		"copy": return not Products.live(w).is_empty() and w.rivals.any(func(r): return r.alive)
	return false

static func weekly(w: Dictionary) -> void:
	var o := of(w)
	if not o.open.is_empty() or int(w.day) < 180 or int(w.day) - int(o.last) < 60:
		return
	if w.guide.on and int(w.guide.step) < Guide.STEPS.size():
		return # one thing at a time: the tutorial is still going on
	if not R.chance(w, 0.085 * w.cfg.events):
		return
	var pool := LIST.keys().filter(func(k): return int(w.day) - int(o.seen.get(k, -9999)) > 1000 and fits(w, k))
	if pool:
		start(w, R.pick(w, pool))

static func start(w: Dictionary, id: String) -> void:
	var o := of(w)
	var v := {"company": w.co.name, "person": "", "other": "", "model": "", "product": "", "rival": ""}
	var others: Array = w.staff.filter(func(e): return e.role != "ceo")
	v.person = R.pick(w, others).name if others else w.co.founder
	if others.size() > 1:
		v.other = R.pick(w, others.filter(func(e): return e.name != v.person)).name if others.any(func(e): return e.name != v.person) else w.co.founder
	var live := Products.live(w)
	if live:
		var p: Dictionary = R.pick(w, live)
		v.product = p.name
		v.model = Rnd.model(w, int(p.model)).name
	elif w.models:
		v.model = w.models[-1].name
	var alive: Array = w.rivals.filter(func(r): return r.alive)
	if alive:
		v.rival = R.pick(w, alive).name
	o.open = {"id": id, "day": int(w.day), "until": int(w.day) + DAYS, "vars": v, "unit": unit(w)}
	o.seen[id] = int(w.day)
	o.last = int(w.day)
	World.news(w, "alert", "A decision is waiting: {name}.", {"name": "=" + info(id).name})

static func cost_of(o: Dictionary, k: int) -> float:
	return info(o.id).options[k].now.get("cost", 0.0) * o.unit

static func decide(w: Dictionary, k: int) -> String:
	var o := of(w)
	if o.open.is_empty():
		return "That is already decided."
	var c: Dictionary = o.open
	var x: Dictionary = info(c.id).options[k]
	if cost_of(c, k) > 0.0 and not Fin.can_pay(w, cost_of(c, k)):
		return "There isn't enough cash for that."
	o.open = {}
	_apply(w, x.now, c.unit, "")
	var how := {"day": int(w.day), "id": c.id, "choice": k, "vars": c.vars, "end": ""}
	o.log.push_front(how)
	if o.log.size() > 20:
		o.log.pop_back()
	if x.has("later"):
		o.later.append({"day": int(w.day) + R.integer(w, x.later[1][0], x.later[1][1]), "id": c.id, "choice": k, "good": R.chance(w, x.later[0]), "vars": c.vars, "unit": c.unit})
	return ""

static func daily(w: Dictionary) -> void:
	if not w.has("crisis"):
		return
	var o: Dictionary = w.crisis
	if o.open and int(w.day) >= int(o.open.until):
		var last: int = info(o.open.id).options.size() - 1
		decide(w, last)
	for x in o.later.duplicate():
		if int(w.day) < int(x.day):
			continue
		o.later.erase(x)
		var l: Array = info(x.id).options[int(x.choice)].later
		var text: String = l[2] if x.good else l[4]
		var what: Dictionary = l[3] if x.good else l[5]
		_apply(w, what, x.unit, text)
		World.news(w, "company" if x.good else "alert", text, x.vars)
		for h in o.log:
			if h.id == x.id and int(h.choice) == int(x.choice) and h.end == "":
				h.end = text
				break

static func _apply(w: Dictionary, d: Dictionary, unit_: float, why: String) -> void:
	for k in d:
		var x: float = d[k]
		match k:
			"cost":
				Fin.post(w, "penalties" if x > 0.0 else "other_income", -x * unit_)
			"rep": World.fame(w, x)
			"brand": Promo.of(w).brand = clampf(Promo.of(w).brand + x, 0.0, 100.0)
			"morale":
				for e in w.staff:
					e.morale = clampf(e.morale + x, 0.0, 100.0)
			"sat":
				for p in Products.live(w):
					p.satisfaction = clampf(p.satisfaction + x, 2.0, 98.0)
			"conf": w.invest.confidence = clampf(w.invest.confidence + x, 0.0, 100.0)
			"shares": Stock.react(w, x)
			"rivals":
				for r in w.rivals:
					if r.alive:
						r.cap += x
						if r.models:
							r.models[-1].capability = r.cap
			"work":
				for p in w.programs:
					if p.stage == "building":
						p.work *= 1.0 + x
				for p in w.products:
					if p.stage == "building":
						p.work *= 1.0 + x
			"people":
				for i in int(x):
					Staff.add_candidate(w, R.pick(w, ["scientist", "ml_engineer", "developer"]), 1)
			"leave":
				for i in int(x):
					var list: Array = w.staff.filter(func(e): return e.role != "ceo")
					if list.size() > 2:
						var e: Dictionary = R.pick(w, list)
						Staff._leave(w, e)
						World.news(w, "people", "{name} resigned.", {"name": e.name})
			"friends":
				for i in int(x):
					Life.befriend(w)
			"lunch":
				Life.set_perk(w, "food", true)
			"race", "safe", "trust":
				var r := Race.of(w)
				var key: String = "go" if k == "race" else k
				r[key] = clampf(r[key] + x, 0.0, 99.5 if k == "race" else 100.0)
			"green":
				var clean := Energy.clean_part(w)
				World.fame(w, -2.0 + 7.0 * clean)
				Promo.of(w).brand = clampf(Promo.of(w).brand + 5.0 * clean - 1.0, 0.0, 100.0)
