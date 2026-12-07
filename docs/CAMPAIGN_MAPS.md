# Seven campaign maps — native Godot scenes

All seven campaign operations are selectable in the development branch. OP-01X and the original IndustrialMap script are preserved; OP-01 now uses a new native scene with its original mission anchors.

| Operation | Setting | Size (m) | Buildings | Upper decks | Native scene |
|---|---|---|---:|---:|---|
| OP01 | First Contact | 600 × 600 | 12 | 4 | `game/world/campaign/op01.tscn` |
| OP02 | Silent Entry | 800 × 800 | 17 | 8 | `game/world/campaign/op02.tscn` |
| OP03 | Broken Signal | 650 × 600 | 10 | 3 | `game/world/campaign/op03.tscn` |
| OP04 | Cold Frontier | 700 × 650 | 11 | 4 | `game/world/campaign/op04.tscn` |
| OP05 | Dead Zone | 650 × 600 | 10 | 4 | `game/world/campaign/op05.tscn` |
| OP06 | Iron Veil | 1000 × 800 | 14 | 8 | `game/world/campaign/op06.tscn` |
| OP07 | Blackout | 800 × 800 | 15 | 7 | `game/world/campaign/op07.tscn` |

Each map has three files: geometry (.tscn), client-only Synty dressing (_art.tscn), and a native editor composition (_preview.tscn). Open the preview scene in Godot to inspect both layers. F6 provides a static overhead preview; use F5 and the lobby to enter the mission. Geometry, collision shapes, ramps, objective markers and extraction markers are editable nodes; no GDScript generates them during gameplay. The source files were authored programmatically, not arranged through a running Godot editor. The art scenes use imported FBX assets from the supplied game assets; runtime atlas materials are applied on clients. The server export excludes art and preview scenes.

## Verification and limitations

Static checks: seven scene sets, valid generated subresource references, known FBX filenames, JSON serialization, node parent and resource checks, objective/zone ID matching, and conservative static collision clearance checks for new terminal and enemy placement. Godot engine is not available in this environment, so engine parsing, FBX appearance, actual pathfinding, FPS, multiplayer and visual playtesting are not verified. These are native first-pass blockouts with initial art, not final concept-quality maps. OP-02 detention uses an interaction objective, not a hostage escort NPC. Objectives for OP-03 to OP-07 use the existing interaction system, not custom scripted devices. Snow is represented by palette/fog, not a weather simulation. Only OP-01X includes its existing underground network. All campaign maps retain fixed insertion; alternate extractions are enabled on OP-02–07. No progression gates enforced in the development branch. Existing OP-01 objective coordinates and test spawn points are retained, but regression testing is required.

```sh
godot --headless --path game --editor --import --quit
godot --headless --path game res://tests/CampaignMapCheck.tscn
# Existing end-to-end co-op test:
tools/run_coop_test.sh
``
