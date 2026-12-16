<img src="icon.svg" width="140" alt="Island Flight icon">

# Island Flight

A flight simulator for Mac, made with Godot 4.7.2. Four planes, four islands with airports, an aircraft carrier, rain and storms, day and night, and ten missions.

![The 737 cockpit](docs/cockpit.jpg)
![The aircraft carrier](docs/carrier.jpg)
![The 747 at Coral Atoll](docs/747.jpg)
![The Blackbird](docs/blackbird.jpg)
![Walking through the 747](docs/cabin.jpg)
![The front lights at night](docs/night.jpg)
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
| Afterburner (fighter, Blackbird) | Tab | Press left stick |
| Landing gear | G | X |
| Flaps down / up | F / V | D-pad down / up |
| Airbrake | B | B |
| Wheel brakes (airliners also reverse their engines) | Space | A |
| Catapult launch, on the ship | Space | A |
| Carrier hook (fighter), drag parachute (Blackbird) | J | |
| Next destination | N | |
| Trim (Realistic airliners) | . / , | D-pad left / right |
| Autopilot on / off | Z | Press right stick |
| Autoland on / off | X | |
| Stand up / sit down (737 and 747) | T | |
| Camera: outside, cockpit, orbit, ground | C, wheel to zoom | Y, right stick |
| Look around in the cockpit | Hold right mouse or Option | Right stick |
| Easy / Realistic | M | |
| Hide instruments | H | |
| Weather: clear, rain, storm | P | |
| Watch the replay, after landing or a crash | L | |
| Restart / pause | R / Esc | Back / Start |

## First flight
1. Hold Shift for full throttle and steer with Q and E.
2. When the speed reaches the orange mark, hold S.
3. Press G to raise the gear, then V for the flaps.
4. Follow the blue marker on the compass to your destination.
5. To land: slow down, gear down (G), flaps down (F), and keep the pink cross centred.

## Cockpit
Point at a control to see its name and state. Click switches and buttons, drag or scroll levers and knobs. Middle click looks straight ahead.
The airliners have their lights above you and the throttles, flaps and engine switches to your lower right. In the fighter and the Blackbird they are on the left and right consoles.
An engine that is off needs the battery to start again.

## Walking around
In the 737 and the 747 press T, or click STAND UP on the left of the panel. Walk with W A S D and the mouse, hold Shift to go faster. Doors and curtains open when you come close, the outer doors stay shut.
In the air the autopilot takes over and lands by itself if you are still walking. Back in the cockpit press T to sit down; further away press it twice. If the engines or the battery fail you are put back in your seat.
The 747 has an upper cabin, stairs and a long main deck. The cabin only exists while you walk, so it costs no speed when you fly.

## Missions
Ten jobs, from a first landing to a storm at night. Finishing one opens the next. You get a star for finishing, one for a soft and centred landing, and one for being quick.
The speed record gives its stars for time only. The autopilot may fly, but the landing star needs your own landing.

## Weather
Pick Clear, Rain or Storm in the menu, or press P in flight. It changes over about 20 seconds.
A storm has lightning, thunder and strong bumps. The bumps alone never break the plane, and the autopilot can land in them. Above the clouds it is dry and calmer.

## Other planes
Up to three airliners fly between the islands and show on your map screen. They go around if you block the runway. Hitting one is a crash. Settings > Game turns them off.

## Replay
The last 60 seconds are always recorded. Open the replay from the pause, crash or mission screen, or press L after landing. Drag the bar to move in time. Closing it takes you back to the same moment.

## Day and night
A full day lasts 24 minutes: 12.5 of day and 11.5 of night. Time in the menu is where the clock starts. Settings > Game > Time passes stops it.
Night is really dark. The LAND switch turns on the front lights, which reach about 1.5 km. PANEL lights up the cockpit.

## Planes
| Plane | |
|---|---|
| Boeing 737 | The easy one to start with |
| F-16 style fighter | The only one that can use the ship |
| Boeing 747 | Four engines, slow and heavy. Start the descent early |
| Blackbird | Passes Mach 3 above 70,000 ft. Turns are very wide, and it lands fast: press J for the parachute |

## Places
Verdant Bay and Stonehaven are 22 km apart. Coral Atoll and Frostpeak are 50 to 70 km from them, with the ship in between.
Pick From and To in the menu. In the air, N or the DEST button picks the next destination.

## Aircraft carrier
1. **Launch:** hold Shift for full throttle, press Space (or the LAUNCH button), then hold S.
2. **Land:** pick the ship as To. J lowers the hook. The autopilot lines you up and hands over at 300 ft.
3. Keep the pink cross centred and fly it onto the deck without raising the nose. One of four wires stops you.
4. Missed them? Full throttle, climb away and try again.

## Voice
The voice calls your height above the ground or sea in feet (1000, 500, 400, 300, 200, 100, 50, 40, 30, 20, 10) and warns you: pull up, sink rate, too low gear, too low flaps, bank angle.
A stall is a horn, overspeed is a clacker, and take-off speed, your landing, autopilot off and hook down are chimes.
The WARNING button silences the current warning. Settings > Game turns the voice off or changes its volume. The horn, clacker and chimes stay on.

## Sonic boom
The fighter and the Blackbird bang when they pass Mach 1, with a cloud around the plane. Inside it is a thump. In the ground view the bang arrives late.
It can happen again after slowing down below Mach 0.95.

## Autopilot
Switch it on in the air with Z or the AP button. ROUTE flies to your destination, lines up and starts the descent. At 300 ft you take over and land.
LAND (or X) lets it land and stop by itself. HOLD keeps the heading, height and speed on the three knobs. Moving the stick or throttle gives you control at once.

## Mouse flying
Settings > Game > Fly with mouse. The dot is the stick: further from the centre turns harder. Middle click centres it.
Hold right mouse or Option to free the pointer, click cockpit controls and push at the screen edge to look around.

## Files
- `sim/` flight physics, Easy mode, autopilot, turbulence, other planes, missions, replay
- `planes/` plane numbers (`specs.gd`), shapes, paint and cockpits
- `world/` terrain, sea, sky, weather, clock, airports, trees
- `ui/`, `audio/`, `main.gd` menus, instruments, sound, game flow
- `tools/bake.cpp` makes the islands and sounds in `baked/`
- `tools/bake_pits.tscn` works out how much light reaches every place in the cockpits, `tools/pack_cockpit.gd` packs their textures
- `tools/bake_weather.py` makes the rain and thunder sounds
- `tools/fg_voice.py` converts the voice recordings in `audio/flightgear/`

## Tests
```
godot --headless --path . res://tests/test_flight.tscn
godot --headless --path . res://tests/test_autopilot.tscn
godot --headless --path . res://tests/test_world.tscn      # clock, other planes, missions
godot --path . -- --replay /tmp
godot --path . -- --jobs /tmp      # a mission from start to end
godot --path . -- --keys /tmp
godot --path . -- --clicks      # uses every cockpit control
godot --path . -- --mouse
godot --path . -- --trip
godot --path . -- --bench 1 Medium
```

Ground and cockpit textures come from ambientCG (CC0).
The voice comes from [FlightGear](https://www.flightgear.org), copyright its contributors, under the GNU GPL version 2 or later. See `audio/flightgear/` for the source and licence text.
