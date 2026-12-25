class_name Walkers
extends Node3D
## Robots and the cat: everything that walks through the building without
## being on the payroll. They stay on the ground floor.

var paths: Paths
var list := []
var rng := RandomNumberGenerator.new()
var level := 0
var hour := 12.0 # the museum has opening hours
var _items := []
var _key := ""

func _init() -> void:
	rng.seed = 21

## who: [{kind, look}], in the building whose paths these are.
func show_all(who: Array, built: Paths, c: Dictionary, key: String) -> void:
	key += str(who)
	if key == _key and built == paths:
		return
	_key = key
	paths = built
	_items = c.get("items", [])
	for x in list:
		x.node.queue_free()
	list = []
	var cells := []
	var inside := [] # of the museum
	for r in c.rooms:
		if int(r.floor) == 0:
			for cell in r.cells:
				if not paths.map.solid.has(cell):
					cells.append(cell)
					if r.kind == "museum": inside.append(cell)
	if cells.is_empty():
		return
	for i in who.size():
		var guest: bool = who[i].kind == "guest"
		var n: MeshInstance3D = Crowd.figure(int(who[i].look), Color.from_hsv(fmod(i * 0.37 + 0.1, 1.0), 0.35, 0.6)) if guest else MeshInstance3D.new()
		if not guest: n.mesh = Kit.cat(int(who[i].look)) if who[i].kind == "cat" else Kit.robot(who[i].kind, int(who[i].look))
		add_child(n)
		var x := {"kind": who[i].kind, "node": n, "at": Paths.place(inside[rng.randi() % inside.size()] if guest and inside else cells[rng.randi() % cells.size()]), "way": PackedVector2Array(), "step": 0, "left": rng.randf() * 4.0, "yaw": rng.randf() * TAU, "phase": rng.randf() * 9.0, "up": 0.0, "goal_up": 0.0, "nap": false}
		list.append(x)
		_place(x)

func _place(x: Dictionary) -> void:
	x.node.position = Vector3(x.at.x, 0.02 + x.up, x.at.y)
	x.node.rotation.y = x.yaw
	x.node.visible = level >= 0

## Where to next: a robot goes to machines or desks, the cat wherever it likes.
func _next(x: Dictionary) -> void:
	var want: Array = {"guest": Museum.THINGS.keys(), "cat": ["sofa", "armchair", "desk", "plant", "rug", "kitchen", "bench"], "mender": ["rack", "pod", "bath", "cooling", "chiller", "ac", "trafo", "workbench"], "helper": ["desk", "kitchen", "coffee", "table", "sofa"]}.get(x.kind, ["desk"])
	var able := _items.filter(func(i): return int(i.floor) == 0 and i.kind in want)
	x.nap = false
	x.goal_up = 0.0
	if able.is_empty():
		x.left = 3.0
		return
	var i: Dictionary = able[rng.randi() % able.size()]
	var s := Campus.size_of(i.kind, int(i.rot))
	var to := Vector2(i.x + s.x / 2.0, i.z + s.y / 2.0)
	var spot := paths.beside(to, rng)
	if not spot.is_finite():
		x.left = 1.0
		return
	x.way = paths.find(x.at, spot)
	x.step = 1
	for q in x.way:
		if Paths.floor_of(q) != 0: # no stairs for them
			x.way = PackedVector2Array()
			x.left = 1.0
			return
	x["face"] = to
	x.left = rng.randf_range(7.0, 16.0)
	if x.kind == "cat" and i.kind in ["sofa", "armchair", "bench"] and rng.randf() < 0.75:
		x["jump"] = [to, 0.46]
		x.left = rng.randf_range(20.0, 60.0)
	elif x.kind == "cat" and i.kind == "desk" and rng.randf() < 0.4:
		x["jump"] = [to, 0.75]
		x.left = rng.randf_range(10.0, 22.0)
	else:
		x.erase("jump")

func step(delta: float, pace: float) -> void:
	for x in list:
		if not x.way.is_empty():
			var long: float = delta * minf(pace, 2.2) * ({"cat": 0.9, "guest": 0.95}.get(x.kind, 0.75))
			x.up = move_toward(x.up, 0.0, delta * 3.0)
			while long > 0.0 and x.step < x.way.size():
				var d: Vector2 = x.way[x.step] - x.at
				if d.length() > 0.001:
					x.yaw = rotate_toward(x.yaw, atan2(d.x, d.y), delta * 7.0)
				if d.length() <= long:
					long -= d.length()
					x.at = x.way[x.step]
					x.step += 1
				else:
					x.at += d.normalized() * long
					long = 0.0
			x.phase += delta * 9.0 * pace
			if x.step >= x.way.size():
				x.way = PackedVector2Array()
				if x.has("jump"):
					x.at = x.jump[0]
					x.goal_up = x.jump[1]
					x.nap = true
				elif x.has("face"):
					x.yaw = atan2(x.face.x - x.at.x, x.face.y - x.at.y)
		else:
			x.left -= delta * pace
			x.phase += delta * 1.6
			x.up = move_toward(x.up, x.goal_up, delta * 2.4)
			if x.left <= 0.0:
				if x.nap: # down again, to a free place
					var spot := paths.beside(x.at, rng)
					if spot.is_finite():
						x.at = spot
				_next(x)
		_place(x)
		var n: MeshInstance3D = x.node
		if x.kind == "guest":
			_stroll(x)
		elif x.kind == "cat":
			var lie: float = 0.55 if x.nap and x.up > 0.3 else 1.0
			n.scale = n.scale.lerp(Vector3(1.0, lie * (1.0 + sin(x.phase) * 0.02), 1.0), 0.12)
			n.position.y += absf(sin(x.phase)) * 0.018 if not x.way.is_empty() else 0.0
		else:
			n.position.y += 0.012 * sin(x.phase * 0.7) if x.kind != "mender" else 0.0

## A visitor walks, stands still, and looks closely.
func _stroll(x: Dictionary) -> void:
	var n: MeshInstance3D = x.node
	n.visible = level >= 0 and hour >= 9.0 and hour < 18.5
	var s := sin(x.phase * 0.5)
	var c := cos(x.phase * 0.5)
	if x.way.is_empty():
		n.set_instance_shader_parameter("legs", Vector4(0.0, 0.04, 0.0, 0.04))
		n.set_instance_shader_parameter("arms", Vector4(0.1, 0.5, 0.3 + maxf(0.0, s) * 0.9, 0.9))
		n.set_instance_shader_parameter("body", Vector4(0.06, s * 0.3, 0.12, 0.1))
	else:
		n.set_instance_shader_parameter("legs", Vector4(s * 0.45, maxf(0.0, -c) * 0.7 + 0.06, -s * 0.45, maxf(0.0, c) * 0.7 + 0.06))
		n.set_instance_shader_parameter("arms", Vector4(-s * 0.35, 0.28, s * 0.35, 0.28))
		n.set_instance_shader_parameter("body", Vector4(0.03, 0, 0, 0.08))

func show_level(n: int) -> void:
	level = n
	for x in list:
		x.node.visible = n >= 0

func napping() -> bool:
	return list.any(func(x): return x.kind == "cat" and x.nap)
