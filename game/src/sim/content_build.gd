class_name Build
extends RefCounted
## What can be built: kinds of rooms, openings in walls, furniture and the
## offices a company can move into. One cell of the grid is one square metre.

## m2: building and fitting out one square metre
## at: "site" only in data centres, "office" only in the office
const ROOMS := {
	"office": {"name": "Office", "m2": 380.0, "stage": 0, "floor": "carpet", "wall": "c9ced6", "at": "office", "text": "Desks for a team. A team that sits together works better."},
	"hall": {"name": "Hall", "m2": 300.0, "stage": 0, "floor": "stone", "wall": "2f7d73", "text": "Leads people to the other rooms."},
	"meeting": {"name": "Meeting room", "m2": 460.0, "stage": 0, "floor": "wood", "wall": "8d99ab", "at": "office", "text": "Seats at a table raise the productivity of the whole company."},
	"break": {"name": "Break room", "m2": 430.0, "stage": 0, "floor": "wood", "wall": "b98a5e", "text": "Coffee, food and sofas keep morale up."},
	"exec": {"name": "Executive office", "m2": 620.0, "stage": 0, "floor": "wood", "wall": "57647a", "at": "office", "text": "A quiet office with space for a few people."},
	"lab": {"name": "Research laboratory", "m2": 900.0, "stage": 2, "floor": "tile", "wall": "d6e3e8", "at": "office", "text": "With two benches and 24 square metres it speeds up all research."},
	"server": {"name": "Server room", "m2": 1100.0, "stage": 1, "floor": "tile", "wall": "39424f", "text": "Rack places with power and cooling. Each one holds 12 graphics cards."},
	"store": {"name": "Storage room", "m2": 240.0, "stage": 0, "floor": "concrete", "wall": "7d8590", "text": "Space for boxes, and for a first server."},
	"workshop": {"name": "Maintenance area", "m2": 340.0, "stage": 1, "floor": "concrete", "wall": "9c8a68", "text": "Repair benches and spare parts bring broken graphics cards back sooner."},
	"guard": {"name": "Security room", "m2": 420.0, "stage": 1, "floor": "carpet", "wall": "5d6a7c", "text": "Somebody watches doors and cameras: fewer security incidents."},
	"noc": {"name": "Operations centre", "m2": 780.0, "stage": 2, "floor": "carpet", "wall": "2f3b4d", "text": "Control desks watch the machines of the whole company: fewer outages, and shorter ones."},
	"plant": {"name": "Cooling plant", "m2": 520.0, "stage": 2, "at": "site", "floor": "concrete", "wall": "7f98a3", "text": "Chillers for the whole building. They save energy."},
	"power": {"name": "Power room", "m2": 560.0, "stage": 2, "at": "site", "floor": "concrete", "wall": "8a7f6d", "text": "Transformers and generators. Racks without power stay dark."},
}
## through: people can walk through it; span: metres of wall it needs
const HOLES := {
	"door": {"name": "Door", "price": 450.0, "through": true, "text": "Every room needs one."},
	"glass": {"name": "Glass door", "price": 900.0, "through": true, "text": "Lets light and people through."},
	"gate": {"name": "Garage gate", "price": 1800.0, "through": true, "text": "One metre of a roller gate. Put several side by side."},
	"window": {"name": "Window", "price": 320.0, "through": false, "text": "Daylight makes desks nearby more comfortable."},
	"pane": {"name": "Glass wall", "price": 620.0, "through": false, "text": "Glass from floor to ceiling."},
}
const WALL_M := 95.0 # one metre of a wall inside a room
const DEMOLISH_M2 := 45.0
const REFIT_M2 := 120.0
const UPKEEP_M2 := 25.0 # a month, for each square metre the company added itself
const RACK_CARDS := 12
const STOREY_M2 := 140.0 # columns and a ceiling, for each square metre above the ground floor
const FLOORS := [2, 2, 3, 4, 5, 6] # how many floors a building may have, by company stage
const SITE_LAND_M2 := 45.0 # beside a data centre
const LAND_M2 := [60.0, 70.0, 80.0, 90.0, 100.0]

const GROUPS := {"work": "Office", "meet": "Meeting", "rest": "Break", "tech": "Technology", "decor": "Decoration", "way": "Floors", "dc": "Data centre"}
## size: cells across and deep, seen from the front; solid: rows that block the way, from the back (0: all of them);
## seats: [x, z, turn, pose] in metres from the back left corner; turn 0 looks at the front, 2 at the back.
const ITEMS := {
	"desk": {"name": "Workstation", "group": "work", "size": [2, 2], "solid": 1, "price": 1800.0, "rooms": ["office", "exec", "lab", "store"], "seats": [[1.0, 1.28, 2, "type"]], "text": "Desk, chair and computer for one person."},
	"boss": {"name": "Executive desk", "group": "work", "size": [3, 3], "solid": 2, "price": 5200.0, "rooms": ["office", "exec"], "seats": [[1.5, 0.45, 0, "type"]], "back": true, "comfort": 3.0, "stage": 1, "text": "A large desk with a leather chair. Counts as a workstation."},
	"bench": {"name": "Laboratory bench", "group": "work", "size": [3, 2], "solid": 1, "price": 8500.0, "rooms": ["lab"], "seats": [[0.8, 1.35, 2, "stand"], [2.2, 1.35, 2, "stand"]], "stage": 2, "text": "Instruments and test machines for experiments."},
	"board": {"name": "Whiteboard", "group": "work", "size": [2, 1], "solid": 0, "walk": true, "wall": true, "price": 380.0, "comfort": 1.0, "seats": [[1.0, 0.75, 2, "stand"]], "text": "Hangs on a wall. Ideas need space."},
	"shelf": {"name": "Bookshelf", "group": "work", "size": [2, 1], "solid": 0, "price": 420.0, "comfort": 1.0, "text": "Books, folders and a few trophies."},
	"cabinet": {"name": "Filing cabinet", "group": "work", "size": [1, 1], "solid": 0, "price": 260.0, "comfort": 0.4, "text": "Someone still prints things."},
	"printer": {"name": "Printer", "group": "work", "size": [1, 1], "solid": 0, "price": 700.0, "comfort": 0.6, "text": "It jams on Mondays."},
	"table": {"name": "Meeting table", "group": "meet", "size": [4, 4], "solid": 4, "ring": true, "price": 3400.0, "rooms": ["meeting", "exec", "office", "break"], "meet": 6, "seats": [[1.1, 0.55, 0, "sit"], [2.0, 0.55, 0, "sit"], [2.9, 0.55, 0, "sit"], [1.1, 3.45, 2, "sit"], [2.0, 3.45, 2, "sit"], [2.9, 3.45, 2, "sit"]], "text": "Six seats. Meetings happen here."},
	"round": {"name": "Conference table", "group": "meet", "size": [6, 5], "solid": 4, "ring": true, "price": 7800.0, "rooms": ["meeting", "break"], "meet": 10, "stage": 1, "seats": [[1.4, 0.55, 0, "sit"], [2.45, 0.5, 0, "sit"], [3.55, 0.5, 0, "sit"], [4.6, 0.55, 0, "sit"], [1.4, 4.45, 2, "sit"], [2.45, 4.5, 2, "sit"], [3.55, 4.5, 2, "sit"], [4.6, 4.45, 2, "sit"], [0.5, 2.5, 3, "sit"], [5.5, 2.5, 1, "sit"]], "text": "Ten seats around one large table."},
	"screen": {"name": "Wall screen", "group": "meet", "size": [2, 1], "solid": 0, "walk": true, "wall": true, "price": 1600.0, "comfort": 1.0, "text": "Shows the company's figures."},
	"kitchen": {"name": "Kitchen counter", "group": "rest", "size": [3, 1], "solid": 0, "price": 4200.0, "rest": 4.0, "rooms": ["break", "office", "hall", "store"], "seats": [[0.7, 1.45, 2, "stand"], [2.2, 1.45, 2, "stand"]], "text": "Sink, fridge and a coffee machine."},
	"coffee": {"name": "Coffee machine", "group": "rest", "size": [1, 1], "solid": 0, "price": 1100.0, "rest": 2.0, "seats": [[0.5, 1.4, 2, "stand"]], "text": "The most important machine in the building."},
	"cooler": {"name": "Water cooler", "group": "rest", "size": [1, 1], "solid": 0, "price": 320.0, "rest": 1.0, "seats": [[0.5, 1.35, 2, "stand"]], "text": "Where news travels."},
	"vending": {"name": "Vending machine", "group": "rest", "size": [1, 1], "solid": 0, "price": 1900.0, "rest": 2.0, "seats": [[0.5, 1.4, 2, "stand"]], "text": "Snacks at any hour."},
	"dining": {"name": "Dining table", "group": "rest", "size": [3, 3], "solid": 4, "ring": true, "price": 1300.0, "rest": 3.0, "rooms": ["break", "hall", "office"], "seats": [[1.5, 0.5, 0, "sit"], [1.5, 2.5, 2, "sit"], [0.5, 1.5, 3, "sit"], [2.5, 1.5, 1, "sit"]], "text": "Lunch for four."},
	"sofa": {"name": "Sofa", "group": "rest", "size": [2, 1], "solid": 0, "price": 1400.0, "rest": 2.5, "comfort": 1.0, "seats": [[0.6, 0.62, 0, "sit"], [1.4, 0.62, 0, "sit"]], "text": "For short breaks and long thoughts."},
	"armchair": {"name": "Armchair", "group": "rest", "size": [1, 1], "solid": 0, "price": 650.0, "rest": 1.2, "comfort": 0.6, "seats": [[0.5, 0.6, 0, "sit"]], "text": "Nobody wants to get up again."},
	"rack": {"name": "Rack place", "group": "tech", "size": [1, 1], "solid": 0, "price": 22500.0, "rooms": ["server"], "stage": 1, "seats": [[0.5, 1.45, 2, "stand"]], "text": "A rack with power, cooling and network for 12 graphics cards."},
	"locker": {"name": "Server cabinet", "group": "tech", "size": [1, 1], "solid": 0, "price": 0.0, "fixed": true, "rooms": ["store", "server", "hall", "office"], "seats": [[0.5, 1.45, 2, "stand"]], "text": "Came with the office. Holds the first graphics cards."},
	"cooling": {"name": "Cooling unit", "group": "tech", "size": [1, 1], "solid": 0, "price": 6500.0, "rooms": ["server"], "stage": 1, "cool": 8, "text": "Keeps eight racks cool. Hot racks break down more often."},
	"power": {"name": "Backup power", "group": "tech", "size": [1, 1], "solid": 0, "price": 9800.0, "rooms": ["server", "store", "power"], "stage": 1, "ups": 12, "text": "Batteries for twelve racks. Fewer outages."},
	"stairs": {"name": "Stairs", "group": "way", "size": [2, 4], "solid": 0, "price": 5200.0, "climb": "stairs", "text": "Lead one floor up. They need a room above them and free space at both ends."},
	"lift": {"name": "Lift", "group": "way", "size": [2, 2], "solid": 0, "price": 26000.0, "climb": "lift", "stage": 2, "text": "Stops on every floor above it. Without one, nobody likes to work higher than the first floor."},
	"console": {"name": "Control desk", "group": "tech", "size": [3, 2], "solid": 1, "price": 5200.0, "rooms": ["noc", "guard"], "stage": 1, "watch": 1, "seats": [[0.9, 1.35, 2, "type"], [2.1, 1.35, 2, "type"]], "text": "In an operations centre it watches 128 racks, in a security room the doors and cameras of one building."},
	"videowall": {"name": "Video wall", "group": "tech", "size": [4, 1], "solid": 0, "walk": true, "wall": true, "price": 9500.0, "rooms": ["noc"], "stage": 2, "watch": 1, "text": "Everybody sees at once where something is wrong. Watches 128 more racks."},
	"workbench": {"name": "Repair bench", "group": "tech", "size": [2, 2], "solid": 1, "price": 4800.0, "rooms": ["workshop"], "stage": 1, "mend": 1, "seats": [[0.6, 1.35, 2, "stand"], [1.4, 1.35, 2, "stand"]], "text": "Two benches repair one more graphics card a week."},
	"spares": {"name": "Spare parts", "group": "tech", "size": [2, 1], "solid": 0, "price": 3600.0, "rooms": ["workshop", "store"], "stage": 1, "spares": 1, "seats": [[1.0, 1.4, 2, "stand"]], "text": "Parts at hand make every repair 8% cheaper, up to five shelves."},
	"pod": {"name": "Dense rack", "group": "dc", "size": [1, 1], "solid": 0, "price": 36000.0, "rooms": ["server"], "at": "site", "stage": 2, "load": 2, "seats": [[0.5, 1.45, 2, "stand"]], "text": "Holds 24 graphics cards. Needs the power and cooling of two ordinary racks."},
	"trafo": {"name": "Transformer", "group": "dc", "size": [2, 2], "solid": 0, "price": 58000.0, "rooms": ["power"], "at": "site", "stage": 2, "feeds": 64, "seats": [[1.0, 2.45, 2, "stand"]], "text": "Power for 32 dense racks. Racks without power stay dark."},
	"generator": {"name": "Generator", "group": "dc", "size": [3, 2], "solid": 0, "price": 46000.0, "rooms": ["power"], "at": "site", "stage": 2, "ups": 64, "seats": [[1.5, 2.45, 2, "stand"]], "text": "Keeps 32 dense racks running through a power cut."},
	"chiller": {"name": "Chiller", "group": "dc", "size": [3, 2], "solid": 0, "price": 52000.0, "rooms": ["plant"], "at": "site", "stage": 2, "cool": 64, "chill": 64, "seats": [[1.5, 2.45, 2, "stand"]], "text": "Cools 32 dense racks and lowers the energy bill by up to 15%."},
	"switch": {"name": "Core switch", "group": "dc", "size": [1, 1], "solid": 0, "price": 24000.0, "rooms": ["server", "noc"], "at": "site", "stage": 2, "net": 64, "text": "Links 32 dense racks. With too few, large training runs wait for data."},
	"array": {"name": "Storage system", "group": "dc", "size": [2, 1], "solid": 0, "price": 27000.0, "rooms": ["server", "store"], "at": "site", "stage": 2, "tb": 500, "seats": [[1.0, 1.4, 2, "stand"]], "text": "500 TB for datasets and models."},
	"plant": {"name": "Large plant", "group": "decor", "size": [1, 1], "solid": 0, "price": 140.0, "comfort": 2.0, "text": "Green helps."},
	"bush": {"name": "Flower box", "group": "decor", "size": [2, 1], "solid": 0, "price": 260.0, "comfort": 3.0, "text": "A low box full of leaves."},
	"lamp": {"name": "Floor lamp", "group": "decor", "size": [1, 1], "solid": 0, "price": 180.0, "comfort": 1.2, "text": "Warm light for late evenings."},
	"art": {"name": "Painting", "group": "decor", "size": [2, 1], "solid": 0, "walk": true, "wall": true, "price": 600.0, "comfort": 1.8, "text": "Nobody is sure what it shows."},
	"rug": {"name": "Rug", "group": "decor", "size": [3, 2], "solid": 0, "walk": true, "flat": true, "price": 340.0, "comfort": 1.2, "text": "Soft underfoot. Furniture can stand on it."},
	"reception": {"name": "Reception desk", "group": "decor", "size": [3, 2], "solid": 1, "price": 2600.0, "comfort": 1.0, "rooms": ["hall", "office"], "seats": [[1.5, 1.3, 2, "type"]], "text": "The first thing visitors see."},
}

## Ready-made rooms with everything in them: [kind, width, depth, [[item, x, z, turn], ...]]
const BLUEPRINTS := {
	"office4": {"name": "Small office, 4 desks", "kind": "office", "size": [6, 6], "stage": 0, "items": [["desk", 1, 1, 2], ["desk", 3, 1, 2], ["desk", 1, 3, 0], ["desk", 3, 3, 0], ["plant", 5, 5, 0]]},
	"office10": {"name": "Office, 10 desks", "kind": "office", "size": [12, 6], "stage": 0, "items": [["desk", 1, 1, 2], ["desk", 3, 1, 2], ["desk", 5, 1, 2], ["desk", 7, 1, 2], ["desk", 9, 1, 2], ["desk", 1, 3, 0], ["desk", 3, 3, 0], ["desk", 5, 3, 0], ["desk", 7, 3, 0], ["desk", 9, 3, 0], ["plant", 11, 5, 0], ["plant", 0, 5, 0]]},
	"meeting6": {"name": "Meeting room, 6 seats", "kind": "meeting", "size": [6, 6], "stage": 0, "items": [["table", 1, 1, 0], ["plant", 5, 0, 0]]},
	"break": {"name": "Break room", "kind": "break", "size": [8, 6], "stage": 0, "items": [["kitchen", 0, 0, 0], ["vending", 4, 0, 0], ["dining", 0, 3, 0], ["dining", 4, 3, 0], ["plant", 7, 0, 0]]},
	"server8": {"name": "Server room, 8 racks", "kind": "server", "size": [6, 6], "stage": 1, "items": [["rack", 1, 1, 0], ["rack", 2, 1, 0], ["rack", 3, 1, 0], ["rack", 4, 1, 0], ["rack", 1, 4, 0], ["rack", 2, 4, 0], ["rack", 3, 4, 0], ["rack", 4, 4, 0], ["cooling", 0, 0, 0]]},
	"noc2": {"name": "Operations centre, 2 desks", "kind": "noc", "size": [9, 6], "stage": 2, "items": [["videowall", 2, 0, 0], ["console", 1, 2, 0], ["console", 5, 2, 0], ["plant", 8, 5, 0]]},
	"workshop1": {"name": "Maintenance area", "kind": "workshop", "size": [6, 5], "stage": 1, "items": [["workbench", 0, 0, 0], ["spares", 3, 0, 0]]},
	"dc16": {"name": "Hall, 16 dense racks", "kind": "server", "size": [10, 7], "stage": 2, "at": "site", "items": [["pod", 1, 1, 0], ["pod", 2, 1, 0], ["pod", 3, 1, 0], ["pod", 4, 1, 0], ["pod", 5, 1, 0], ["pod", 6, 1, 0], ["pod", 7, 1, 0], ["pod", 8, 1, 0], ["pod", 1, 4, 0], ["pod", 2, 4, 0], ["pod", 3, 4, 0], ["pod", 4, 4, 0], ["pod", 5, 4, 0], ["pod", 6, 4, 0], ["pod", 7, 4, 0], ["pod", 8, 4, 0], ["switch", 9, 1, 0]]},
	"power1": {"name": "Power room", "kind": "power", "size": [9, 5], "stage": 2, "at": "site", "items": [["trafo", 1, 1, 0], ["generator", 4, 1, 0]]},
	"cool1": {"name": "Cooling plant", "kind": "plant", "size": [6, 5], "stage": 2, "at": "site", "items": [["chiller", 1, 1, 0]]},
	"lab": {"name": "Laboratory, 3 benches", "kind": "lab", "size": [10, 6], "stage": 2, "items": [["bench", 0, 0, 0], ["bench", 3, 0, 0], ["bench", 7, 0, 0], ["desk", 7, 4, 0], ["plant", 0, 5, 0]]},
}
