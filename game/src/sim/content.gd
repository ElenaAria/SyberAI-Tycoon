class_name C
extends RefCounted
## Every fictional fact the simulation runs on: departments, roles, research
## topics, model sizes, hardware, markets, rivals, investors and stages.
## English text doubles as the translation key (see src/core/t.gd).

const CURRENCY := "cr" # fictional credits: never real money

## chase: how hard rivals try once the company is a threat to them;
## start: how much easier a small company finds customers (halved once it earns EARLY a month);
## grace: days the bank waits for a company in the red; rescues: how often a fund saves it.
const DIFFICULTY := {
	"relaxed": {"name": "Relaxed", "cash": 2500000.0, "rival": 0.85, "costs": 0.85, "start": 11.0, "grace": 365, "rescues": 99, "chase": 0.4, "text": "For looking around: much money, curious customers, slower rivals. A company in trouble is always saved."},
	"standard": {"name": "Standard", "cash": 1500000.0, "rival": 1.0, "costs": 1.0, "start": 7.0, "grace": 180, "rescues": 1, "chase": 1.0, "text": "One good product carries a small team. A company in trouble is saved once."},
	"tough": {"name": "Tough", "cash": 1000000.0, "rival": 1.0, "costs": 1.0, "start": 1.0, "grace": 90, "rescues": 0, "chase": 1.1, "text": "Without contracts, investors and several products the money runs out."},
	"expert": {"name": "Expert", "cash": 700000.0, "rival": 1.12, "costs": 1.1, "start": 1.0, "grace": 90, "rescues": 0, "chase": 1.3, "text": "Little money, high costs, fast rivals. Every month counts."},
}
const EARLY := 35000.0
const EVENT_LEVEL := {"calm": 0.5, "normal": 1.0, "volatile": 1.7}

const SKILLS := {
	"research": "Research", "ml": "Machine learning", "data": "Data", "engineering": "Software",
	"infrastructure": "Infrastructure", "product": "Product", "marketing": "Marketing", "sales": "Sales",
	"finance": "Finance", "people": "People", "legal": "Legal", "support": "Support",
	"security": "Security", "leadership": "Leadership",
}

## per_head: what a well-funded month costs per employee (tools, campaigns, data...)
const DEPTS := {
	"executive": {"name": "Executive management", "skill": "leadership", "stage": 0, "per_head": 1500.0, "does": "Raises productivity across the whole company."},
	"research": {"name": "AI research and development", "skill": "research", "stage": 0, "per_head": 3000.0, "does": "Produces research points that complete topics."},
	"ml": {"name": "Machine learning engineering", "skill": "ml", "stage": 0, "per_head": 2500.0, "does": "Does the engineering work of model programmes."},
	"data": {"name": "Data engineering", "skill": "data", "stage": 1, "per_head": 3000.0, "does": "Writes, cleans and labels datasets, which makes models more capable."},
	"training": {"name": "Model training operations", "skill": "ml", "stage": 2, "per_head": 2500.0, "does": "Cuts the computing time that training runs waste."},
	"infra": {"name": "AI infrastructure and cloud", "skill": "infrastructure", "stage": 2, "per_head": 2500.0, "does": "Keeps computing hardware usable and lowers its running cost."},
	"product": {"name": "Product development", "skill": "product", "stage": 1, "per_head": 2000.0, "does": "Designs products and raises their usability."},
	"software": {"name": "Software engineering", "skill": "engineering", "stage": 0, "per_head": 2000.0, "does": "Builds products and delivers customer contracts."},
	"marketing": {"name": "Marketing", "skill": "marketing", "stage": 0, "per_head": 9000.0, "does": "Raises awareness, so more customers consider your products."},
	"sales": {"name": "Sales and business development", "skill": "sales", "stage": 1, "per_head": 4000.0, "does": "Finds contracts, wins negotiations and converts customers."},
	"finance": {"name": "Finance and accounting", "skill": "finance", "stage": 2, "per_head": 1500.0, "does": "Lowers fees and loan rates and strengthens funding talks."},
	"hr": {"name": "Human resources", "skill": "people", "stage": 1, "per_head": 2000.0, "does": "Attracts better candidates and keeps morale up."},
	"legal": {"name": "Legal and compliance", "skill": "legal", "stage": 2, "per_head": 2000.0, "does": "Softens regulation and contract penalties."},
	"support": {"name": "Customer support", "skill": "support", "stage": 2, "per_head": 1500.0, "does": "Raises customer satisfaction, so fewer customers leave."},
	"security": {"name": "Cybersecurity and operations", "skill": "security", "stage": 3, "per_head": 3000.0, "does": "Prevents security incidents and limits their damage."},
}

## pay: monthly salary of a mid-level hire
const ROLES := {
	"ceo": {"name": "Chief Executive Officer", "dept": "executive", "skill": "leadership", "alt": "product", "pay": 9000.0, "hire": false},
	"coo": {"name": "Chief Operating Officer", "dept": "executive", "skill": "leadership", "alt": "finance", "pay": 14000.0, "chief": true},
	"cto": {"name": "Chief Technology Officer", "dept": "executive", "skill": "leadership", "alt": "engineering", "pay": 15000.0, "chief": true},
	"cfo": {"name": "Chief Financial Officer", "dept": "finance", "skill": "finance", "alt": "leadership", "pay": 13500.0, "chief": true},
	"cro": {"name": "Chief Research Officer", "dept": "research", "skill": "research", "alt": "leadership", "pay": 15500.0, "chief": true},
	"scientist": {"name": "Research Scientist", "dept": "research", "skill": "research", "alt": "ml", "pay": 9800.0},
	"head_ml": {"name": "Head of Machine Learning", "dept": "ml", "skill": "ml", "alt": "leadership", "pay": 14000.0, "chief": true},
	"ml_engineer": {"name": "ML Engineer", "dept": "ml", "skill": "ml", "alt": "engineering", "pay": 9200.0},
	"data_engineer": {"name": "Data Engineer", "dept": "data", "skill": "data", "alt": "engineering", "pay": 7800.0},
	"data_scientist": {"name": "Data Scientist", "dept": "data", "skill": "data", "alt": "research", "pay": 8400.0},
	"training_operator": {"name": "Training Operations Engineer", "dept": "training", "skill": "ml", "alt": "infrastructure", "pay": 8800.0},
	"infra_engineer": {"name": "Infrastructure Engineer", "dept": "infra", "skill": "infrastructure", "alt": "engineering", "pay": 8300.0},
	"product_manager": {"name": "Product Manager", "dept": "product", "skill": "product", "alt": "leadership", "pay": 8200.0},
	"designer": {"name": "Product Designer", "dept": "product", "skill": "product", "alt": "marketing", "pay": 6900.0},
	"developer": {"name": "Software Engineer", "dept": "software", "skill": "engineering", "alt": "ml", "pay": 7600.0},
	"marketer": {"name": "Marketing Specialist", "dept": "marketing", "skill": "marketing", "alt": "product", "pay": 5600.0},
	"marketing_manager": {"name": "Marketing Manager", "dept": "marketing", "skill": "marketing", "alt": "leadership", "pay": 8400.0, "chief": true},
	"seller": {"name": "Account Executive", "dept": "sales", "skill": "sales", "alt": "product", "pay": 6200.0},
	"sales_manager": {"name": "Sales Manager", "dept": "sales", "skill": "sales", "alt": "leadership", "pay": 9000.0, "chief": true},
	"accountant": {"name": "Accountant", "dept": "finance", "skill": "finance", "alt": "legal", "pay": 5800.0},
	"recruiter": {"name": "Recruiter", "dept": "hr", "skill": "people", "alt": "sales", "pay": 5300.0},
	"lawyer": {"name": "Legal Specialist", "dept": "legal", "skill": "legal", "alt": "finance", "pay": 8600.0},
	"supporter": {"name": "Support Specialist", "dept": "support", "skill": "support", "alt": "product", "pay": 4300.0},
	"security_specialist": {"name": "Security Specialist", "dept": "security", "skill": "security", "alt": "infrastructure", "pay": 8900.0},
}
const LEVELS := ["Junior", "Mid-level", "Senior", "Lead", "Principal"]
const LEVEL_PAY := [0.68, 1.0, 1.42, 1.95, 2.6]
const LEVEL_SKILL := [32.0, 48.0, 63.0, 76.0, 87.0]
const LEVEL_YEARS := [1.0, 4.0, 8.0, 12.0, 16.0]

const FIRST_NAMES := ["Aylin", "Baran", "Cemre", "Deniz", "Elif", "Kaan", "Selin", "Toprak", "Mina", "Noah", "Ines", "Mateo", "Yuki", "Hana", "Omar", "Leila", "Priya", "Arjun", "Sofia", "Lukas", "Freya", "Tomas", "Chloe", "Emeka", "Zuri", "Ivan", "Nadia", "Diego", "Mei", "Jonas", "Amara", "Felix", "Rosa", "Viktor", "Asli", "Emre", "Lena", "Kofi", "Sara", "Hugo"]
const LAST_NAMES := ["Aksoy", "Demirel", "Kurtulan", "Yalin", "Sayer", "Okafor", "Lindqvist", "Moreau", "Tanaka", "Haddad", "Rao", "Novak", "Castell", "Berg", "Oduya", "Petrov", "Silva", "Kimura", "Weiss", "Marino", "Osei", "Farouk", "Lund", "Ortega", "Iyer", "Duman", "Varga", "Chen", "Holm", "Bianchi", "Ersoy", "Kaplan", "Nyberg", "Santos", "Keller", "Aydin"]

## cap: capability added to every later model; other effects are multipliers
const TOPICS := {
	"tokenizers": {"name": "Tokenization", "field": "Models", "cost": 40.0, "stage": 0, "needs": [], "cap": 1.5, "text": "Text is split more sensibly, so small models learn more from the same data."},
	"nets": {"name": "Neural network design", "field": "Models", "cost": 36.0, "stage": 0, "needs": [], "cap": 0.4, "opens": "State-space network", "opens_from": 2021.9, "text": "How layers, memory and signals work together."},
	"clean_data": {"name": "Data cleaning methods", "field": "Data", "cost": 50.0, "stage": 0, "needs": [], "cap": 1.0, "data": 0.15, "text": "Duplicates and junk stay out of the training data."},
	"eval_suite": {"name": "Evaluation suite", "field": "Quality", "cost": 55.0, "stage": 0, "needs": [], "eval": 0.6, "text": "Evaluations take less time and mislead you less."},
	"transformer": {"year": 2017.5, "name": "Transformer architecture", "field": "Models", "cost": 85.0, "stage": 0, "needs": ["nets"], "cap": 0.4, "opens": "Tuned transformer", "text": "Better attention and better layers. Opens the tuned transformer."},
	"finetune": {"year": 2009.0, "name": "Fine-tuning methods", "field": "Training", "cost": 65.0, "stage": 0, "needs": ["tokenizers"], "cap": 0.3, "opens": "Supervised and specialised training", "text": "Finished models learn a new skill from few, good examples."},
	"adapters": {"year": 2021.5, "name": "LoRA adapters", "field": "Training", "cost": 90.0, "stage": 0, "needs": ["tokenizers"], "cap": 1.0, "train": 0.12, "opens": "LoRA", "text": "Small adapters teach a finished model something new. All training gets cheaper too."},
	"instruct": {"year": 2021.2, "name": "Instruction tuning", "field": "Models", "cost": 120.0, "stage": 0, "needs": ["clean_data"], "cap": 2.5, "opens": "Instruction tuning", "text": "Models follow requests instead of only continuing text."},
	"quant": {"year": 2021.8, "name": "Quantisation", "field": "Serving", "cost": 140.0, "stage": 0, "needs": ["adapters"], "serve": 0.3, "opens": "8-bit and 4-bit models", "text": "Numbers with fewer digits: each graphics card serves more customers."},
	"qlora": {"year": 2023.4, "name": "QLoRA", "field": "Training", "cost": 210.0, "stage": 1, "needs": ["adapters", "quant"], "cap": 0.2, "opens": "QLoRA", "text": "Adapters on compressed models: tuning needs very little memory."},
	"context_windows": {"year": 2019.2, "name": "Context windows", "field": "Models", "cost": 250.0, "stage": 1, "needs": ["transformer"], "cap": 0.4, "opens": "32K and 128K context", "text": "Models remember more of a conversation or a document."},
	"dist_train": {"year": 2011.5, "name": "Distributed training", "field": "Training", "cost": 315.0, "stage": 1, "needs": ["adapters"], "cap": 0.5, "size": "medium", "text": "Many graphics cards train one model. Unlocks medium models."},
	"retrieval": {"year": 2020.4, "name": "Retrieval systems", "field": "Products", "cost": 355.0, "stage": 1, "needs": ["instruct"], "cap": 1.5, "ux": 5.0, "text": "Products look facts up before they answer."},
	"preference": {"year": 2020.7, "name": "Preference learning", "field": "Quality", "cost": 440.0, "stage": 1, "needs": ["instruct", "eval_suite"], "cap": 3.0, "text": "Models learn which answers people prefer."},
	"multilingual": {"year": 2014.0, "name": "Multilingual training", "field": "Data", "cost": 400.0, "stage": 1, "needs": ["clean_data"], "cap": 1.0, "abroad": 0.25, "text": "Customers abroad can use your products in their own language."},
	"vision_audio": {"year": 2016.0, "name": "Multimodal AI", "field": "Models", "cost": 505.0, "stage": 1, "needs": ["dist_train"], "cap": 1.0, "media": 6.0, "opens": "Multimodal transformer", "text": "Improves products for the image and audio markets."},
	"auto_label": {"year": 2012.2, "name": "Assisted labelling", "field": "Data", "cost": 640.0, "stage": 2, "needs": ["instruct", "clean_data"], "cap": 0.2, "label": 0.8, "text": "Models suggest the labels and people only check them. Data work gets much faster."},
	"distill": {"year": 2015.2, "name": "Model optimisation", "field": "Serving", "cost": 700.0, "stage": 2, "needs": ["quant", "finetune"], "serve": 0.12, "small": 4.0, "text": "Small models learn from your strongest one, and useless parts are cut away."},
	"cluster_ops": {"year": 2014.3, "name": "Cluster engineering", "field": "Training", "cost": 760.0, "stage": 2, "needs": ["dist_train"], "scale": 0.45, "text": "Servers wait less for each other, so large clusters lose less speed."},
	"batching": {"year": 2017.0, "name": "Inference optimisation", "field": "Serving", "cost": 830.0, "stage": 2, "needs": ["quant"], "serve": 0.35, "text": "Requests share computing time, so serving gets cheaper."},
	"moe": {"year": 2017.1, "name": "Mixture of experts", "field": "Models", "cost": 1345.0, "stage": 2, "needs": ["dist_train"], "cap": 3.0, "serve": 0.2, "opens": "Mixture of experts", "text": "Only the useful part of a model runs for each request."},
	"synthetic": {"year": 2021.0, "name": "Synthetic data", "field": "Data", "cost": 1470.0, "stage": 2, "needs": ["preference"], "cap": 2.0, "data": 0.25, "opens": "Datasets written by a model", "text": "Models write practice material for the next models."},
	"long_context": {"year": 2023.1, "name": "Long context", "field": "Models", "cost": 1600.0, "stage": 2, "needs": ["retrieval"], "cap": 2.5, "opens": "1M context", "text": "Models read whole books and code bases at once."},
	"safety": {"year": 2016.5, "name": "AI safety", "field": "Quality", "cost": 1665.0, "stage": 2, "needs": ["preference"], "cap": 0.5, "risk": 0.4, "rep": 5.0, "text": "Fewer incidents and an easier time with regulators."},
	"large_runs": {"year": 2018.8, "name": "Large-scale training runs", "field": "Training", "cost": 4140.0, "stage": 3, "needs": ["moe"], "cap": 1.0, "train": 0.15, "size": "large", "text": "Runs survive hardware failures for months. Unlocks large models."},
	"reasoning": {"year": 2022.1, "name": "Reasoning systems", "field": "Models", "cost": 5060.0, "stage": 3, "needs": ["preference", "long_context"], "cap": 4.5, "opens": "Reasoning network", "text": "Models work a problem out step by step."},
	"tools": {"year": 2022.9, "name": "Tool-using assistants", "field": "Products", "cost": 4600.0, "stage": 3, "needs": ["reasoning"], "cap": 1.5, "ux": 7.0, "text": "Products act: they search, calculate and fill in forms."},
	"robot_control": {"year": 2022.4, "name": "Robot control", "field": "Products", "cost": 5520.0, "stage": 3, "needs": ["vision_audio", "reasoning"], "cap": 1.0, "robot": 8.0, "text": "Improves products for the robotics market."},
	"medical": {"year": 2017.3, "name": "Clinical validation", "field": "Products", "cost": 5290.0, "stage": 3, "needs": ["safety"], "cap": 0.5, "health": 8.0, "text": "Improves products for the healthcare market."},
	"own_silicon": {"year": 2019.0, "name": "Custom inference chips", "field": "Serving", "cost": 14400.0, "stage": 4, "needs": ["batching", "large_runs"], "serve": 0.6, "opens": "House chip", "text": "Hardware designed for your own models."},
	"frontier_runs": {"year": 2020.4, "name": "Frontier training", "field": "Training", "cost": 16800.0, "stage": 4, "needs": ["large_runs", "synthetic"], "cap": 2.0, "size": "frontier", "text": "Unlocks frontier models, the largest anyone trains."},
	"self_improve": {"year": 2024.2, "name": "Research assistants", "field": "Models", "cost": 21600.0, "stage": 4, "needs": ["tools", "reasoning"], "cap": 4.0, "rp": 0.35, "text": "Your own models speed up your research."},
	# --- from the years before: whoever starts later already knows them
	"expert": {"past": true, "year": 2000.0, "name": "Expert systems", "field": "Products", "cost": 45.0, "stage": 0, "needs": [], "cap": 1.0, "ux": 2.0, "text": "Rules written with specialists. Dull, but customers understand and trust them."},
	"examples": {"past": true, "year": 2001.5, "name": "Learning from examples", "field": "Models", "cost": 70.0, "stage": 0, "needs": ["clean_data"], "cap": 1.5, "text": "Statistics find the rules by themselves when there are enough good examples."},
	"speech": {"past": true, "year": 2002.5, "name": "Speech recognition", "field": "Products", "cost": 90.0, "stage": 0, "needs": ["tokenizers"], "cap": 0.5, "media": 3.0, "text": "Sounds become words. Improves products for the audio market."},
	"recommend": {"past": true, "year": 2003.7, "name": "Recommendation systems", "field": "Products", "cost": 110.0, "stage": 0, "needs": ["examples"], "cap": 0.5, "ux": 4.0, "text": "Whoever liked this also liked that. Products get to know their customers."},
	"search": {"past": true, "year": 2005.2, "name": "Search by meaning", "field": "Products", "cost": 170.0, "stage": 1, "needs": ["tokenizers"], "cap": 1.0, "ux": 3.0, "text": "Products find what somebody meant, not only what somebody typed."},
	"deep": {"past": true, "year": 2006.5, "name": "Networks with many layers", "field": "Models", "cost": 160.0, "stage": 0, "needs": ["nets"], "cap": 2.5, "opens": "Recurrent network", "text": "Layer upon layer, each one a little more abstract. Opens the recurrent network."},
	"card_math": {"past": true, "year": 2007.6, "name": "Computing on graphics cards", "field": "Training", "cost": 140.0, "stage": 0, "needs": ["nets"], "cap": 0.5, "train": 0.1, "text": "Cards made for games turn out to be perfect for networks. All training gets cheaper."},
	"web_scale": {"past": true, "year": 2009.5, "name": "Data from the whole web", "field": "Data", "cost": 240.0, "stage": 1, "needs": ["clean_data"], "cap": 1.0, "data": 0.1, "text": "Collecting, sorting and storing more text than anybody could ever read."},
	"vision": {"past": true, "year": 2012.7, "name": "Image recognition", "field": "Models", "cost": 260.0, "stage": 1, "needs": ["deep"], "cap": 1.0, "media": 4.0, "text": "Networks see what is in a picture. Improves products for the image market."},
	"vectors": {"past": true, "year": 2013.2, "name": "Word vectors", "field": "Models", "cost": 120.0, "stage": 0, "needs": ["deep", "tokenizers"], "cap": 1.5, "text": "Words become points in space, and related words lie close together."},
	"gan": {"past": true, "year": 2014.5, "name": "Generated images", "field": "Models", "cost": 300.0, "stage": 1, "needs": ["vision"], "cap": 0.5, "media": 4.0, "text": "Two networks play against each other until the pictures look real."},
	"translate": {"past": true, "year": 2014.8, "name": "From sentence to sentence", "field": "Models", "cost": 280.0, "stage": 1, "needs": ["deep"], "cap": 1.5, "abroad": 0.05, "text": "One network reads, another one writes: translations, summaries and answers."},
	"attention": {"past": true, "year": 2015.3, "name": "Attention", "field": "Models", "cost": 150.0, "stage": 0, "needs": ["vectors"], "cap": 1.5, "text": "The network learns where to look. Something larger will grow out of this."},
	# --- from the years after 2027: nobody knows whether it will come like this
	"world_models": {"year": 2028.3, "name": "World models", "field": "Models", "cost": 19000.0, "stage": 3, "needs": ["reasoning"], "cap": 3.0, "robot": 6.0, "text": "Models imagine what happens next before they act."},
	"continual": {"year": 2029.6, "name": "Learning on the job", "field": "Training", "cost": 24000.0, "stage": 4, "needs": ["tools"], "cap": 4.0, "text": "Models keep learning after their training, from every task they finish."},
	"quantum": {"year": 2036.5, "name": "Quantum computing", "field": "Training", "cost": 36000.0, "stage": 4, "needs": ["light_chips"], "train": 0.05, "opens": "Quantum computer", "text": "It tries all ways at once, as long as nobody looks. For some steps of a training nothing is faster."},
	"brains": {"year": 2042.0, "name": "Chips like brains", "field": "Serving", "cost": 58000.0, "stage": 4, "needs": ["quantum"], "serve": 0.4, "text": "A model that needs as little energy as a light bulb. Nature took much longer for it."},
	"makers": {"year": 2045.0, "name": "Models that design models", "field": "Models", "cost": 70000.0, "stage": 5, "needs": ["continual", "quantum"], "cap": 5.0, "rp": 0.1, "text": "Your best model suggests the next one, and explains why. Nobody understands all of the reasons."},
	"light_chips": {"year": 2031.2, "name": "Computing with light", "field": "Serving", "cost": 30000.0, "stage": 4, "needs": ["own_silicon"], "serve": 0.5, "train": 0.15, "text": "Light instead of current: the same answers with a fraction of the energy."},
	# --- machines, buildings and electricity
	"airflow": {"ops": true, "year": 2003.0, "name": "Airflow in server rooms", "field": "Operations", "cost": 110.0, "stage": 1, "needs": [], "cooling": 0.12, "text": "Cold air where it is needed, and nowhere else. All cooling takes less electricity."},
	"outside_air": {"ops": true, "year": 2008.5, "name": "Cooling with outside air", "field": "Operations", "cost": 230.0, "stage": 1, "needs": ["airflow"], "outside_air": 1.0, "text": "On cold days the weather does the work of the cooling units. Best in cool regions."},
	"energy_care": {"ops": true, "year": 2009.0, "name": "Energy management", "field": "Operations", "cost": 260.0, "stage": 1, "needs": [], "saving": 0.06, "battery": 0.05, "solar": 0.05, "text": "Machines sleep when nobody needs them, and batteries and panels lose less."},
	"liquid": {"ops": true, "year": 2015.5, "name": "Liquid cooling", "field": "Operations", "cost": 620.0, "stage": 2, "needs": ["airflow"], "opens": "Liquid cooling units and immersion baths", "text": "Water and oil carry heat far better than air. The strongest cards can't do without."},
	"heat_reuse": {"ops": true, "year": 2017.0, "name": "Using waste heat", "field": "Operations", "cost": 760.0, "stage": 2, "needs": ["liquid"], "reuse": 1.0, "rep": 4.0, "text": "Warm water from the server rooms heats houses nearby, and they pay for it."},
	"trading": {"ops": true, "year": 2023.6, "name": "Trading electricity", "field": "Operations", "cost": 3300.0, "stage": 3, "needs": ["energy_care"], "trade": 0.18, "text": "Batteries buy when energy is cheap and sell when it is expensive, all by themselves."},
	"reactors": {"ops": true, "year": 2030.4, "name": "Small reactors", "field": "Operations", "cost": 26000.0, "stage": 4, "needs": ["heat_reuse"], "opens": "Small reactor", "text": "A power station of your own, the size of a gymnasium."},
	"orbit": {"ops": true, "year": 2038.5, "name": "Working in orbit", "field": "Operations", "cost": 40000.0, "stage": 4, "needs": ["reactors"], "rep": 5.0, "opens": "Station in orbit", "text": "Rockets have become cheap. Up there the sun never sets, and the cold is free."},
	"fusion": {"ops": true, "year": 2041.5, "name": "Fusion", "field": "Operations", "cost": 52000.0, "stage": 4, "needs": ["reactors"], "saving": 0.05, "opens": "Fusion power station", "text": "The fire of the sun in a ring of magnets. It was always thirty years away. Now it isn't."},
	"moon": {"ops": true, "year": 2046.0, "name": "Living on the Moon", "field": "Operations", "cost": 78000.0, "stage": 5, "needs": ["orbit", "fusion"], "rep": 6.0, "opens": "Moon base", "text": "Dust that gets everywhere, two weeks of night, and the best view anybody ever had."},
	"checkpoints": {"ops": true, "year": 2012.5, "name": "Checkpoints", "field": "Training", "cost": 190.0, "stage": 1, "needs": [], "opens": "Hourly checkpoints", "text": "A run that fails goes on from an hour ago, not from last week."},
	"schedules": {"ops": true, "year": 2015.8, "name": "Learning rate schedules", "field": "Training", "cost": 280.0, "stage": 1, "needs": ["checkpoints"], "cap": 0.4, "opens": "Automatic learning rate", "text": "The learning rate falls by itself near the end of a run."},
	"low_precision": {"ops": true, "year": 2019.5, "name": "Low precision training", "field": "Training", "cost": 540.0, "stage": 1, "needs": ["checkpoints"], "opens": "8-bit training", "text": "Half the digits, almost the same result, and half as fast again."},
	"compilers": {"ops": true, "year": 2017.8, "name": "Compilers for models", "field": "Training", "cost": 980.0, "stage": 2, "needs": ["schedules"], "train": 0.06, "serve": 0.1, "text": "The same model, translated better for the hardware it runs on."},
	"curriculum": {"ops": true, "year": 2020.2, "name": "Learning in the right order", "field": "Training", "cost": 1150.0, "stage": 2, "needs": ["schedules"], "opens": "Easy material first", "text": "First the easy material, then the hard. Models learn like people after all."},
	"rl": {"ops": true, "year": 2022.6, "name": "Learning by trial and error", "field": "Training", "cost": 2400.0, "stage": 2, "needs": ["curriculum"], "cap": 0.6, "opens": "Reinforcement learning", "text": "A model tries, gets a score and tries again. It becomes much better at problems with a clear answer."},
}

## A simulated model programme needs engineering work and computing (CU-days).
## serve: computing units per 1,000 customers.
const SIZES := {
	"nano": {"name": "Nano", "params": "0.3 B", "base": 14.0, "work": 30.0, "compute": 40.0, "serve": 0.4, "stage": 0},
	"small": {"name": "Small", "params": "3 B", "base": 23.0, "work": 75.0, "compute": 200.0, "serve": 1.0, "stage": 0},
	"medium": {"name": "Medium", "params": "20 B", "base": 35.0, "work": 330.0, "compute": 2200.0, "serve": 2.6, "stage": 1, "topic": "dist_train"},
	"large": {"name": "Large", "params": "120 B", "base": 47.0, "work": 1300.0, "compute": 26000.0, "serve": 7.0, "stage": 3, "topic": "large_runs"},
	"frontier": {"name": "Frontier", "params": "700 B", "base": 58.0, "work": 4200.0, "compute": 240000.0, "serve": 16.0, "stage": 4, "topic": "frontier_runs"},
}
const DATA_PLANS := {
	"open": {"name": "Open data", "cost": 0.0, "bonus": 0.0, "risk": 0.02, "text": "Free, but uneven."},
	"licensed": {"name": "Licensed data", "cost": 30000.0, "bonus": 3.5, "risk": 0.0, "text": "Bought from publishers, with clear rights."},
	"curated": {"name": "Expert-written data", "cost": 110000.0, "bonus": 7.0, "risk": 0.0, "text": "Specialists write examples for your market."},
}
const DATA_SCALE := {"nano": 0.25, "small": 1.0, "medium": 3.0, "large": 14.0, "frontier": 60.0}

## cu: computing units; vram: GB; bw: memory bandwidth in GB/s; power: energy a month; upkeep: maintenance a month;
## fail: chance to break down in a month; train, serve: how well it does each kind of work
static var GPUS := { # the company's own chips join them: see Chips.use()
	"k1": {"year": 2021.3, "name": "Kestrel K1", "type": "gpu", "cu": 1.0, "vram": 16.0, "bw": 450.0, "watts": 220.0, "price": 9000.0, "power": 45.0, "upkeep": 10.0, "fail": 0.010, "train": 1.0, "serve": 1.0, "stage": 0},
	"k2": {"year": 2023.0, "name": "Kestrel K2", "type": "gpu", "cu": 2.0, "vram": 24.0, "bw": 720.0, "watts": 400.0, "price": 16800.0, "power": 74.0, "upkeep": 16.0, "fail": 0.009, "train": 1.0, "serve": 1.0, "stage": 1},
	"k4": {"year": 2025.0, "name": "Kestrel K4", "type": "gpu", "cu": 4.0, "vram": 48.0, "bw": 1200.0, "watts": 700.0, "price": 31000.0, "power": 130.0, "upkeep": 28.0, "fail": 0.009, "train": 1.0, "serve": 1.0, "stage": 2},
	"swift": {"year": 2021.0, "name": "Swift S3 accelerator", "type": "accel", "cu": 3.0, "vram": 32.0, "bw": 1500.0, "watts": 420.0, "price": 21500.0, "power": 78.0, "upkeep": 20.0, "fail": 0.007, "train": 0.3, "serve": 1.6, "stage": 2},
	"condor": {"year": 2024.2, "name": "Condor X", "type": "gpu", "cu": 16.0, "vram": 96.0, "bw": 2800.0, "watts": 2000.0, "price": 108000.0, "power": 380.0, "upkeep": 80.0, "fail": 0.010, "train": 1.0, "serve": 1.0, "stage": 3},
	"loom": {"year": 2022.4, "name": "Loom T14 accelerator", "type": "accel", "cu": 14.0, "vram": 64.0, "bw": 3200.0, "watts": 1800.0, "price": 99000.0, "power": 330.0, "upkeep": 85.0, "fail": 0.012, "train": 1.35, "serve": 0.5, "stage": 3},
	"condor_xl": {"year": 2026.0, "name": "Condor XL", "type": "gpu", "cu": 64.0, "vram": 192.0, "bw": 6400.0, "watts": 6500.0, "price": 385000.0, "power": 1200.0, "upkeep": 260.0, "fail": 0.012, "train": 1.0, "serve": 1.0, "stage": 4},
	"house": {"year": 2019.0, "name": "House chip", "type": "accel", "cu": 80.0, "vram": 256.0, "bw": 8200.0, "watts": 5700.0, "price": 330000.0, "power": 1050.0, "upkeep": 220.0, "fail": 0.010, "train": 0.9, "serve": 1.5, "stage": 4, "topic": "own_silicon"},
	# --- earlier cards: their computing and price are written in the measures of 2027
	"p1": {"year": 2000.0, "until": 2008.5, "name": "Abacus P1 processor board", "type": "gpu", "cu": 0.02368, "vram": 0.016, "bw": 0.8, "watts": 60.0, "price": 213.1, "power": 45.0, "upkeep": 10.0, "fail": 0.012, "train": 1.0, "serve": 1.0, "stage": 0},
	"p2": {"year": 2004.0, "until": 2011.5, "name": "Abacus P2 processor board", "type": "gpu", "cu": 0.08247, "vram": 0.06, "bw": 2.0, "watts": 95.0, "price": 716.9, "power": 74.0, "upkeep": 16.0, "fail": 0.011, "train": 1.0, "serve": 1.0, "stage": 1},
	"g1": {"year": 2007.4, "until": 2014.5, "name": "Kestrel G1", "type": "gpu", "cu": 0.0991, "vram": 0.25, "bw": 40.0, "watts": 140.0, "price": 874.0, "power": 55.0, "upkeep": 12.0, "fail": 0.012, "train": 1.0, "serve": 1.0, "stage": 0},
	"g4": {"year": 2010.3, "until": 2017.5, "name": "Kestrel G4", "type": "gpu", "cu": 0.2963, "vram": 1.0, "bw": 110.0, "watts": 225.0, "price": 2524.0, "power": 95.0, "upkeep": 20.0, "fail": 0.01, "train": 1.0, "serve": 1.0, "stage": 1},
	"t8": {"year": 2012.4, "until": 2019.5, "name": "Kestrel T8 rack card", "type": "gpu", "cu": 1.057, "vram": 4.0, "bw": 170.0, "watts": 235.0, "price": 8574.0, "power": 210.0, "upkeep": 46.0, "fail": 0.009, "train": 1.0, "serve": 1.0, "stage": 2},
	"m8": {"year": 2013.6, "until": 2022.0, "name": "Kestrel M8", "type": "gpu", "cu": 0.3121, "vram": 4.0, "bw": 190.0, "watts": 180.0, "price": 2713.0, "power": 70.0, "upkeep": 14.0, "fail": 0.01, "train": 1.0, "serve": 1.0, "stage": 0},
	"v2": {"year": 2016.5, "until": 2024.0, "name": "Kestrel V2", "type": "gpu", "cu": 0.933, "vram": 12.0, "bw": 360.0, "watts": 250.0, "price": 7835.0, "power": 125.0, "upkeep": 27.0, "fail": 0.009, "train": 1.0, "serve": 1.0, "stage": 1},
	"v8": {"year": 2018.5, "until": 2026.0, "name": "Kestrel V8 rack card", "type": "gpu", "cu": 3.078, "vram": 16.0, "bw": 620.0, "watts": 300.0, "price": 2.469e+04, "power": 290.0, "upkeep": 62.0, "fail": 0.009, "train": 1.0, "serve": 1.0, "stage": 2},
	"condor_2": {"year": 2028.6, "name": "Condor 2", "type": "gpu", "cu": 48.0, "vram": 288.0, "bw": 9000.0, "watts": 4800.0, "price": 270000.0, "power": 900.0, "upkeep": 190.0, "fail": 0.010, "train": 1.0, "serve": 1.0, "stage": 3},
	"condor_2xl": {"year": 2031.0, "name": "Condor 2 XL", "type": "gpu", "cu": 210.0, "vram": 1024.0, "bw": 24000.0, "watts": 16500.0, "price": 1080000.0, "power": 3100.0, "upkeep": 700.0, "fail": 0.011, "train": 1.0, "serve": 1.0, "stage": 4},
	"nomad": {"year": 2023.5, "name": "Nomad E1 economy card", "type": "accel", "cu": 1.2, "vram": 12.0, "bw": 210.0, "watts": 70.0, "price": 12200.0, "power": 20.0, "upkeep": 8.0, "fail": 0.006, "train": 0.35, "serve": 1.5, "stage": 1},
	"swift_5": {"year": 2025.6, "name": "Swift S5 accelerator", "type": "accel", "cu": 7.0, "vram": 64.0, "bw": 2900.0, "watts": 750.0, "price": 51000.0, "power": 170.0, "upkeep": 40.0, "fail": 0.007, "train": 0.3, "serve": 1.7, "stage": 2},
	"loom_20": {"year": 2028.4, "name": "Loom T20 accelerator", "type": "accel", "cu": 34.0, "vram": 144.0, "bw": 7200.0, "watts": 3600.0, "price": 235000.0, "power": 700.0, "upkeep": 180.0, "fail": 0.012, "train": 1.4, "serve": 0.5, "stage": 3},
	"albatross": {"year": 2033.0, "name": "Albatross A1", "type": "gpu", "cu": 800.0, "vram": 4096.0, "bw": 90000.0, "watts": 52000.0, "price": 3900000.0, "power": 9000.0, "upkeep": 2100.0, "fail": 0.010, "train": 1.0, "serve": 1.0, "stage": 4},
	"pebble": {"year": 2036.0, "name": "Pebble P1", "type": "accel", "cu": 190.0, "vram": 768.0, "bw": 21000.0, "watts": 3600.0, "price": 460000.0, "power": 900.0, "upkeep": 420.0, "fail": 0.008, "train": 0.9, "serve": 1.35, "stage": 2},
	"albatross_2": {"year": 2039.0, "name": "Albatross A2", "type": "gpu", "cu": 2600.0, "vram": 16384.0, "bw": 310000.0, "watts": 82000.0, "price": 9400000.0, "power": 13000.0, "upkeep": 4600.0, "fail": 0.010, "train": 1.0, "serve": 1.0, "stage": 4},
	"nightjar": {"year": 2045.0, "name": "Nightjar N1", "type": "gpu", "cu": 8800.0, "vram": 65536.0, "bw": 1100000.0, "watts": 120000.0, "price": 24000000.0, "power": 17000.0, "upkeep": 9800.0, "fail": 0.009, "train": 1.05, "serve": 1.1, "stage": 5},
}
const CLOUD_CU_MONTH := 900.0
const GPU_ROOM := {"slots": 48, "price": 90000.0, "rent": 2500.0, "stage": 1}
const LAB := {"price": 140000.0, "rent": 3500.0, "stage": 2, "rp": 0.15}
const DESK_PRICE := 1800.0
const STORAGE_TB_PRICE := 60.0

const OFFICES := [
	{"name": "Garage loft", "desks": 8, "rent": 5500.0, "move": 0.0, "stage": 0, "rooms": 0, "labs": 0, "slots": 8},
	{"name": "Shared floor", "desks": 20, "rent": 16000.0, "move": 25000.0, "stage": 0, "rooms": 1, "labs": 0, "slots": 12},
	{"name": "Own building", "desks": 55, "rent": 48000.0, "move": 110000.0, "stage": 1, "rooms": 3, "labs": 1, "slots": 16},
	{"name": "Technology campus", "desks": 160, "rent": 165000.0, "move": 600000.0, "stage": 3, "rooms": 14, "labs": 4, "slots": 24},
	{"name": "Global headquarters", "desks": 420, "rent": 520000.0, "move": 3200000.0, "stage": 4, "rooms": 60, "labs": 10, "slots": 32},
]

## accounts: possible customers worldwide; price: what they expect to pay a month
const SEGMENTS := {
	"general": {"year": 2011.5, "name": "General-purpose AI", "accounts": 900000.0, "price": 20.0, "growth": 0.34, "sens": 1.2, "tech": 18.0, "rep": 0.0, "usage": 1.0, "stage": 0, "who": "Everyday users and small teams"},
	"coding": {"year": 2006.0, "name": "Coding AI", "accounts": 260000.0, "price": 35.0, "growth": 0.42, "sens": 0.8, "tech": 22.0, "rep": 0.0, "usage": 1.6, "stage": 0, "who": "Developers and software teams"},
	"education": {"name": "Education AI", "accounts": 420000.0, "price": 12.0, "growth": 0.3, "sens": 1.5, "tech": 14.0, "rep": 0.0, "usage": 0.7, "stage": 0, "who": "Students, teachers and schools"},
	"data": {"name": "Data analysis", "accounts": 120000.0, "price": 60.0, "growth": 0.3, "sens": 0.9, "tech": 20.0, "rep": 5.0, "usage": 1.2, "stage": 0, "who": "Analysts and small companies"},
	"image": {"year": 2013.5, "name": "Image generation", "accounts": 500000.0, "price": 15.0, "growth": 0.38, "sens": 1.1, "tech": 26.0, "rep": 0.0, "usage": 1.8, "stage": 1, "who": "Designers and creators"},
	"audio": {"year": 2004.0, "name": "Audio AI", "accounts": 220000.0, "price": 18.0, "growth": 0.34, "sens": 1.1, "tech": 25.0, "rep": 0.0, "usage": 1.3, "stage": 1, "who": "Podcasters, studios and call centres"},
	"enterprise": {"name": "Enterprise AI", "accounts": 40000.0, "price": 420.0, "growth": 0.3, "sens": 0.5, "tech": 38.0, "rep": 25.0, "usage": 9.0, "stage": 2, "who": "Large companies"},
	"research": {"name": "Research AI", "accounts": 30000.0, "price": 240.0, "growth": 0.25, "sens": 0.6, "tech": 44.0, "rep": 20.0, "usage": 6.0, "stage": 2, "who": "Universities and laboratories"},
	"industry": {"name": "Industry-specific AI", "accounts": 60000.0, "price": 180.0, "growth": 0.28, "sens": 0.7, "tech": 34.0, "rep": 15.0, "usage": 4.0, "stage": 2, "who": "Factories, logistics and energy"},
	"healthcare": {"year": 2010.0, "name": "Healthcare AI", "accounts": 18000.0, "price": 600.0, "growth": 0.26, "sens": 0.4, "tech": 50.0, "rep": 40.0, "usage": 8.0, "stage": 3, "who": "Hospitals and clinics"},
	"robotics": {"year": 2011.0, "name": "Robotics AI", "accounts": 9000.0, "price": 900.0, "growth": 0.4, "sens": 0.5, "tech": 54.0, "rep": 30.0, "usage": 12.0, "stage": 3, "who": "Robot makers and warehouses"},
	"space": {"year": 2038.0, "name": "Ships and stations", "accounts": 5200.0, "price": 2600.0, "growth": 0.45, "sens": 0.3, "tech": 88.0, "rep": 45.0, "usage": 16.0, "stage": 4, "who": "Shipyards, stations and mines beyond the air"},
}
const REGIONS := {
	"anatolia": {"name": "Anatolia and Gulf", "share": 0.14, "power": 0.85, "energy": 1.0, "open": 90000.0, "rent": 9000.0},
	"continental": {"name": "Continental", "share": 0.24, "power": 1.0, "energy": 1.12, "open": 160000.0, "rent": 16000.0},
	"atlantic": {"name": "Atlantic", "share": 0.3, "power": 1.2, "energy": 1.0, "open": 220000.0, "rent": 24000.0},
	"pacific": {"name": "Pacific Rim", "share": 0.24, "power": 0.95, "energy": 0.95, "open": 180000.0, "rent": 18000.0},
	"southern": {"name": "Southern Belt", "share": 0.08, "power": 0.65, "energy": 0.7, "open": 70000.0, "rent": 7000.0},
}
const PRICING := {
	"subscription": {"name": "Subscription", "win": 1.0, "pay": 1.0, "use": 1.0, "churn": 1.0, "stage": 0, "text": "A fixed price each month."},
	"freemium": {"year": 2006.0, "name": "Free tier and upgrades", "win": 1.7, "pay": 0.52, "use": 1.35, "churn": 1.05, "stage": 0, "text": "Many more users, but only some of them pay."},
	"payg": {"year": 2008.0, "name": "Pay as you go", "win": 1.15, "pay": 0.88, "use": 0.95, "churn": 1.1, "stage": 0, "text": "Easy to start, easy to leave."},
	"tokens": {"year": 2019.5, "name": "Token-based billing", "win": 0.95, "pay": 1.08, "use": 0.9, "churn": 0.95, "stage": 1, "text": "Customers pay for what they use."},
	"contract": {"name": "Enterprise agreement", "win": 0.7, "pay": 1.35, "use": 1.1, "churn": 0.55, "stage": 2, "text": "Slow to sign, slow to leave."},
}
## worth: the price customers accept, against what the market usually pays; use: computing for each customer
const PRODUCT_KINDS := {
	"chat": {"year": 2011.5, "name": "Chat assistant", "work": 45.0, "worth": 1.0, "use": 1.0, "churn": 1.0, "win": 1.0, "segments": ["general", "education", "enterprise", "healthcare"], "text": "People talk to it."},
	"code": {"year": 2006.0, "name": "Coding assistant", "work": 55.0, "worth": 1.0, "use": 1.0, "churn": 1.0, "win": 1.0, "segments": ["coding", "enterprise"], "text": "Lives in the developer's editor."},
	"api": {"year": 2008.0, "name": "Text generation API", "work": 35.0, "worth": 1.0, "use": 1.0, "churn": 1.0, "win": 1.0, "api": true, "segments": ["general", "coding", "data", "industry", "research"], "text": "Other companies build on it and pay for what they use."},
	"embed": {"year": 2013.4, "name": "Embedding service", "work": 30.0, "worth": 0.9, "use": 0.7, "churn": 0.9, "win": 1.0, "api": true, "segments": ["data", "research", "enterprise"], "text": "Search and sorting for other programs. Light on computing."},
	"media": {"year": 2004.0, "name": "Media studio", "work": 60.0, "worth": 1.0, "use": 1.0, "churn": 1.0, "win": 1.0, "segments": ["image", "audio"], "text": "Pictures, voices and music."},
	"special": {"name": "Specialised industry model", "work": 90.0, "worth": 1.0, "use": 1.0, "churn": 1.0, "win": 1.0, "segments": ["space", "healthcare", "industry", "robotics", "education", "research"], "text": "A service for one line of work."},
	"suite": {"name": "Enterprise package", "work": 120.0, "worth": 1.45, "use": 1.25, "churn": 0.7, "win": 0.85, "stage": 2, "segments": ["enterprise", "industry", "healthcare", "research"], "text": "Accounts, support and a service agreement in one price."},
	"private": {"name": "Private hosting contract", "work": 110.0, "worth": 2.1, "use": 1.9, "churn": 0.55, "win": 0.7, "segments": ["enterprise", "industry", "healthcare"], "text": "Each client gets computing of its own. Twice the price, twice the computing."},
	"desk": {"until": 2019.0, "name": "Program for the desk", "work": 40.0, "worth": 1.0, "use": 0.8, "churn": 0.9, "win": 1.0, "segments": ["data", "education", "coding", "general", "audio", "industry", "enterprise", "research"], "text": "Comes on a disc or as a download, and runs next to the spreadsheet."},
}

## Fictional rivals. cap: model capability at the start; focus: segments they serve.
const RIVALS := [
	{"id": "helion", "name": "Helion Labs", "color": "ec4647", "founded": 2015, "strategy": "frontier", "staff": 640, "cash": 420e6, "cap": 46.0, "rep": 74.0, "gpu": 5200.0, "price": 1.1, "focus": ["general", "enterprise", "coding", "research"], "about": "Bets everything on having the most capable model."},
	{"id": "brightwell", "name": "Brightwell AI", "color": "f47230", "founded": 1996, "strategy": "enterprise", "staff": 910, "cash": 310e6, "cap": 41.0, "rep": 70.0, "gpu": 3600.0, "price": 1.15, "focus": ["enterprise", "industry", "healthcare", "data"], "about": "Sells reliability and long contracts to large companies."},
	{"id": "openmeadow", "name": "Openmeadow", "color": "008a17", "founded": 2013, "strategy": "open", "staff": 180, "cash": 60e6, "cap": 36.0, "rep": 61.0, "gpu": 900.0, "price": 0.6, "focus": ["general", "coding", "research", "education"], "about": "Publishes its models and undercuts everyone on price."},
	{"id": "quantara", "name": "Quantara", "color": "6a4ce2", "founded": 1998, "strategy": "research", "staff": 260, "cash": 150e6, "cap": 42.0, "rep": 58.0, "gpu": 1700.0, "price": 1.0, "focus": ["research", "healthcare", "robotics", "space"], "about": "A research house that ships late but strong."},
	{"id": "lumo", "name": "Lumo Studio", "color": "ee7fac", "founded": 2018, "strategy": "creative", "staff": 95, "cash": 38e6, "cap": 32.0, "rep": 49.0, "gpu": 520.0, "price": 0.95, "focus": ["image", "audio", "general"], "about": "Makes tools that artists enjoy using."},
	{"id": "tidewater", "name": "Tidewater Systems", "color": "00b894", "founded": 1991, "strategy": "price", "staff": 420, "cash": 120e6, "cap": 33.0, "rep": 52.0, "gpu": 1500.0, "price": 0.7, "focus": ["general", "data", "industry", "audio", "education"], "about": "Good enough, everywhere, and cheap."},
	{"id": "kodama", "name": "Kodama Works", "color": "f2a600", "founded": 2008, "strategy": "niche", "staff": 140, "cash": 55e6, "cap": 35.0, "rep": 50.0, "gpu": 640.0, "price": 1.05, "focus": ["coding", "robotics", "industry", "space"], "about": "Robots and developer tools, nothing else."},
	{"id": "paperlane", "name": "Paperlane", "color": "257de0", "founded": 2023, "strategy": "fast", "staff": 48, "cash": 14e6, "cap": 25.0, "rep": 28.0, "gpu": 160.0, "price": 0.85, "focus": ["education", "general", "data"], "about": "A young company that copies fast and moves faster."},
]
## Corporations from other trades. They come when somebody has shown that the business is worth it: see Rivals.alarm().
## Companies founded by people who used to work for the player; see Alumni.
const SPINOFFS := [
	{"id": "spin1", "name": "Second Breakfast", "color": "b06fd8", "founded": 9999, "strategy": "fast", "staff": 30, "cash": 12e6, "cap": 34.0, "rep": 24.0, "gpu": 90.0, "price": 0.88, "focus": ["general", "coding", "education"], "about": "Founded by somebody who knows your kitchen, your code and your weak points."},
	{"id": "spin2", "name": "Own Roof", "color": "5bb7c9", "founded": 9999, "strategy": "niche", "staff": 26, "cash": 11e6, "cap": 33.0, "rep": 22.0, "gpu": 80.0, "price": 1.0, "focus": ["enterprise", "data", "industry"], "about": "They left with two boxes and a promise to do it better."},
	{"id": "spin3", "name": "Plan B Laboratories", "color": "c98a5b", "founded": 9999, "strategy": "research", "staff": 34, "cash": 14e6, "cap": 36.0, "rep": 25.0, "gpu": 110.0, "price": 1.05, "focus": ["research", "healthcare", "robotics"], "about": "Everything you said was too early, they do now."},
]
const GIANTS := [
	{"id": "vastora", "name": "Vastora", "color": "c9a227", "founded": 1979, "strategy": "enterprise", "staff": 1500, "cash": 900e6, "cap": 45.0, "rep": 66.0, "gpu": 5000.0, "price": 0.85, "alarm": 0.5, "focus": ["general", "coding", "enterprise", "data"], "about": "Shops, ships and telephones in forty countries. It buys its way into every market that looks worth taking."},
	{"id": "nordhelm", "name": "Nordhelm Cloud", "color": "7fa6c9", "founded": 1988, "strategy": "frontier", "staff": 2200, "cash": 1600e6, "cap": 47.0, "rep": 72.0, "gpu": 9000.0, "price": 0.9, "alarm": 0.8, "focus": ["enterprise", "coding", "research", "industry", "general", "space"], "about": "Runs a tenth of the world's servers, and wants to run its models as well."},
]
const STRATEGY := {
	"frontier": {"name": "Capability first", "research": 1.25, "market": 0.9, "expand": 0.6},
	"enterprise": {"name": "Enterprise trust", "research": 0.9, "market": 1.1, "expand": 0.5},
	"open": {"name": "Open models, low prices", "research": 1.0, "market": 0.9, "expand": 0.8},
	"research": {"name": "Deep research", "research": 1.2, "market": 0.7, "expand": 0.4},
	"creative": {"name": "Creative tools", "research": 0.95, "market": 1.1, "expand": 0.5},
	"price": {"name": "Price leader", "research": 0.8, "market": 1.2, "expand": 1.0},
	"niche": {"name": "Specialist", "research": 1.05, "market": 0.8, "expand": 0.3},
	"fast": {"name": "Fast follower", "research": 1.15, "market": 1.15, "expand": 1.1},
}

const INVESTORS := [
	{"id": "marmara", "name": "Marmara Angels", "kind": "Angel investors", "min": 50e3, "max": 500e3, "stage": 0, "likes": "team", "tough": 0.9},
	{"id": "firstlight", "name": "First Light Fund", "kind": "Seed fund", "min": 300e3, "max": 3e6, "stage": 0, "likes": "product", "tough": 1.0},
	{"id": "northbeam", "name": "Northbeam Ventures", "kind": "Venture capital", "min": 2e6, "max": 25e6, "stage": 1, "likes": "growth", "tough": 1.05},
	{"id": "cedar", "name": "Cedar and Pike", "kind": "Venture capital", "min": 5e6, "max": 90e6, "stage": 2, "likes": "revenue", "tough": 1.1},
	{"id": "atlasgrowth", "name": "Longhorizon Growth", "kind": "Growth fund", "min": 30e6, "max": 600e6, "stage": 3, "likes": "share", "tough": 1.12},
	{"id": "sovereign", "name": "Meridian Holdings", "kind": "Institutional investor", "min": 100e6, "max": 4000e6, "stage": 4, "likes": "revenue", "tough": 1.15},
]
## sells: share of the company on offer; min_val: the valuation a round needs
const ROUNDS := [
	{"id": "angel", "name": "Angel round", "stage": 0, "sells": 0.08, "min_val": 0.5e6, "days": 20},
	{"id": "seed", "name": "Seed round", "stage": 0, "sells": 0.14, "min_val": 2.0e6, "days": 30},
	{"id": "a", "name": "Series A", "stage": 1, "sells": 0.16, "min_val": 10e6, "days": 40},
	{"id": "b", "name": "Series B", "stage": 2, "sells": 0.13, "min_val": 60e6, "days": 50},
	{"id": "c", "name": "Series C", "stage": 3, "sells": 0.10, "min_val": 300e6, "days": 55},
	{"id": "late", "name": "Late-stage round", "stage": 4, "sells": 0.08, "min_val": 1500e6, "days": 60},
]

## need: metric -> value. Everything must be met before a stage is reached.
const STAGES := [
	{"name": "AI Startup", "need": {}, "unlocks": []},
	{"name": "Early-stage Technology Company", "need": {"models": 1, "products": 1, "customers": 250, "reputation": 8}, "unlocks": ["Departments: data, product, sales, human resources", "Customer contracts and Series A funding", "Medium models, image and audio markets", "Own building and GPU rooms", "Reasoning, enterprise and industry models, business data"]},
	{"name": "Growing AI Company", "need": {"mrr": 100000, "staff": 12, "topics": 7, "contracts": 1}, "unlocks": ["Departments: training operations, infrastructure, finance, legal, support", "Enterprise, research and industry markets", "Offices in other regions and research laboratories", "Kestrel K4 hardware and Series B funding", "Machine halls, accelerators and enterprise packages"]},
	{"name": "Advanced AI Research Company", "need": {"mrr": 800000, "staff": 30, "topics": 12, "capability": 48}, "unlocks": ["Department: cybersecurity and operations", "Large models, healthcare and robotics markets", "Technology campus and Condor X hardware", "Public tenders and Series C funding", "Own data centres and hosting in several regions"]},
	{"name": "Major AI Corporation", "need": {"mrr": 5000000, "share": 0.05, "contracts": 8, "regions": 3}, "unlocks": ["Frontier models and custom chips", "Global headquarters and Condor XL hardware", "Buying rival companies", "Late-stage funding"]},
	{"name": "Global AI Industry Leader", "need": {"mrr": 25000000, "share": 0.18, "capability_rank": 1, "value_rank": 1}, "unlocks": ["Your company leads the industry", "Legacy goals and an open-ended game"]},
]
const METRICS := {
	"models": "Models evaluated", "products": "Products launched", "customers": "Customers", "reputation": "Reputation",
	"mrr": "Monthly recurring revenue", "staff": "Employees", "topics": "Research topics completed", "contracts": "Contracts delivered",
	"capability": "Best model capability", "share": "Global market share", "regions": "Regions with an office",
	"capability_rank": "Capability ranking", "value_rank": "Valuation ranking", "projects": "Projects completed",
	"success": "Task success rate", "performance": "Average performance", "stable_months": "Months with a healthy runway",
	"approvals": "Suggestions you approved", "decision_quality": "Suggestions that worked out", "reliability": "Department reliability",
	"stage": "Company stage", "failed_rate": "Failed task rate", "delegated": "Delegated actions completed",
}

const ACHIEVEMENTS := {
	"first_hire": {"name": "New face", "text": "Hire your first employee."},
	"first_topic": {"name": "First finding", "text": "Complete a research topic."},
	"first_model": {"name": "It speaks", "text": "Finish evaluating your first simulated model."},
	"first_launch": {"name": "Open for business", "text": "Launch a product."},
	"customers_1k": {"name": "A thousand strong", "text": "Reach 1,000 customers."},
	"customers_100k": {"name": "Household name", "text": "Reach 100,000 customers."},
	"first_contract": {"name": "On time, on budget", "text": "Deliver a contract."},
	"profit": {"name": "In the black", "text": "Close a month with a profit."},
	"funded": {"name": "Someone believes", "text": "Close a funding round."},
	"independent": {"name": "Our own way", "text": "Reach the third stage without outside investors."},
	"beat_rival": {"name": "Overtaken", "text": "Overtake a rival's valuation."},
	"best_model": {"name": "State of the art", "text": "Have the most capable model in the industry."},
	"autonomy": {"name": "Trust earned", "text": "Unlock advisory intelligence."},
	"unicorn": {"name": "Nine zeros", "text": "Reach a valuation of one billion credits."},
	"data_v2": {"name": "Spring cleaning", "text": "Improve a dataset in the studio."},
	"v1": {"name": "One point oh", "text": "Release version 1.0 or later of a model family."},
	"family": {"name": "Family tree", "text": "Release five versions of one model family."},
	"cluster": {"name": "Humming racks", "text": "Own one hundred graphics cards."},
	"site": {"name": "A building full of light", "text": "Open your own machine hall or data centre."},
	"bench_win": {"name": "Top of the table", "text": "Beat every rival in one benchmark."},
	"uptime": {"name": "Always there", "text": "Serve customers for six months without an outage."},
	"tokens": {"name": "A trillion words", "text": "Serve one trillion simulated tokens."},
	"power": {"name": "A park of our own", "text": "Open a solar or wind park."},
	"own_power": {"name": "Off the grid", "text": "Run the whole company on your own electricity for a day."},
	"landlord": {"name": "Landlord", "text": "Let racks or computing to a first tenant."},
	"fortress": {"name": "Fortress", "text": "Bring a data centre to the highest certificate."},
	"listed": {"name": "The bell rings", "text": "Bring the company to the stock exchange."},
	"startup": {"name": "Two become one", "text": "Buy a start-up."},
	"stage": {"name": "One more thing", "text": "Show a product on a stage."},
	"champion": {"name": "Champion", "text": "Win a cup in the arena."},
	"statesman": {"name": "In the service of the country", "text": "Win a large project of the government."},
	"patent": {"name": "Mine!", "text": "Get a patent."},
	"handshake": {"name": "A handshake", "text": "Come to an agreement with a rival."},
	"abroad": {"name": "Good morning, good night", "text": "Open an office of your own in another region."},
	"cat": {"name": "Four paws", "text": "Take in an office cat."},
	"campfire": {"name": "The quiet one sings", "text": "Spend a weekend in the mountains with everybody."},
	"author": {"name": "Four hundred pages", "text": "Finish a book."},
	"robot": {"name": "It moves", "text": "Finish a robot of your own."},
	"listener": {"name": "A good listener", "text": "Find a hidden fault by talking to a model."},
	"ending": {"name": "The end of the beginning", "text": "Finish the last race in a way you can tell your children."},
	"silicon": {"name": "Sand and patience", "text": "Finish a chip of your own."},
	"extreme": {"name": "Where nobody else builds", "text": "Open a data centre in the ice, the desert, a mine or the sea."},
	"cable": {"name": "Under the sea", "text": "Lay a cable of your own between two regions."},
	"wall": {"name": "Not today", "text": "Stop ten attacks on your services."},
	"mechanic": {"name": "A hundred repairs", "text": "Repair a hundred machines."},
	"cool_head": {"name": "Cool head", "text": "Keep every server room below 25 degrees with 200 graphics cards."},
	"academy": {"name": "Never stop learning", "text": "Send a whole department to a course."},
	"builder": {"name": "First brick", "text": "Finish building work of your own."},
	"floors": {"name": "Moving up", "text": "Build a second floor."},
	"own_site": {"name": "Our own design", "text": "Turn an empty site into a data centre for 288 graphics cards."},
	"land": {"name": "Good neighbours", "text": "Buy the land next door."},
	"boomerang": {"name": "The mug is still there", "text": "Somebody who had left comes back."},
	"viral": {"name": "Everybody has seen it", "text": "Write something that thousands of people share."},
	"spy_catcher": {"name": "By elimination", "text": "Find out who has been talking to a rival."},
	"beloved": {"name": "Everybody's friend", "text": "Let the character of your models reach a fondness of 80."},
	"good_taste": {"name": "Good taste", "text": "Give a product a design that almost everybody likes."},
	"dear_editor": {"name": "Dear editor", "text": "Write ten letters to the paper."},
	"cosy_home": {"name": "Come in, take off your shoes", "text": "Make your own home as cosy as 85 of 100."},
	"villa": {"name": "A view of the water", "text": "Move into the villa."},
	"clan": {"name": "A large family", "text": "Have three daughter companies at the same time."},
	"proud_parent": {"name": "Proud parent", "text": "Let a daughter company earn money with a million credits of sales a month."},
	"ready": {"name": "Come what may", "text": "Make the building as safe as possible against earthquakes and water."},
	"solid": {"name": "Built to stay", "text": "Come through an earthquake or a flood almost without damage."},
	"own_hands": {"name": "With my own hands", "text": "Repair five things yourself."},
	"good_guest": {"name": "Always welcome", "text": "Visit rivals five times."},
	"landmark": {"name": "Turn left at the fountain", "text": "Have a building that people take pictures of."},
	"astronaut": {"name": "No neighbours", "text": "Open a station in orbit."},
	"machine_mate": {"name": "It doesn't drink coffee", "text": "Let one of your own models work in the company."},
	"for_all": {"name": "Help yourselves", "text": "Give a model to everybody."},
	"curator": {"name": "Please don't touch", "text": "Welcome ten thousand visitors in the museum."},
	"giver": {"name": "Not for sale", "text": "Finish something with the foundation."},
	"good_neighbour": {"name": "Good neighbours", "text": "Build one of everything with the foundation."},
	"by_air": {"name": "Mind your head", "text": "Have parcels delivered through the air."},
	"showman": {"name": "One more thing", "text": "Get ninety points on a stage where you decided yourself."},
	"leader": {"name": "Global leader", "text": "Reach the final company stage."},
}
