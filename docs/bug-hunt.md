# Bug hunt after version 1.6

Started 18 December 2026, 00:00. Each round: look and test, write down what is wrong, fix it, test again.

## Round 1

How: every plane photographed from 12 sides with the gear up and down; every plane started at every place in every way (78 starts) and left to fly itself; the code read for places that treat planes by type or size; the city, roads and new runways checked against what flies over and rolls on them; the old gameplay tests (keys, missions, replay, mouse, trip) run again.

| # | What was wrong | Fixed |
|---|---|---|
| 1 | From Concorde's cabin the elevons (moving parts of the wing) were missing: they used the body's material, which the cabin view hides | Elevons now use the wing's material |
| 2 | Strips of grass between the three runways rolled like tarmac: the pavement check moved every runway's taxiway and apron rule over by 380 m | Pavement check rewritten; a test now checks the grass between the runways |
| 3 | Concorde made no sonic boom: only the fighter cockpit type made one | Every plane with a Mach limit booms; Concorde added to the test |
| 4 | Parked Concordes vanished 2.5 km away, like small jets | They stay visible to 5 km, like the 747 |
| 5 | Concorde's landing lights glowed as white balls under the belly in daylight, even with the gear up | Shown only with the gear down |
| 6 | Planes could taxi straight through jet bridges at every airport | Jet bridges are solid now |
| 7 | The keyboard test still used the carrier's old place number (a test bug, not a game bug) | Uses the carrier's name |

Checked and fine: no gaps in any plane from any side; no plane or other airliner flies near the city's towers; all 78 starts behave; missions and replay tests pass; the windows of both cabins show the sunlit wing (white at midday, pink at sunset), as they should.

## Round 2

How: every plane flown by hand (following the pink diamonds, no autopilot) onto all three Meridian runways from both ends; every plane taxied from the runway along the taxiways onto the apron between the piers, and turned at 30 kt with full rudder; every autopilot route into and out of Meridian measured against the towers; the gameplay tests for keys, missions, replay, mouse flying and a full trip run again.

| # | What was wrong | Fixed |
|---|---|---|
| 8 | The fighter tipped over and scraped a wing when turning hard while taxiing at about 17 kt: nose-wheel steering stayed far too strong at speed, over half a g sideways for a plane with its wheels close together | The nose wheel now turns less the faster the plane rolls, never more than a quarter g sideways, for every plane. Two new tests: taxiing to the apron, and full rudder at 30 kt |

Checked and fine: all 30 hand-flown landings on the three runways; the pink diamonds follow whichever runway you line up with; all five planes reach the apron without touching grass or a building; no route passes near the towers; keys (the carrier included), missions, replay, mouse flying and the trip all pass. The fighter's tail strike in a Realistic landing comes from flaring too slowly, as in a real F-16, not from the game.

## Round 3

How: menu pages (pause, settings, controls, missions) in three window sizes; close-up pictures of the airport landside, the city edge, the park and the ring road by day and night.

| # | What was wrong | Fixed |
|---|---|---|
| 9 | The pause and result pages covered the flight display | The instruments step aside while a menu page is open |
| 10 | The car parks in front of the terminal were laid over its road | Car parks and hotels moved beyond the road |
| 11 | The airport's mown lawn was painted over that road, so it could not be seen at all | The lawn ends behind the terminal |

## Round 4

How: everything changed since 1.5 read through line by line; towers checked for being solid; the game left to play itself (random plane, route, time and weather, the autopilot flying) to look for errors and leaks.

| # | What was wrong | Fixed |
|---|---|---|
| 12 | Forest tiles were planted as you flew but never let go. Meridian is four times larger than the other islands, so a long low flight over it could collect well over a thousand tree groups | Trees far behind the camera are let go and planted again on return; a test flies across the island and back, now at most about 210 groups at once |
| 13 | Starting a flight, or leaving the cockpit, showed the previous flight's engine and map screens for a moment | All three screens redraw at once when they come into view |

Checked and fine: map, traffic and flight changes since 1.5 (heights match the ground drawing, runway names L/C/R match each direction, old saved settings stay valid); every tower is solid and flying into one is a crash; the self-playing runs had no errors.

## Round 5

How: every cockpit's screens by day, at sunset and at night; the menus with keyboard or gamepad only; the frame rate measured part by part.

| # | What was wrong | Fixed |
|---|---|---|
| 14 | The metal frames and screws round the three outside screens were drawn again every frame, about 4 fps on a small graphics chip | They are painted into the screens' pictures. The outside view is now as fast as in 1.5 (43 against 44 fps here, with fewer slow frames), the city 46 fps |

Checked and fine: every cockpit by day and night; up, down, left and right reach every plane, option and both route lists from the Fly button, so the menu works without a mouse.

## Round 6

How: start-up timed against 1.5, part by part; Concorde flown with engines out on one side.

| # | What was wrong | Fixed |
|---|---|---|
| 15 | Starting the game took about 4 seconds longer than 1.5: the road lookup measured every road from every map cell (half a second), and all five cockpits were built before the menu (2.5 seconds, Concorde's new one included) | The road lookup only measures cells near a road (3 ms, the same result to the cell); only the chosen plane's cockpit is built before the menu, the others one by one while it is open |

Also checked in round 6, all fine: Concorde flies on with one or two engines out on one side, like the 747; Concorde cannot stop on the carrier, like the other planes without a hook; every plane's autopilot lands at Meridian in four different storms; clicking places on the menu's route map sets the destination, swaps when you click the start, and offers the carrier only to the fighter.

## Round 7

How: every warning and error the game prints during a session (menus, flights at Meridian, the Concorde cabin, replay); every colour named in tips and the README compared with the new screens.

| # | What was wrong | Fixed |
|---|---|---|
| 16 | The take-off tip said to wait for the "orange speed mark", and the README spoke of an orange mark and a blue compass marker: the new screens show the speed mark in cyan and the destination marker in pink | Tip and README name the colours the screens show |

Checked and fine: the game prints no warnings or errors while running; the only messages come from Godot itself when quitting, exactly as in 1.5.

## Round 8

How: every piece of information the 1.5 instruments showed looked for on the new screens; every key tried in every plane; the GitHub releases checked for the Mac app.

| # | What was wrong | Fixed |
|---|---|---|
| 17 | The flap keys did nothing in Concorde and the Blackbird, and the afterburner key nothing in the 737 and 747, without a word, so it looked broken | A short message says the plane has no flaps or no afterburner, as the hook key already did |

Checked and fine: everything the old instruments showed is on the new screens (the old "Not lined up" text is replaced by the diamonds being away); each release has its Mac app (115.6 MB).

## Round 9

How: the Concorde cabin at night; the main menu photographed with every plane at an old airport and at Meridian.

| # | What was wrong | Fixed |
|---|---|---|
| 18 | In the main menu long planes (Concorde, the Blackbird, the fighter) were partly hidden behind the route panel as the camera turned | The route panel sits low in the right corner and the plane is shown above it |

Checked and fine: the Concorde cabin at night (ceiling lights, dark windows, readable speed sign, lit galley).

## Round 10

How: a long self-playing run seemed to freeze on the approach to Meridian in a storm. The process was sampled while "frozen", the flight was rebuilt at 1x, 3x and 6x speed, in a storm and in clear weather, with and without the landing light, and a whole storm flight from 21 km down to Meridian was timed frame by frame at normal speed.

| # | What was wrong | Fixed |
|---|---|---|
| 19 | Pressing Fly right after starting the game gave 2.5 to 3.7 second pauses in the first seconds of the flight: the background cockpit builds from round 6 ran during the flight | Cockpits are only built in the background while the menu is open |

Not a game bug: the "freeze" happens only when the test runs the game at 3 to 6 times normal speed. Each frame then has to compute dozens of physics steps; inside a storm cloud a frame already costs more to draw on a small graphics chip, so the game falls behind and creeps along. At normal speed the same storm flight averages 21 ms a frame all the way down. The self-playing test now runs at 4x, where this does not happen.

Known and not new: the first time something is seen in a session (the storm cloud from inside, an island's trees, the city) the graphics driver compiles its drawing programs, which can pause the game for 0.4 to 1.4 seconds once. Measured on the same storm descent from 21 km at normal speed: 1.5 paused 7 times (0.4 to 1.2 s) and averaged 22.9 ms a frame; 1.6 pauses 4 times and averages 19.5 ms.

## Round 11

How: all 78 starts (every plane, every place, takeoff, landing and in the air) again in Realistic mode; the last regression runs for keys, cockpit controls and missions.

Nothing new found: all 78 Realistic starts behave, keys (86 checks), cockpit controls (149) and missions all pass.

## Where it ended

19 problems found and fixed over 11 rounds, released as 1.6.1 to 1.6.4. Still known: the short pauses the first time something new comes into view, which come from the graphics driver and are fewer than in 1.5.

# Cockpit holes, after 1.6.4

Started 18 December 2026, 08:00, from two pictures sent in: a strip of sky above a side wall in an airliner cockpit, with a lamp hanging outside the window, and the Blackbird's open frame.

## Round 12

How: every cockpit photographed all the way round on the runway (9 directions by 4 heights, `--ring`); then a new test sends 20,000 lines of sight from the pilot's head (and, in the fighters, from where the head leans when you look back) and lists every one that ends on neither the cockpit, its glass nor, in the fighters, the plane itself.

| # | What was wrong | Fixed |
|---|---|---|
| 20 | In the 737, 747 and Concorde the reading lamp on its bent arm stood outside the rear side window, so it seemed to float in the air beside the plane | The lamp hangs from the window post, inside |
| 21 | In the same three cockpits a strip of sky showed between the roof and each side wall behind the side windows, and small slits at the window sill and the back corners | Walls meet the roof, sill and back wall, with a trim strip along the roof |
| 22 | The F-16's canopy had no glass at its front end, so rain and scratches stopped short ahead of the pilot, and beside the instrument panel you could look into the empty nose | Front of the canopy glazed; the sides and bulkhead under it closed |
| 23 | In both fighters, looking back past the seat showed the runway straight through the plane | A deck behind the seat, as on the real planes |
| 24 | The Blackbird's canopy was an open cage with no roof, and its windscreen corners had gaps at the bottom | A metal canopy roof, as on the real Blackbird, and the windscreen corners closed |

The new test (`test_world.tscn -- pits`) now finds nothing in any of the five cockpits. Cockpit lighting baked again for the new shapes.

Checked and fine: every cockpit control can still be clicked (149 checks); walking through the cabins. The white lines on the Blackbird's side windows in sunlight are scratches in the glass, there on purpose.

# Outlines and physics, after 1.6.5

Started 18 December 2026, from a request to check the outside of the planes and the flight physics.

## Round 13

How: a new test looks at every plane from the inside of its skin in 6,000 directions, and Concorde again with the nose drooped, listing any line that gets out through the skin. A second test stands in every walkable spot of the three cabins and looks 1,500 ways, listing lines that leave anywhere but a window. Then every plane flew eight stunts in both modes (full rolls, a loop, inverted, a stall, a spin, a climb to a stop, a power dive, five minutes of wild stick), each followed by a pull-out, plus a two-minute glide with the engines dead.

| # | What was wrong | Fixed |
|---|---|---|
| 25 | With Concorde's nose drooped for landing, a ring-shaped gap opened at the hinge, so you could see into the empty nose from outside | The drooping nose is closed at its back end |
| 26 | In Concorde's cabin, thin slits of daylight showed at floor level at the front and back, where the window walls end | The plain wall below the windows now runs down to the floor there |
| 27 | In the 747 cabin, at a few window joins, a hair-thin line of sky could show when looking along the wall | A strip behind each join, so neighbouring window pieces always overlap |

Checked and fine: the 737, 747, F-16 and Blackbird skins have no gaps; no stunt in any plane, in either mode, breaks the numbers, spins without end or makes energy out of nothing; every plane flies level again after every stunt. Concorde needs much more height to pull out of a dive than the others, because like the real one it may pull only 2.5 g, and it needs reheat to climb out of a slow, nose-high mush: both are how the real aircraft behaves.

## Round 14

How: two pictures from a player, then the carrier photographed from nine sides and the fighter cockpit looked at all the way round, leaning back.

| # | What was wrong | Fixed |
|---|---|---|
| 28 | The carrier's bow was see-through: the hull wears the plane paint, and that paint left out everything more than 99 m ahead of the middle (a rule meant to hide the nose in front of the pilot), so the front third of the hull was never drawn | The paint leaves nothing out unless the cockpit view asks it to |
| 29 | In the fighter and the Blackbird, looking back past the seat, the deck behind it floated with a hole under it: it was narrower than the cockpit and the walls and floor stopped short of it | The deck reaches the side walls and the canopy sill, and the walls and floor run on under it to a closed back |

# Plane models from every side, after 1.8.1

Started 20 December 2026, 13:33, deadline 15:30. Asked for: every plane model from every side, looking for texture faults and parts that pass through each other.

## Round 15

How: every plane photographed from 12 sides, gear up and down (240 pictures, read as contact sheets), then close-ups of the joins most likely to clash: tails, engines and pylons, wing roots with the flaps out, and every nose and main gear. A new test then checks every gear leg of every plane: its top has to meet the skin, and folded up it may not come out through the top of the plane.

| # | What was wrong | Fixed |
|---|---|---|
| 30 | The F/A-18F's nose gear hung in the air: there was half a metre of empty space between the top of the leg and the belly. It had been copied from the F-16, where it hangs from the chin intake, which the Super Hornet does not have | The leg now starts at the belly; the new gear test (`test_world.tscn -- gear`) checks every leg of every plane |
| 31 | The A380's nose gear leg stopped 16 cm short of the belly, a thin strip of sky showing above it | Leg starts at the belly, same test |
| 32 | On the CRJ100 a full-size door was painted on the back of the body right where the engine pylon and nacelle sit, so half the door outline vanished under the engine | It is now a low baggage door below the pylon, where the real one is |
| 33 | The B-2 was painted almost pure black, so from the side it showed as a flat black shape with no edges or curves | Dark grey, like the real aircraft; from below it still looks dark against a bright sky, as any dark plane does |

Checked and fine: no gaps in any skin or cockpit (all 10 planes, 0 lines of sight get out); all six walk-in cabins are sealed except at windows (CRJ100, E190, Concorde and A380 rechecked; the cabin test now takes plane names); flaps, spoilers and ailerons stay clear of the wings and bodies; engines and pylons meet the wings; T-tails on the CRJ100 and the E190's fin are joined; no folded wheel comes out of any plane. Not a fault: in seven planes the folded wheels end just under the belly a moment before they disappear, as there are no gear bays modelled; nothing passes through anything there.

## Round 16

How: from two player reports. Every fighter cockpit and the 747 cockpit photographed all the way round from the pilot's seat (`--ring`), looking closely at the view back past the seat and at the right end of the airliner panel.

| # | What was wrong | Fixed |
|---|---|---|
| 34 | In the 747 and A380 the round speaker grille at the right end of the instrument panel went through the side wall: it stood 0.11 m further out than the one on the left, past the wall | It stands as far in from its wall as the left one does |
| 35 | In the F-16, F/A-18F and Blackbird, looking back, the deck behind the seat cut straight through the seat back, showing as a grey V-shaped band across the cushion: the deck started 0.3 m behind the head, but the seat back leans back to 0.55 m | The deck starts beside the seat at the canopy bow and behind it only past the seat back |
| 36 | In the two-seat F/A-18F the same deck ran over the whole back cockpit, so the back seat was buried under it with only its top sticking through | The back cockpit is open, with its own floor; the deck starts again behind the back seat |
| 37 | The fighters' headrest floated a hand's width in front of the seat back | It sits on the seat back |

Cockpit lighting baked again for the five changed cockpits. The cockpit hole test still finds nothing in any cockpit.

Known, not new: in the click test, the F/A-18F's Engine 2 switch is reported as hidden behind the panel, and the B-2's Stand up button does nothing. Both fail the same way with the cockpit as released in 1.8.1, so they are older than this hunt.

## Where it ended

8 problems found and fixed over 2 rounds (round 15 on the outside of the planes, round 16 on the cockpits from the player's reports), released as 1.8.2. Not done in the time: the paint schemes on every airliner from every side, and the two old click-test failures above.

# Bug hunt after version 1.15.0

Started 23 December 2026, 02:58, no deadline. Asked for: a hunt after the big cockpit update. The new parts come first: twelve new cockpits, the glass and the rain on it, the engines, and your own wing seen from the seat.

## Round 17

How: all twelve cockpits photographed at night, in a storm and parked in the rain, side by side on one sheet each (`--pits`). A new check then measures in the running game which way the drops on the glass really move: it takes pictures a few hundredths of a second apart and finds the shift between them, standing still, slow and fast, ahead and to both sides (`--rain`). The stunt test was run as well.

Nothing new found.

Checked and fine: every panel, screen and dial can be read at night and in the dark of a storm; the drops run down when standing, sideways to the back when fast, and never up, in all twelve cockpits; rolls, loops, spins, dives and engine-off glides (48 checks).

## Round 18

How: every start in the game (every plane, island and way to start, 222 of them) in Easy and again in Realistic; every key in six planes; menus by keyboard and mouse; the autopilot through storms in the 737 and the Beaver; and the tips and README read against what the new cockpits really show.

| # | What was wrong | Fixed |
|---|---|---|
| 38 | In the cockpits with round dials (Concorde, Blackbird, Beaver, Mallard) the tips say "wait for the cyan speed mark" and "keep the pink diamonds centred", but nothing in there showed them, and the compass had no pink marker to the destination. The new dials had replaced the screen that drew all three | The speed dial has a cyan mark on its rim (take-off speed on the ground, landing speed in the air), the round horizon shows the two pink diamonds on the way in, the compass a pink pointer to the destination. `test_pits` checks that every cockpit has all three, `--marks` that they stand right in flight |
| 39 | In the F-16 and F/A-18F the same tips name colours that their green screens do not have | The tips leave the colour out in those two cockpits |
| 40 | Starting "In the air" at Icefang flew straight into the mountain within 15 seconds, on every route from there and in almost every plane: the start was always on the same side of the runway, and there the mountain stands in the way | The start is on a side with free sky ahead (now 944 m of room); `test_world.tscn -- air` checks all 42 routes |
| 41 | The key test said the A380's gear key does not work: it waited 7 seconds, but that gear takes 9 (a test bug, not a game bug) | It waits as long as each plane's gear takes |

Checked and fine: all other starts, in both flying modes; all other keys; the map and the menus by mouse and by keyboard; the autopilot lands both planes through a storm.

## Round 19

How: menus and screens in three window sizes; every plane photographed with broken wings and lost engines, from outside and, new, from the pilot's seat (`--hurt`), because you can now see your own wings; every key in all twelve planes; nine minutes of play at four times the speed with memory watched; every warning the game printed; and the code the big update changed, read once more.

| # | What was wrong | Fixed |
|---|---|---|
| 42 | When the 737, 747, A380, E190 or CRJ100 lost an engine, the top of its cover stayed hanging under the wing: the paint only cut away what lay below a certain height, so as not to cut the wing | Everything that belongs to the engine is marked, and goes with it; `test_faces` checks it on all five |
| 43 | The engine screen said ALL NORMAL with a wing broken and an engine gone, or with an engine switched off | It says DAMAGED or ENGINE OFF |
| 44 | From the Mallard's seats a black disc hung in the air outside the window: the catch of the sliding window stood on the glass, 4 cm away from its frame | It sits on the frame |
| 45 | The propeller blades of the Beaver and the Mallard looked snapped in two places. Each was made of three pieces with a different twist, which nobody saw until you could look out at them | One smooth blade |
| 46 | The Beaver's exhaust pipe hung in the air under the belly, and the black walkways lay inside the floats, with only their corners poking out | The pipe comes out of the belly, the walkways lie on the floats |
| 47 | The game could crash when it was closed in the same moment as a cockpit was being made ready (the lettering of the panels still waited in the way that was fixed for the dials in 1.15.0) | It no longer waits that way |

Checked and fine: menus, map and screens fit in all three window sizes; a broken wing, a lost float and a missing tail are seen the same from inside as from outside; all keys in all planes; memory stays level (236 MB at the start, 237 MB at the end) and the autopilot landed every flight; the only warnings come from Godot itself when the game closes.

## Round 20

How: both seaplanes photographed up close from ten sides at the nose, engine, float, wing and tail; the cockpits at night over runways, hills and sea; standing up and walking through the cabins; flying with the mouse; and every warning the game can give.

| # | What was wrong | Fixed |
|---|---|---|
| 48 | Flying level at a mountain gave no PULL UP, and close to the slope even FLAPS ARE NOT DOWN: the warning only looked at how fast you sink, not at the ground coming up in front | It looks along the way the plane is going, with the turn or climb it is in, and calls PULL UP about 5 seconds before. `test_flight.tscn -- voice` flies three planes into a mountain; `test_autopilot` checks that it stays quiet on every normal route |
| 49 | The mouse test said the pointer is missing on the crash page: it looked after 2 seconds, but the page comes after 5, when the wreck has been shown (a test bug, not a game bug) | It waits for the page |

Checked and fine: both seaplanes from ten sides; all cockpits at night; standing up and walking through every cabin; the mouse, every key, a whole trip; the autopilot on six planes.

## Round 21

How: all twelve cockpits at the widest view the settings allow, on Low graphics, at sunset and in a storm at night; replays, missions and the way out of every crash; and, because single parts kept turning up that hung in the air, a new check that takes every cockpit and every plane apart and names each piece that touches nothing (`test_loose`). It found 141.

| # | What was wrong | Fixed |
|---|---|---|
| 50 | In the cockpits: the window handles of the 737, 747 and CRJ100 stood on the glass, up to 7 cm from any frame; the head-up glass of the F-16 and the F/A-18F floated above its box; the pilots' seats ended 7 cm above the floor and the belts hung in front of the backrests; and a few smaller parts | Everything is fixed to something. `test_loose` checks all twelve |
| 51 | The main wheels of the 747, the A380 and Concorde had no axles: four wheels round a beam with nothing between them | An axle for each pair |
| 52 | The Blackbird's main legs ended 9 cm below the wing | They go up into it; checked for every leg of every plane |
| 53 | The outer flap fairings of the 747 and the A380 hung 4 to 10 cm under the wing | They sit on it |
| 54 | The mission test said a crash does not fail the mission: like the mouse test it looked too early (a test bug, not a game bug) | It waits for the page |

Checked and fine: nothing shows past the edges of any cockpit at the widest view; rain, screens and lamps on Low graphics; replays from the ground, the pause menu and after a crash; missions from start to result.

## Round 22

How: a second new check, which looks for two surfaces in exactly the same place, inside and outside all twelve planes (`test_flicker`); then the frame rate on one route, 1.15.0 against this version, and every single stop of the picture on it, taken apart until the cause was known.

| # | What was wrong | Fixed |
|---|---|---|
| 55 | Small patches that flicker as you move your head, in seven cockpits: the ceiling panels of the B-2 and the CRJ100, the lamp strips in the A380, the levers of Concorde and the 737, the side of the CRJ100's pedestal, the Blackbird's gear lever | One of the two is a hair in front of the other now, and `test_flicker` checks every plane |
| 56 | The picture stopped for about a second at certain moments of a first flight: when a building first threw a shadow near you, at the first flash of lightning, at the first smoke or wreckage, on flying past the carrier, and on standing up. The graphics driver prepares each kind of thing when it is first drawn; the menu does this ahead of time, but its list was written by hand and these were not on it | The menu now goes through everything there is by itself, with shadows and lamps. Two minutes in a storm: no stop over 0.1 seconds, before that two of more than a second. `--kinds` names anything that is missing |
| 57 | The menu itself stood still for 3 seconds about 20 seconds after the start | The lamp used for preparing reached everything around it at once. It now shines on its own sample only; the longest stop is 1.2 seconds |

Checked and fine: the frame rate is the same as in 1.15.0 (40 fps between two runs of 42 and 38; 45 in a storm once everything is prepared); every start from every place (222), every control in every cockpit (349), damage, taxiing, races, the carrier and the whole world test.

## Round 23

How: every emergency, race and shared flight photographed (25 pictures); the escort, formation and refuelling flights from outside and from the seat; the ice island from eight places, by day, at night and in snow; parked planes next to real ones; the spray of both seaplanes at two speeds; every cabin looked through for holes; and a long run that plays by itself, with memory watched.

| # | What was wrong | Fixed |
|---|---|---|
| 58 | The engine screen said ALL NORMAL while an engine was burning, while the flaps were stuck, and after birds had halved the power of a single engine. With the electricity gone and both engines running it said NO ENGINE POWER | It says ENGINE 2 ON FIRE (in red, with FIRE at that engine), FLAPS JAMMED, LOW ENGINE POWER and NO ELECTRICITY. The mode test reads the screen in every emergency |

Checked and fine: five races, seven emergencies and five shared flights from start to picture; the ice island; parked planes look like the real ones; the spray; the 737 and 747 cabins (1.1 million lines of sight each way, none gets out); three flights in a row that landed by themselves, with memory flat at 237 MB.

## Round 24

How: 48 pictures of planes, airports, the city, the carrier and the ice from set places, by day and at night; ten night scenes with and without the landing light; three mid-air collisions; all 25 plane and livery pairs from seven sides (175 pictures); starting on the water at every island; the marks on every round dial against the numbers; the sky from morning to night, and in and above clouds; and the other four cabins looked through for holes.

Nothing new found.

## Where it ended

21 problems over eight rounds (38 to 58), three of them in the tests and not in the game. All fixes are in 1.15.1. Three new checks stay behind and run before every release or by hand: `test_loose` (nothing hangs in the air), `test_flicker` (nothing lies in the same place as something else) and `--kinds` (nothing is drawn in flight that the menu has not prepared).

Still known, and why it stays: for about half a minute after the start the menu stops now and then for up to 1.2 seconds while it prepares the graphics, because the driver of this Mac cannot split up a single program; whoever presses Fly at once meets some of these stops in the air instead.
