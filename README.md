# SyberAI Tycoon

A building and management game for Windows. You found a company alone, in a garage, in any year from 2000 to 2027. You design your own offices in 3D and try to build the company that leads the AI industry: construction, electricity and cooling, research, hardware, datasets, models, products, hiring, money, investors and eight rivals that play by the same market rules as you.

Built with Godot 4.8 and GDScript, with SQLite saves. English and Turkish.

![The building](docs/building.png)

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
| Building | The company's building in 3D, on a grid of one metre. Draw rooms and walls on up to six floors joined by stairs and lifts, set doors and windows, place furniture and equipment, use 45 blueprints from a small office to a whole data centre block, or save your own, undo, and pay when you order the work. Ten kinds of room, each with an effect on morale, productivity, learning, research or hardware; land to buy next door |
| Heat | Every watt a card draws turns into heat in the room it stands in. Room size, the power of the cards, cooling units and the weather decide how warm it gets, room by room and in kilowatts. Above 27 °C cards slow down, at 42 °C they switch off, and hot rooms can burn. No rack without cooling: wall units, cooling units, coolers between the racks, closed aisles, chillers, cooling towers, liquid cooling and immersion baths |
| Electricity | A daily bill for what the machines, their cooling and the building draw. Five electricity contracts, solar panels for roofs and free land, wind turbines, batteries, partner parks, solar and wind parks and a small reactor lower it, and what is left over is sold. A data centre needs an agreement with the grid operator before its building starts |
| Data centres | Buildings of their own, away from the office. Three come ready-made with room for 288 to 12,288 cards; the fourth is an empty site to design yourself. Racks need transformers or a substation, cooling and core switches; generators, operations centres, maintenance areas, guards and technicians on the spot keep them running. Everything there changes how many cards run, how fast large trainings are, how often services fail and what energy costs |
| Single machines that fail | Every rack, cooling unit, pump, transformer and generator has a condition and fails by itself: a red sign stands over it, its cards stop, and somebody has to go there. Send a technician, call specialists, or pay for regular maintenance. Storms cut the power of a whole region; whoever has batteries and generators runs on |
| Cloud business | Let racks and computing to eleven kinds of company, from a game studio to a bank. They take real space, power and cooling, pay every month, and get money back when you break your word. Auditors certify buildings on four levels, and the best customers only come to the safest |
| World network | Distance costs time. Leased lines and cables of your own join data centres, access points answer common questions near the customers, busy hours of one continent are carried by another, and a shield stops attacks |
| Unusual places | A salt mine, a station in the arctic, one in the desert and a vault under the sea, each with its own climate, cooling, journeys and look |
| Weather and seasons | Rain, storms with lightning, snow, sandstorms and heat waves that can be seen and heard and that change cooling, panels and wear. Trees and ground follow the seasons |
| Chips of your own | Choose purpose, size, process, speed and memory, pay for the masks, judge the first samples and decide whether to repair them. Finished chips go into your racks or are sold to others |
| People in it | Everybody has a desk and a daily routine: they arrive, work, meet, eat, visit colleagues and go home. A click shows what they are working on |
| Tasks for people | Give somebody one task: a model, a product, a contract, research, data, a chip, repairs or an evening on the stage. They do it faster the longer they are at it, some kinds of work suit them better, and people who work together become friends. A sign over their heads shows how far it is |
| People | 15 departments with budgets, limits, managers and objectives; hiring with interviews and salary talks; courses for one person or, in a training room of your own, for a whole department; reviews, promotions, transfers, resignations |
| Research lab | 61 topics that cost people, days, money and computing, and open architectures, methods and hardware |
| Hardware | 22 cards and accelerators, servers, racks, memory, networks, storage, GPU rooms and data centres; economy mode and overclocking; breakdowns, repairs and service contracts; three kinds of rented computing, and computing of your own to rent out |
| Dataset studio | Datasets that are written, bought, found, generated or collected from projects and customers, then cleaned, labelled, checked, expanded, translated and combined; versions, licences, unclear rights |
| Model development | Families and versions; 8 kinds of model, 6 architectures, 0.1 to 2,000 billion parameters, context, languages, quantisation, 9 training methods from pretraining to distillation and reinforcement learning, number formats, checkpoints, trial runs, training at night, with a forecast that explains every point |
| Training centre | Loss, memory and GPU use day by day; pausing, changing the settings, stopping early; a report of every run |
| Registry and benchmarks | Every model with its history, data, cost and reputation; 12 benchmarks, side by side with rivals; independent tests |
| Deployment centre | Services with their own speed, limits, safety net and computing; answer times, uptime and outages to solve. New versions can go to a few customers first, or compete with the old one for a month, because some models have hidden faults |
| AI marketplace | API products, subscriptions, token prices, free tiers, enterprise packages, private hosting; requests, tokens, running costs and customers who stay |
| Money | Every credit goes through one ledger: profit and loss, cash flow, balance sheet, forecast, loans, tax |
| World | 11 markets, 5 regions, world events, and 8 rivals that train and release their own models, hire, buy computing and answer your successes |
| Investors | Rounds from angel to late stage, negotiation, dilution, promises, and losing the company if you break them |
| Stock exchange | A listing brings more money than any investor. After that the share price moves every day, three-monthly reports are compared with what you promised, and there are dividends, new shares and buying back. If the shares stay cheap, a rival collects them and may take the company over |
| Start-ups | Small companies are for sale with people, customers, research or data. Rivals bid as well |
| Marketing | Campaigns for one market at a time, a brand that grows slowly, and evenings on the stage: choose the place, the speaker and how much to promise. A month later people compare |
| Difficult decisions | Sixteen situations without a perfect answer, from a leaked model to neighbours who can't sleep. Some answers come back weeks later |
| Sound | Quiet music that is made up while you play, in four moods, and the sounds around the building: machines, keyboards, rain, thunder, birds. Each has its own volume |
| Autonomy | Off in a new game. Unlocked by results, never by time; limited by area, monthly spending and a cash reserve; logged, and mostly undoable |
| Time | A company is founded by one person, in any year from 2000 to 2027. Research, cards, servers, model designs, markets and rivals appear when their time comes, tests get harder every year, and what stands still falls behind. A laboratory may work up to two years ahead of the world. The settings say how fast years pass |
| Rivals who fight back | The larger your share and your lead, the harder the others try: faster research, money from investors, offers to your best people, and corporations from other trades that enter your markets. Large companies also pay for customer service and administration; good teams of your own make it much cheaper |
| Difficulty | Four levels from Relaxed to Expert, changeable at any time. On the first two, one good product carries a small team, and a company that runs out of money can be saved |
| Camera | W A S D, the ground pulled along with the mouse, or the edge of the window; everything starts and stops softly |
| Tutorial | Seventeen steps from the first look around to the first paying customers. The thing to click glows, and a step ends when it is really done. Afterwards short tips appear when something new opens or goes wrong. It can be skipped, ended and started again |
| Saves | One SQLite file per company, automatic backups, recovery from a damaged file. Games of all earlier versions open and go on; those of 0.1 and 0.2 get a building that holds what the company had |

![Planning new rooms](docs/construction.png)

![The third floor](docs/floors.png)

![A data centre](docs/datacentre.png)

![Rain in spring, autumn, the arctic, the desert, a mine and the sea](docs/places.png)

![Machines that need a repair](docs/repairs.png)

![Tenants in your racks](docs/cloud.png)

![The network](docs/network.png)

![A chip of your own](docs/chips.png)

![An evening on the stage](docs/stage.png)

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
- Roofs are flat and appear by themselves; only solar panels can be placed on them.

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

`build.ps1` runs the simulation tests: `game/tests/run.gd`, for AI development `game/tests/ai_tests.gd`, for the building `game/tests/campus_tests.gd`, for heat, electricity and training choices `game/tests/energy_tests.gd`, for the later game `game/tests/late_tests.gd`, and for tenants, repairs, the network, chips, tasks, the stock exchange, start-ups, marketing, decisions and sound `game/tests/estate_tests.gd`. More scenes help while working on the game:

| Scene | What it does |
|---|---|
| `tests/play.tscn` | Plays the first year with a real mouse and typing: extends and furnishes the garage, builds a second floor and a data centre, then goes from the first topic to a sold and improved model. `--size=` and `--scale=` choose the window |
| `tests/guide.tscn` | Finishes the tutorial by clicking only on what glows, then skips, leaves and restarts it. `--lang=`, `--size=` and `--scale=` as above |
| `tests/typing.tscn` | Types into forms, then leaves the page, closes the dialog or lets time run: nothing may get lost. `--size=` and `--scale=` as above |
| `tests/screens.tscn` | Opens every screen; `--shots=<folder>` takes pictures, `--day=`, `--start=<year>`, `--lang=`, `--size=` and `--open=<save>` choose what to show, `--world` shows only the 3D world, `--estate` a company with everything from tenants to the stock exchange, `--weather` storms, snow and the unusual places, `--pages` only the pages and `--long` the lower parts of long pages |
| `tests/balance.tscn` | Lets a test player run a company for years: `--seed=`, `--years=`, `--expert`, `--modern`, `--casual`, `--idle`, `--level=`, `--focus=`, `--start=<year>`, `--alone` |
| `tests/speed.tscn` | How long each system takes per day in a very large company |

See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) for how the code is organised.

## Licence

SyberAI Tycoon is free to play, and its source is open to read, change and share **for noncommercial purposes**, under the [PolyForm Noncommercial License 1.0.0](LICENSE.md). Selling the game, or anything made from it, needs the author's permission. Whoever passes it on keeps the licence and the copyright notice with it.

**Türkçe:** Oyunu ücretsiz oynayabilir, kodunu okuyabilir, değiştirebilir ve paylaşabilirsin; ticari kullanım yasaktır. Geçerli olan metin [LICENSE.md](LICENSE.md) dosyasındadır.

The game contains Godot (MIT) and godot-sqlite (MIT), which keep their own licences; their notices are in `THIRD_PARTY.txt` next to the game. All 3D models and textures were made for this project; the game draws them itself from code.
