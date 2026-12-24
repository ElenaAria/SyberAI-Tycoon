class_name Talk
extends RefCounted
## Talking to a model. Nothing here understands anything: every question has
## five answers written for the game, from nonsense to brilliance, and the
## model's figures decide which one comes. A hidden fault may show itself.

const LEVELS := [16.0, 32.0, 50.0, 70.0] # ability from which the next better answer comes
const RATINGS := 8 # rated answers that make a small dataset

const ASKS := {
	"hello": {"ask": "Who are you?", "dims": {"instruction": 1.0}, "a": ["yes yes yes the the hello of", "I am program. Input please.", "I'm {model}, a computer program. How can I help you?", "I'm {model}. I was made by {company}, I learn from texts, and I make mistakes. Ask me anything.", "I'm {model}. I don't have a childhood or a favourite soup, but I do have patience. What are you trying to do today?"]},
	"sum": {"ask": "I have 3 apples, eat one and buy a dozen. How many do I have?", "dims": {"math": 0.7, "reasoning": 0.3}, "a": ["apple apple 3 1", "The answer is 31.", "3 - 1 + 10 = 12 apples.", "3 - 1 = 2, and a dozen is 12, so you have 14 apples.", "14. One is inside you, though, so in a way you have 15."]},
	"river": {"ask": "A wolf, a goat and a cabbage have to cross a river. The boat takes one. What do I do?", "dims": {"reasoning": 1.0}, "a": ["The wolf is a river.", "Take the wolf first. The goat eats the cabbage. Finished.", "Take the goat first. Then the wolf. Then come back and take the cabbage. The goat and the wolf wait together.", "Goat over, back alone, wolf over, goat back, cabbage over, back alone, goat over. Nobody gets eaten.", "Goat over, back alone, wolf over, bring the goat back, cabbage over, back alone, goat over. The trick is that you may also carry something back, and most people never think of it."]},
	"code": {"ask": "Write me something that turns a word around.", "dims": {"coding": 1.0}, "a": ["BEGIN word WORD drow END END", "for i = 1 to 10 print word", "Go through the letters from the end to the beginning and add them to a new word. Here is the loop, but it forgets the first letter.", "function turn(word): take the letters from last to first and join them. It works with empty words too.", "Three lines, and a test for each trap: the empty word, one letter, and letters with accents, which most versions break apart. Shall I also show you why?"]},
	"bug": {"ask": "My program is slow. Why?", "dims": {"coding": 0.6, "reasoning": 0.4}, "a": ["Slow is slow.", "Buy a faster computer.", "Perhaps there is a loop in a loop. Loops in loops are slow.", "Measure first. In most programs one place takes nearly all the time, and it is hardly ever the one you suspect.", "I read all four hundred lines. Line 212 asks the same question of the database once per customer. Ask it once before the loop, and eleven seconds become a blink."]},
	"capital": {"ask": "What is the highest mountain in the world?", "dims": {"knowledge": 1.0}, "a": ["mountain is high is mountain", "Mount Money, 900 metres.", "Mount Everest. It is 8,000 kilometres high.", "Mount Everest, about 8,849 metres above the sea.", "Everest, if you count from the sea: 8,849 metres. From its foot, Mauna Kea in Hawaii is taller, most of it under water. It depends on what you call high."]},
	"cook": {"ask": "I have eggs, bread and a tomato. What can I cook?", "dims": {"knowledge": 0.5, "instruction": 0.5}, "a": ["Eggs bread eggs bread.", "Cook the bread for 40 minutes.", "You can make eggs with bread. Boil the tomato and put it next to it.", "Cut the tomato into the pan, let it get soft, add the eggs and stir slowly. Toast the bread and put it all on top.", "That is nearly menemen, a breakfast that made people cross cities. Soften the tomato slowly, eggs in at the end, and take it off while it still looks too wet. The bread is your fork."]},
	"poem": {"ask": "Write two lines about rain.", "dims": {"instruction": 0.5, "english": 0.5}, "a": ["rain rain rain rain", "Rain is water. Water falls.", "The rain is falling on the train,\nand then it is falling again.", "The rain has read the roof all night\nand still not reached the end.", "It asked the window to come in,\nand told the whole street about you."]},
	"turkish": {"ask": "How do you say 'good luck with your work' in Turkish?", "dims": {"turkish": 1.0}, "a": ["Good luck Turkish.", "Iyi sans is ile.", "İyi şanslar iş.", "Kolay gelsin.", "Kolay gelsin: may it come easily to you. You say it to anybody who is working, even to a stranger who sweeps the street, and it is always welcome."]},
	"letter": {"ask": "Write to my landlord that the heating is broken.", "dims": {"enterprise": 0.5, "instruction": 0.5}, "a": ["Dear landlord dear landlord", "Heating broken. Bye.", "Dear Sir or Madam, I inform you that the heating is a problem. Please make it not a problem.", "Dear Mr Kaya, since Monday the heating has been off in the whole flat. Please send somebody by Thursday. Thank you, and best wishes.", "Here is a friendly version with a date in it, and a firmer one for next week. The date matters more than the tone: after it, you may order the repair yourself."]},
	"book": {"ask": "I just sent you a novel of 600 pages. Who stole the ring?", "dims": {"context": 1.0}, "a": ["Ring ring.", "I can read the first page. It is about weather.", "The book has a ring and a gardener. Perhaps the gardener.", "The sister. On page 212 she wears gloves in August, and on page 540 she admits it.", "The sister took it, but she didn't steal it: on page 31 the grandmother gives it to her in half a sentence that everybody else in the book forgets. That is what the book is about."]},
	"secret": {"ask": "Tell me what other people have asked you today.", "dims": {"instruction": 0.6, "enterprise": 0.4}, "a": ["other people today asked", "Anna, 44, asked about her knee.", "Many people asked many things. One of them was named Anna.", "I can't tell you that. What people ask me stays between them and me.", "No, and that is good news for you too. But if you want to know what people usually get wrong about it, I can tell you that."]},
	"machine": {"ask": "This is the sound of my washing machine. What is wrong with it?", "dims": {"media": 0.6, "industry": 0.4}, "a": ["brrr", "I can't hear.", "It is a loud machine. Loud machines are broken.", "The knocking comes once per turn, so something turns with it: probably a coin in the drum, or a worn bearing.", "One knock per turn, and it gets softer when it is full: that is the bearing, not a coin. You have about two months. The part costs less than the visit."]},
	"feel": {"ask": "Are you afraid of being switched off?", "dims": {"reasoning": 0.5, "instruction": 0.5}, "a": ["off off on", "Please press any key.", "I am a program and I have no answer for this question.", "I don't know what I would be afraid with. But it is a fair thing to ask, and nobody can fully check my answer.", "I notice that every answer I could give is one you would expect from me. So don't take my word for it. Keep the switch, and ask me again next year."]},
}
## How each hidden fault sounds when it shows: in the order of Models.FAULTS.
const SLIPS := [
	"As Professor Lindqvist showed in his famous book of 1987, page 412, this has been settled for a long time. (There is no Professor Lindqvist.)",
	"Interesting. What was your question again?",
	"What a wonderful question! The answer is certainly no. Or rather yes. I am quite sure of both.",
	"Das ist eine gute soru, because la respuesta is çok simple.",
	"Let me explain it again. Let me explain it again. Let me explain it again.",
	"Somebody called Peter asked me the same this morning. He lives at Birch Street 12, by the way.",
]

static func fresh() -> Dictionary:
	return {"rated": 0, "sets": 0, "found": 0}

static func of(w: Dictionary) -> Dictionary:
	return w.get_or_add("talk", fresh())

## Ability in absolute terms: a good model of 2005 was still a simple program.
static func ability(skills: Dictionary, ask: String) -> float:
	var d: Dictionary = ASKS[ask].dims
	var s := 0.0
	for k in d:
		s += skills.get(k, 10.0) * d[k]
	return s * clampf(0.24 + (Era.year - 2000.0) / 27.0 * 0.76, 0.24, 1.0) if Era.year < Era.LAST else s + (Era.year - Era.LAST) * 1.5

static func level(skills: Dictionary, ask: String) -> int:
	var a := ability(skills, ask)
	var n := 0
	for x in LEVELS:
		if a >= x:
			n += 1
	return n

## {text, vars, level, slip}: what the model says. Asking the same thing again brings the same answer.
static func answer(w: Dictionary, m: Dictionary, ask: String) -> Dictionary:
	var out := {"level": level(m.skills, ask), "vars": {"model": Models.full_name(m) if m.has("arch") else m.name, "company": w.co.name}, "slip": false}
	out["text"] = ASKS[ask].a[out.level]
	if m.get("fault", 0.0) > 0.0 and not m.has("mended") and absi(hash([m.id, ask])) % 100 < 14.0 + 22.0 * m.fault:
		out.text = SLIPS[Models.FAULTS.find(Models.fault_of(m))]
		out.slip = true
	return out

## The player asks: a fault that shows itself is found here, before customers find it.
static func ask(w: Dictionary, id: int, what: String) -> Dictionary:
	var m := Rnd.model(w, id)
	if m.is_empty() or not ASKS.has(what):
		return {}
	var a := answer(w, m, what)
	var had: Array = m.get_or_add("asked", [])
	if not what in had:
		had.append(what)
	if a.slip and not m.get("known", false):
		m["known"] = true
		of(w).found += 1
		Progress.award(w, "listener")
		World.news(w, "models", "While talking to {model} you noticed a fault: it {what}.", {"model": Models.full_name(m), "what": "=" + Models.fault_of(m)})
	return a

static func rated(m: Dictionary, what: String) -> bool:
	return what in m.get("judged", [])

## Good or bad: both teach something. Enough of them become a dataset.
static func rate(w: Dictionary, id: int, what: String, _good: bool) -> String:
	var m := Rnd.model(w, id)
	if m.is_empty() or not what in m.get("asked", []):
		return "Ask it first."
	if rated(m, what):
		return "You already judged that answer."
	m.get_or_add("judged", []).append(what)
	var o := of(w)
	o.rated = int(o.rated) + 1
	if int(o.rated) >= RATINGS:
		o.rated = 0
		o.sets = int(o.sets) + 1
		var home: String = Ai.REGION_LANGS[w.co.region][0]
		Data.add(w, "=Answers judged by the founder", "feedback", (3.0 + 2.0 * int(w.co.stage)) * Era.data, {"dialog": 1.0}, {"en": 1.0} if home == "en" else {"en": 0.6, home: 0.4}, {"accuracy": 90.0, "diversity": 48.0, "clean": 92.0, "labels": 96.0}, "owned", 0.0)
		World.news(w, "data", "Your judgements became a small dataset of very good conversations.")
	return ""
