class_name Ai
extends RefCounted
## Every fictional fact of AI development: servers, networks, data, model
## designs, training methods, benchmarks and hosting. (Graphics cards and
## research topics are in content.gd.)
##
## All of it is made up for the game. Nothing here describes, measures or uses
## the player's own computer, and no real model is ever trained.

# ---------- hardware ----------

## bays: cards it holds; ram: GB it comes with; units: height in a rack (0: stands on the floor)
const SERVERS := {
	"bench": {"name": "Bench server", "bays": 8, "ram": 64.0, "ram_max": 512.0, "units": 0, "watts": 350.0, "price": 6000.0, "upkeep": 40.0, "stage": 0},
	"r8": {"year": 2003.0, "name": "Rack server R8", "bays": 8, "ram": 128.0, "ram_max": 1024.0, "units": 4, "watts": 450.0, "price": 9500.0, "upkeep": 55.0, "stage": 1},
	"r16": {"year": 2012.0, "name": "GPU server R16", "bays": 16, "ram": 256.0, "ram_max": 4096.0, "units": 7, "watts": 800.0, "price": 24000.0, "upkeep": 120.0, "stage": 2},
	"pod": {"year": 2020.0, "name": "Dense pod P48", "bays": 48, "ram": 1024.0, "ram_max": 24576.0, "units": 21, "watts": 2200.0, "price": 82000.0, "upkeep": 380.0, "stage": 3},
}
const RACK := {"name": "Server rack", "units": 42, "price": 3200.0, "upkeep": 25.0}
const RAM_GB_PRICE := 12.0
## gbps: speed between servers; price: for each server
const NETS := {
	"eth": {"name": "Ethernet 25", "gbps": 25.0, "price": 0.0, "stage": 0},
	"fast": {"year": 2010.0, "name": "Ethernet 100", "gbps": 100.0, "price": 1500.0, "stage": 1},
	"lattice": {"year": 2016.0, "name": "Lattice 400", "gbps": 400.0, "price": 5200.0, "stage": 2},
	"optical": {"year": 2023.0, "name": "Lattice Optical 1600", "gbps": 1600.0, "price": 16000.0, "stage": 4},
	"photon": {"year": 2029.0, "name": "Photon link 6400", "gbps": 6400.0, "price": 41000.0, "stage": 4},
}
const FLASH_TB_PRICE := 260.0
## A building of its own for hardware, in a region where the company has an office.
## slots: cards the finished building holds; the player can change all of it afterwards (see Centre)
const SITES := {
	"plot": {"name": "Site of your own", "slots": 0, "kw": 500.0, "price": 190000.0, "month": 5000.0, "days": 10, "power": 1.0, "steady": 0.0, "stage": 2, "text": "Land, a gatehouse and a power line. You design the data centre yourself."},
	"hall": {"name": "Machine hall", "slots": 288, "kw": 500.0, "price": 620000.0, "month": 13000.0, "days": 45, "power": 1.0, "steady": 0.15, "stage": 2},
	"centre": {"name": "Data centre", "slots": 1536, "kw": 2500.0, "price": 3400000.0, "month": 62000.0, "days": 90, "power": 0.85, "steady": 0.35, "stage": 3},
	"campus": {"name": "Data centre campus", "slots": 12288, "kw": 15000.0, "price": 24000000.0, "month": 420000.0, "days": 160, "power": 0.72, "steady": 0.55, "stage": 4},
	# --- places where nobody else builds. shape: the building; climate: see Energy.CLIMATE; reach: how fast technicians get anything done there
	"mine": {"name": "Old salt mine", "shape": "centre", "slots": 1536, "kw": 2500.0, "price": 2700000.0, "month": 41000.0, "days": 130, "power": 1.0, "steady": 0.35, "stage": 3, "climate": "mine", "terrain": "mine", "reach": 0.8, "under": true, "regions": ["anatolia", "continental"], "text": "Two hundred metres under the ground it is 12 degrees all year. No storm, no thief and no sun gets there."},
	"polar": {"name": "Arctic station", "shape": "centre", "slots": 1536, "kw": 2500.0, "price": 4900000.0, "month": 74000.0, "days": 170, "power": 1.0, "steady": 0.35, "stage": 3, "climate": "polar", "terrain": "snow", "reach": 0.65, "regions": ["continental", "atlantic", "pacific"], "text": "The air outside cools for nothing nearly all year. Technicians travel for days, and snow lies on every panel."},
	"desert": {"name": "Desert station", "shape": "centre", "slots": 1536, "kw": 2500.0, "price": 4100000.0, "month": 52000.0, "days": 110, "power": 1.0, "steady": 0.35, "stage": 3, "climate": "desert", "terrain": "sand", "reach": 0.8, "year": 2009.0, "regions": ["anatolia", "atlantic", "southern"], "text": "Eight hours of full sun a day for panels, and land without end. Cooling is hard work, and sandstorms wear machines down."},
	"deep": {"name": "Undersea vault", "shape": "centre", "slots": 1536, "kw": 2500.0, "price": 11500000.0, "month": 88000.0, "days": 260, "power": 1.0, "steady": 0.35, "stage": 4, "climate": "deep", "terrain": "sea", "reach": 0.3, "under": true, "year": 2018.0, "regions": ["continental", "atlantic", "pacific"], "text": "Cold water all around and no dust in the air: machines last twice as long. When something fails, a ship has to come."},
	# sunlit: kilowatts from its own panels, day and night; no grid operator is asked
	"orbit": {"name": "Station in orbit", "shape": "centre", "slots": 1536, "kw": 0.0, "price": 780000000.0, "month": 3400000.0, "days": 420, "power": 1.0, "steady": 0.35, "stage": 4, "climate": "orbit", "terrain": "space", "reach": 0.18, "under": true, "year": 2040.0, "topic": "orbit", "sunlit": 60000.0, "regions": ["anatolia", "continental", "atlantic", "pacific", "southern"], "text": "Four hundred kilometres above everybody. Power comes from the sun, day and night, and heat simply leaves. When something fails, a rocket has to come."},
	"moon": {"name": "Moon base", "shape": "centre", "slots": 1536, "kw": 0.0, "price": 2900000000.0, "month": 7200000.0, "days": 700, "power": 1.0, "steady": 0.35, "stage": 5, "climate": "moon", "terrain": "moon", "reach": 0.12, "under": true, "year": 2047.0, "topic": "moon", "sunlit": 80000.0, "regions": ["continental", "atlantic", "pacific"], "text": "No storm, no neighbour, no law against noise. Everybody who works there writes a book about it."},
}
const CLOUD_GB_PER_CU := 12.0
const RESERVED := {"rate": 0.64, "days": 365}
const SPOT_RATE := 0.38
const EDGE_CU_MONTH := 1050.0 # managed hosting capacity: only serves customers, close to them

# ---------- data ----------

const LANGS := {"en": "English", "tr": "Turkish", "de": "German", "fr": "French", "es": "Spanish", "ar": "Arabic", "zh": "Chinese", "ja": "Japanese"}
## the languages most customers of a region want
const REGION_LANGS := {"anatolia": ["tr", "ar"], "continental": ["de", "fr"], "atlantic": ["en", "es"], "pacific": ["zh", "ja"], "southern": ["es", "ar"]}

## record: tokens in one record; price: against general text; feeds: benchmarks this data teaches
const DOMAINS := {
	"web": {"name": "General text", "record": 720.0, "price": 0.8, "stage": 0, "feeds": {"knowledge": 1.0, "english": 0.6}, "text": "Broad knowledge of the world."},
	"code": {"name": "Source code", "record": 950.0, "price": 1.2, "stage": 0, "feeds": {"coding": 1.0, "reasoning": 0.3}, "text": "Programs, with their tests and explanations."},
	"math": {"name": "Mathematics and science", "record": 620.0, "price": 1.4, "stage": 0, "feeds": {"math": 1.0, "reasoning": 0.55, "knowledge": 0.3}, "text": "Problems with worked solutions, and research articles."},
	"dialog": {"name": "Conversations and instructions", "record": 380.0, "price": 1.5, "stage": 0, "feeds": {"instruction": 1.0, "context": 0.2}, "text": "Requests with good answers."},
	"business": {"name": "Business documents", "record": 1400.0, "price": 1.3, "stage": 1, "feeds": {"enterprise": 1.0, "context": 0.4, "industry": 0.2}, "text": "Reports, contracts, tables and support cases."},
	"industry": {"name": "Industry records", "record": 1100.0, "price": 1.7, "stage": 1, "feeds": {"industry": 1.0, "enterprise": 0.3}, "text": "Machine logs, clinical texts and technical manuals."},
	"media": {"name": "Images and audio", "record": 1800.0, "price": 1.6, "stage": 1, "feeds": {"media": 1.0}, "text": "Pictures and recordings with descriptions."},
}
## which data suits a market best
const SEGMENT_DOMAIN := {"general": "dialog", "coding": "code", "education": "math", "data": "math", "image": "media", "audio": "media", "enterprise": "business", "research": "math", "industry": "industry", "healthcare": "industry", "robotics": "industry", "space": "math"}
const LICENCES := {
	"open": {"name": "Open licence", "text": "Free to use, also commercially."},
	"licensed": {"name": "Commercial licence", "text": "Paid for, with clear rights."},
	"owned": {"name": "Owned by the company", "text": "Made here. Nobody else has it."},
	"consent": {"name": "Used with customers' consent", "text": "Customers agreed to its use."},
	"unclear": {"name": "Unclear rights", "text": "Somebody may claim it later. Have the rights cleared before you sell a model trained on it."},
}
const MADE := {"start": "Founders' collection", "create": "Written by the data team", "buy": "Bought", "search": "Found by the research team", "project": "From a customer project", "feedback": "From product feedback", "synthetic": "Generated by a simulated model", "merge": "Combined", "package": "Bought for a model"}
## work: days of data work for the first billion tokens' worth; money: credits for each billion tokens
const JOBS := {
	"create": {"name": "Write a new dataset", "work": 9.0, "money": 900.0, "text": "The data team collects and writes the material. It belongs to the company."},
	"search": {"name": "Search for open data", "work": 14.0, "money": 0.0, "text": "Free, but nobody knows what turns up. Some of it has unclear rights."},
	"synthetic": {"name": "Generate data with a model", "work": 7.0, "money": 60.0, "topic": "synthetic", "text": "Your best simulated model writes practice material: tidy and well labelled, but not very varied."},
	"clean": {"name": "Clean", "work": 3.0, "money": 25.0, "text": "Removes duplicates and junk. The dataset gets a little smaller and much better."},
	"label": {"name": "Label", "work": 4.0, "money": 170.0, "text": "People mark what is what. Supervised methods need this."},
	"check": {"name": "Check facts", "work": 5.0, "money": 120.0, "text": "Specialists correct mistakes, which raises accuracy."},
	"expand": {"name": "Expand by half", "work": 5.0, "money": 430.0, "text": "More material of the same kind. The new part still needs cleaning."},
	"language": {"name": "Add a language", "work": 5.0, "money": 260.0, "text": "Translations and original texts in one more language."},
	"rights": {"name": "Clear the rights", "work": 4.0, "money": 300.0, "text": "Lawyers find the owners and pay them. The licence becomes commercial."},
}
const SELLERS := ["Parchment Data", "Lexica House", "Open Shelf", "Meridian Records", "Tessera Labels", "Quillworks", "Granary Archive", "Northline Corpora"]
const TB_PER_BILLION := 0.004 # storage for a billion tokens

# ---------- model designs ----------

## Anchors for the size of a model (billions of parameters): everything between them is interpolated.
const ANCHORS := [
	{"p": 0.1, "base": 9.0, "work": 20.0, "compute": 15.0, "serve": 0.22, "tb": 0.5},
	{"p": 0.3, "base": 14.0, "work": 30.0, "compute": 40.0, "serve": 0.4, "tb": 1.0},
	{"p": 3.0, "base": 23.0, "work": 75.0, "compute": 200.0, "serve": 1.0, "tb": 4.0},
	{"p": 20.0, "base": 35.0, "work": 330.0, "compute": 2200.0, "serve": 2.6, "tb": 20.0},
	{"p": 120.0, "base": 47.0, "work": 1300.0, "compute": 26000.0, "serve": 7.0, "tb": 90.0},
	{"p": 700.0, "base": 58.0, "work": 4200.0, "compute": 240000.0, "serve": 16.0, "tb": 400.0},
	{"p": 2000.0, "base": 64.0, "work": 8200.0, "compute": 950000.0, "serve": 34.0, "tb": 1000.0},
]
const PARAMS := [0.0001, 0.0003, 0.0007, 0.001, 0.002, 0.003, 0.005, 0.007, 0.01, 0.013, 0.02, 0.034, 0.05, 0.07, 0.1, 0.3, 1.0, 3.0, 7.0, 13.0, 20.0, 34.0, 70.0, 120.0, 250.0, 400.0, 700.0, 1200.0, 2000.0]
## the size class of the largest models each class covers
const CLASS_MAX := {"nano": 0.9, "small": 9.0, "medium": 45.0, "large": 260.0, "frontier": 1e9}
const CLASS_PARAMS := {"nano": 0.3, "small": 3.0, "medium": 20.0, "large": 120.0, "frontier": 700.0}

const DIMS := {
	"math": "Mathematics", "coding": "Coding", "reasoning": "Reasoning", "knowledge": "General knowledge", "turkish": "Turkish", "english": "English",
	"languages": "Other languages", "instruction": "Following instructions", "context": "Understanding long texts", "enterprise": "Enterprise tasks", "industry": "Industry tasks", "media": "Images and audio",
}
## what customers of a market notice about a model
const SEGMENT_DIMS := {
	"general": {"knowledge": 0.35, "instruction": 0.35, "english": 0.15, "reasoning": 0.15},
	"coding": {"coding": 0.7, "instruction": 0.15, "reasoning": 0.15},
	"education": {"math": 0.35, "knowledge": 0.35, "instruction": 0.3},
	"data": {"math": 0.4, "coding": 0.25, "enterprise": 0.2, "reasoning": 0.15},
	"image": {"media": 0.8, "instruction": 0.2},
	"audio": {"media": 0.75, "languages": 0.25},
	"enterprise": {"enterprise": 0.5, "instruction": 0.25, "context": 0.25},
	"research": {"math": 0.35, "reasoning": 0.35, "knowledge": 0.3},
	"industry": {"industry": 0.65, "enterprise": 0.2, "reasoning": 0.15},
	"healthcare": {"industry": 0.45, "knowledge": 0.3, "reasoning": 0.25},
	"robotics": {"industry": 0.4, "reasoning": 0.35, "media": 0.25},
	"space": {"reasoning": 0.4, "industry": 0.3, "math": 0.3},
}

const ARCHS := {
	"basic": {"year": 2017.5, "name": "Basic transformer", "stage": 0, "cap": 0.0, "compute": 1.0, "serve": 1.0, "vram": 1.0, "dims": {}, "text": "The well-known design. No surprises."},
	"recurrent": {"year": 2021.9, "name": "State-space network", "stage": 0, "topic": "nets", "cap": -1.2, "compute": 0.72, "serve": 0.62, "vram": 0.75, "dims": {"context": 4.0, "reasoning": -3.0}, "text": "Cheap to train and to run, and good with long texts. Weaker at reasoning."},
	"tuned": {"name": "Tuned transformer", "stage": 0, "topic": "transformer", "cap": 2.0, "compute": 1.1, "serve": 1.0, "vram": 1.05, "dims": {}, "text": "Better building blocks: more ability from the same training."},
	"multimodal": {"year": 2019.0, "name": "Multimodal transformer", "stage": 1, "topic": "vision_audio", "cap": -0.5, "compute": 1.25, "serve": 1.15, "vram": 1.2, "dims": {"media": 10.0}, "text": "Reads text, pictures and sound."},
	"moe": {"name": "Mixture of experts", "stage": 2, "topic": "moe", "cap": 1.5, "compute": 0.9, "serve": 0.55, "vram": 1.6, "dims": {"knowledge": 2.0}, "text": "Many experts, few of them awake for each request. Needs much memory, serves cheaply."},
	"reasoner": {"name": "Reasoning network", "stage": 3, "topic": "reasoning", "cap": 1.0, "compute": 1.25, "serve": 1.7, "vram": 1.1, "dims": {"reasoning": 8.0, "math": 8.0, "coding": 3.0}, "text": "Thinks before it answers. Slower and costlier for each request."},
	# old designs fall behind by `fades` a year from the year `fades_from` on
	"stat": {"until": 2019.0, "fades": 0.5, "fades_from": 2008.0, "name": "Statistical model", "stage": 0, "cap": 0.0, "compute": 0.8, "serve": 0.8, "vram": 0.8, "dims": {"reasoning": -2.0, "knowledge": 1.0}, "text": "Counts what usually follows what. Simple, sturdy and easy to explain."},
	"rnn": {"until": 2022.0, "fades": 1.5, "fades_from": 2016.5, "topic": "deep", "name": "Recurrent network", "stage": 0, "cap": 2.0, "compute": 1.1, "serve": 1.0, "vram": 1.0, "dims": {"context": 1.0}, "text": "Reads word by word and remembers a little of what came before."},
}
const CATEGORIES := {
	"general": {"name": "General-purpose model", "stage": 0, "serve": 1.0, "focus": "general", "dims": {"knowledge": 2.0, "instruction": 2.0}, "text": "A bit of everything."},
	"coding": {"year": 2006.0, "name": "Coding model", "stage": 0, "serve": 1.0, "focus": "coding", "dims": {"coding": 7.0, "reasoning": 1.0, "knowledge": -2.0, "enterprise": -1.0}, "text": "Writes and repairs programs."},
	"small": {"name": "Small efficient model", "stage": 0, "serve": 0.62, "focus": "education", "max": 9.0, "dims": {"instruction": 1.0, "context": -1.0}, "text": "Up to 7 billion parameters, made to answer fast and cheaply."},
	"multilingual": {"year": 2006.0, "name": "Multilingual model", "stage": 0, "serve": 1.0, "focus": "general", "dims": {"turkish": 5.0, "languages": 7.0, "english": -1.0, "coding": -2.0}, "text": "Speaks its languages like a native."},
	"reasoning": {"year": 2015.0, "name": "Reasoning model", "stage": 1, "serve": 1.2, "focus": "data", "dims": {"math": 5.0, "reasoning": 6.0, "instruction": -1.0}, "text": "For problems with more than one step."},
	"enterprise": {"name": "Enterprise model", "stage": 1, "serve": 1.0, "focus": "enterprise", "dims": {"enterprise": 6.0, "instruction": 2.0, "context": 2.0, "media": -3.0}, "text": "Careful, predictable, good with documents."},
	"research": {"name": "Research model", "stage": 1, "serve": 1.1, "focus": "research", "dims": {"math": 3.0, "knowledge": 3.0, "reasoning": 3.0, "instruction": -2.0}, "text": "Made for scientists."},
	"industry": {"name": "Specialised industry model", "stage": 1, "serve": 1.0, "focus": "industry", "dims": {"industry": 8.0, "enterprise": 2.0, "knowledge": -2.0, "coding": -2.0}, "text": "Knows one line of work very well."},
}
## work, compute: against pre-training a model of this size; tokens: against what pre-training needs
const METHODS := {
	"pretrain": {"name": "Pre-training", "stage": 0, "new": true, "work": 1.0, "compute": 1.0, "vram": 1.0, "tokens": 1.0, "epochs": 1.0, "lr": 1.0, "text": "Trains a new model from the beginning. Everything the company has learned goes into it."},
	"continued": {"name": "Continued training", "stage": 0, "new": false, "work": 0.6, "compute": 0.5, "vram": 1.0, "tokens": 0.4, "epochs": 1.0, "lr": 0.5, "text": "Goes on from an earlier version of the same size, with new data and new methods. Half the computing."},
	"special": {"name": "Specialised training", "stage": 0, "topic": "finetune", "new": false, "work": 0.45, "compute": 0.28, "vram": 1.0, "tokens": 0.06, "epochs": 2.0, "lr": 0.2, "cap": 0.6, "focus": 7.0, "other": -1.2, "text": "Turns a model into an expert for one market. It loses a little everywhere else."},
	"sft": {"name": "Supervised fine-tuning", "stage": 0, "topic": "finetune", "new": false, "work": 0.35, "compute": 0.16, "vram": 1.0, "tokens": 0.03, "epochs": 3.0, "lr": 0.1, "cap": 1.2, "focus": 3.0, "dims": {"instruction": 3.0}, "labels": true, "text": "Learns from labelled examples. Badly labelled data teaches little."},
	"instruct": {"name": "Instruction tuning", "stage": 0, "topic": "instruct", "new": false, "work": 0.3, "compute": 0.1, "vram": 1.0, "tokens": 0.02, "epochs": 3.0, "lr": 0.1, "cap": 1.0, "focus": 0.0, "dims": {"instruction": 7.0, "enterprise": 1.5, "turkish": 1.0, "english": 1.0}, "labels": true, "text": "Teaches a model to do what people ask."},
	"lora": {"name": "LoRA", "stage": 0, "topic": "adapters", "new": false, "work": 0.22, "compute": 0.05, "vram": 0.3, "tokens": 0.01, "epochs": 3.0, "lr": 0.7, "cap": 0.5, "focus": 3.5, "text": "Trains small adapters and leaves the model itself alone. Quick and cheap."},
	"qlora": {"name": "QLoRA", "stage": 1, "topic": "qlora", "new": false, "work": 0.22, "compute": 0.04, "vram": 0.1, "tokens": 0.01, "epochs": 3.0, "lr": 0.7, "cap": 0.4, "focus": 3.0, "text": "Adapters on a compressed model: a third of LoRA's memory."},
	"student": {"name": "Distillation", "stage": 1, "topic": "distill", "new": true, "teacher": true, "work": 0.6, "compute": 0.4, "vram": 1.0, "tokens": 0.4, "epochs": 1.0, "lr": 1.0, "text": "A new, usually smaller model learns from an earlier one. The better the teacher, the better the student."},
	"rl": {"name": "Reinforcement learning", "stage": 2, "topic": "rl", "new": false, "work": 0.5, "compute": 0.3, "vram": 1.1, "tokens": 0.01, "epochs": 2.0, "lr": 0.1, "cap": 1.6, "focus": 1.0, "dims": {"reasoning": 7.0, "math": 7.0, "coding": 5.0, "knowledge": -1.0}, "text": "Tries, gets a score, tries again. Strong for reasoning, mathematics and code; slow and hungry for computing."},
}
## need: research topic; cap changes only the benchmark for long texts
const CONTEXTS := {
	4: {"name": "4K", "dim": -5.0, "compute": 1.0, "serve": 0.95, "vram": 1.0},
	8: {"name": "8K", "dim": -2.5, "compute": 1.0, "serve": 1.0, "vram": 1.0},
	32: {"name": "32K", "dim": 1.0, "compute": 1.06, "serve": 1.08, "vram": 1.1, "topic": "context_windows"},
	128: {"name": "128K", "dim": 4.5, "compute": 1.14, "serve": 1.2, "vram": 1.25, "topic": "context_windows"},
	1000: {"name": "1M", "dim": 9.0, "compute": 1.28, "serve": 1.42, "vram": 1.5, "topic": "long_context"},
}
const QUANTS := {
	"full": {"name": "Full precision", "cap": 0.0, "serve": 1.0, "text": "Best answers, most computing for each customer."},
	"int8": {"name": "8-bit", "cap": -0.5, "serve": 0.72, "topic": "quant", "text": "Nearly the same answers for a quarter less computing."},
	"int4": {"name": "4-bit", "cap": -2.0, "serve": 0.5, "topic": "quant", "text": "Half the computing, noticeably weaker answers."},
}
## Number format in training. speed: against 16 bits; vram: memory; cap: capability; risk: setbacks
const PRECISION := {
	"full": {"name": "32 bits", "speed": 0.62, "vram": 1.8, "cap": 0.5, "risk": 0.6, "text": "Exact and slow. Runs hardly ever fail."},
	"half": {"name": "16 bits", "speed": 1.0, "vram": 1.0, "cap": 0.0, "risk": 1.0, "text": "What most laboratories use."},
	"eight": {"name": "8 bits", "speed": 1.4, "vram": 0.62, "cap": -0.7, "risk": 1.7, "topic": "low_precision", "text": "Much faster with half the memory. A little weaker, and less steady."},
}
## keep: what is left of a run after a setback; speed: what saving costs
const SAVING := {
	"weekly": {"name": "Every week", "keep": 0.5, "speed": 1.02, "text": "Hardly any delay, but a setback costs half the run."},
	"daily": {"name": "Every day", "keep": 0.72, "speed": 1.0, "text": "A sensible middle."},
	"hourly": {"name": "Every hour", "keep": 0.95, "speed": 0.96, "topic": "checkpoints", "text": "Setbacks cost next to nothing. Saving slows the run a little."},
}
## When the company's own cards train.
const WHEN := {
	"always": {"name": "Day and night", "text": "As fast as possible."},
	"night": {"name": "Only at night", "text": "Takes twice as long. With a day and night price or batteries, electricity costs much less."},
}
const RATES := [0.00001, 0.00003, 0.0001, 0.0003, 0.001, 0.003, 0.01]
const BATCHES := [16, 32, 64, 128, 256, 512, 1024, 2048, 4096]
const EPOCHS := [1, 2, 3, 4, 6, 8, 12]
const BENCH_COST := 9000.0

# ---------- hosting ----------

const TIERS := {
	"basic": {"name": "Basic", "extra": 0.88, "risk": 1.7, "fee": 100.0, "stage": 0, "text": "One copy of the model. When it fails, customers wait."},
	"standard": {"name": "Standard", "extra": 1.0, "risk": 1.0, "fee": 350.0, "stage": 0, "text": "A spare copy takes over most failures."},
	"high": {"name": "High availability", "extra": 1.3, "risk": 0.35, "fee": 2600.0, "stage": 1, "text": "Copies in separate rooms. Outages are rare and short."},
	"global": {"name": "Several regions", "extra": 1.6, "risk": 0.12, "fee": 18000.0, "stage": 3, "regions": 2, "text": "Copies in at least two regions. Hardly ever down, and close to customers."},
}
const SPEEDS := {
	"economy": {"name": "Economy", "extra": 0.8, "wait": 1.7, "text": "Requests wait for a full batch. A fifth less computing."},
	"balanced": {"name": "Balanced", "extra": 1.0, "wait": 1.0, "text": "A good answer time for most customers."},
	"fast": {"name": "Fast", "extra": 1.35, "wait": 0.55, "text": "Spare cards keep the queue empty. A third more computing."},
}
const LIMITS := {
	"tight": {"name": "Tight", "use": 0.65, "mood": -7.0, "text": "Customers often hit their limit."},
	"normal": {"name": "Normal", "use": 1.0, "mood": 0.0, "text": "Enough for ordinary use."},
	"wide": {"name": "Wide", "use": 1.2, "mood": 3.0, "text": "Heavy users are welcome."},
	"open": {"name": "Unlimited", "use": 1.5, "mood": 5.0, "text": "No limit at all. Computing decides what it costs."},
}
const CAUSES := {
	"update": {"name": "A faulty update", "restart": 0.75, "days": 2.0},
	"overload": {"name": "Too many requests at once", "restart": 0.55, "days": 2.0},
	"network": {"name": "A broken network line", "restart": 0.2, "days": 3.0},
	"power": {"name": "A power cut", "restart": 0.15, "days": 3.0},
	"cooling": {"name": "A cooling failure", "restart": 0.1, "days": 4.0},
	"attack": {"name": "An attack with millions of false requests", "restart": 0.1, "days": 3.0},
	"disk": {"name": "Damaged storage", "restart": 0.25, "days": 4.0},
}
const FIXES := {
	"restart": {"name": "Restart the service", "text": "Free. Helps with software problems, rarely with hardware."},
	"cloud": {"name": "Move to rented computing", "text": "Costs a few days of extra computing and nearly always works."},
	"experts": {"name": "Call in specialists", "text": "Expensive, but the problem is found today."},
}
const TOKENS_PER_REQUEST := 5000.0

const FAMILIES := {"helion": "Corona", "brightwell": "Ledger", "openmeadow": "Clover", "quantara": "Axiom", "lumo": "Prism", "tidewater": "Current", "kodama": "Kite", "paperlane": "Origami", "vastora": "Basalt", "nordhelm": "Fjord", "spin1": "Crumb", "spin2": "Gable", "spin3": "Detour"}
