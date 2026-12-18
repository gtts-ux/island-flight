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
