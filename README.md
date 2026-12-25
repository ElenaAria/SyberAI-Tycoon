# SyberAI Tycoon

A building and management game for Windows. You found a company alone, in a garage, in any year from 2000 to 2027, or in 2040. You design your own offices in 3D and try to build the company that leads the AI industry: construction, electricity and cooling, research, hardware, datasets, models, products, hiring, money, investors, eight rivals that play by the same market rules as you, and in the end the race for a mind that is better than ours.

Built with Godot 4.8 and GDScript, with SQLite saves. English and Turkish.

![The building](docs/building.png)

![Along the street](docs/street.png)

![The people who work for you](docs/people.png)

![The menu](docs/menu.png)

![A new company](docs/new-company.png)

**To play:** download `SyberAI-Tycoon-Windows-x64.zip` from [Releases](../../releases/latest), unpack it into an empty folder and open `SyberAI-Tycoon.exe`. Windows 10 or 11, 64 bit. The program isn't signed: if Windows warns, choose "More info" and then "Run anyway".

**Türkçe:** SyberAI Tycoon, 2000 ile 2027 arasında seçtiğin yılda tek başına kurduğun bir yapay zekâ şirketini büyüttüğün bir yönetim oyunudur. [Releases](../../releases/latest) sayfasından zip dosyasını indir, boş bir klasöre çıkar ve `SyberAI-Tycoon.exe` dosyasını aç. Oyun Windows'un diliyle açılır; dil Ayarlar'dan değiştirilebilir.

## Everything is simulated

The player manages a fictional AI company. The game is not an AI development tool, and it contains nothing that could become one:

- No model is trained, loaded, run or downloaded. Models, datasets, loss curves, memory and GPU use are figures computed by the game's own rules.
- It never looks at the player's graphics card or uses it for computing. The cards, servers and data centres exist only in the game, and their makers are invented.
- It never goes online, calls an AI service, or spends real money. Amounts are fictional credits (cr).
- Its only parts are Godot, GDScript and SQLite.

The `nothing_real` test fails the build if code for any of this appears.

## What is in it

| Area | What it does |
|---|---|
| Company | Six stages, each reached by results and each opening departments, markets, hardware and funding |
| The last race | Late in the game laboratories begin to build a mind that is better than people at everything. Take part, choose the pace and how many people try to understand it, ask everybody for a pause, and decide what becomes of it. Nine endings, and a closing page that tells the story of your company from its real history |
| You | The founder has a face, a past, energy, fame and sixteen things to learn. Work day and night and your body says no; give interviews, write a book, teach somebody, or go on holiday |
| Building | The company's building in 3D, on a grid of one metre. Draw rooms and walls on up to six floors joined by stairs and lifts, set doors and windows, place furniture and equipment, use 45 blueprints from a small office to a whole data centre block, save your own, send them to friends as a code, choose outer walls, roof, sign and the colours of rooms, plant a garden, undo, and pay when you order the work. Ten kinds of room, each with an effect on morale, productivity, learning, research or hardware; land to buy next door |
| Museum | A room with the first computer, the best model, the trophies, a robot and a globe of light. What stands there really happened in your company. Visitors come and look, and you decide about the ticket |
| Heat | Every watt a card draws turns into heat in the room it stands in. Room size, the power of the cards, cooling units and the weather decide how warm it gets, room by room and in kilowatts. Above 27 °C cards slow down, at 42 °C they switch off, and hot rooms can burn. No rack without cooling: wall units, cooling units, coolers between the racks, closed aisles, chillers, cooling towers, liquid cooling and immersion baths |
| Electricity | A daily bill for what the machines, their cooling and the building draw. Five electricity contracts, solar panels for roofs and free land, wind turbines, batteries, partner parks, solar and wind parks and a small reactor lower it, and what is left over is sold. A data centre needs an agreement with the grid operator before its building starts |
| Data centres | Buildings of their own, away from the office. Three come ready-made with room for 288 to 12,288 cards; the fourth is an empty site to design yourself. Racks need transformers or a substation, cooling and core switches; generators, operations centres, maintenance areas, guards and technicians on the spot keep them running. Everything there changes how many cards run, how fast large trainings are, how often services fail and what energy costs |
| Single machines that fail | Every rack, cooling unit, pump, transformer and generator has a condition and fails by itself: a red sign stands over it, its cards stop, and somebody has to go there. Send a technician, call specialists, or pay for regular maintenance. Storms cut the power of a whole region; whoever has batteries and generators runs on |
| Cloud business | Let racks and computing to eleven kinds of company, from a game studio to a bank. They take real space, power and cooling, pay every month, and get money back when you break your word. Auditors certify buildings on four levels, and the best customers only come to the safest |
| World network | Distance costs time. Leased lines and cables of your own join data centres, access points answer common questions near the customers, busy hours of one continent are carried by another, and a shield stops attacks |
| After 2040 | A station in orbit above the Earth, a base on the Moon, fusion power, quantum computers, new cards and a market for ships and stations. A company may also be founded in 2040 |
| Unusual places | A salt mine, a station in the arctic, one in the desert and a vault under the sea, each with its own climate, cooling, journeys and look |
| Weather and seasons | Rain, storms with lightning, snow, sandstorms and heat waves that can be seen and heard and that change cooling, panels and wear. Trees and ground follow the seasons |
| Chips of your own | Choose purpose, size, process, speed and memory, pay for the masks, judge the first samples and decide whether to repair them. Finished chips go into your racks or are sold to others |
| People in it | Everybody has a desk and a daily routine: they arrive, work, meet, eat, visit colleagues and go home. A click shows what they are working on |
| Life in the office | Free lunch, a doctor, a kindergarten, days at home, night shifts, parties and trips. People become friends, quarrel and fall in love, and a cat of your own walks through the building |
| AI employees | Let your own models work in your departments. Choose how many copies, how closely people look at what they do, and whether you promise that nobody loses a job. They need computing instead of a desk, and make mistakes no person would think of |
| The way to work | The larger the company, the further away its people live. A shuttle bus, a line of your own, parking spaces, a metro station at the door and delivery drones, all of them to be seen in front of the building |
| The founder's home | From a rented room to a villa with a pool, furnished in 3D like the office and paid from your own purse. Whoever comes home to a nice place works with more energy. Invite friends, colleagues, a rival or the press to dinner |
| Former colleagues | Whoever leaves isn't gone. They travel, work for rivals, or found companies you can invest in, buy, or meet again as rivals. Stay in touch, and some come back years later and know more |
| Robots | Design robots for homes, warehouses, repairs or care, with one of your models as the brain. Test the prototype, build a factory, sell them, call them back when they do strange things, or let them work in your own buildings |
| Who does what | The teams share the work among themselves: whoever suits a programme, a contract, a chip or an evening on the stage best takes it, gets faster the longer they are at it, and makes friends with those who do it too. A sign over their heads shows how far it is |
| People | 15 departments with budgets, limits, managers and objectives; hiring with interviews and salary talks; courses for one person or, in a training room of your own, for a whole department; reviews, promotions, transfers, resignations |
| Research lab | 61 topics that cost people, days, money and computing, and open architectures, methods and hardware |
| Hardware | 22 cards and accelerators, servers, racks, memory, networks, storage, GPU rooms and data centres; economy mode and overclocking; breakdowns, repairs and service contracts; three kinds of rented computing, and computing of your own to rent out |
| Dataset studio | Datasets that are written, bought, found, generated or collected from projects and customers, then cleaned, labelled, checked, expanded, translated and combined; versions, licences, unclear rights |
| Model development | Families and versions; 8 kinds of model, 6 architectures, 0.1 to 2,000 billion parameters, context, languages, quantisation, 9 training methods from pretraining to distillation and reinforcement learning, number formats, checkpoints, trial runs, training at night, with a forecast that explains every point |
| Training centre | Loss, memory and GPU use day by day; pausing, changing the settings, stopping early; a report of every run |
| Registry and benchmarks | Every model with its history, data, cost and reputation; 12 benchmarks, side by side with rivals; independent tests |
| Talking to models | Ask a model one of fourteen questions. The answers are prepared, and depend on how good it is: you hear progress, and sometimes a hidden fault. Judged answers become a dataset |
| A character for your models | One face, one voice and one temper for all of them: eight shapes, eyes, mouths, hats and colours. It answers in talks, stands beside you on the stage, on icons and in front of the building. People grow fond of it, as long as it stays itself |
| Open source | Give a model to everybody, for everything, not for business, or only for research. Strangers improve it and talents apply; rivals read along, and some customers run it at home |
| The arena | Four times a year eight models meet in a cup, five questions a match, live. Choose which one plays, and how |
| Deployment centre | Services with their own speed, limits, safety net and computing; answer times, uptime and outages to solve. New versions can go to a few customers first, or compete with the old one for a month, because some models have hidden faults |
| AI marketplace | API products, subscriptions, token prices, free tiers, enterprise packages, private hosting; requests, tokens, running costs and customers who stay |
| Design of an app | Draw the icon, two colours and the first page of a product, and hear what people would say. Tastes change with the years |
| Money | Every credit goes through one ledger: profit and loss, cash flow, balance sheet, forecast, loans, tax |
| The paper | Every week, a front page about what really happened to you and to the others, with letters, figures and a drawing. When it writes about you, you can answer |
| The world | A globe with your offices, data centres, cables, customers and the headquarters of your rivals, by day and by night |
| Statistics | Twelve figures of every month since the first, up to six side by side, and four rivals on the same scale |
| World | 11 markets, 5 regions, world events, and 8 rivals that train and release their own models, hire, buy computing and answer your successes |
| Visiting rivals | Walk through their headquarters in 3D: every company has a building that follows from its size and its ways. Ask, count and read, as long as the guide has patience |
| Offices abroad | Buildings of your own in other regions, to furnish and to walk through, with people from there, their wages and their time of day |
| Patents and alliances | Protect what your laboratory finds, sell licences, give it away or keep it. Rivals sue and are sued, and some agree to research together, to leave you alone or to recommend you |
| State and laws | Elections, eleven laws from data protection to a tax on robots, inspections, and large projects of the government. Prepare, argue, or make an offer |
| Investors | Rounds from angel to late stage, negotiation, dilution, promises, and losing the company if you break them |
| Stock exchange | A listing brings more money than any investor. After that the share price moves every day, three-monthly reports are compared with what you promised, and there are dividends, new shares and buying back. If the shares stay cheap, a rival collects them and may take the company over |
| Daughter companies | Found up to five companies with a director, a purse and ideas of their own: games, health, school, film, farms, smart homes or satellites. Give money and a direction, take a share, or sell them |
| Start-ups | Small companies are for sale with people, customers, research or data. Rivals bid as well |
| Marketing | Campaigns for one market at a time, a brand that grows slowly, and evenings on the stage: choose the place, the speaker and how much to promise. Stand there yourself, in 3D: five moments, each with a safe way and a braver one, and a hall that answers. A month later people compare the product with what was said |
| Social media | People write about what really happens in your company. Answer in a friendly, factual, funny or sorry way: what fits makes friends, what doesn't is read by many more. Or let the team answer, or write something yourself |
| Foundation | Money for a forest, a library, a school, internet for villages and a clinic. What is finished stands beside your land |
| Hackers and spies | Five measures against strangers who want in. Sometimes somebody inside talks to a rival: six suspects, sentences that are all true, and one conclusion. You may also look at what others are doing, more or less openly |
| Earthquakes and floods | The view shakes, machines stand still, and brown water lies around the building. Steel, a wall, a drill and an insurance help, and so do machines on an upper floor |
| Repairs by hand | An outage or a broken machine can be repaired by yourself: a cupboard full of cables that have to be turned until all three machines have power |
| Difficult decisions | More than twenty situations without a perfect answer, from a leaked model to neighbours who can't sleep. Some answers come back weeks later |
| Sound | Quiet music that is made up while you play, in four moods, and the sounds around the building: machines, keyboards, rain, thunder, birds. Each has its own volume |
| Autonomy | Off in a new game. Unlocked by results, never by time; limited by area, monthly spending and a cash reserve; logged, and mostly undoable |
| Time | A company is founded by one person, in any year from 2000 to 2027. Research, cards, servers, model designs, markets and rivals appear when their time comes, tests get harder every year, and what stands still falls behind. A laboratory may work up to two years ahead of the world. The settings say how fast years pass |
| Rivals who fight back | The larger your share and your lead, the harder the others try: faster research, money from investors, offers to your best people, and corporations from other trades that enter your markets. Large companies also pay for customer service and administration; good teams of your own make it much cheaper |
| Difficulty | Four levels from Relaxed to Expert, changeable at any time. On the first two, one good product carries a small team, and a company that runs out of money can be saved |
| Day and night | Days pass at every speed: lamps along the road, light in the windows, cars, a lorry that brings what was bought, and a crane where something is built |
| Menu | A bar at the lower edge with the building and seven groups. A group opens its pages as cards, each with one figure from it, and tabs lead from one page to the others of its group. Red numbers say where something waits. Ctrl+K searches pages, people, models, products and rivals, and a right click keeps a page in the bar |
| Camera | W A S D, the ground pulled along with the mouse, or the edge of the window; everything starts and stops softly |
| Graphics | A sky with clouds, a town with lit windows at night, trees that sway, floors that reflect, and people with faces and clothes of their own. Everything is drawn by the game itself, without picture files. Settings has three levels; the lowest asks the least of the graphics card |
| Photo mode | F puts everything else away. Choose the hour, the weather and the blur, save the picture, or watch the building grow from the first day like a film |
| Tutorial | Seventeen steps from the first look around to the first paying customers. The thing to click glows, and a step ends when it is really done. Afterwards short tips appear when something new opens or goes wrong. It can be skipped, ended and started again |
| Saves | One SQLite file per company, automatic backups, recovery from a damaged file. Games of all earlier versions open and go on; those of 0.1 and 0.2 get a building that holds what the company had |

![In front of a rival's headquarters](docs/visit.png)

![The villa of the founder at night](docs/home.png)

![A face for your models](docs/character.png)

![The weekly paper](docs/paper.png)

![The globe](docs/globe.png)

![An evening on the stage, decided by you](docs/stage.png)

![The museum](docs/museum.png)

![AI employees](docs/crew.png)

![The bus, a drone and the station at the door](docs/ways.png)

![A school of the foundation](docs/foundation.png)

![The statistics of all years](docs/stats.png)

![The office at night](docs/night.png)

![A station in orbit](docs/orbit.png)

![A base on the Moon](docs/moon.png)

![Outer walls, roof and sign](docs/looks.png)

![Who is talking to the rival?](docs/spies.png)

![What people say](docs/social.png)

![Former colleagues](docs/former.png)

![The last race](docs/race.png)

![The story of a company](docs/story.png)

![The arena](docs/arena.png)

![Robots](docs/robots.png)

![A talk with a model](docs/talk.png)

![The founder](docs/founder.png)

![The state and its laws](docs/laws.png)

![Planning new rooms](docs/construction.png)

![Upstairs in your own house](docs/floors.png)

![A data centre](docs/datacentre.png)

![A storm in spring, winter, the arctic, the desert, a mine and the sea](docs/places.png)

![Machines that need a repair](docs/repairs.png)

![Tenants in your racks](docs/cloud.png)

![The network](docs/network.png)

![A chip of your own](docs/chips.png)

![The stock exchange](docs/exchange.png)

![Power stations of your own](docs/power.png)

![Electricity and heat](docs/energy.png)

![Solar panels on the office](docs/solar.png)

![The dashboard](docs/dashboard.png)

![Progress and what people expect next](docs/progress.png)

![The tutorial](docs/tutorial.png)

![A training run](docs/training.png)

## Not in this version

- Linux and macOS builds. The game code is portable, but only the Windows files of the SQLite add-on are included.
- A signed program. Windows may warn before the first start.
- Roofs are flat and appear by themselves; their surface can be chosen, and panels and a few garden pieces can stand on them.
- Visits to the buildings of rivals.

## Building

The build needs these files in `tools/godot` (they are not in version control):

- `Godot_v4.8-stable_win64.exe` and `Godot_v4.8-stable_win64_console.exe` from the [Godot 4.8 release](https://github.com/godotengine/godot/releases/tag/4.8-stable)
- an empty file named `_sc_`, which keeps Godot's own data in that folder
- the Windows x64 export templates in `editor_data/export_templates/4.8.stable`

```powershell
.\build.ps1
```

If Windows says that scripts are disabled, allow this one script for this one time:

```powershell
powershell -ExecutionPolicy Bypass -File .\build.ps1
```

This runs all tests, exports the game, lets the exported program check itself, and writes the zip. It takes a few minutes.

To work on the game, open `game/project.godot` with that Godot.

## Tests

`build.ps1` runs the simulation tests: `game/tests/run.gd`, for AI development `game/tests/ai_tests.gd`, for the building `game/tests/campus_tests.gd`, for heat, electricity and training choices `game/tests/energy_tests.gd`, for the later game `game/tests/late_tests.gd`, and for tenants, repairs, the network, chips, tasks, the stock exchange, start-ups, marketing, decisions and sound `game/tests/estate_tests.gd`, and for the race, robots, the founder, life in the office, offices abroad, patents, laws, the arena, shared plans, the years after 2036, former colleagues, social media, hackers and the look of buildings `game/tests/next_tests.gd`. More scenes help while working on the game:

| Scene | What it does |
|---|---|
| `tests/play.tscn` | Plays the first year with a real mouse and typing: extends and furnishes the garage, builds a second floor and a data centre, then goes from the first topic to a sold and improved model. `--newest` plays what came with versions 0.12 and 0.13 instead. `--size=` and `--scale=` choose the window |
| `tests/guide.tscn` | Finishes the tutorial by clicking only on what glows, then skips, leaves and restarts it. `--lang=`, `--size=` and `--scale=` as above |
| `tests/typing.tscn` | Types into forms, then leaves the page, closes the dialog or lets time run: nothing may get lost. `--size=` and `--scale=` as above |
| `tests/monkey.tscn` | A random player: presses any button, moves the mouse over the building with every tool, and fails on the first script error. `--open=<save>`, `--seed=` and `--seconds=` choose the company, the luck and the time |
| `tests/gallery.tscn` | Pictures of the 3D world from the same places every time, with the time the graphics card needs: `--shots=<folder>`, `--open=<save>`, `--season=`, `--quality=`, `--only=far,street,people,things` |
| `tests/screens.tscn` | Opens every screen; `--shots=<folder>` takes pictures, `--day=`, `--start=<year>`, `--lang=`, `--size=` and `--open=<save>` choose what to show, `--world` shows only the 3D world, `--estate` a company with everything from tenants to the stock exchange, `--next` the last race, robots, the arena and the rest of versions 0.12 and 0.13 (`--only=race,looks` for some of it), `--weather` storms, snow and the unusual places, `--pages` only the pages and `--long` the lower parts of long pages |
| `tests/balance.tscn` | Lets a test player run a company for years: `--seed=`, `--years=`, `--expert`, `--modern`, `--casual`, `--idle`, `--level=`, `--focus=`, `--start=<year>`, `--alone` |
| `tests/speed.tscn` | How long each system takes per day in a very large company |

See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) for how the code is organised.

## Licence

SyberAI Tycoon is free to play, and its source is open to read, change and share **for noncommercial purposes**, under the [PolyForm Noncommercial License 1.0.0](LICENSE.md). Selling the game, or anything made from it, needs the author's permission. Whoever passes it on keeps the licence and the copyright notice with it.

**Türkçe:** Oyunu ücretsiz oynayabilir, kodunu okuyabilir, değiştirebilir ve paylaşabilirsin; ticari kullanım yasaktır. Geçerli olan metin [LICENSE.md](LICENSE.md) dosyasındadır.

The game contains Godot (MIT) and godot-sqlite (MIT), which keep their own licences; their notices are in `THIRD_PARTY.txt` next to the game. All 3D models and textures were made for this project; the game draws them itself from code.
