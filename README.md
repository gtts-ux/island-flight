<img src="icon.svg" width="140" alt="Island Flight icon">

# Island Flight

A flight simulator for Mac, made with Godot 4.7.2. Two planes, two islands, two airports.

![The 737 cockpit](docs/cockpit.jpg)
![The fighter from outside](docs/fighter.jpg)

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
| Afterburner (fighter) | Tab | Press left stick |
| Landing gear | G | X |
| Flaps down / up | F / V | D-pad down / up |
| Airbrake | B | B |
| Wheel brakes (737 also reverses its engines) | Space | A |
| Trim (Realistic 737) | . / , | D-pad left / right |
| Autopilot on / off | Z | Press right stick |
| Autoland on / off | X | |
| Camera: outside, cockpit, orbit, ground | C, wheel to zoom | Y, right stick |
| Look around in the cockpit | Hold right mouse or Option | Right stick |
| Easy / Realistic | M | |
| Hide instruments | H | |
| Restart / pause | R / Esc | Back / Start |

## First flight
1. Hold Shift for full throttle and steer with Q and E.
2. When the speed reaches the orange mark, hold S.
3. Press G to raise the gear, then V for the flaps.
4. Follow the blue marker on the compass to the other island.
5. To land: slow down, gear down (G), flaps down (F), and keep the pink cross centred.

## Cockpit
Point at a control to see its name and state. Click switches and buttons, drag or scroll levers and knobs. Middle click looks straight ahead.
The 737 has its lights above you and the throttles, flaps and engine switches to your lower right. In the fighter they are on the left and right consoles.
An engine that is off needs the battery to start again.

## Autopilot
Switch it on in the air with Z or the AP button. ROUTE flies to the airport you did not take off from, lines up and starts the descent. At 300 ft you take over and land.
LAND (or X) lets it land and stop by itself. HOLD keeps the heading, height and speed on the three knobs. Moving the stick or throttle gives you control at once.

## Mouse flying
Settings > Game > Fly with mouse. The dot is the stick: further from the centre turns harder. Middle click centres it.
Hold right mouse or Option to free the pointer, click cockpit controls and push at the screen edge to look around.

## Files
- `sim/` flight physics, Easy mode, autopilot
- `planes/` plane numbers (`specs.gd`), shapes, paint and cockpits
- `world/` terrain, sea, sky, airports, trees
- `ui/`, `audio/`, `main.gd` menus, instruments, sound, game flow
- `tools/bake.cpp` makes the islands and sounds in `baked/`

## Tests
```
godot --headless --path . res://tests/test_flight.tscn
godot --headless --path . res://tests/test_autopilot.tscn
godot --path . -- --keys /tmp
godot --path . -- --clicks      # uses every cockpit control
godot --path . -- --mouse
godot --path . -- --trip
godot --path . -- --bench 1 Medium
```

Ground textures come from ambientCG (CC0).
