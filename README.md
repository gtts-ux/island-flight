<img src="icon.png" width="140" alt="Island Flight icon">

# Island Flight

A flight simulator for Mac, made with Godot 4.7.2. Sixteen planes, from the Red Baron's triplane and the Spitfire to the Tomcat, Concorde, the A380 and two seaplanes, six islands with airports, one of them all ice, towns and a big city in which every building can break, airports where buses, fuel trucks and people are at work, an aircraft carrier, rain and storms, day and night, thirteen missions, and rescue flights to fires and to a president lost at sea.

![Flying Concorde with the instruments](docs/instruments.jpg)
![Meridian City](docs/city.jpg)
![A tower after a crash: ruins stay for seven minutes](docs/ruins.jpg)
![Dropping water on a forest fire](docs/fire.jpg)
![Picking up the president at sea](docs/president.jpg)
![At the gate, ready for the tug](docs/gate.jpg)
![Fire trucks at a wreck](docs/firetrucks.jpg)
![The village of Frostpeak](docs/village.jpg)
![The three runways of Meridian City](docs/runways.jpg)
![Concorde](docs/concorde.jpg)
![Concorde with its afterburners on](docs/concorde_air.jpg)
![The Concorde cabin, with speed and height over the aisle](docs/concorde_cabin.jpg)
![The main menu](docs/menu.jpg)
![The 737 cockpit](docs/cockpit.jpg)
![All sixteen cockpits, each laid out like the real one](docs/cockpits.jpg)
![Looking over your shoulder in the Beaver](docs/wing.jpg)
![The aircraft carrier](docs/carrier.jpg)
![The 747 at Coral Atoll](docs/747.jpg)
![The Blackbird](docs/blackbird.jpg)
![The Red Baron's triplane](docs/triplane.jpg)
![The Spitfire](docs/spitfire.jpg)
![The Mustang](docs/mustang.jpg)
![The Tomcat with its wings folded back](docs/tomcat.jpg)
![Walking through the 747](docs/cabin.jpg)
![Coming in at night](docs/night.jpg)
![Missions](docs/missions.jpg)
![Replay](docs/replay.jpg)

## Play
Download `Island-Flight-mac.zip` from [Releases](https://github.com/gtts-ux/island-flight/releases), unzip it and open the app.
The app is not signed with a paid Apple account, so macOS blocks the first start: open System Settings > Privacy & Security, scroll down and click Open Anyway.

If you built it yourself, it is in `build/Island Flight.app`. To change the game, open this folder in Godot.

## Controls
Every first key can be changed in Settings > Controls. Gamepads work too.

| Action | Keys | Gamepad |
|---|---|---|
| Nose up / down | S / W, or Down / Up | Left stick |
| Roll | A / D, or Left / Right | Left stick |
| Rudder, steer on the ground | Q / E | LB / RB |
| Throttle up / down | Shift / Ctrl, or = / - | RT / LT |
| Afterburner (jet fighters, Blackbird, Concorde) | Tab | Press left stick |
| Landing gear | G | X |
| Flaps down / up | F / V | D-pad down / up |
| Airbrake | B | B |
| Wheel brakes (airliners also reverse their engines) | Space | A |
| Catapult launch, on the ship | Space | A |
| Carrier hook (jet fighters), drag parachute (Blackbird) | J | |
| Next destination | N | |
| Trim (Realistic airliners) | . / , | D-pad left / right |
| Autopilot on / off | Z | Press right stick |
| Autoland on / off | X | |
| Stand up / sit down (airliners, Concorde) | T | |
| Camera: outside, cockpit, orbit, ground | C, wheel to zoom | Y, right stick |
| Look around in the cockpit | Hold right mouse or Option | Right stick |
| Easy / Realistic | M | |
| Hide the flight display | H | |
| Weather: clear, rain, storm | P | |
| Map range | O | |
| Watch the replay, after landing or a crash | L | |
| Special action in a mode, such as shutting down a burning engine | U | |
| Restart / pause | R / Esc | Back / Start |

## First flight
1. Hold Shift for full throttle and steer with Q and E.
2. When the speed reaches the one the tip names, hold S.
3. Press G to raise the gear, then V for the flaps.
4. The small arrow at the bottom right points to your destination, with the minutes left.
5. To land: slow down, gear down (G), flaps down (F), and keep the dot in the middle of the cross.

## Flight display
Outside the cockpit you see only what matters: speed, height with climb or descent, heading, and the time to your destination with an arrow that points to it. Small words above them appear when they mean something: power, wheels, flaps, brakes, the hook or a broken engine.
On the approach a cross appears with a dot in it. The dot is the right path: keep it in the middle.
What you can do right now stands in thin letters at the top with its key, for example "Request landing clearance K": click it or press the key. H hides everything.

**Instruments.** Settings > Game > Flight display brings back the three screens the cockpits have:
- **Flight display**, left: the horizon in the middle, speed on the left tape, height on the right one, climb or descent beside it, the compass below. The top line shows the throttle, who flies (MANUAL or the autopilot) and Easy or Realistic. The cyan mark on the speed tape is the take-off or landing speed; red means too slow or too fast. Near the ground the height above it shows in the middle.
- **Engines**, middle: one dial per engine, with a cyan mark where the throttle is. Below are the gear lamps, flaps or nose, airbrake, brakes and lights.
- **Map**, right: north is up, the pink line is your way. The bottom line shows the destination, its runway, how far and how long.
On the approach two pink diamonds appear on the flight display, or on the round horizon in cockpits with dials: keep both in the middle. The fighters' own screens are green, and so are the marks on them.

## Cockpit
Point at a control to see its name and state. Click switches and buttons, drag or scroll levers and knobs. Middle click looks straight ahead.
Every plane has its own cockpit, laid out like the real one: six screens and trim wheels in the 737, eight screens and side sticks in the A380, walls of dials in Concorde, one wheel on an arm in the Beaver, throttles in the ceiling of the Mallard. So a switch is somewhere else in each of them.
Look over your shoulder to see your own plane. In the Beaver, the Mallard and the fighters you can look all the way round. In the 737, E190, CRJ100 and B-2 you lean to the side window and see the wing.
Rain runs down the glass while you are slow, and is blown sideways and back when you are fast.
An engine that is off needs the battery to start again.

## Walking around
In the airliners (737, 747, A380, CRJ100, E190) and Concorde press T, or click STAND UP on the middle console. Walk with W A S D and the mouse, hold Shift to go faster. Doors and curtains open when you come close, the outer doors stay shut.
In the air the autopilot takes over and lands by itself if you are still walking. Back in the cockpit press T to sit down; further away press it twice. If the engines or the battery fail you are put back in your seat.
The 747 has an upper cabin, stairs and a long main deck. Concorde has two narrow cabins with small windows, and a sign over the aisle shows its speed and height. The cabin only exists while you walk, so it costs no speed when you fly.

## Missions
Thirteen jobs, from a first landing to a storm at night. Finishing one opens the next. You get a star for finishing, one for a soft and centred landing, and one for being quick.
The speed record gives its stars for time only. The autopilot may fly, but the landing star needs your own landing.

## Modes
Main menu > Modes. Each entry gives up to three stars, and best times are kept.

**Emergency.** Pick plane, route and weather in the menu as usual. Some time after take-off something goes wrong: birds in an engine, an engine fire, stuck flaps, wheels that will not come down, a power failure or a sick passenger. "Surprise" picks one, never the same twice in a row; the others are for practice. You get a star for everybody safe, one for doing the right thing and one for a soft touchdown.
When there is something to do, it stands in the top left corner: click it or press U.

**Ring races.** Five courses: along the coast, between the towers of Meridian, through the hills of Stonehaven, round the carrier and along the cliffs of Icefang. The clock runs from the first ring to the last, and a missed ring costs 5 seconds. "Clock" races the ghost of your own best run, "Rivals" three other planes.

**Fly together.**
- *The president on board:* the 747 from Meridian to Verdant Bay with a fighter at each wing and a second 747 behind. Half way an unknown plane turns up. Fly gently: the president's comfort counts.
- *Guard the president:* the same flight from a fighter. Stay within 600 m, and fly beside the unknown plane for 10 seconds to find out who it is.
- *Formation:* hold your marked place beside the leader through turns and climbs.
- *Refuelling:* stay in the box under the tanker's tail for 60 seconds.
- *The lost plane:* find an airliner that lost its instruments in the rain, and lead it home.

**Rescue.** For the two seaplanes: choose the Mallard or the Beaver on the button.
- *Forest fire:* the forest of Stonehaven burns. Skim the sea to fill the tank, fly to the smoke and drop the water with U or with the words in the top left corner. A full tank makes the plane heavier. The fire spreads with the wind, and stops at wet and burnt ground.
- *Save the town:* the same with more wind, and the fire runs towards the houses.
- *The president at sea:* the president's 747 lies half sunk in the ocean, and you only know roughly where. Look for the orange smoke, land near the raft and stop. The raft comes to you; then fly the president to Meridian City.

## Weather
With Random in the menu every island draws its own weather for each flight: 50% clear, 25% windy, 15% rain, 5% storm and 5% tornado. Clear, Windy, Rain and Storm set the weather of your own flight, and P changes it in the air, over about 20 seconds.
A storm has lightning, thunder and strong bumps. The bumps alone never break the plane, and the autopilot can land in them. Above the clouds it is dry and calmer.

## Other planes
Up to three airliners fly between the islands and show on your map screen. They go around if you block the runway. Settings > Game turns them off.
They are solid. Clip one with a wing and both planes lose that part; hit it head-on and both are lost. The other plane falls, burns or floats like yours would, and after a while a new one takes its place.

## Menus
Esc stops the game: the picture blurs in a fifth of a second and the menu slides in. Esc again goes on flying. Everything works with the mouse or with the arrow keys and Enter: up and down choose a line, left and right change its value.
While the game is paused it stops drawing the world, which keeps the Mac cool.

## Seaplanes
The DHC-2 Beaver (one propeller, on floats) and the Grumman Mallard (two propellers, a flying boat) use runways and the sea. Choose "On water" as the start.
Wheels down for the runway, wheels up for the water. In Easy, wheels down on the water only slow you down; in Realistic the plane flips over. Take-off needs about 500 to 800 m of water: full throttle, keep it straight, lift off at the speed the tip names.
On the water, steer with Q and E. To get ashore, lower the wheels while floating and drive slowly up a beach.

## Life at the airport
Fuel trucks, buses, baggage trains and people are at work at the airport you are at. They stop for your plane, and they are not solid.
Airliners can start "At the gate": people board, then press U or click "Ready for pushback" and the tug pushes you back. When it lets go, taxi to the runway yourself. Throttle does nothing while the tug holds the plane.
Crash on or near an airport and fire trucks with blue lights drive to the wreck.

## Ruins and wrecks
Every building can break, except the carrier. A house is flattened; flats and offices lose the part above the hit. A small plane burns a hole into a tower, a big fast one takes its top off. Other planes that fall on a building break it too.
Ruins and your own wrecks stay for 7 minutes of playing time, also after Try again, with another plane and in the menu. Pause stops that clock. Old wrecks are not solid.

## Replay
The last 60 seconds are always recorded. Open the replay from the pause, crash or mission screen, or press L after landing. Drag the bar to move in time. Closing it takes you back to the same moment.

## Day and night
A full day lasts 24 minutes: 12.5 of day and 11.5 of night. Time in the menu is where the clock starts. Settings > Game > Time passes stops it.
Night is really dark. The LAND switch turns on the front lights, which reach about 1.5 km. PANEL lights up the cockpit.

## Planes
| Plane | |
|---|---|
| Boeing 737 | The easy one to start with |
| F-16 style fighter | Light and sharp, with a hook for the ship |
| F/A-18F Super Hornet | Two seats (look over your shoulder), two engines with afterburner, and a hook for the ship |
| F-14 Tomcat | The big carrier fighter. Its wings fold back by themselves from about Mach 0.5 and come forward again when you slow down. Two seats, two engines with afterburner, a hook |
| Fokker Dr.I triplane | The Red Baron's plane of 1917. Open cockpit, three wings, wheels that stay down, no flaps. It lifts off at about 40 kt and turns on the spot |
| Supermarine Spitfire | The British fighter of the Second World War, light and quick, with a V12 you can hear |
| P-51 Mustang | The American escort fighter: bare metal, a clear bubble over your head, and faster than the Spitfire |
| Boeing 747 | Four engines, slow and heavy. Start the descent early |
| Airbus A380 | The biggest: two full decks to walk, 500 tonnes. Turn and descend very early |
| Bombardier CRJ100 | Small regional jet with its engines on the tail. Light and lively |
| Embraer E190 | Regional jet with engines under the wings. Easy to fly and gentle to land |
| Northrop B-2 Spirit | Black flying wing with no tail and four buried engines. Two crew side by side, no cabin |
| Blackbird | Passes Mach 3 above 70,000 ft. Turns are very wide, and it lands fast: press J for the parachute |
| Concorde | Four engines with afterburner. Use them (Tab, or the REHEAT lever) to pass Mach 1, then climb to about 55,000 ft for Mach 2. It has no flaps: it lands at about 170 kt with the nose high, and the nose droops when the gear is down so you can see the runway |

**The three old fighters** stand on a tail wheel, so on the ground the long nose hides the runway: look past its side, or from outside with C. They have no reversers and gentle brakes. Keep them straight with Q and E until the tail comes up.

**Paint.** For the airliners the menu has a Paint row: plain, American, Ryanair, Emirates or LOT. The marks are simple imitations drawn by the game, not the airlines' own artwork, and the lettering uses fonts that come with the Mac.

## Places
Meridian City is the big island in the middle, twice as wide as the others. The city stands in the middle, its airport by the south beach has three runways side by side (09L, 09C and 09R), a long terminal with four piers, and main roads into town.
The city has a centre of towers with squares and shops, an old town with a church, flats round courtyards, houses with gardens, factories by the main road, a stadium, a hospital and a station, and thins out into farms.
Around it lie Verdant Bay and Stonehaven in the north, and Coral Atoll and Frostpeak in the south. The carrier is about 7 km off Meridian's south beach.
Every island with green on it has a place where people live, with a road to its airport: a small town with a square and a harbour on Verdant Bay, a fishing town on Stonehaven, beach houses on Coral Atoll and a mountain village on Frostpeak.
Land on any of the three runways: the landing guide follows the one you line up with. Take-offs and the autopilot use 09L, next to the terminal.
Pick From and To in the menu, or click a place on its map. In the air, N or the DEST button picks the next destination.

## Icefang, the ice island
A glacier in the north-west with one short runway: 1,600 m of bare ice on a shelf above the sea, half as long as the others.
- The wheels have a third of their usual grip, and the wind always blows across the runway.
- A mountain stands right behind the far end. You land from the sea and take off towards it; there is no second way in.
- The approach is steeper than elsewhere, and there is no autoland: at 300 ft the landing is yours.
- Touch down right behind the red bar, use the reversers (Space), and steer with small movements.
The 737, the regional jets, the seaplanes and the three old fighters can stop there. The jet fighters lower the hook (J) and catch the cable 570 m from the start. The menu warns you about the planes that would slide off the end.
Where it is cold, on Icefang and Frostpeak, rain falls as snow.

## Aircraft carrier
1. **Launch:** hold Shift for full throttle, press Space (or the LAUNCH button), then hold S.
2. **Land:** pick the ship as To. J lowers the hook. The autopilot lines you up and hands over at 300 ft.
3. Keep the dot in the middle of the cross (in the cockpit: the pink diamonds centred) and fly it onto the deck without raising the nose. One of four wires stops you.
4. Missed them? Full throttle, climb away and try again.

## Voice
The voice calls your height above the ground or sea in feet (1000, 500, 400, 300, 200, 100, 50, 40, 30, 20, 10) and warns you: pull up, sink rate, too low gear, too low flaps, bank angle.
A stall is a horn, overspeed is a clacker, and take-off speed, your landing, autopilot off and hook down are chimes.
The WARNING button silences the current warning. Settings > Game turns the voice off or changes its volume. The horn, clacker and chimes stay on.

## Engine sounds
Every kind of plane has its own voice: a deep rumble and a buzz at take-off power for the 747 and A380, a howl for the fighters, a hard roar with crackling reheat for Concorde and the Blackbird, a soft whine for the smaller airliners, and propellers for the seaplanes.
Press C for the ground view to hear a fly-by: the sound arrives late, rises as the plane comes, drops once it has passed, and moves from one side to the other. The replay has sound too, so you can fly past first and listen after.

## Speed and picture quality
Settings > Graphics. On High and Ultra the game keeps itself above 35 fps: when a scene is too much for the Mac it draws the picture a little smaller, and then trees and ground detail a little less far. "Lower it when fps drops" turns that off.
"Smooth edges: Fast" is the game's own filter. 2x and 4x look a little better but cost a lot on small graphics chips, so with the automatic help on, Macs with Intel graphics use Fast instead.
For the first 20 seconds or so after starting the game the menu can stutter: the graphics driver gets everything ready then, so it does not stop the picture in the air.

## Sonic boom
The fighter and the Blackbird bang when they pass Mach 1, with a cloud around the plane. Inside it is a thump. In the ground view the bang arrives late.
It can happen again after slowing down below Mach 0.95.

## Damage
A wing tip that skims the sea throws up spray and drags the plane round. Dip it deeper, or hit the ground or a building, and the wing breaks where it meets the surface. The piece falls away.
A broken wing gives less lift and pulls toward its side. With the outer third gone you can still fly: hold nearly full opposite aileron and some rudder, and keep above about 1.3 times landing speed. With half a wing gone it is barely controllable. Engine pods, the tail and the fin can be torn off too. In Easy the assist helps hold the wings level.
Only the nose and cockpit hitting something ends the flight in a crash. A gentle landing with the gear up slides to a stop ("Belly landing"). A gentle landing on the sea floats ("Ditched in the sea"). Both end without a fire, and you can watch the replay.

## Autopilot
Switch it on in the air with Z or the AP button. ROUTE flies to your destination, lines up and starts the descent. At 300 ft you take over and land.
LAND (or X) lets it land and stop by itself. HOLD keeps the heading, height and speed on the three knobs. Moving the stick or throttle gives you control at once.

## Mouse flying
Settings > Game > Fly with mouse. The dot is the stick: further from the centre turns harder. Middle click centres it.
Hold right mouse or Option to free the pointer, click cockpit controls and push at the screen edge to look around.

## Files
- `sim/` flight physics, Easy mode, autopilot, turbulence, other planes, missions, replay
- `planes/` plane numbers (`specs.gd`), shapes, paint and cockpits
- `planes/pits/` one file for each cockpit, `docs/cockpits.md` says how they are built
- `world/` terrain, sea, sky, weather, clock, airports, trees
- `ui/`, `audio/`, `main.gd` menus, instruments, sound, game flow
- `world/city.gd` builds Meridian City, its street lamps and the cars on its roads
- `world/buildings.gd` numbers every building, `world/ruins.gd` breaks them, `world/wrecks.gd` keeps old crashes, `world/fires.gd` makes all fire and smoke
- `sim/ground.gd` and `world/ground_view.gd` are the life at the airports
- `sim/activity.gd` is the base of every mode, `sim/modes.gd` lists them
- `tools/bake.cpp` makes the islands and sounds in `baked/`. `bake baked e` makes only the big island, `bake baked voices` only the engine sounds
- `tools/bake_pits.tscn` works out how much light reaches every place in the cockpits, `tools/pack_cockpit.gd` packs their textures
- `tools/bake_weather.py` makes the rain and thunder sounds
- `tools/fg_voice.py` converts the voice recordings in `audio/flightgear/`

## Tests
```
godot --headless --path . res://tests/test_flight.tscn
godot --headless --path . res://tests/test_autopilot.tscn
godot --headless --path . res://tests/test_world.tscn      # clock, other planes, missions, holes in the planes' skins
godot --headless --path . res://tests/test_pits.tscn -- b737      # cockpits: every control once and in reach, no holes, free view, wings in sight, no two alike
godot --headless --path . res://tests/test_glass.tscn      # rain never runs up a window
godot --headless --path . res://tests/test_faces.tscn      # no engine looks hollow from any side
godot --headless --path . res://tests/test_loose.tscn      # no part of a plane or a cockpit hangs in the air
godot --headless --path . res://tests/test_flicker.tscn    # no two surfaces lie in the same place
godot --path . -- --replay /tmp
godot --path . -- --jobs /tmp      # a mission from start to end
godot --path . -- --keys /tmp
godot --path . -- --clicks      # uses every cockpit control
godot --path . -- --mouse
godot --path . -- --trip
godot --path . -- --bench 1 Medium      # CHASE=1 flies it in 3rd person, HUB=1 over the city
godot --path . -- --fps High,Ultra     # frame rate in ten fixed scenes: no half second may fall under 35. Also: --fps Ultra city,storm 6 fixed
godot --path . -- --parts Ultra city   # what each part of that scene costs
godot --path . -- --views /tmp     # a picture of every scene, to compare before and after a change
godot --path . -- --belly /tmp       # Emergency: a belly landing to its result page, and a replay from there
godot --path . -- --escort /tmp      # the president's escort, the tanker and the formation from outside
godot --path . -- --pauses         # every step from the menu into flights, and how long the picture stops
godot --path . -- --gui /tmp       # every menu page and the instruments in three window sizes
godot --path . -- --cost city      # what each part of the picture costs
godot --path . -- --sweep            # every plane started everywhere in every way
godot --path . -- --around /tmp      # every plane from twelve sides, gear up and down
godot --path . -- --ring /tmp        # every cockpit all the way round, one picture per plane
godot --path . -- --readme /tmp      # the cockpit pictures of this page
godot --path . -- --back /tmp beaver # what you see of your own plane over the shoulder
godot --path . res://tools/pit_view.tscn -- beaver /tmp/a.jpg rain front      # one cockpit in ten seconds, see docs/cockpits.md
godot --path . -- --cabinholes       # looks out from every spot in the cabins: sky may only show through windows
godot --path . -- --closeup /tmp b747 x y z 3   # ten pictures around one spot on a plane
godot --path . -- --soak 10          # plays by itself for 10 minutes and watches for leaks
godot --path . -- --focus            # the menu with the keyboard only
godot --path . -- --mapclick         # clicking places on the route map
godot --headless --path . res://tests/test_flight.tscn -- lanes      # also: taxi, engines, ship, ice, voice, conc, stunts
godot --headless --path . res://tests/test_flight.tscn -- damage     # wing tips in the sea, broken wings, belly landings, ditching, torn-off engines
godot --path . -- --damage /tmp      # every plane with a broken wing and a lost engine, pieces falling
godot --headless --path . res://tests/test_flight.tscn -- water      # seaplanes: floating, take-off, landing, beaches
godot --headless --path . res://tests/test_modes.tscn -- race      # also: emergency, convoy, rescue: every mode flown to its end
godot --headless --path . res://tests/test_ruins.tscn      # every kind of building breaks, and wrecks stay 7 minutes
godot --headless --path . res://tests/test_ground.tscn     # vehicles, gates, the tug and the fire trucks
godot --path . -- --stay           # wrecks, ruins, gates and rescue missions in the real game
godot --path . -- --cam /tmp name:e:0,300,900:0,40,0:Midday   # pictures from anywhere, see tests/cam.gd
godot --path . -- --modes /tmp       # every mode started in the real game, with pictures
godot --path . -- --iceisland /tmp   # the ice island from eight places
godot --path . -- --water /tmp beaver      # a seaplane in the real game, with pictures
godot --path . -- --hit /tmp         # three collisions with other planes, with pictures
godot --headless --path . -- --ghost  # the plane is visible again after every way out of a replay
godot --headless --path . res://tests/test_autopilot.tscn -- beaver part=1/4      # one quarter of a test, to run the parts side by side
godot --headless --path . res://tests/test_autopilot.tscn -- conc near storm      # storm landings at Meridian
```

What the bug hunt after 1.6 found and fixed is in `docs/bug-hunt.md`.

Ground and cockpit textures come from ambientCG (CC0).
The voice comes from [FlightGear](https://www.flightgear.org), copyright its contributors, under the GNU GPL version 2 or later. See `audio/flightgear/` for the source and licence text.
