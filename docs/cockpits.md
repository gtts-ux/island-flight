# Cockpits

Every plane has its own cockpit in `planes/pits/<plane>.gd`. This page says how one is built, what it must keep to, and what each of the sixteen looks like.

## How one is built

A cockpit is a script that `extends Cockpit` and fills in two functions. `planes/pits/beaver.gd` is the pattern to follow.

- `_init()` says what the room is: `eyes` (each pilot's head, yours first, always `Vector3.ZERO`), `leans` (how far the head moves when you turn round to the left and to the right), `lo` and `hi` (a box round the whole room), `wear` (0.5 new, 1.1 old), `pages` (extra screen pages: `"sys"`, `"cdu"`), `screen_look`.
- `layout()` puts the parts together.

Everything is in metres round the pilot's eye: x to the right, y up, z to the back. The pilot sits on the left, so the middle of the plane is at x = CX and the copilot at 2 CX. A panel is a transform made with `panel(place, tilt, yaw)`: x right, y up along the panel, z out towards you. Tilt 0 stands upright, -80 lies almost flat like a table, +90 faces down from the ceiling.

The parts are in `planes/pit_parts.gd`:

| Part | What it is |
|---|---|
| `window(corners, {w, d, r, col, seal, bulge})` | A pane with round corners, a slim frame and a rubber seal. Neighbours share the same corner points, so nothing gapes and the two frames make a thin post. `w` can be one width per edge. A curved edge is simply many points. |
| `post`, `shade` | A round bar, or only its shadow. Together at most 10. |
| `sheet(rows, colour, seen_from)` | A bent surface through rows of points: ceilings, side walls, coaming. Use this instead of flat boxes. |
| `cutout(panel, points, colour)`, `rounded(x, y, w, h, r)` | A flat panel of any outline. |
| `tube(shape, points, radius, colour)` | A smooth bent tube: yokes, handles, hoses. |
| `module`, `plate`, `screw`, `breakers`, `vent`, `pipe`, `word` | Panel details. |
| `screen(panel, x, y, w, h, _src("pfd"))` | A screen: `pfd`, `map` (both square), `eng` (304 by 400), `sys`, `cdu` (square). |
| `gauge(panel, x, y, r, "alt")` | A round instrument that works: spd, alt, vs, mach, hdg, hor, turn, n1 0, rpm 0, mp 0, egt 0, cht 0, ff 0, oil 0, noz 0, spike 0, skin, flap, g, aoa, sweep, trim, clock, `still HYD 0.7`. The number is the engine. |
| `put("flaps", "lever", panel, x, y, {...})` | A control. What it does comes from its name, what it looks like from the second word: toggle, rocker, button, round, pull, lever, knob, wheel. All options are listed above `_job()`. |
| `windscreen`, `hood`, `bow`, `arc` | A canopy of bent glass for a fighter: arches as `[z, half width, sill, height]`, glass from arch to arch, frames along them. `sides` and `across` are the walls of the tub under it. |
| `ap_window(panel, x, y, 0..2)` | The little window with the chosen speed, heading or height. |
| `gear_lamps`, `lamp` | Lamps. |
| `yoke(place, shape, column)` | A wheel, yoke or stick that moves with the controls. |
| `seat`, `eject`, `_pedal` | Seats and rudder pedals. |
| `back_wall(CX, half, top, colour, door)` | The wall with the cabin door. 737, 747, A380, CRJ100, E190 and Concorde need it exactly there, because the cabin joins on. |

The alpha of a colour is its material: 1.0 grained plastic, 0.9 painted metal, 0.8 bare metal, 0.7 leather, 0.6 cloth, 0.5 carpet, 0.4 smooth plastic.

## What every cockpit keeps to

1. **Its own layout.** Not more than a quarter of the controls may stand where another plane has them.
2. **Nothing without a function in reach.** No switch that looks as if it could be used but cannot. Breakers, vents and other plain decoration are fine.
3. **No holes** from any head position, and nothing nearer than 9 cm to a head.
4. **A free view** ahead over the panel: the horizon stands at eye height, the panel's top edge about 13 to 18 degrees below it.
5. **Slim frames, round corners, curved surfaces.** Bare boxes only where the real one is a box.
6. **Limits:** 48 controls, 110 000 triangles (40 000 is plenty), 10 shadow posts, 8 shadow boxes (`walls`), 48 round instruments.
7. In the planes with a cabin the pilot stands up and walks to the door: nothing between x = CX - 0.13 and CX + 0.13 behind z = 0.02, and the floor at y = -1.20.
8. **No plate cut by a wall.** Walls and roofs lean and bend, a plate is flat: tilt the panel to follow them, set it 1 to 2 cm into the room and give it a solid back, `plate(t, 0, 0, w, h, EDGE, 0.0, 0.05)`.

## Trying it

    godot --path . res://tools/pit_view.tscn -- <plane> out.jpg day                a sheet of nine views in ten seconds
    godot --path . res://tools/pit_view.tscn -- <plane> out.jpg night front        also sunset, rain; views as yaw/pitch/fov[/x/y/z], lean/yaw/pitch/fov
    godot --headless --path . res://tests/test_pits.tscn -- <plane> quick alone      before you are done without `quick`: it finds slivers the quick one misses
    godot --headless --path . res://tools/bake_pits.tscn -- <plane>      once it is finished: works out the light from the windows, one minute

## The sixteen

### Boeing 737 (CX 0.42)
Dark grey, a little worn, workmanlike. The narrow Boeing.
- **Screens:** six equal squares, 0.20: flight, map, engines in a row over the pedestal, map, flight, and `sys` below the middle one, on the slanted front of the pedestal, with a small `cdu` on each side of it. A small round `hor` between the captain's map and the middle.
- **Coaming:** thick, black, drops at the ends. The autopilot panel is a long flat box standing on its front edge over the middle, windows on top, knobs below them, buttons to the right. On its left end the small panel with BRIGHT, MAP, UNITS. The warning light is a red square on the coaming right in front of you.
- **Pedestal:** narrow. Two tall throttles with white bar grips between two **big black trim wheels with a white stripe** that stick out on both sides. Speedbrake a long flat lever on the left, flaps on the right in a gate, parking brake a small red-tipped lever below on the left, reverse in front of the throttles.
- **Gear:** a lever with a white wheel right of the middle screen.
- **Overhead:** large, dark, two parts, reaching from the window to over your head: battery and engine switches in the front part, the five lights along its lower edge.
- **Yokes:** two upright horns on a hub, a white clip board on top, column from the floor.
- **Windows:** six: two front, a sliding one with a handle beside each pilot, one behind it.
- **Seats:** grey sheepskin.

### Boeing 747 (CX 0.52)
Warm brown everywhere, wide and high, soft amber light. A big ship.
- **Screens:** 0.205 squares, five in one row, set lower than in the 737; the sixth on the pedestal's front. Round `hor`, `spd`, `alt` in a column left of the middle screen.
- **Coaming:** lower and flatter than the 737's, brown leather edge. Autopilot panel wide, cream letters on brown.
- **Pedestal:** very wide and long, four throttles with round white knobs close together, speedbrake far left, flaps far right with a big flat grip, thin trim levers instead of wheels (use a `wheel` lying half sunk in the pedestal beside the throttles). The four engine switches in a row behind the throttles.
- **Overhead:** a wide brown board far forward, four columns, one for each engine; lights along the front edge; battery on the left.
- **Yokes:** broad and low, brown-black, thick column in a round floor boot.
- **Windows:** two tall front ones, two small ones on each side, sill high: you sit deep.
- **Seats:** brown leather with armrests.

### Airbus A380 (CX 0.52)
Light blue-grey, clean and new. **No yokes.**
- **Screens:** eight upright ones, 0.15 wide and 0.20 high: five in the top row (flight, map, engines, map, flight), three below on the front of the pedestal (`cdu`, `sys`, `cdu`), and a big tilted one (`map` on your side) beside each pilot under the side window. Crop the square pages a little for the upright shape.
- **Side sticks** on the side consoles, black, with an armrest. In front of each pilot a **fold-out table with a keyboard**, half open.
- **Coaming:** a smooth curved visor with a light grey autopilot panel in the middle, all buttons square, three big knobs. BRIGHT, MAP and UNITS on small panels left of it.
- **Pedestal:** four short thick throttles with a trackball palm rest on both sides, engine switches as four small levers behind them, speedbrake on the left, flaps on the right, a parking brake handle to turn in the middle at the back, trim a small knob.
- **Gear:** a short lever with a wheel right of the middle screens.
- **Overhead:** light grey, only square push buttons that light up: lights and battery there.
- **Windows:** very large and low, six, thick white lining between them. Ivory ceiling, blue striped cloth seats.

### Embraer 190 (CX 0.42)
Light warm grey, everything big and simple.
- **Screens:** five big upright ones in one straight row, 0.175 by 0.23: flight, map, engines, map, flight. Nothing below them.
- **M-shaped yokes:** a column that comes out of the *panel*, not the floor, dividing into two arms that bend down and up again: the shape of a ram's horns, light grey, a blue badge in the middle.
- **Coaming:** thin, angled at both ends, with a slim autopilot panel along the whole middle, round knobs in a line.
- **Pedestal:** short: two wide white throttle heads joined side by side, speedbrake left, flaps right, a rocker for the trim (a small `wheel`), parking brake pull handle.
- **Overhead:** many **large round knobs**: battery, engines and lights as big round controls in a light grey board with a curved front edge.
- **Windows:** only four, huge: two front with a fat middle post with a compass hanging on it, two side ones reaching far back.
- **Seats:** dark grey, slim.

### CRJ100 (CX 0.42)
Blue-grey and cramped: a business jet grown long. Everything near.
- **Screens:** six small ones, 0.125 by 0.155, in three pairs: flight and map, engines and `sys`, map and flight. Three small round ones in a column between the middle pair: `hor`, `spd`, `alt`.
- **The panel bends round** the pilots: the outer thirds are angled towards the seats, with a vent, a clock and knobs on them.
- **Coaming:** low and curved like a bow, a row of small white square lamps along it, the autopilot panel in the middle with tiny square buttons.
- **Pedestal:** starts high, right under the panel: two `cdu` on top, then two square **white throttle heads with red underneath**, spoiler lever left, flaps right, then switches. Engine switches below the throttles.
- **Overhead:** small and close, in an ivory ceiling, just behind the window.
- **Yokes:** a W with a chart clip, on a tall straight column.
- **Windows:** **four only, strongly curved:** each front one sweeps from the middle post round to beside the pilot, then one side window. Use many points on the edges.
- **Seats:** white sheepskin on dark frames.

### Concorde (CX 0.42)
Grey-green metal, black coaming, **walls of round dials**. The 1960s at Mach 2.
- **Dials:** seven in front of each pilot (`mach` largest), a block of engine dials in the middle, four columns (one per engine) by three rows: n1, egt, ff. No flight screen in front of you; one square `map` and one `eng` low in the middle.
- **Yokes:** the famous horns: an M with two inner and two outer grips, thin, black, on a column.
- **Coaming:** deep and black, a long autopilot box on it with a row of small round knobs, a lamp row under it.
- **Pedestal:** four thin throttles with small white heads, REHEAT a yellow-tipped lever behind them, no flaps, parking brake, reverse. The nose follows the gear lever, which stands on the right of the middle panel.
- **Engineer's panel:** the whole right wall behind the copilot, floor to ceiling, full of dials (`still`, `oil`, `skin`, `ff`...) and breakers, with a narrow table and a third seat turned to it. Battery and engine switches there are too far away, so they stand in the overhead.
- **Overhead:** long and narrow, right over the middle, packed.
- **Windows:** narrow and small, flat, heavy riveted frames; two front, two on each side; the lower edge high.
- **Seats:** black leather.

### Beaver (CX 0.30)
Done: `planes/pits/beaver.gd`. Arched grey panel, one wheel on an arm, cabin and wings in sight.

### Mallard (CX 0.42)
Grey-blue 1940s yacht. Two engines beside and a little behind your ears, at x = CX +- 2.75.
- **Dials:** six flight instruments in front of each pilot, the engine dials in the middle in two columns, left engine and right engine: mp, rpm, oil, cht. Under them one square `map`. A thick black padded roll along the panel's top edge.
- **Throttles hang from the ceiling** in the middle: a quadrant with two throttle levers pointing down, propeller and mixture levers beside them as fixed decoration pushed right against their stops. The trim wheel is up there too, on its side.
- **Wheels:** two full round ones, black, three spokes, on slanted columns.
- **Pedestal:** low and narrow: wheels lever (gear), flaps, parking brake, a row of old switches.
- **Autopilot:** a small box under the roll in the middle.
- **Windows:** two front ones leaning back, one sliding window beside each pilot, a small one over the shoulder. You can look **all the way round**: behind the seats an open doorway into a small cabin with four club seats, curtains and square windows with round corners, through which the wing, float and tail show.
- **Seats:** cream leather with armrests.

### F-16
Black-grey, tight. You lie back 30 degrees in a **clear bubble with no frame in front**.
- **Screens:** two, 0.115 square, low on both sides of a narrow middle column. In that column a round `hor` on top and a `hdg` below.
- **Under the head-up glass** a keypad: the five autopilot buttons as a block of square keys, the three windows over it, the knobs round it. The head-up glass is wide, curved and almost frameless.
- **Engine dials** in a column at the far right edge of the panel: oil, noz, n1, egt. Speed and height dials left of the middle column.
- **Left:** throttle on the console, one, fat and round, sliding; gear lever with a red-lit wheel grip at the left edge of the panel, HOOK beside the gear, flaps and brakes on the console.
- **Right:** a small **side stick** on the console with an armrest; engine and battery behind it.
- **Sill** very low: you sit high in the glass. Seat with olive cushions, yellow and black handle.

### Super Hornet
Mid grey, wider, more squared. **A bow in front of you** with three small mirrors on it.
- **Screens:** three with rows of small keys round them: left and right 0.13 high up, one 0.15 low in the middle between your knees; above it, under the head-up glass, a touch panel with the autopilot buttons and windows.
- **Gear** lever low on the left with a round white wheel grip, HOOK far right with a yellow-black striped T, LAUNCH on the left.
- **Two throttles** joined, on the left console, wide. Flaps as a switch beside them.
- **Centre stick**, tall, with a big grip.
- **Back seat:** a full second cockpit: its own panel with three screens, stick, two side grips and seat.
- Grey-blue seat with leg straps.

### B-2
Nearly black, two crew side by side, quiet and high-tech. CX 0.55.
- **Screens:** eight, 0.15 square, four in front of each pilot in a two by two block: flight, map, engines, `sys`. Between the blocks a strip with round `hor`, clock and the autopilot column: windows and knobs under each other.
- **Centre sticks** for both, short, on a column between the knees. No yokes.
- **Throttles:** four slim ones in the middle console, and a small set on your left hand side as decoration is not allowed: only the middle ones.
- **Coaming:** very wide and flat, sloping down with the nose. **Windows:** four large curved panes, wide and low, a thin middle post, the side ones reaching back past your shoulder. Outside on both sides nothing but **wing**.
- **Back:** a plain bulkhead with a hatch in the floor, a folding bunk, equipment racks. No door.
- **Seats:** two ejection seats, dark green.

### Blackbird
Black dials on black, blue-grey side walls, heavy titanium. A **V-shaped windscreen** with one thick post in the middle and thick slanted frames carrying a row of small orange lamps.
- **Panel:** a triangle, narrow at the top, wide at the bottom. A large `hor` high in the middle, `hdg` right below it, `mach`, `alt`, `spd`, `vs` around them; right a block of three by four small engine dials for two engines (n1, egt, noz, ff, spike, oil); left `skin`, `g`, `aoa` and clock. One small square `map` low between the knees.
- **Centre stick**, tall, black, with a hooked grip. **Two throttles** on the left, thin with flat grips.
- **CHUTE** a yellow T handle at the upper left of the panel. Gear lever on the left.
- **Side windows** small and trapezoid; behind them metal. Metal canopy roof with a small round window is not there: leave it plain with ribs.
- **Autopilot** on the right console in a long box.
- **Seat:** dark red cushions, silver-grey frame.

### Fokker Dr.I (alone, no roof)
1917: wood, brass, linen and leather. The only cockpit you look out of, not through.
- **Room:** an oval hole with a padded leather rim. Below it steel tubes, crossed wires and pale linen, a floor of boards, a wooden bar for the feet. A little brass windscreen of three panes.
- **Panel:** one small wooden board. Speed, turn, horizon, climb and height in a row, the horizon in the middle; a large compass under it; oil and fuel beside that. The autopilot sits in a brass box on the left, the map in a wooden frame on the right, seven brass switches along the bottom.
- **Throttle** on the left wall, the stick with a grip for both hands. No lever for wheels or flaps: there is nothing to move.
- **Seat:** a bent metal bowl with a leather cushion.

### Supermarine Spitfire (alone)
Narrow, green inside, black panel. Everything within a hand's width.
- **Glass:** a flat pane ahead, two bent ones, a mirror on the bow, a hood that bulges out at the sides. The slanted glass of the gunsight in front of you.
- **Panel:** the six flying dials on their own black plate, speed, horizon and climb over height, compass and turn. Engine dials and the map on the right, the autopilot on the left, the switches along the bottom. The big round compass sits low between the knees.
- **Left wall:** throttle on its quadrant, trim wheel, the little door with the red crowbar. **Right wall:** the tall wheel lever.
- **Stick** with a ring to hold and a brass gun button.

### P-51 Mustang (alone)
Yellow-green walls, flat black panel, more room than the Spitfire.
- **Glass:** one clear bubble with nothing in the way behind you, and the radio on the shelf under it.
- **Panel:** the flying dials left of the middle with a white line round them, engine dials and map to the right, the autopilot far left. The middle goes on down between the knees: ignition, parking brake, fuel cock.
- **Left shelf:** throttle with a twist grip, flaps, trim wheel; the wheel lever below it. **Right shelf:** all the electrical switches.
- **Stick** with a black pistol grip.

### F-14 Tomcat (two seats, one behind the other)
A wide grey office under a long canopy.
- **Screens:** flight over map, both in the middle.
- **Dials:** left speed, height, climb, angle, wing sweep and G; right a column for each engine, compass and clock.
- **Handles:** wheels on the left edge of the panel, the hook with yellow and black stripes on the right one, the launch button above it.
- **Left shelf:** two throttles side by side, flaps, airbrake, parking brake. **Right shelf:** battery, engines, panel light.
- **Behind you** the second office with its round radar screen, seen when you look over your shoulder. Three mirrors on the bow, striped loops over both seats.
