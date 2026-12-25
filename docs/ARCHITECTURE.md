# How the game is built

```
game/
  src/sim/     the simulation: no screen, no files, no clock of its own
  src/core/    clock, saves, words and numbers
  src/world/   the 3D building, its surroundings, people, camera and building tools
  src/ui/      window, controls, charts, icons, racks and research tree
  src/ui/screens/
  data/locale/tr.json
  tests/       old-saves/ holds games made with versions 0.1, 0.2 and 0.3
```

## Simulation only

There is no machine learning in this project and none may be added. A model is a dictionary of figures; "training" adds a day's simulated computing to a run and works out its loss from a formula. Nothing reads the player's hardware, opens a connection or starts another program. The `nothing_real` test searches the code for such things.

## The world is one dictionary

`World.create()` returns the whole company and its world as plain data; `World.tick(w)` moves it on by one day. A day is a list of steps (`World.steps()`). `World.tick()` does them at once; the running game does as many as fit into `Game.BUDGET` microseconds of a picture, so that no day makes the picture stand still. `Game.finish_day()` does the rest before anybody saves. Automatic saves are written from a copy in a second thread. Each file in `src/sim` holds static functions for one subject and changes that data.

Actions such as `Staff.hire()` or `Models.begin()` return `""` when they worked, or a sentence that says why not. The screens, the autonomous managers and the tests all use these same functions, so nobody can do anything the player couldn't.

| File | Subject |
|---|---|
| `content.gd` | Names, numbers and texts: departments, roles, topics, cards, markets, rivals, stages |
| `content_ai.gd` | The same for servers, networks, data, architectures, training methods, benchmarks and hosting |
| `world.gd` | New game, one day, calendar, news, validation, migration |
| `finance.gd` | `Fin.post()` is the only way money moves; `Fin.record()` remembers single payments |
| `staff.gd`, `products.gd`, `contracts.gd` | The company |
| `campus.gd`, `content_build.gd` | The building: rooms, walls, doors, furniture, land, their cost and their effects |
| `energy.gd` | Heat, cooling, electricity: what every building draws, makes, stores and pays; contracts, agreements and parks |
| `centre.gd` | Data centres as buildings: what their equipment can do, technicians, the ready-made ones |
| `infra.gd` | Offices, cards, servers, racks, network, data centres, rented computing; `split()` divides each day's computing |
| `data.gd` | Datasets, their versions, the work on them, the data market |
| `rnd.gd` | Research topics, funding and lead; `start_program()` is the quick way to start a model |
| `models.gd` | Designs, training runs, versions, benchmarks |
| `hosting.gd` | Services, load, answer times, outages |
| `market.gd`, `rivals.gd`, `events.gd` | The world |
| `cloud.gd`, `ops.gd`, `net.gd` | Tenants and certificates; single machines that fail; lines, access points and shields |
| `chips.gd` | Chips of the company's own; `use()` puts them into `C.GPUS` |
| `tasks.gd` | People with one task, and friendships |
| `stock.gd`, `startups.gd` | The stock exchange; small companies for sale |
| `promo.gd`, `crisis.gd` | Campaigns, brand and evenings on the stage; difficult decisions |
| `invest.gd`, `progress.gd`, `autonomy.gd` | Ownership, stages, earned autonomy |

## The building

`w.campus` holds the building as plain data on a grid of one metre: rooms are lists of cells, extra walls and all openings belong to edges between two cells, furniture has a cell and a quarter turn. Walls around rooms are never stored; `Campus.has_wall()` finds them where two rooms meet. Every cell, edge and piece carries its floor.

- **A plan is a copy.** Building mode changes a copy of `w.campus` with the functions of `Campus` (`add_room`, `add_wall`, `add_hole`, `place`, `move`, `demolish`, `stamp`). Undo goes back to an earlier copy. `Campus.bill()` compares plan and building, `Campus.trouble()` checks that everybody can walk everywhere, and `Campus.build()` pays through the ledger and makes the plan the building.
- **Floors.** A room above the ground floor needs rooms below all of its cells, and `Build.FLOORS` says how many floors a company of each stage may build. Stairs and lifts are furniture with `climb`: `Campus.above()` lists the cells they take on higher floors, `Campus.steps()` where people get on and off, and `Campus.links()` the ways this opens. `reach()` and `Paths` use the same links, so a plan that passes the check can also be walked. The first room upstairs gets stairs by itself, in a place that closes no corridor. A building without a lift costs comfort from the second floor up.
- **What stands there counts.** `Campus.settle()` counts desks, racks and laboratories, and the rest of the game reads those figures. `Campus.effects()` turns comfort, rest, meeting seats and teams that sit together into morale and productivity; an ordinary office changes next to nothing. Backup power changes outages; cooling and electricity have a chapter of their own.
- **Blueprints** are rooms with furniture. A wing (`parts`) is several of them around a hall; `Campus.parts_of()` gives the rooms of either kind, and `stamp()` builds the hall first, so that the others get their doors to it. The `wings` test walks through each of them in all four directions.
- **The older commands still work.** Buying desks or GPU rooms from the lists puts them into the building. What finds no space on the company's land stands in rented rooms elsewhere (`away`), so nothing is lost.
- **`Campus.shell()`** lays out the five offices a company can move into, and the building an older save gets.

`src/world` only shows this data and never changes it. `Building` makes one mesh for the walls and floors of each storey, joins what is straight and alike, and keeps finished storeys, so that changing one doesn't redraw the others; frames and furniture of a kind are drawn together. The storey in view is open, those below it get roofs, and those above it are hidden. `Paths` puts all storeys on one plane, `SHIFT` metres apart, and joins them with the links; `Kit` and `Mold` make all shapes from code and `Mats` holds the shaders, so there are no model or texture files. `Crowd` decides what people do from their department, their desk and the time; it uses its own random numbers, so watching never changes the game. `Builder` holds the tools, `Rig` the camera, and `Site` (in `src/ui/screens`) the panels over the world. The 3D world keeps natural colours; only the panels use the dark colours of the dashboard.

### Data centres

Every entry in `w.infra.sites` has a `plan`, built from the same data as `w.campus`, and `fx`, what `Campus.measure()` found in it. `Centre.plan(w, place)` gives the building at a place: 0 is the office, any other number a site. Building mode, bills and checks work the same everywhere; `at` in `Build.ROOMS` and `Build.ITEMS` says what belongs only in one kind of building.

Racks, circuits, backup power and switches are counted in rack loads: an ordinary rack is one load and holds 12 cards, a dense rack is two, an immersion bath four. `Centre.slots()` is the smaller one of racks and circuits, so racks without a transformer stay dark. Backup power, core switches, control desks, benches, spare parts and guards feed into figures the game already had: `Infra.clusters()`, `scaling()`, `steady()` and `weekly()`, outages in `Hosting` and incidents in `Events`. The ready-made buildings give what their descriptions in `Ai.SITES` say; the `centres` test holds them to it. Technicians are employees with `site`; `Centre.posted()` decides where somebody works.

### Machines, tenants and places

- **Condition.** `Ops` gives every piece of equipment `hp`. Wear follows heat, climate, load and technicians; below a limit a piece may fail, gets `off`, and becomes a job in `w.ops.jobs`. `_measure()` counts the building again without it, so everything that reads `fx` notices. `Ops.offline()` says how many cards stand still.
- **Tenants** take rack loads from `Centre.slots()` (`site.let`) and heat and power from `Energy` (`site.let_kw`), so they compete with the company's own cards for real space. `Cloud.bad_hours()` turns failures, heat and outages into refunds. `Cloud.checks()` is both the list on the screen and what the auditor looks at.
- **The network** is three figures the rest of the game reads: `Net.far()` for answer times, `Net.cached()` for requests that never reach a machine, and `Net.smooth()` for busy hours carried by another region.
- **How things look.** `Mold` builds every model from boxes, turned shapes, `loft()` (a smooth body through rings), `leaf()` and `crown()`. Each vertex carries its colour, roughness, metal and light, and `UV2.y` what it is made of, which `box()` finds out from the colour and roughness: wood gets its grain, cloth its weave. `Mats` holds the shaders. Patterns are computed from the place on the surface and fade before they get finer than a pixel; `raise()` turns a height into a leaning surface, and only for joints that are a few pixels wide. `Style.wall_color()` hides the kind of outer wall in the alpha of its colour. `light_mesh()` lets the engine make simpler versions for a distance.
- **People** are one mesh. The shader `Mats.person()` bends its limbs, with a weight at elbows and knees, and paints faces, collars, buttons and ties where they lie on the body; `Crowd.dress()` chooses the clothes. `Look.of(number)` says what somebody looks like, for the portrait (`Ui.face()`) and the figure alike.
- **The land** has parts that stay (`_fixed`: road, town, fence, parked cars) and parts that follow the season (`_stuff`). What is not needed at once waits in `_todo` and is made one part in a picture, so that a new season doesn't stop the game.
- **Unusual places** are entries of `Ai.SITES` with `climate`, `terrain` and `under`; `Energy.clime(site)` gives their weather. `Surroundings` draws terrain, season and weather from the same functions the simulation uses, and `Sky3` what falls from the sky.

## Heat and electricity

`Energy.building()` works out one building: it shares the kilowatts of the machines among the machine rooms that `Campus.measure()` listed in `fx.halls`, and answers for each room with its heat, its cooling, its temperature and the speed its cards reach.

- **Heat** is what the machines in a room draw, plus its lights. Liquid cooling takes most of it straight from the chips. Air units take what their size allows, less when a room is larger than they reach (`cover`), and never more than fits through the racks (`PER_RACK`, more with coolers in the row or a closed aisle). Chillers take what is left, wherever they stand.
- **Temperature**: what cooling doesn't take has to go through walls and ceiling, `LOSS` kW for each degree and square metre. So a large room gets less hot than a small one, and a warm region is harder than a cold one. Above `WARM` cards slow down; at `HOT` so many switch off that the room stays there.
- **Electricity** is machines + cooling (heat divided by the unit's COP) + losses + the building itself. PUE is the first three divided by the first. `Energy.state()` keeps today's answer for all buildings until something changes; a plan's `fx.sig` tells it so. Whoever changes `fx` by hand has to change `sig` too.
- **The bill**: `flows()` follows one building through a day. Wind and reactors come first, then panels by day, then batteries, and the grid gives the rest. `bill()` adds all buildings, contracts, agreements and parks; `daily()` posts it. The weather comes from `sin` of the day, not from the game's random numbers, so looking at it changes nothing.
- **No surprises**: `Infra.buy_gpus()` and `upgrade_gpus()` refuse cards that a room could not cool or a line not feed. `trouble_with()` says why, `fit_price()` and `fit_out()` offer to build what is missing. `Campus.trouble()` refuses a plan with racks and no cooling. `Infra.build_site()` wants an agreement with the grid operator first.
- **Older companies** get agreements for what they already run and enough cooling as a present (`plan.gift`), so that nothing they own runs slower: `Energy.adopt()`.

Things with `out` in `Build.ITEMS` stand on free land; those with `roof` may also lie on a flat roof, which is simply the floor above the room (`item.floor` = the room's floor + 1). A new room above them has to wait until they are gone.

## From data to customers

1. `Data.blend()` turns the chosen datasets into one set of figures: tokens, quality, content, languages.
2. `Models.evaluate()` decides what a design is worth. The form's forecast, the finished model and its report all come from this one function, as a list of parts that add up to the capability.
3. A run takes engineering work, then computing from `Infra.split()`, then an evaluation. The settings count for the part of the run they were used in. Number format, checkpoints, night training, trial runs and the order of the material (`Ai.PRECISION`, `Ai.SAVING`, `Ai.WHEN`) have defaults that change nothing, so designs of older saves mean what they always did.
4. A model has an ability for each of 12 benchmarks. `Models.fit()` weighs them for a market; that figure, not the headline capability, decides what customers think.
5. `Hosting` turns customers into computing needed, answer times and uptime, which change satisfaction, reputation and word of mouth.

Rivals use the same benchmarks, the same `Models.fit()` and the same `Market.appeal()`.

## Rules that the tests hold

- **Same seed, same game.** Random numbers come from `rng.gd`, whose state is part of the world. A loaded game continues exactly like the original, and the same training run always gives the same model.
- **A building costs exactly its bill,** and can only be ordered when people can reach every room and desk.
- **The books balance every day:** cash + equipment = loans + paid-in capital + retained earnings. AI development has no money of its own.
- **Customers are never invented:** in every market, yours + the rivals' + the unserved = all accounts.
- **Revenue needs customers.** Naming a model or launching a product earns nothing by itself.
- **Every point of capability is explained** by the parts in a model's report.
- **Autonomy starts off** and unlocks only by the results listed in `Auto.LEVELS`. It can't reach loans, investors, dismissals, moves or acquisitions.

## Saves

`save.gd` writes each company to its own SQLite file in `%APPDATA%\AICompanySimulator\saves`. Employees, datasets, training history, benchmark results, deployments, API statistics, transactions and so on are real tables (`Saves.LISTS`); each row also has the exact record in `data`. `hardware_inventory`, `research_progress` and `competitor_models` are written for reading with other tools; the game itself keeps those figures in `state`.

A save is written to a new file, read back and checked, and only then replaces the old one, which becomes a backup (the latest six stay). A damaged save falls back to the newest good backup.

When the world's structure changes, raise `World.VERSION` and add a step to `World.migrate()`. Version 2 added AI development: older companies get servers for the cards they own, figures for the models they trained, a service for each product and enough computing to serve their customers, and their books don't change. Version 3 added the building: `Campus.shell()` makes one with the desks, rack places and laboratories the company had, and again no money moves. Version 4 allows several floors; the data stayed the same, and the number only keeps older programs from opening such a building. Version 5 gives every data centre its building, with as many places as before. Version 6 adds heat and electricity: see above. Version 7 lets rivals fight back; the number keeps older programs from opening a world with corporations they don't know. Version 8 adds tenants, repairs, the network, chips, tasks, the stock exchange, start-ups, marketing and decisions, all of them empty at first; a known company starts with a little brand. Version 9 adds the race, talks, robots, the founder, life in the office, offices abroad, pacts, the state, the arena and the album; elections and cups are counted from the day of the update. Version 10 adds former colleagues, social media, security and markets that open after 2036; `validate()` runs before the migration, so it accepts older saves without them. Version 11 adds AI employees, open source, the museum, the foundation, the way to work and the statistics. Version 12 adds everything in the chapter about visits; the founder begins with what they could have saved so far, and the earth keeps still for the first two years. The `oldsaves` and `newersaves` tests open fifteen games made with earlier versions and play on.

## The calendar

`src/sim/era.gd` holds everything that depends on the year. The rules are written for 2027; for every earlier day they are read in the measures of that day. A unit of computing is a good card of the day (`Infra.card_cu`), capability is measured against the tests of the day, and model sizes, memory and data are compared with what was usual (`Models.rel`, `Era.data`). `Era.age()` lowers what companies own once a month by as much as the world moved on; `T.gb`, `T.tb`, `Data.amount` and `Models.label_params` turn the figures back into what people said at the time. From 2027 on all measures are 1, so companies founded in 2027 and saves from before this calendar follow the plain rules.

Entries in the content tables may have `year` (when it appears), `until` (when nobody offers it any more) and, for topics, `past` (companies founded six years later know it already). `Era.open(x)` answers whether something exists today. To add a card, topic or market, give it a year: news, the forecast on the Progress screen and all locks follow by themselves. `World.create()` takes `start` and `alone`; `World.tick()` turns the calendar to its company first, so several companies of different years can live side by side.

A founder without a team does the work of every department nobody was hired for (`Staff.duties`); `Staff.covered` replaces the question whether a department has members, and `Staff.could` is for forecasts only.

## Difficulty

`C.DIFFICULTY` says what each level means. `World.level(w, key)` reads it, so companies from older saves follow the table too; `rival` and `costs` are copied into `w.cfg` when a level is chosen. The main help is `Market.early()`: a small company wins customers more easily, and the more it earns, the less it is helped, so skilled play in later years hardly changes. `Fin.rescue()` reopens a company that ran out of money. `Bot.casual` plays like a beginner, and the test part `levels` holds every level to its promise; run `tests/balance.tscn -- --casual --level=standard --focus=coding` after changing any price.

## Rivals who fight back

`Rivals.alarm(w)` says how much the player's company frightens the others: 0 for a small one, 1 for the one to beat, times `chase` of the difficulty. It follows `alarm_goal()` (share of the world's revenue, lead in capability, revenue at all) by a fifth each month and is kept in `w.co.alarm`, so older saves start calm. It raises the rivals' pace of research and the best model they can have (`roof()`), their weight with customers, their money, and how often they answer; `_tempt()` makes offers to good employees (`e.offer`, decided in `Staff.offer_ends()`), and `C.GIANTS` enter once each when it is high enough. Beginners never notice any of this; the `levels` test holds the game to that.

`Products.service_share()` is the part of the revenue that looking after customers costs. It grows with `mrr` and falls with the strength of support, finance, legal, security and infrastructure.

`Staff.effect(w, dept)` puts into words what a department changes today, from the same figures the rules use. Whoever changes a rule changes that sentence too.

## People, owners and the public

- **Tasks.** Without a task people work for the department, whose output everybody shares. `Tasks.day()` adds what somebody with a task does to that one thing alone; `Tasks.extra()` is read wherever a department's output is. `Tasks.suits()` returns the factor with its reasons, for the rules and for the tooltip.
- **Own chips** are measured against the strongest card on the market on the day the design begins, so one formula fits every year. `Chips.use(w)` runs with `Era.use(w)`: the table of cards always belongs to the company whose day it is.
- **The share price** is `Invest.value()` divided by the shares, times a mood that drifts towards what the owners' confidence allows. Reports, promises, crises and evenings on the stage move the mood through `Stock.react()`. Dividends lower retained earnings, buying back lowers paid-in capital; the books stay balanced.
- **Marketing** ends in one factor, `Promo.pull()`: campaigns in that market (with a ceiling), the excitement after an evening on the stage (fading within weeks), and the brand.
- **Decisions** are data: `Crisis.LIST` holds texts, answers, effects and what may follow weeks later. To add one, write the entry and say in `fits()` when it can happen; the `decisions` test tries every answer and both ends. While the tutorial runs, none appear.

## The race and the story

`Race` opens when the company is large, the year late and some model very able. The project of the player has two figures that matter: `go`, what it can do, and `safe`, how much of that is understood; `Race.understood()` is their ratio, and it decides how likely each ending is (`hope()`). Rivals run the same race in `r.rivals`, each with a pace and a care of its own. `Race.ENDS` holds the endings; a company that has reached one goes on. `Story` writes nothing down: it reads the timeline, the ledger, the people and the awards of the company and makes chapters, facts and a verdict of them, so every company, also an old one, has a story.

## Talking to a model

`Talk.ASKS` holds prepared questions with five answers each, from hopeless to excellent. Which one is given depends on the model's skill in that field, the year and a fixed random number of the model, so the same question gets the same answer. `Talk.SLIPS` replaces an answer when the model has the matching hidden fault. Nothing is generated, and nothing leaves the game.

## Robots, the founder and life in the office

- **Robots** (`Robots`) are measured by `quality()`, mostly the skills of the model that is their brain, against `usual()`, what people expect that year. Whoever improves the model improves all robots at once. Robots of the company's own are entries in `robots.own` with a place; `Ops` counts them as hands for repairs, and `Walkers` lets them walk through the building.
- **The founder** (`Founder`) is an ordinary employee with a page of their own. `Founder.fx(w, key)` adds up what was learned; the rules read it where they read research. `drive()` turns energy into work.
- **Life** (`Life`) returns three numbers that `Staff` reads: morale, work and the desks that are needed. `Look` packs a face of the player's own into the same number that other people's looks are.
- **Offices abroad** (`Abroad`) are buildings like data centres: `Centre.find()` returns them too, so building, walking and people work there without rules of their own.

## The world around the company

`Pacts` holds patents, licences, lawsuits and agreements, `Nation` parties, laws, elections, inspections and projects. A law is data: `Nation.LAWS[...].mods` multiplies into `World.mod()`, the same way world events do. `Arena` plays each cup completely on its day and keeps every answer; `Bout` only shows it afterwards.

## Nights, traffic, photographs and plans

`Traffic` draws cars, lamps, deliveries and the crane from what it sees: more purchases than yesterday send a lorry, more rooms a crane. The simulation knows nothing of them. `Album` keeps a small packed copy of the building whenever it changed, at most one a month and sixty in all; `Photo` plays them as a film. `Share` turns a blueprint into a line of text and back. Whatever comes in is read as plain JSON and rebuilt piece by piece from known rooms and furniture within fixed limits; anything else is refused, and the `plans` test tries.

## After 2036, people who left, posts, spies and facades

- **The future.** Content with a `year` after 2027 appears like everything else. `Era.FUTURE` is the one later year in which a company can be founded; the best rivals then start where the company starts. Places with `sunlit` make their own electricity and need no grid agreement; `terrain` "space" and "moon" are drawn by `Surroundings._outside()`.
- **Former colleagues.** `Staff._leave()` hands everybody to `Alumni.add()` with the reason. Three of their companies can become real rivals: `C.SPINOFFS` holds what such a rival needs, and `Rivals.info()` finds them like all others.
- **Social media.** `Social.topics()` lists what is worth a post today, with weights, from the real state of the company; `KINDS[...].fit` says how well each tone suits it. The effect on sales is at most six percent.
- **Security.** `Guard.strike()` decides whether an attempt is stopped; what gets through becomes a decision from `Crisis.HACK`. For the hunt, `_clue()` only picks sentences that are true for the one who talks and wrong for at least one other suspect who is left, so thinking alone solves it; the `intruders` test plays forty cases.
- **Looks.** `Style` keeps walls, roof and sign in `campus.style`, and colours in the room itself (`paint`, `tiles`). `Style.bill()` adds to the price of a plan, `Yard` draws what stands outside.
- **The menu.** `App.NAV` holds the groups and their pages, `App.INSIDE` the pages that belong to another one. `Menu` draws the bar, the sheet of cards and the tabs; `Menu.useful()` says when a page appears, `Menu.line()` gives its figure, and `Menu.calls()` counts what waits for the player. What was open once stays open (`w.menu`); the simulation never reads it. `Menu.way(id)` is the control to press next to reach a page: the tutorial points there.

## Models at work, models for all, and what the company gives back

- **AI employees.** `Crew.assign()` lets copies of a model work in a department. `Crew.each()` says how much of a person one copy replaces, `Staff.daily()` adds it to the department, and `Hosting.needs()` asks for their computing like for any service (`by.crew`). `Crew.JOBS` names the skill that counts, the mistakes, and what a mistake hurts. Workplaces (`mind`) make room.
- **An evening on the stage.** `Promo.plan(..., live)` keeps the player's wish. On the evening `_curtain()` puts it into `promo.stage`; `Promo.ways()` lists what can be done with its odds, `Promo.play()` does it, and the last one leads to `_evening()`. If nobody plays for three days, `Promo.safe()` does. `Podium` draws the hall in a world of its own and holds no state that matters.
- **Open source.** `Commons.give()` can't be undone. Stars grow towards a goal that depends on how good the model is compared with the best; help, applicants and lost customers follow from the stars, what rivals learn from the licence.
- **The museum.** `Campus.measure()` counts what has a `show` in rooms of the kind `museum`. `Museum.missing()` decides whether a piece is true for this company; `Campus.offered()` asks it, so the shop does, too.
- **The foundation.** Finished works are a list; `Fund.effect()` gives each next one of a kind less. `Town.sites()` finds their places beside the land, also beside what may be bought one day, and the trees keep out.
- **The way to work.** `Ways.parts()` is the whole calculation and the table on the page. `Town` draws the bus, the station and the drones; they change nothing.
- **Statistics.** `Chronicle.monthly()` writes one row a month and never deletes any. `recall()` fills in what an older save still knows from its reports, and leaves the rest empty: `Chart` draws a gap for `NAN`.

## Visits, a face, a home, and the moods of the earth

- **Visits.** `Visits.house()` makes a small world of its own for a rival: a campus from `Campus.shell()`, with more floors or more land depending on its strategy, its colours, people and racks. It is never saved and never simulated, uses its own row of random numbers, and `Era.use(w)` puts the time back afterwards. `WorldView.guest` holds it while `Tour` is open; everything in the 3D view asks `seen()` whose building it is. What a look tells goes into `Guard.known`, where -1 means that nobody knows.
- **The character.** `Persona` holds the choices and the fondness; `Mask` draws the same choices as a picture and, with `Mold`, as a figure. `Persona.pull()` counts in `Market.player_weight()`, and is exactly 1 without a character. The figures are ordinary furniture whose look (`Building.look_of()`) follows from the choices.
- **The design of a product.** `Facade.judge()` gives five opinions with a reason each. The result is kept in `product.look.score` and looked at again once a month, because tastes and rivals change.
- **The paper.** `Gazette.weekly()` compares the company with what it was a week ago. `collect()` turns the differences into stories with a weight; a quiet week is filled from twelve small stories in turn. Issues keep keys and values, never finished sentences, so they can be read in both languages.
- **The founder's home.** A campus with `home` set, at the place `Abode.HERE` (-1). Building mode, camera and people work as anywhere else; `Campus.belongs()` decides what may stand there, and `Abode.build()` takes the money from `abode.purse`, which is no part of the company's books. `Abode.rest()` moves the goal of the founder's energy, and is 0 in the first rented room.
- **Daughter companies.** `Daughters._month()` is the whole life of one. Money between parent and daughter goes through `Fin.post()` as `ventures` and `venture_income`; their value counts in `Invest.value()`.
- **Earthquakes and floods.** `Nature.strike()` does the damage at once and writes down what it did; the view only shows it. `cfg.events` 0 means that nothing ever happens.
- **Cables.** `Cables.tangle()` grows a net from the number of the fault and then twists every piece, so every tangle can be solved, and the same fault always looks the same.
- **The globe.** `Globe` is made once and kept by `App.keep()` while its page is drawn again and again.

## Sound

`Synth` calculates every sound when the game starts, in a second thread. `Music` writes a piece bar by bar from a key, a pace and chords, and plays its notes through one polyphonic player; `Ambience.levels()` says how loud each loop should be from the weather, the place and the distance of the camera. Neither touches the simulation or its random numbers.

## Choosing a model

Nothing lists all versions. `Chooser.field()` shows the model in use and offers a better one with one click; `Chooser.open()` shows each family once, by its best version for that market. `Models.leftovers()` are versions nobody needs: neither used, improved, newest nor best.

## Typing and forms

Screens are thrown away and built again whenever something changes, so nothing the player enters may live only in a control. `App.draft(key, suggestion)` holds a form until it is sent (`App.forget(key)`); a form nobody touched starts from today's suggestion again. `Ui.number` hands its value over after Enter, a step, or when the player goes on to something else. `App` puts the cursor and half-typed text back after it has built the same screen again, and never builds one between pressing a mouse button and letting go. Forms last as long as the game is open; they are not part of the save.

## The tutorial

`src/ui/guide.gd` holds the steps, the tips and everything about them. For each step, `_done()` looks at the company or the screen to see whether it has happened, in whatever way; `_at()` names the button or the place that glows next, from wherever the player is; `_back()` returns to an earlier step when its result is gone; `NEEDS` lists what is skipped together. To add a step, add it to `STEPS` and answer these questions for it. Progress is in `w.guide` and is saved with the company; the simulation never reads it.

## Languages

English text is its own key: `T.t("Hire")`. `tr.json` maps it to Turkish. A value that starts with `=` is translated too, so the simulation can store English names. Kinds of room and furniture are translated the same way. The `words` test fails when a text has no translation or its `{values}` differ.

## Balance

`tests/bot.gd` has three test players. The first manages well but rents all computing and takes ready-made designs; it reaches the stages after about 0.7, 1.2, 2, 3 and 4 to 5.5 game years. The second also uses its own hardware, cared-for data, tuning and better hosting: it arrives slightly earlier, and in the sixth year its monthly profit is about three times as high. A company that does nothing closes after about two years. A third, `Bot.modern`, also uses campaigns, evenings on the stage, tasks, start-ups, tenants, chips, the stock exchange and everything that came later (`Bot.newest`, left out with `--old`; what came with 0.13 alone with `--no13`): it reaches a larger share of the market and spends most of what that brings, so these things are a choice and no must. Check this with `tests/balance.tscn` after changing numbers.
