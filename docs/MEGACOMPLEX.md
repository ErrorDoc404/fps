# Vessk Industrial Megacomplex — Design A development build

OP-01X is a separate 600 × 600 m operation. Select it in the squad lobby. OP-01 remains intact.

## Geometry and mission
- 11 industrial halls, three warehouses, rail yard, power control, loading docks, fuel tanks, administration, four-sided building entrances, service roads and surface drainage corridor.
- Four actual sloped underground entrances, two longitudinal service corridors and three cross-connectors forming two underground loops; dedicated tunnel minimap layer and underground patrols.
- Walkable mezzanines with two ramp approaches, railings, two-door observation rooms and furnished lower rooms in qualifying large halls.
- Additional Synty vehicles, street lamps, outdoor cover, ground wear and distant scenery.
- Two independently available primary intel objectives, three optional objectives, three alternate squad extraction zones. Alpha has helicopter presentation; Bravo and Charlie use ground extraction. Insertion remains fixed at the south-west gate.

## Validation
From the repository root, using Godot 4.3:
```sh
godot --headless --path game --editor --import
godot --headless --path game res://tests/MegacomplexCheck.tscn
```
The geometry test checks objective references, extraction zones, ramp and tunnel floor collision, navigation baking time and underground/surface path connectivity. Run the existing tools/run_coop_test.sh for the original mission regression, and play OP-01X with a matching server/client build. Tests are supplied, not executed in the ChatGPT environment (Godot unavailable). The art is an in-engine geometry/detail pass, not a pixel-identical reconstruction of the concept. Additional full-floor interior wings, selectable insertions, actual drainage water depth, dedicated rail assets, district streaming/LOD profiling and rendered playtesting remain open.
