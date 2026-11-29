# Photo-real Surfaces, Part 4 (Chapter 4 and the ending) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Give the last areas CC0 photo textures through `surface.gdshader`, with no gameplay changes. That covers 4-1 (the upside-down tower top, the Floor of Dusk and the Floor of Water), 4-2 (the Hall of Masks), 4-boss (the throne platform) and 4-end (Ren's bedroom and the city). This finishes the photo-real surfaces work.

**Architecture:** Same as Parts 1 to 3:
- Each level replaces its old flat-colour materials with local copies of the shared surface materials, keeping the old colours. The remix floors reuse the Chapter 1 and 3 materials, whose old colours are already the darker, colder ones the spec asks for.
- Three new shared materials: `marble_hall`, `hall_stone` and `city`.
- Round pieces use round walls.
- `tests/screenshots_shots.gd` gets a "still" mode for the ending. That scene has no player, and its script would play the ending and leave for the menu.

**Tech Stack:** Godot 4.7.2, GDScript, Blender 5.2 via the Blender MCP (Poly Haven import only).

**Spec:** `docs/superpowers/specs/2026-11-29-photoreal-surfaces-design.md` (earlier parts: `2026-11-29-photoreal-surfaces-ch1.md`, `-ch2.md`, `-ch3.md`; CLAUDE.md "Code conventions (photo-real surfaces)").

## Global Constraints

- **Textures:** CC0 from Poly Haven through the user's Blender (`import_asset`, then save each
  image's `packed_file.data`), as `assets/textures/<id>/<id>_diff.jpg`, `_nor_gl.jpg`,
  `_rough.jpg`.
  - Their `.import` files need `compress/mode=2`, `mipmaps/generate=true`,
    `detect_3d/compress_to=0`, and `compress/normal_map=1` for normals.
  - Never Tripo or any generator.
  - Edit `ASSETS.md` rows with Python (one row per set).
- **New sets:**
  - `floor_tiles_02` (pale marble floor tiles, 4 m, Rob Tuytel), **2k**: the Hall of Masks floor
    is big and seen up close.
  - `stone_tile_wall` (rough-hewn stone blocks, 2 m, Charlotte Baglioni), 1k.
  - `asphalt_04` (weathered asphalt, 4.04 m, Jenelle van Heerden, Sergej Majboroda), 1k.
  
  Reused:
  - `stone_brick_wall_001`, `cobblestone_floor_08`, `stone_wall_05` (Ch. 1);
  - `decrepit_wallpaper`, `wood_planks`, `painted_plaster_wall` (Ch. 3);
  - `concrete_wall_004` (Ch. 2) for the city's building fronts.
- **Colour rule:** each slot's `_color` = the surface's old flat colour, `_mean` measured with
  `tools/texture_means.gd`.
- **Rules from earlier parts** (`surfaces_test` checks each):
  - round walls on every `CSGCylinder3D` of 1 m or more;
  - flat copies of a material for flat pieces that share it with a cylinder;
  - nothing textured moves.
- **Stays as it is:** no geometry, collision, navigation or gameplay changes. Environment
  (void, fog, the Somnarch's `set_dark`) untouched. Also unchanged: the glowing crack, the
  veils, the throne glow, pillows and blankets, the rim, chalkboards, see-through desks,
  masks, the Sleeping Doors, the lanterns and the ending's props (door, desk, chair, clock,
  notes, glass, sun disc, building doors).
- **Darkness is the gameplay here:**
  - the Floor of Dusk (4-1);
  - all of 4-boss (the endless dusk, then the flood);
  - the void around every Ch. 4 floor.
  
  If any Ch. 4 shot is flagged too dark, ask the user before adding a light. Only the ending's
  bedroom and city may get decoration lights without asking (`deco_light` group, no
  `LightZone`, not `dawnbreak_target`).
- **Tests and commits:**
  - Tests run one at a time (`load_all`, `phase2a` to `phase5b`, `freefly_test` if present,
    `surfaces_test`); each must end clean.
  - Commit only this part's files, with no AI attribution. Never add `references/`,
    `phase3b.patch` or `blender-overlays-closeup.png`.
  - For `CLAUDE.md` (shared with another session's uncommitted lines), stage `HEAD` plus this
    part's edits with `git hash-object -w` and `git update-index --cacheinfo`.
  - Write "done and approved" in the status lines before committing, once the user says OK.

## Review Focus

1. The ending can't be screenshotted like other areas: it has no player, and its script plays
   the ending and goes to the menu. The still mode removes the script and uses its own camera
   (Task 1). It must not leave the previous area's HUD or dialogue on screen.
2. The Hall of Masks went nearly black in the first spike: the brightness check keeps the hall
   at 85 % or more (Task 3). If it drops, ask the user, since the hall's mood is dark.
3. Shared materials on mixed pieces: 4-1's `Mat_stone` covers the round tower top and the
   square pillars, and needs a round copy plus a flat one. `check_round_walls` catches a missed
   one (Task 2).
4. Fake-mask readability through the lens (4-2) and the Phase 2 copies (4-boss) against the new
   floors: `phase5a_test`, `phase5b_test` and the sheet (Task 3, Task 4).
5. The tower top's floor has a hole in the middle; its cut faces must take the round stone, not
   Godot's plain default (`check_level_surfaces` "no material", Task 2).

---

### Task 1: Shots (with a still mode for the ending), textures, shared materials

**Files:**
- Modify: `tests/screenshots_shots.gd`, `tests/surfaces_test.gd`, `assets/ASSETS.md`
- Create: `assets/textures/floor_tiles_02/` (2k), `stone_tile_wall/`, `asphalt_04/`
- Create: `scenes/props/materials/surfaces/marble_hall.tres`, `hall_stone.tres`, `city.tres`

**Interfaces:**
- Produces, in `screenshots_shots.gd`: a shot whose 6th entry is `true` is a **still** shot.
  - Its first entry is a scene path, not an area id.
  - `func _still_shot(shot: Array) -> void`:
    1. stop the dialogue (`DialogueManager.stop()`);
    2. instantiate the scene and call `set_script(null)` on its root, so the story doesn't play;
    3. swap it in with `get_tree().change_scene_to_node()`;
    4. add a `Camera3D` at the eye, looking at the target, and `make_current()`;
    5. wait 30 frames, save the image, then set `GameState.current_area = ""` so a later area
       shot loads properly.
  - Still shots go last in `SHOTS`.
- Produces (each `_color` = `_mean`):

  | file | floor | wall | ceil |
  |---|---|---|---|
  | marble_hall | floor_tiles_02 4.0 | stone_tile_wall 2.0 | stone_tile_wall 2.0 |
  | hall_stone | stone_tile_wall 2.0 | same | same |
  | city | asphalt_04 4.04 | concrete_wall_004 2.0 | concrete_wall_004 2.0 |

- [ ] **Step 1: Add the shots:**
  - `["4-1", "4-1_top_floor", Vector3(0, 0, -5), Vector3(0, -1, 3)]`
  - `["4-1", "4-1_dusk_street", Vector3(100, 0, 2), Vector3(100, 1.5, -30)]`
  - `["4-1", "4-1_water_chamber", Vector3(300, 0, 3), Vector3(300, -2, -12)]`
  - `["4-2", "4-2_hall_from_start", Vector3(0, 0, 2), Vector3(0, 3, -40)]`
  - `["4-2", "4-2_wall_close", Vector3(-2, 0, -10), Vector3(-5, 2, -14)]`
  - `["4-boss", "4-boss_platform", Vector3(0, 0, 12), Vector3(0, 1, 0)]`
  - then, last, the still shots:
    - `["res://scenes/chapters/ch4/ending.tscn", "4-end_bedroom", Vector3(2, 1.6, 2.5), Vector3(-1.5, 1, -2.5), false, true]`
    - `["res://scenes/chapters/ch4/ending.tscn", "4-end_city", Vector3(0, 6, 16), Vector3(0, 4, 45), false, true]`
    - `["res://scenes/chapters/ch4/ending.tscn", "4-end_interview", Vector3(80, 1.7, 12), Vector3(80, 5, -5), false, true]`
  
  Implement the still mode.
- [ ] **Step 2: Render "before"** (windowed) into the plan workspace, before any other change.
  Look at a contact sheet of the 9 new shots: each frames what it names, and the still shots
  show no HUD or dialogue box. Fix points or the still mode and render again if not.
- [ ] **Step 3: `check_surface_materials` expects at least 18 materials** (15 today). Run
  `surfaces_test`. Expected: FAIL, "at least 18 surface materials (found 15)".
- [ ] **Step 4: Import the three sets** (sizes above), fix the `.import` files, `--import`,
  and measure the means.
- [ ] **Step 5: Write the three `.tres` files** and the three `ASSETS.md` rows.
- [ ] **Step 6: Run `surfaces_test` and `load_all`.** Expected: both `0 failures`.

### Task 2: Chapter 4 and ending level surfaces

**Files:**
- Modify: `scenes/chapters/ch4/area_4_1.tscn`, `area_4_2.tscn`, `area_4_boss.tscn`,
  `ending.tscn`, `tests/surfaces_test.gd`

Each row becomes a local `ShaderMaterial` sub_resource. It keeps the same id (or takes the new
id shown), uses the base file's textures and sizes, and sets all three `_color`s to the colour
shown. "round" = `wall_round = true` and `round_center` = the cylinder's x, z (the test reports
it). Materials not listed stay as they are.

| area | material id (users) | base | colour |
|---|---|---|---|
| 4-1 | Mat_stone (the boxes: pillars and the rest) | stone_brick | (0.3, 0.29, 0.36) |
| 4-1 | **new** Mat_stone_round (`Top/Floor`, `Top/Floor/Hole`) | stone_brick, round | (0.3, 0.29, 0.36) |
| 4-1 | Mat_dark_stone (`Top/Tower`, `Top/Tower/Shaft`) | stone_brick, round | (0.16, 0.15, 0.2) |
| 4-1 | Mat_cobble (Ground) | cobble_ground | (0.2, 0.19, 0.24) |
| 4-1 | Mat_house (the dusk house fronts, BackWall) | stone_wall | (0.17, 0.14, 0.2) |
| 4-1 | Mat_water_wall (the Floor of Water chamber and corridor) | wallpaper_room | (0.28, 0.32, 0.4) |
| 4-2 | Mat_floor (Floor) | marble_hall | (0.86, 0.85, 0.88) |
| 4-2 | Mat_wall (WallWest, WallEast, WallSouth) | hall_stone | (0.22, 0.21, 0.28) |
| 4-2 | Mat_frame (end walls, columns) | hall_stone | (0.12, 0.11, 0.16) |
| 4-boss | Mat_platform (Platform) | marble_hall, round | (0.5, 0.48, 0.6) |
| 4-end | Mat_wall (Block, Inside, Window) | plaster_room | (0.78, 0.76, 0.72) |
| 4-end | Mat_floor (Floor) | wood_floor | (0.5, 0.38, 0.28) |
| 4-end | Mat_city (Street, Block1-6) | city | (0.42, 0.4, 0.45) |
| 4-end | Mat_building (Building) | city | (0.66, 0.64, 0.6) |

- [ ] **Step 1: Extend `surfaces_test`:** `TEXTURED_AREAS` gets `"4-1"`, `"4-2"`, `"4-boss"`,
  `"4-end"`. Run it. Expected: FAIL, "4-1 uses surface materials" and the same for the other three.
- [ ] **Step 2: Edit the four `.tscn` files** per the table, using the Part 3 copy script
  (base `.tres` parameters into a local sub_resource, comments kept).
  - The new `Mat_stone_round` goes right after `Mat_stone`.
  - Point `Top/Floor` and `Top/Floor/Hole` at it, matching each node by its name AND its
    parent: 4-1 has more than one node called `Floor`.
- [ ] **Step 3: Run `surfaces_test`.** Expected: `0 failures`, including `check_round_walls`
  for the 4-1 tower and the 4-boss platform. If it reports a different centre, use that one.
- [ ] **Step 4: Run `load_all`, `phase5a_test`, `phase5b_test`.** Expected: clean.

### Task 3: Brightness check and before/after sheet

- [ ] **Step 1: Render "after"** and run
  `tools/brightness.gd -- <workspace>/before <workspace>/after`. Expected: the output has no
  `SHADER ERROR`, and a table with every shot.
- [ ] **Step 2: Check by eye:**
  - `4-1_top_floor`: the stone wraps the round floor, with no stripes.
  - `4-2_hall_from_start`: the floor reads as pale marble, and the walls and columns as stone.
  - `4-end_city`: the street is asphalt and the blocks are building fronts.
- [ ] **Step 3: For a flagged shot:**
  - in Ch. 4, ask the user (Global Constraints);
  - in the ending, add decoration lights as in Part 3 and add `check_deco_lights()`.
- [ ] **Step 4: Make the before/after sheet** (every Ch. 4 and ending shot, before left, after
  right) and send it to the user.

### Task 4: Docs, full test run, commit

**Files:**
- Modify: `CLAUDE.md`:
  - status: photo-real surfaces built for all chapters, Ch. 4 and the ending waiting for
    approval;
  - photo-real conventions: the three new shared materials and the screenshots still mode.
- Modify: `assets/NEEDED.md`: the "Floor/wall textures" line says every chapter and the ending
  are done.
- Modify: `docs/superpowers/specs/2026-11-29-photoreal-surfaces-design.md`: status Ch. 4 and
  the ending built, and a note on the picks: `floor_tiles_02`, `stone_tile_wall`, `asphalt_04`,
  and `concrete_wall_004` for the city.

- [ ] **Step 1: Run every test one at a time:** `load_all`, `phase2a_test` … `phase5b_test`,
  `freefly_test` (if present), `surfaces_test`. Expected: each ends with no failures.
- [ ] **Step 2: Show the user the sheet and wait for their OK.**
- [ ] **Step 3: Once they say OK, commit:**
  1. Write "done and approved" in the status lines.
  2. Stage `CLAUDE.md` as Global Constraints say.
  3. Stage the rest: `git add assets/textures/floor_tiles_02 assets/textures/stone_tile_wall assets/textures/asphalt_04 scenes/props/materials/surfaces scenes/chapters/ch4 tests/surfaces_test.gd tests/screenshots_shots.gd assets/ASSETS.md assets/NEEDED.md docs/superpowers`.
  4. Check `git diff --cached --stat`.
  5. Run `git commit -m "Photo-real surfaces for Chapter 4 and the ending: marble hall, tower stone, city"`.
