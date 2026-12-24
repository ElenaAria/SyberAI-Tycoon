class_name Infra
extends RefCounted
## Offices, laboratories and the company's simulated hardware: cards in
## servers, servers in racks, racks in rooms and data centres, and computing
## rented from others. Computing is counted in CU: one Kestrel K1 is one CU.
## Nothing here looks at the player's own computer.

const STORAGE := {"nano": 1.0, "small": 4.0, "medium": 20.0, "large": 90.0, "frontier": 400.0}
const NORMAL_USE := 0.82 # how busy cards are in an ordinary training run

static func fresh() -> Dictionary:
	return {"office": 0, "desks": 6, "rooms": 0, "labs": 0, "gpus": {}, "cloud": 4.0, "storage": 20.0, "regions": [], "first": "serving",
		"servers": {"bench": 1}, "racks": 0, "ram": 64.0, "net": "eth", "flash": 0.0, "broken": {}, "sites": [], "reserved": [], "spot": 0.0, "spot_out": 0, "edge": 0.0, "places": 0}

static func office(w: Dictionary) -> Dictionary:
	return C.OFFICES[int(w.infra.office)]

static func slots(w: Dictionary) -> int:
	var n: int = int(office(w).slots) + int(w.infra.places) * Build.RACK_CARDS
	for s in w.infra.sites:
		n += Centre.slots(s)
	return n

## Room for datasets and models, in TB.
static func storage(w: Dictionary) -> float:
	return w.infra.storage + Centre.storage(w)

static func cards(w: Dictionary) -> int:
	var n := 0
	for k in w.infra.gpus:
		n += int(w.infra.gpus[k])
	return n

## What one card does and holds today: a card that was fast in its year counts for less later.
static func card_cu(kind: String) -> float:
	return C.GPUS[kind].cu * Era.chips

static func card_gb(kind: String) -> float:
	return C.GPUS[kind].vram * Era.size

static func owned_cu(w: Dictionary) -> float:
	var cu := 0.0
	for k in w.infra.gpus:
		cu += card_cu(k) * int(w.infra.gpus[k])
	return cu

## Part of the company's own hardware that is up and usable.
static func uptime(w: Dictionary) -> float:
	return 0.78 + 0.2 * Staff.eff(w, "infra")

static func broken(w: Dictionary, kind: String) -> int:
	return mini(int(w.infra.gpus.get(kind, 0)), worn(w, kind) + Ops.offline(w, kind))

## Single cards that broke down, without those in a rack that waits for a repair.
static func worn(w: Dictionary, kind: String) -> int:
	return int(w.infra.broken.get(kind, 0))

static func bays(w: Dictionary) -> int:
	var n := 0
	for k in w.infra.servers:
		n += int(Ai.SERVERS[k].bays) * int(w.infra.servers[k])
	return n

static func servers(w: Dictionary) -> int:
	var n := 0
	for k in w.infra.servers:
		n += int(w.infra.servers[k])
	return n

static func units(w: Dictionary) -> int:
	var n := 0
	for k in w.infra.servers:
		n += int(Ai.SERVERS[k].units) * int(w.infra.servers[k])
	return n

static func vram(w: Dictionary) -> float:
	var gb := 0.0
	for k in w.infra.gpus:
		gb += card_gb(k) * int(w.infra.gpus[k])
	return gb

static func ram_max(w: Dictionary) -> float:
	var gb := 0.0
	for k in w.infra.servers:
		gb += Ai.SERVERS[k].ram_max * int(w.infra.servers[k])
	return gb

## Servers read data into RAM first: twice the cards' memory keeps them busy.
static func ram_need(w: Dictionary) -> float:
	return vram(w) * 2.0

static func ram_factor(w: Dictionary) -> float:
	var need := ram_need(w)
	return 1.0 if need <= 0.0 else clampf(sqrt(w.infra.ram / need), 0.55, 1.0)

## Servers that work on one job wait for each other; a fast network shortens the wait.
static func scaling(w: Dictionary, count: int) -> float:
	if count <= 1:
		return 1.0
	var wait: float = 0.11 * log(count) / log(2.0) * sqrt(25.0 / Ai.NETS[w.infra.net].gbps) * (1.0 - Rnd.effect(w, "scale")) * (1.0 + 0.8 * Centre.unlinked(w))
	return 1.0 / (1.0 + wait)

## Servers that hold one kind of card.
static func servers_for(w: Dictionary, count: int) -> int:
	var all := servers(w)
	return maxi(1, ceili(count / maxf(1.0, bays(w) / maxf(1.0, all)))) if all > 0 else 1

static func reserved_cu(w: Dictionary) -> float:
	var cu := 0.0
	for r in w.infra.reserved:
		cu += r.cu
	return cu

static func spot_cu(w: Dictionary) -> float:
	return w.infra.spot if int(w.day) >= int(w.infra.spot_out) else 0.0

## The company's computing in groups of the same kind. use: how busy a training run can keep it.
static func clusters(w: Dictionary) -> Array:
	var out := []
	var up: float = uptime(w) * Energy.work(w) * Energy.mode(w).speed
	var ram := ram_factor(w)
	for k in w.infra.gpus:
		var n := int(w.infra.gpus[k])
		if n <= 0:
			continue
		var g: Dictionary = C.GPUS[k]
		var works: int = n - broken(w, k)
		out.append({"id": k, "name": g.name, "cards": n, "works": works, "cu": works * card_cu(k) * up, "vram": works * card_gb(k), "train": g.train, "serve": g.serve, "use": 0.93 * scaling(w, servers_for(w, n)) * ram})
	var cloud: float = w.infra.cloud + reserved_cu(w)
	if cloud > 0.0:
		out.append({"id": "cloud", "name": "Rented cloud" if Era.year >= 2006.0 else "Rented computing", "cards": 0, "works": 0, "cu": cloud, "vram": cloud * Ai.CLOUD_GB_PER_CU, "train": 1.0, "serve": 1.0, "use": NORMAL_USE})
	if spot_cu(w) > 0.0:
		out.append({"id": "spot", "name": "Leftover cloud computing", "cards": 0, "works": 0, "cu": spot_cu(w), "vram": spot_cu(w) * Ai.CLOUD_GB_PER_CU, "train": 1.0, "serve": 0.0, "use": 0.78})
	if w.infra.edge > 0.0:
		out.append({"id": "edge", "name": "Hosting capacity", "cards": 0, "works": 0, "cu": w.infra.edge, "vram": w.infra.edge * Ai.CLOUD_GB_PER_CU, "train": 0.0, "serve": 1.12, "use": 0.0})
	return out

static func capacity(w: Dictionary) -> float:
	var cu := 0.0
	for c in clusters(w):
		cu += c.cu
	return cu

static func serve_eff(w: Dictionary) -> float:
	return 1.0 + Rnd.effect(w, "serve")

static func serving_need(w: Dictionary) -> float:
	return Hosting.needs(w).need

## How today's computing is divided. Hosting comes first (or gets at most half),
## on the cards that serve best; experiments and training share the rest.
## {capacity, need, serving, training, research, shortage 0..1, left: {cluster: CU for training}, by: {deployment: CU}}
static func split(w: Dictionary) -> Dictionary:
	var list := clusters(w)
	var cap := 0.0
	var most := 0.0
	for c in list:
		cap += c.cu
		most += c.cu * c.serve
	var asks := Hosting.needs(w)
	if w.infra["first"] == "training" and Rnd.training_wanted(w):
		most *= 0.5
	var serving: float = minf(asks.want, most)
	var part: float = serving / asks.want if asks.want > 0.0 else 1.0
	var by := {}
	var missing := 0.0
	for id in asks.by:
		by[id] = asks.by[id].want * part
		missing += maxf(0.0, asks.by[id].need - by[id])
	list.sort_custom(func(a, b): return a.serve / (a.train + 0.01) > b.serve / (b.train + 0.01))
	var rest := serving
	var left := {}
	var training := 0.0
	for c in list:
		var used: float = minf(c.cu, rest / c.serve) if c.serve > 0.0 else 0.0
		rest = maxf(0.0, rest - used * c.serve)
		left[c.id] = (c.cu - used) * c.train
		training += left[c.id]
	var lab: float = minf(Rnd.compute_need(w), training * 0.3)
	if lab > 0.0:
		for id in left:
			left[id] *= 1.0 - lab / training
	return {"capacity": cap, "need": asks.need, "serving": serving, "training": training - lab, "research": lab, "shortage": missing / asks.need if asks.need > 0.0 else 0.0, "left": left, "by": by}

static func storage_used(w: Dictionary) -> float:
	var tb := 0.0
	for m in w.models:
		if not m.retired:
			tb += m.get("tb", STORAGE[m.size])
	for p in w.programs:
		tb += p.get("tb", STORAGE[p.size])
	return tb + Data.storage(w)

static func rent(w: Dictionary) -> float:
	var r: float = office(w).rent + int(w.infra.rooms) * C.GPU_ROOM.rent + int(w.infra.labs) * C.LAB.rent
	for id in w.infra.regions:
		if id != w.co.region:
			r += C.REGIONS[id].rent
	for s in w.infra.sites:
		if s.ready:
			r += Centre.monthly(s)
	return (r + Abroad.rent(w) + Campus.added_m2(w) * Build.UPKEEP_M2) * w.cfg.costs

static func cu_price(w: Dictionary) -> float:
	return C.CLOUD_CU_MONTH * World.mod(w, "compute") * w.cfg.costs

static func cloud_month(w: Dictionary) -> float:
	var cost: float = (w.infra.cloud + spot_cu(w) * Ai.SPOT_RATE) * cu_price(w) + edge_month(w)
	for r in w.infra.reserved:
		cost += r.cu * r.rate
	return cost

static func edge_month(w: Dictionary) -> float:
	return w.infra.edge * Ai.EDGE_CU_MONTH * World.mod(w, "compute") * w.cfg.costs

## Electricity for a month like this one; see Energy.
static func energy_month(w: Dictionary) -> float:
	return Energy.month_cost(w)

static func upkeep_month(w: Dictionary) -> float:
	var p: float = w.infra.storage * 2.0 + w.infra.flash * 3.0 + int(w.infra.racks) * Ai.RACK.upkeep
	for k in w.infra.gpus:
		p += C.GPUS[k].upkeep * int(w.infra.gpus[k])
	for k in w.infra.servers:
		p += Ai.SERVERS[k].upkeep * int(w.infra.servers[k])
	return p + care_month(w)

## What a maker's service costs, by the price of the cards it looks after.
const CARE := {
	"none": {"name": "No service", "fee": 0.0, "fail": 1.0, "hands": 0.0, "stage": 0, "text": "Your own team repairs what breaks."},
	"basic": {"name": "Service by the maker", "fee": 0.004, "fail": 0.85, "hands": 3.0, "stage": 1, "text": "Somebody comes by every week. Three more repairs a week, and fewer failures."},
	"full": {"name": "Full service", "fee": 0.011, "fail": 0.65, "hands": 14.0, "stage": 2, "text": "Parts are changed before they break. Fourteen more repairs a week, and a third fewer failures."},
}

static func care(w: Dictionary) -> Dictionary:
	return CARE[w.infra.get("care", "none")]

static func care_month(w: Dictionary) -> float:
	var fee: float = care(w).fee
	if fee <= 0.0:
		return 0.0
	var worth := 0.0
	for k in w.infra.gpus:
		worth += C.GPUS[k].price * Era.chips * int(w.infra.gpus[k])
	return worth * fee * w.cfg.costs

static func set_care(w: Dictionary, id: String) -> String:
	if not CARE.has(id) or int(CARE[id].stage) > int(w.co.stage):
		return "That contract isn't offered to your company yet."
	w.infra["care"] = id
	return ""

## Computing of the company's own cards that nobody needs right now.
static func idle_cu(w: Dictionary) -> float:
	if Rnd.training_wanted(w) or cards(w) == 0:
		return 0.0
	var s := split(w)
	var free := 0.0
	for k in w.infra.gpus:
		free += s.left.get(k, 0.0)
	return free

## What strangers pay a month for it.
static func rented_month(w: Dictionary) -> float:
	return idle_cu(w) * cu_price(w) * 0.16 if w.infra.get("rent_out", false) else 0.0

static func rent_out(w: Dictionary, on: bool) -> String:
	if on and int(w.co.stage) < 1:
		return "That opens at a later company stage."
	w.infra["rent_out"] = on
	return ""

static func power_month(w: Dictionary) -> float:
	return energy_month(w) + upkeep_month(w)

## What one unit of computing costs the company in a month, with the wear of its cards.
static func cu_cost(w: Dictionary) -> float:
	var wear := 0.0
	for a in w.fin.assets:
		if C.GPUS.has(a.kind) or a.kind in ["server", "ram", "net", "rack"]:
			wear += minf(a.net, a.monthly)
	return (cloud_month(w) + power_month(w) + wear) / maxf(1.0, capacity(w))

static func gpu_price(w: Dictionary, kind: String) -> float:
	if Chips.is_own(kind):
		return 0.0 # paid at the factory
	return C.GPUS[kind].price * Era.chips * World.mod(w, "gpu") * w.cfg.costs

# ---------- what the player can do ----------

static func move_office(w: Dictionary, level: int) -> String:
	if level < 0 or level >= C.OFFICES.size() or level == int(w.infra.office):
		return "Choose a different office."
	var o: Dictionary = C.OFFICES[level]
	if int(o.stage) > int(w.co.stage):
		return "Your company isn't at the stage for that office yet."
	if Centre.in_office(w) > int(o.desks):
		return "The team wouldn't fit in that office."
	if int(w.infra.rooms) > int(o.rooms) or int(w.infra.labs) > int(o.labs):
		return "That office has no space for your GPU rooms or laboratories."
	if not Fin.can_pay(w, o.move):
		return "There isn't enough cash for that."
	Fin.buy_asset(w, "building", o.move, 60)
	for a in w.fin.assets.filter(func(x): return x.kind == "land"): # the plots next to the old office are sold
		Fin.sell_asset(w, "land", int(a.count), 0.95)
	Fin.record(w, "equipment", -o.move, "The company moved into a new home: {office}.", {"office": "=" + o.name})
	w.infra.office = level
	var old: Dictionary = w.campus
	w.campus = Campus.shell(level, mini(int(w.infra.desks), int(o.desks)), int(w.infra.places), int(w.infra.labs))
	w.campus.blueprints = old.blueprints
	Campus.settle(w)
	Energy.move_in(w, old)
	World.news(w, "company", "The company moved into a new home: {office}.", {"office": "=" + o.name})
	World.timeline(w, "The company moved into a new home: {office}.", {"office": "=" + o.name})
	return ""

static func buy_desks(w: Dictionary, count: int) -> String:
	if count < 1:
		return "Choose how many to buy."
	if int(w.infra.desks) + count > Campus.desk_room(w):
		return "There's no room for more desks in this office."
	var cost := C.DESK_PRICE * count
	if not Fin.can_pay(w, cost):
		return "There isn't enough cash for that."
	var trial: Dictionary = w.campus.duplicate(true)
	if Campus.fill(trial, "desk", count) < count:
		return "The offices have no free space for that many desks. Rearrange the building or add a room."
	Campus.add_desks(w, count)
	Fin.buy_asset(w, "desk", cost, 48, count)
	return ""

static func build_room(w: Dictionary) -> String:
	if int(w.co.stage) < int(C.GPU_ROOM.stage):
		return "GPU rooms become available at a later company stage."
	if int(w.infra.rooms) >= int(office(w).rooms):
		return "This office has no space for another GPU room."
	if not Fin.can_pay(w, C.GPU_ROOM.price):
		return "There isn't enough cash for that."
	Fin.buy_asset(w, "place", C.GPU_ROOM.price, 60, 4)
	Campus.add_racks(w, 4)
	return ""

static func build_lab(w: Dictionary) -> String:
	if int(w.co.stage) < int(C.LAB.stage):
		return "Laboratories become available at a later company stage."
	if int(w.infra.labs) >= int(office(w).labs):
		return "This office has no space for another laboratory."
	if not Fin.can_pay(w, C.LAB.price):
		return "There isn't enough cash for that."
	Fin.buy_asset(w, "lab", C.LAB.price, 60)
	Campus.add_lab(w)
	return ""

## What `count` more cards need besides themselves: {servers, racks, ram, cost}
static func kit(w: Dictionary, kind: String, count: int) -> Dictionary:
	var out := {"servers": {}, "racks": 0, "ram": 0.0, "cost": 0.0}
	var missing: int = cards(w) + count - bays(w)
	var kinds := Ai.SERVERS.keys().filter(func(k): return int(Ai.SERVERS[k].stage) <= int(w.co.stage) and Era.open(Ai.SERVERS[k]) and (k != "bench" or int(w.co.stage) == 0 or not Era.open(Ai.SERVERS.r8)))
	kinds.reverse()
	for i in kinds.size():
		var s: Dictionary = Ai.SERVERS[kinds[i]]
		var n: int = maxi(0, missing) / int(s.bays)
		if i == kinds.size() - 1 and missing > n * int(s.bays):
			n += 1
		if n > 0:
			out.servers[kinds[i]] = n
			missing -= n * int(s.bays)
	var height := units(w)
	var ram: float = w.infra.ram
	var room := ram_max(w)
	for k in out.servers:
		var s: Dictionary = Ai.SERVERS[k]
		out.cost += (s.price + Ai.NETS[w.infra.net].price) * int(out.servers[k])
		height += int(s.units) * int(out.servers[k])
		ram += s.ram * int(out.servers[k])
		room += s.ram_max * int(out.servers[k])
	out.racks = maxi(0, ceili(height / float(Ai.RACK.units)) - int(w.infra.racks))
	out.ram = maxf(0.0, ceilf(minf(room, ram_need(w) + card_gb(kind) * 2.0 * count) - ram))
	out.cost += int(out.racks) * Ai.RACK.price + out.ram * Ai.RAM_GB_PRICE
	return out

static func gpu_open(w: Dictionary, kind: String) -> String:
	if not C.GPUS.has(kind):
		return "Choose how many to buy."
	if Chips.is_own(kind) and int(Chips.find(w, kind).get("stock", 0)) <= 0:
		return "None are on the shelf. Order some in the chip laboratory."
	if Era.year < C.GPUS[kind].get("year", 0.0):
		return "That card isn't on the market yet."
	if not Era.open(C.GPUS[kind]):
		return "Nobody makes that card any more."
	if int(C.GPUS[kind].stage) > int(w.co.stage):
		return "Your company isn't at the stage for that hardware yet."
	if C.GPUS[kind].has("topic") and not w.rnd.done.has(C.GPUS[kind].topic):
		return "That hardware needs a research topic first."
	return ""

## Buys cards together with the servers, racks and memory they are missing.
static func buy_gpus(w: Dictionary, kind: String, count: int) -> String:
	if count < 1:
		return "Choose how many to buy."
	var err := gpu_open(w, kind)
	if err != "":
		return err
	if Chips.is_own(kind) and int(Chips.find(w, kind).stock) < count:
		return "None are on the shelf. Order some in the chip laboratory."
	if cards(w) + count > slots(w):
		return "There's no free slot for more graphics cards. Build a GPU room first."
	var cost := gpu_price(w, kind) * count
	var more := kit(w, kind, count)
	if not Fin.can_pay(w, cost + more.cost):
		return "There isn't enough cash for that."
	var then: Dictionary = w.infra.gpus.duplicate()
	then[kind] = int(then.get(kind, 0)) + count
	var hot := Energy.trouble_with(w, then)
	if hot:
		return T.t(hot[0], hot[1])
	for k in more.servers:
		_add_servers(w, k, int(more.servers[k]))
	if int(more.racks) > 0:
		_add_racks(w, int(more.racks))
	if more.ram > 0.0:
		_add_ram(w, more.ram)
	if Chips.is_own(kind):
		Chips.take(w, kind, count)
	Fin.buy_asset(w, kind, cost, 36, count)
	Fin.record(w, "equipment", -cost, "{n} × {thing} bought", {"n": count, "thing": "=" + C.GPUS[kind].name})
	w.infra.gpus[kind] = int(w.infra.gpus.get(kind, 0)) + count
	if cards(w) >= 100:
		Progress.award(w, "cluster")
	return ""

static func sell_gpus(w: Dictionary, kind: String, count: int) -> String:
	if count < 1 or int(w.infra.gpus.get(kind, 0)) < count:
		return "You don't own that many."
	var got := Fin.sell_asset(w, kind, count)
	Fin.record(w, "equipment_sale", got, "{n} × {thing} sold", {"n": count, "thing": "=" + C.GPUS[kind].name})
	w.infra.gpus[kind] = int(w.infra.gpus[kind]) - count
	w.infra.broken[kind] = mini(worn(w, kind), int(w.infra.gpus[kind]))
	return ""

## Trades cards in for a better kind: the old ones are sold and the new ones take their bays.
static func upgrade_gpus(w: Dictionary, from: String, to: String, count: int) -> String:
	if not C.GPUS.has(from) or from == to or count < 1 or int(w.infra.gpus.get(from, 0)) < count:
		return "You don't own that many."
	var err := gpu_open(w, to)
	if err != "":
		return err
	if not Fin.can_pay(w, gpu_price(w, to) * count + card_gb(to) * 2.0 * count * Ai.RAM_GB_PRICE):
		return "There isn't enough cash for that."
	var hot := Energy.trouble_with(w, traded(w, from, to, count)) # before the old ones are gone
	if hot:
		return T.t(hot[0], hot[1])
	err = sell_gpus(w, from, count)
	return err if err != "" else buy_gpus(w, to, count)

## The company's cards after a trade.
static func traded(w: Dictionary, from: String, to: String, count: int) -> Dictionary:
	var out: Dictionary = w.infra.gpus.duplicate()
	out[from] = int(out.get(from, 0)) - count
	if out[from] <= 0:
		out.erase(from)
	out[to] = int(out.get(to, 0)) + count
	return out

static func _add_servers(w: Dictionary, kind: String, count: int) -> void:
	var s: Dictionary = Ai.SERVERS[kind]
	var cost: float = (s.price + Ai.NETS[w.infra.net].price) * count
	Fin.buy_asset(w, "server", cost, 48, count)
	Fin.record(w, "equipment", -cost, "{n} × {thing} bought", {"n": count, "thing": "=" + s.name})
	w.infra.servers[kind] = int(w.infra.servers.get(kind, 0)) + count
	w.infra.ram += s.ram * count

static func _add_racks(w: Dictionary, count: int) -> void:
	Fin.buy_asset(w, "rack", Ai.RACK.price * count, 60, count)
	w.infra.racks = int(w.infra.racks) + count

static func _add_ram(w: Dictionary, gb: float) -> void:
	Fin.buy_asset(w, "ram", gb * Ai.RAM_GB_PRICE, 48)
	w.infra.ram += gb

static func buy_servers(w: Dictionary, kind: String, count: int) -> String:
	if not Ai.SERVERS.has(kind) or count < 1:
		return "Choose how many to buy."
	var s: Dictionary = Ai.SERVERS[kind]
	if not Era.open(s):
		return "That isn't on the market yet."
	if int(s.stage) > int(w.co.stage):
		return "Your company isn't at the stage for that hardware yet."
	if bays(w) + int(s.bays) * count > slots(w) + 48:
		return "There's no room for more servers. Build a GPU room or a machine hall first."
	var racks: int = maxi(0, ceili((units(w) + int(s.units) * count) / float(Ai.RACK.units)) - int(w.infra.racks))
	if not Fin.can_pay(w, (s.price + Ai.NETS[w.infra.net].price) * count + racks * Ai.RACK.price):
		return "There isn't enough cash for that."
	if racks > 0:
		_add_racks(w, racks)
	_add_servers(w, kind, count)
	return ""

static func buy_racks(w: Dictionary, count: int) -> String:
	if count < 1:
		return "Choose how many to buy."
	if (int(w.infra.racks) + count) * 48 > slots(w) + 96:
		return "There's no room for more servers. Build a GPU room or a machine hall first."
	if not Fin.can_pay(w, Ai.RACK.price * count):
		return "There isn't enough cash for that."
	_add_racks(w, count)
	return ""

static func buy_ram(w: Dictionary, gb: float) -> String:
	if gb < 1.0:
		return "Choose how many to buy."
	if w.infra.ram + gb > ram_max(w):
		return "The servers have no room for that much memory."
	if not Fin.can_pay(w, gb * Ai.RAM_GB_PRICE):
		return "There isn't enough cash for that."
	_add_ram(w, gb)
	return ""

static func net_cost(w: Dictionary, tier: String) -> float:
	return Ai.NETS[tier].price * maxi(1, servers(w))

static func set_net(w: Dictionary, tier: String) -> String:
	if not Ai.NETS.has(tier) or Ai.NETS[tier].gbps <= Ai.NETS[w.infra.net].gbps:
		return "Choose a faster network than the one you have."
	if not Era.open(Ai.NETS[tier]):
		return "That isn't on the market yet."
	if int(Ai.NETS[tier].stage) > int(w.co.stage):
		return "Your company isn't at the stage for that hardware yet."
	var cost := net_cost(w, tier)
	if not Fin.can_pay(w, cost):
		return "There isn't enough cash for that."
	Fin.buy_asset(w, "net", cost, 60)
	Fin.record(w, "equipment", -cost, "Network upgraded to {thing}", {"thing": "=" + Ai.NETS[tier].name})
	w.infra.net = tier
	return ""

static func buy_flash(w: Dictionary, tb: float) -> String:
	if tb <= 0.0:
		return "Choose how many to buy."
	if not Fin.can_pay(w, tb * Ai.FLASH_TB_PRICE):
		return "There isn't enough cash for that."
	Fin.buy_asset(w, "storage", tb * Ai.FLASH_TB_PRICE, 48)
	w.infra.flash += tb
	return ""

static func build_site(w: Dictionary, kind: String, region: String) -> String:
	if not Ai.SITES.has(kind) or not C.REGIONS.has(region):
		return "Choose a different place."
	var s: Dictionary = Ai.SITES[kind]
	if int(s.stage) > int(w.co.stage):
		return "Your company isn't at the stage for that building yet."
	if not w.infra.regions.has(region):
		return "Open an office in that region first."
	if s.has("regions") and not s.regions.has(region):
		return "There is no such place in that region."
	if not Era.open(s):
		return "Nobody can build there yet."
	if s.has("topic") and not w.rnd.done.has(s.topic):
		return "That needs a research topic first."
	if w.infra.sites.any(func(x): return x.kind == kind and x.region == region):
		return "There is already a building of that kind in that region."
	# no grid operator connects a data centre without an agreement
	if s.kw > 0.0 and Energy.booked(w, region, true) < Energy.promised(w, region) + s.kw:
		return T.t("The grid operator has to agree first: sign an agreement for {kw} kW more in that region.", {"kw": T.num(Energy.promised(w, region) + s.kw - Energy.booked(w, region, true))})
	var cost: float = s.price * w.cfg.costs
	if not Fin.can_pay(w, cost):
		return "There isn't enough cash for that."
	var line := 0 # the building can't open before it has electricity
	for d in Energy.lines(w, region, true):
		line = maxi(line, int(d.ready))
	Fin.buy_asset(w, "building", cost, 180)
	Fin.record(w, "equipment", -cost, "Building started: {thing}, {region}", {"thing": "=" + s.name, "region": "=" + C.REGIONS[region].name})
	w.infra.sites.append(Centre.found(w, kind, region, int(w.day), maxi(line, int(w.day) + int(s.days))))
	World.news(w, "company", "Building started: {thing}, {region}", {"thing": "=" + s.name, "region": "=" + C.REGIONS[region].name})
	return ""

static func repair_cost(w: Dictionary, kind: String) -> float:
	if Chips.is_own(kind):
		return worn(w, kind) * Chips.unit_cost(w, Chips.find(w, kind)) * 0.3
	return gpu_price(w, kind) * 0.14 * worn(w, kind) * Centre.parts_price(w)

## The infrastructure team repairs by itself, slowly; the maker does it at once for money.
static func repair(w: Dictionary, kind: String) -> String:
	if worn(w, kind) < 1:
		return "Nothing of that kind is broken."
	var cost := repair_cost(w, kind)
	if not Fin.can_pay(w, cost):
		return "There isn't enough cash for that."
	Fin.post(w, "power", -cost)
	Fin.record(w, "power", -cost, "{n} × {thing} repaired", {"n": worn(w, kind), "thing": "=" + C.GPUS[kind].name})
	w.infra.broken[kind] = 0
	return ""

static func cloud_limit(w: Dictionary) -> float:
	return [24.0, 160.0, 900.0, 6000.0, 40000.0, 200000.0][int(w.co.stage)]

static func set_cloud(w: Dictionary, cu: float) -> String:
	if cu < 0.0 or cu > cloud_limit(w):
		return "The cloud provider won't rent out that much to your company yet."
	w.infra.cloud = floorf(cu)
	return ""

## A year's agreement: a third cheaper, and paid whether it is used or not.
static func reserve_cloud(w: Dictionary, cu: float) -> String:
	if cu < 1.0:
		return "Choose how many to buy."
	if reserved_cu(w) + cu > cloud_limit(w):
		return "The cloud provider won't rent out that much to your company yet."
	w.infra.reserved.append({"id": World.id(w), "cu": floorf(cu), "rate": cu_price(w) * Ai.RESERVED.rate, "until": int(w.day) + int(Ai.RESERVED.days)})
	return ""

static func set_spot(w: Dictionary, cu: float) -> String:
	if cu < 0.0 or cu > cloud_limit(w):
		return "The cloud provider won't rent out that much to your company yet."
	w.infra.spot = floorf(cu)
	return ""

static func set_edge(w: Dictionary, cu: float) -> String:
	if cu < 0.0 or cu > cloud_limit(w) * 0.5:
		return "The cloud provider won't rent out that much to your company yet."
	w.infra.edge = floorf(cu)
	return ""

# ---------- time ----------

static func daily(w: Dictionary) -> void:
	for s in w.infra.sites:
		if not s.ready and int(w.day) >= int(s.due):
			s.ready = true
			Progress.award(w, "site")
			if Ai.SITES[s.kind].has("climate"):
				Progress.award(w, "extreme")
			if s.kind == "orbit":
				Progress.award(w, "astronaut")
			World.news(w, "company", "The new building is open: {thing}, {region}.", {"thing": "=" + Ai.SITES[s.kind].name, "region": "=" + C.REGIONS[s.region].name})
			World.timeline(w, "The new building is open: {thing}, {region}.", {"thing": "=" + Ai.SITES[s.kind].name, "region": "=" + C.REGIONS[s.region].name})
	for r in w.infra.reserved.duplicate():
		if int(w.day) >= int(r.until):
			w.infra.reserved.erase(r)
			World.news(w, "alert", "The agreement for {n} units of rented computing has ended.", {"n": roundi(r.cu)})

## Steadier power and cooling in own buildings, 0..1.
static func steady(w: Dictionary) -> float:
	var part := 0.0
	for s in w.infra.sites:
		if s.ready:
			part += Centre.slots(s) * Centre.steady(w, s)
	var here: int = int(office(w).slots) + int(w.infra.places) * Build.RACK_CARDS
	part += here * 0.15 * Centre.watch(w)
	var batteries: float = minf(1.0, w.campus.fx.ups / maxf(6.0, w.infra.places)) * 0.3 if w.campus.fx.ups > 0 else 0.0
	return minf(0.8, part / maxf(1.0, slots(w)) + batteries)

static func weekly(w: Dictionary) -> void:
	var care := Staff.eff(w, "infra")
	var hands: float = 0.7 + 3.0 * (Staff.out(w, "infra") + Tasks.extra(w, "repair")) + 0.15 * Staff.out(w, "software") + Centre.hands(w) + care(w).hands
	# hot and overclocked cards fail more often; backup power keeps them steady
	var heat := Energy.strain(w) * 0.9
	var wear: float = Energy.mode(w).fail * care(w).fail
	Energy.weekly(w)
	for k in w.infra.gpus:
		# last week's failures are repaired first, so a breakdown always costs at least some days
		var fixed: int = mini(worn(w, k), ceili(hands)) if hands > 0.0 else 0
		if fixed > 0:
			hands -= fixed
			w.infra.broken[k] = worn(w, k) - fixed
			Fin.post(w, "power", -gpu_price(w, k) * 0.05 * fixed * Centre.parts_price(w))
		var works: int = int(w.infra.gpus[k]) - broken(w, k)
		if works > 0:
			var rate: float = works * C.GPUS[k].fail / 4.3 * (1.5 - care) * (1.0 - steady(w)) * (0.9 + heat) * wear
			var n: int = mini(works, int(rate) + (1 if R.chance(w, rate - floorf(rate)) else 0))
			if n > 0:
				w.infra.broken[k] = worn(w, k) + n
				World.news(w, "infra", "{n} × {thing} broke down.", {"n": n, "thing": "=" + C.GPUS[k].name})
	if w.infra.spot > 0.0 and int(w.day) >= int(w.infra.spot_out) and R.chance(w, 0.1):
		w.infra.spot_out = int(w.day) + 7
		World.news(w, "infra", "The provider took its leftover computing back for a week.", {})

static func buy_storage(w: Dictionary, tb: float) -> String:
	if tb <= 0.0:
		return "Choose how many to buy."
	var cost := tb * C.STORAGE_TB_PRICE
	if not Fin.can_pay(w, cost):
		return "There isn't enough cash for that."
	Fin.buy_asset(w, "storage", cost, 48)
	w.infra.storage += tb
	return ""

static func open_region(w: Dictionary, id: String) -> String:
	if not C.REGIONS.has(id) or w.infra.regions.has(id):
		return "There is already an office in that region."
	if int(w.co.stage) < 2:
		return "Offices in other regions become available at a later company stage."
	if not Fin.can_pay(w, C.REGIONS[id].open):
		return "There isn't enough cash for that."
	Fin.buy_asset(w, "building", C.REGIONS[id].open, 60)
	w.infra.regions.append(id)
	World.news(w, "company", "A new office opened in the region {region}.", {"region": "=" + C.REGIONS[id].name})
	World.timeline(w, "A new office opened in the region {region}.", {"region": "=" + C.REGIONS[id].name})
	return ""
