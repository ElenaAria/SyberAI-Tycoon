class_name Contracts
extends RefCounted
## Customer contracts and public tenders: requirements, negotiation, delivery
## against a deadline, a service period under an agreement, and renewal.

const CLIENTS := ["Volta Rail", "Harbor Insurance", "Kestane Foods", "Orbis Logistics", "Mavi Bank", "Solace Clinics", "Greyfield Steel", "Linden University", "Nimbus Airways", "Cobalt Energy", "Papyrus Press", "Atelier Nord", "Summit Telecom", "Riverbend Water", "Copperline Mining", "Meadow Retail"]
const PUBLIC := ["Ministry of Education (Norvane)", "City of Port Avel", "National Archive of Sorrel", "Transport Authority of Kessa", "Health Service of Norvane"]
const KINDS := {
	"assistant": {"year": 2011.5, "name": "Custom assistant", "work": 40.0, "pay": 95000.0},
	"finetune": {"year": 2009.0, "name": "Fine-tuning service", "work": 28.0, "pay": 60000.0},
	"private": {"name": "Private deployment", "work": 65.0, "pay": 170000.0},
	"analysis": {"name": "Data analysis project", "work": 24.0, "pay": 48000.0},
	"public": {"name": "Public tender", "work": 130.0, "pay": 420000.0},
}

static func active(w: Dictionary) -> Array:
	return w.contracts.filter(func(c): return c.stage == "active")

static func find(w: Dictionary, id: int) -> Dictionary:
	for c in w.contracts:
		if int(c.id) == id:
			return c
	return {}

static func monthly(w: Dictionary) -> float:
	var s := 0.0
	for c in w.contracts:
		if c.stage == "service":
			s += c.fee
	return s

static func make(w: Dictionary, public := false) -> Dictionary:
	var stage := int(w.co.stage)
	var kind: String = "public" if public else R.pick(w, (["assistant", "finetune", "private", "analysis"] if stage >= 1 else ["analysis", "finetune"]).filter(func(k): return Era.open(KINDS[k])))
	var scale: float = [0.45, 1.0, 2.6, 7.0, 20.0, 45.0][stage] * R.between(w, 0.6, 1.5)
	var k: Dictionary = KINDS[kind]
	var hard: float = R.between(w, 0.75, 1.1)
	var need: float = clampf(([16.0, 24.0, 34.0, 46.0, 60.0, 72.0][stage] as float) * hard, 10.0, 95.0)
	var work: float = k.work * pow(scale, 0.62)
	return {"id": World.id(w), "client": R.pick(w, PUBLIC if public else CLIENTS), "kind": kind, "public": public, "value": roundf(k.pay * scale * (0.8 + hard * 0.4) / 500.0) * 500.0,
		"work": work, "work_done": 0.0, "days": int(45.0 + work / maxf(1.0, 0.9 + stage * 1.5) * R.between(w, 1.1, 1.7)), "need_cap": need, "need_rep": [0.0, 8.0, 18.0, 34.0, 50.0, 60.0][stage] * R.between(w, 0.6, 1.2),
		"uptime": R.pick(w, [95.0, 98.0, 99.0, 99.5]), "stage": "offer", "day": w.day, "expires": int(w.day) + R.integer(w, 18, 40), "due": 0, "tries": 0, "fee": 0.0, "satisfaction": 65.0, "service_left": 0, "demo": false, "renewals": 0, "late": false, "log": []}

static func weekly(w: Dictionary) -> void:
	var open: int = w.contracts.filter(func(c): return c.stage == "offer").size()
	var p: float = 0.12 + 0.5 * Staff.eff(w, "sales") + w.co.reputation / 160.0
	if not w.models.is_empty() and open < 5 and R.chance(w, minf(0.9, p * World.mod(w, "contracts"))):
		w.contracts.append(make(w))
		World.news(w, "contracts", "{client} is looking for a partner: {kind}.", {"client": w.contracts[-1].client, "kind": "=" + KINDS[w.contracts[-1].kind].name})
	if int(w.co.stage) >= 3 and R.chance(w, 0.08):
		w.contracts.append(make(w, true))
		World.news(w, "contracts", "{client} published a tender.", {"client": w.contracts[-1].client})
	for c in w.contracts:
		if c.stage == "offer" and int(w.day) >= int(c.expires):
			c.stage = "expired"
	# finished business is kept for a while, then dropped
	if w.contracts.size() > 60:
		for c in w.contracts.duplicate():
			if c.stage in ["expired", "lost", "ended"] and w.contracts.size() > 60:
				w.contracts.erase(c)

static func fit(w: Dictionary, c: Dictionary) -> Dictionary:
	return {"capability": Rnd.best_capability(w) >= c.need_cap, "reputation": w.co.reputation >= c.need_rep, "team": Staff.covered(w, "software")}

static func win_chance(w: Dictionary, c: Dictionary, ask := 1.0) -> float:
	var over: float = (Rnd.best_capability(w) - c.need_cap) / 25.0
	var p: float = 0.62 + 0.25 * Staff.eff(w, "sales") + clampf(over, -0.3, 0.2) + (0.12 if c.demo else 0.0) - (ask - 1.0) * 2.6 + Founder.fx(w, "deal")
	if c.public:
		p -= 0.15 - 0.15 * Staff.eff(w, "legal")
	return clampf(p, 0.02, 0.97)

static func demo(w: Dictionary, id: int) -> String:
	var c := find(w, id)
	if c.is_empty() or c.stage != "offer":
		return "That opportunity has ended."
	if c.demo:
		return "The client already saw a demonstration."
	var cost: float = c.value * 0.015
	if not Fin.can_pay(w, cost):
		return "There isn't enough cash for that."
	Fin.post(w, "marketing", -cost)
	c.demo = true
	return ""

## ask: 1.0 is the client's price; 1.1 asks for ten percent more.
static func bid(w: Dictionary, id: int, ask := 1.0) -> String:
	var c := find(w, id)
	if c.is_empty() or c.stage != "offer":
		return "That opportunity has ended."
	var f := fit(w, c)
	if not f.capability:
		return "Your best model isn't capable enough for this client."
	if not f.reputation:
		return "The client wants a company with a stronger reputation."
	if not f.team:
		return "Hire a software engineer first."
	if active(w).size() >= 2 + 2 * int(w.co.stage):
		return "The team can't take on more contracts now."
	if not R.chance(w, win_chance(w, c, ask)):
		c.tries = int(c.tries) + 1
		if int(c.tries) >= 2 or ask <= 1.0:
			c.stage = "lost"
			World.news(w, "contracts", "{client} chose another company.", {"client": c.client})
			return "The client chose another company."
		return "The client didn't accept that price. You can make one more offer."
	c.value = roundf(c.value * ask)
	c.stage = "active"
	c.due = int(w.day) + int(c.days)
	Fin.post(w, "contract_sales", c.value * 0.3)
	Fin.record(w, "contract_sales", c.value * 0.3, "{client} signed a contract worth {value}.", {"client": c.client, "value": T.money(c.value)})
	World.news(w, "contracts", "{client} signed a contract worth {value}.", {"client": c.client, "value": T.money(c.value)})
	return ""

## The part of the software team's time that contracts get.
static func share(w: Dictionary) -> float:
	var n := active(w).size()
	if n == 0:
		return 0.0
	return minf(0.6, 0.35 * n) if w.products.any(func(p): return p.stage == "building") else 0.85

static func work(w: Dictionary, hands: float) -> void:
	var list := active(w)
	if list.is_empty():
		return
	list.sort_custom(func(a, b): return int(a.due) < int(b.due))
	for i in list.size():
		var part: float = 0.6 if i == 0 and list.size() > 1 else (0.4 / (list.size() - 1) if list.size() > 1 else 1.0)
		var c: Dictionary = list[i]
		c.work_done += hands * part + Tasks.extra(w, "contract", int(c.id))
		if c.work_done >= c.work:
			_deliver(w, c)

static func daily(w: Dictionary) -> void:
	var soft: float = 0.5 * Staff.eff(w, "legal")
	for c in active(w):
		var over: int = int(w.day) - int(c.due)
		if over == 1:
			c.late = true
			var pen: float = c.value * 0.08 * (1.0 - soft)
			Fin.post(w, "penalties", -pen)
			World.fame(w, -(2.0))
			World.news(w, "alert", "The contract with {client} is late. The penalty is {value}.", {"client": c.client, "value": T.money(pen)})
		elif over > 45:
			c.stage = "lost"
			w.stats.failed = int(w.stats.failed) + 1
			World.fame(w, -(5.0))
			Fin.post(w, "penalties", -c.value * 0.2 * (1.0 - soft))
			World.news(w, "alert", "{client} cancelled the contract because it was never delivered.", {"client": c.client})

static func _deliver(w: Dictionary, c: Dictionary) -> void:
	c.stage = "service"
	c.service_left = 12
	c.fee = roundf(c.value * 0.035)
	Data.from_contract(w, c)
	c.satisfaction = clampf(66.0 + (Rnd.best_capability(w) - c.need_cap) * 0.7 - (18.0 if c.late else 0.0), 10.0, 98.0)
	Fin.post(w, "contract_sales", c.value * 0.7)
	Fin.record(w, "contract_sales", c.value * 0.7, "The work for {client} was delivered.", {"client": c.client})
	w.stats.contracts = int(w.stats.contracts) + 1
	w.stats.projects = int(w.stats.projects) + 1
	World.fame(w, (1.0 if c.late else 2.2) + (2.0 if c.public else 0.0))
	World.news(w, "contracts", "The work for {client} was delivered.", {"client": c.client})
	World.timeline(w, "The work for {client} was delivered.", {"client": c.client})
	Progress.award(w, "first_contract")

static func month(w: Dictionary) -> void:
	var short: float = Infra.split(w).shortage
	var support: float = Staff.eff(w, "support")
	for c in w.contracts:
		if c.stage != "service":
			continue
		var up: float = 99.9 - short * 12.0 - (1.0 - Infra.uptime(w)) * 2.0 - minf(4.0, (100.0 - Hosting.uptime(w)) * 0.5)
		var broken: bool = up < c.uptime
		c.log.append({"day": w.day, "uptime": up})
		c.satisfaction = clampf(c.satisfaction + (-9.0 if broken else 1.5) + support * 2.0, 0.0, 100.0)
		Fin.post(w, "contract_sales", c.fee * (0.5 if broken else 1.0))
		c.service_left = int(c.service_left) - 1
		if int(c.service_left) <= 0:
			if R.chance(w, clampf((c.satisfaction - 35.0) / 55.0, 0.02, 0.95)):
				c.service_left = 12
				c.renewals = int(c.renewals) + 1
				c.fee *= 1.06
				World.fame(w, 0.8)
				World.news(w, "contracts", "{client} renewed its service agreement.", {"client": c.client})
			else:
				c.stage = "ended"
				World.news(w, "contracts", "{client} let its service agreement end.", {"client": c.client})
