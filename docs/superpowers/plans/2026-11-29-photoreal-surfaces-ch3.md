# Photo-real Surfaces, Part 3 (Chapter 3: the Drowned House) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Give Chapter 3's lake bed, house siding, roof, wallpapered and painted rooms, floorboards, fireplace, kitchen tiles, porch boards, attic stairs and attic (areas 3-1, 3-2, 3-3, 3-boss) CC0 photo textures through `surface.gdshader`. Gameplay and the moving furniture stay as they are.

**Architecture:** Same as Chapters 1 and 2:
- Five new shared materials in `scenes/props/materials/surfaces/` hold the house texture sets.
- Each level replaces its old flat-colour materials with local copies that keep the old colours (`_color`), as the table in Task 3 says.
- A new test guard makes sure no moving object (floating decor, the stair jam, the swinging front door) gets a world-projected material. On a moving object the texture would slide across its faces.

**Tech Stack:** Godot 4.7.2, GDScript, Blender 5.2 via the Blender MCP (Poly Haven import only).

**Spec:** `docs/superpowers/specs/2026-11-29-photoreal-surfaces-design.md` (earlier parts: `2026-11-29-photoreal-surfaces-ch1.md`, `-ch2.md`; CLAUDE.md "Code conventions (photo-real surfaces)").

## Global Constraints

- **Textures:** CC0 from Poly Haven through the user's Blender (`import_asset`, then save each
  image's `packed_file.data`), as `assets/textures/<id>/<id>_diff.jpg`, `_nor_gl.jpg`,
  `_rough.jpg`, 1k.
  - Their `.import` files need `compress/mode=2`, `mipmaps/generate=true`,
    `detect_3d/compress_to=0`, and `compress/normal_map=1` for normals.
  - Never Tripo or any generator.
  - Edit `ASSETS.md` rows with Python, not `sed` (one row per set; `surfaces_test` checks it).
- **New sets:**
  - `sand_03` (sand, 2 m, Charlotte Baglioni)
  - `brown_planks_05` (painted horizontal siding, 1 m, Rob Tuytel)
  - `castle_brick_02_red` (old red brick, 1.5 m, Rob Tuytel)
  - `decrepit_wallpaper` (worn, peeling wallpaper, 2.5 m, Rob Tuytel)
  
  Reused:
  - `wood_planks` for floorboards, steps, porch boards and the attic;
  - `painted_plaster_wall` for ceilings and painted rooms;
  - `floor_tiles_08` at 1.5 m (0.3 m tiles) for the kitchen;
  - `roof_09` for the roof.
- **Colour rule:** each slot's `_color` = the surface's old flat colour, `_mean` = measured with
  `tools/texture_means.gd`.
- **No moving surfaces:** a node with a surface material must not move. That means it is not,
  and is not under, a node running `drift.gd` or `swing_door.gd`, or a node with a `Bendable`
  child. Furniture, decor, the blue front door, couch, cushions, blanket nest, books, frames,
  beds, counters and cloth-covered boxes keep their materials.
- No geometry, collision, navigation or gameplay changes. Environment (underwater fog, ambient)
  untouched. Water, vortex and caustics materials untouched.
- **Decoration lights** (only if Task 4 needs them):
  - never carry a `LightZone` and are never in `dawnbreak_target`;
  - none in the 3-2 porch (a night memory);
  - in 3-boss (the Tide Keeper's attic) only after asking the user.
- **Tests and commits:**
  - Tests run one at a time (`load_all`, `phase2a` to `phase5b`, `freefly_test` if it exists,
    `surfaces_test`); each must end clean.
  - Commit only this part's files, with no AI attribution. Never add `references/`,
    `phase3b.patch` or `blender-overlays-closeup.png`.
  - If another session has uncommitted lines in a shared file (`CLAUDE.md`), stage only this
    part's lines (build the index version from `HEAD` plus this part's edits with
    `git hash-object -w` and `git update-index --cacheinfo`).

## Review Focus

1. A moving object textured by mistake (its texture slides as it drifts or swings):
   `check_static_surfaces` (Task 2) checks every textured area, and a fixture proves the
   detector catches it.
2. The underwater fog turns the new textures muddy or too dark (the spec's anti-goal; 4-2 looked
   nearly black in the spike): the brightness check on every Ch. 3 shot (Task 4).
3. The roof panels are tilted meshes (their top faces use the floor slot): the
   `3-1_house_outside` shot shows the tiles running up the slope (Task 4).
4. Mara's blue room, the yellow kitchen and the night porch must keep their distinct colours:
   the table keeps each room's old colour, and the sheet is checked by eye (Task 4).
5. Memory-room readability (memory figures, Echo Call ripples, the lens text) against the new
   walls: `phase4a_test`, `phase4b_test` and the sheet (Task 4, Task 5).

---

### Task 1: Shots, Chapter 3 texture sets, shared house materials

**Files:**
- Modify: `tests/screenshots_shots.gd`, `tests/surfaces_test.gd`, `assets/ASSETS.md`
- Create: `assets/textures/sand_03/`, `brown_planks_05/`, `castle_brick_02_red/`,
  `decrepit_wallpaper/`
- Create: `scenes/props/materials/surfaces/lake_bed.tres`, `house_siding.tres`,
  `wallpaper_room.tres`, `plaster_room.tres`, `brick.tres`

**Interfaces:**
- Produces (each `_color` = `_mean`):

  | file | floor | wall | ceil |
  |---|---|---|---|
  | lake_bed | sand_03 2.0 | sand_03 2.0 | sand_03 2.0 |
  | house_siding | wood_planks 1.5 | brown_planks_05 1.0 | brown_planks_05 1.0 |
  | wallpaper_room | wood_planks 1.5 | decrepit_wallpaper 2.5 | painted_plaster_wall 2.0 |
  | plaster_room | wood_planks 1.5 | painted_plaster_wall 2.0 | painted_plaster_wall 2.0 |
  | brick | castle_brick_02_red 1.5 | same | same |

- [ ] **Step 1: Add the shots** to `SHOTS` (player position, look point):
  - `["3-1", "3-1_house_outside", Vector3(0, 11, 18), Vector3(0, 3, 0)]`
  - `["3-1", "3-1_living_room", Vector3(4, 0, 4), Vector3(-4, 1.5, -6)]`
  - `["3-1", "3-1_fireplace", Vector3(0, 0, -3), Vector3(0, 1.5, -9.5)]`
  - `["3-1", "3-1_lake_bed_close", Vector3(0, 4, 14), Vector3(3, 0, 10)]`
  - `["3-2", "3-2_hallway", Vector3(0, 0, 1), Vector3(0, 1.5, -20)]`
  - `["3-2", "3-2_mara_room", Vector3(-3, 0, -3.5), Vector3(-7, 1.2, -8)]`
  - `["3-2", "3-2_kitchen", Vector3(3, 0, -9.5), Vector3(7, 0.8, -14.5)]`
  - `["3-2", "3-2_porch", Vector3(-3, 0, -15.5), Vector3(-7, 1, -20.5)]`
  - `["3-3", "3-3_stairs_from_bottom", Vector3(0, 0, 1), Vector3(0, 4, -10)]`
  - `["3-3", "3-3_landing", Vector3(0, 6, -10), Vector3(0, 7.5, -14)]`
  - `["3-boss", "3-boss_attic_from_hatch", Vector3(0, 0.5, 7), Vector3(0, 4, -8)]`
  - `["3-boss", "3-boss_attic_roof", Vector3(0, 2, 0), Vector3(-8, 7, -2)]`
- [ ] **Step 2: Render "before"** (windowed) into the plan workspace before any other change:
  `Godot_v4.7.2-stable_win64_console.exe --path . -s res://tests/screenshots.gd -- <workspace>/before`.
  Look at a contact sheet of the 12 new shots. If one doesn't frame what it names, for example
  Ren is inside a wall, fix its points and render again.
- [ ] **Step 3: Extend `check_surface_materials`:** expect at least 15 materials (10 today).
  Run `surfaces_test`. Expected: FAIL, "at least 15 surface materials (found 10)".
- [ ] **Step 4: Import the four sets** (1k), fix their `.import` files, `--import`, and measure
  the means with `tools/texture_means.gd`.
- [ ] **Step 5: Write the five `.tres` files** per the table, and add the four `ASSETS.md` rows
  (description, maps, 1k, use, author, `https://polyhaven.com/a/<id>`, CC0).
- [ ] **Step 6: Run `surfaces_test` and `load_all`.** Expected: both `0 failures`.

### Task 2: Guard: no world-projected texture on anything that moves

**Files:**
- Modify: `tests/surfaces_test.gd`

**Interfaces:**
- Produces:
  - `func _moving_surfaces(level: Node) -> Array[String]`: the paths of the nodes with a
    surface material that move. The material can be a CSG `material`, a `material_override`,
    or a mesh's surface material, such as a `BoxMesh.material`. A node moves when it, or an
    ancestor below `level`, runs a script whose path ends in `drift.gd` or `swing_door.gd`,
    or has a child that `is Bendable`.
  - `func check_static_surfaces(areas: Array) -> void`.

- [ ] **Step 1: Write the fixture check** `check_moving_detector()`. Build a `Node3D` level
  with two children:
  - a `Node3D` running `res://scenes/props/drift.gd`, with a `MeshInstance3D` child whose
    `material_override` is `school.tres`;
  - a plain `MeshInstance3D` with `school.tres`.
  
  Expect `_moving_surfaces` to return exactly the first mesh's path. Run it.
  Expected: FAIL (`_moving_surfaces` doesn't exist yet: a parse error).
- [ ] **Step 2: Implement `_moving_surfaces` and `check_static_surfaces(TEXTURED_AREAS)`**:
  - `check_static_surfaces` instantiates each area (not added to the tree, like
    `check_level_surfaces`) and expects `_moving_surfaces` to return an empty list.
  - Call both from `_run`.
  - Don't run node scripts that need the tree: only read `get_script().resource_path` and
    check `is Bendable`.
- [ ] **Step 3: Run `surfaces_test`.** Expected: `0 failures`. Chapter 1 and 2 surfaces don't move.

### Task 3: Chapter 3 level surfaces

**Files:**
- Modify: `scenes/chapters/ch3/area_3_1.tscn`, `area_3_2.tscn`, `area_3_3.tscn`,
  `area_3_boss.tscn`, `tests/surfaces_test.gd`

Each row becomes a local `ShaderMaterial` sub_resource. It keeps the same id, uses the base
file's textures and sizes, and sets all three `_color`s to the colour shown (the old flat colour).
Materials not listed stay as they are.

| area | material id (users) | base | colour |
|---|---|---|---|
| 3-1 | Mat_sand (LakeBed) | lake_bed | (0.32, 0.36, 0.3) |
| 3-1 | Mat_siding (GroundFloor, UpperFloor) | house_siding | (0.55, 0.62, 0.66) |
| 3-1 | Mat_wallpaper (Inside, StairShaft, DoorOpening, KitchenHatch) | wallpaper_room | (0.62, 0.48, 0.42) |
| 3-1 | Mat_floor (Floorboards, Steps) | wood_floor | (0.4, 0.27, 0.17) |
| 3-1 | Mat_roof (Mesh_roof: RoofFront, RoofBack) | roof_tiles | (0.18, 0.2, 0.26) |
| 3-1 | Mat_brick (Fireplace, Chimney) | brick | (0.48, 0.26, 0.2) |
| 3-1 | Mat_mantle (Mantle) | wood_floor | (0.33, 0.2, 0.12) |
| 3-2 | Mat_wall (Block, Hallway, door openings) | wallpaper_room | (0.55, 0.47, 0.42) |
| 3-2 | Mat_mara_wall (MaraRoom) | plaster_room | (0.5, 0.55, 0.68) |
| 3-2 | Mat_kitchen_wall (KitchenRoom) | plaster_room | (0.7, 0.68, 0.55) |
| 3-2 | Mat_tiles (kitchen Floor) | school, with `floor_size` 1.5 | (0.75, 0.75, 0.72) |
| 3-2 | Mat_porch_wall (PorchRoom) | house_siding | (0.12, 0.16, 0.28) |
| 3-2 | Mat_porch_floor (Boards) | wood_floor | (0.36, 0.3, 0.24) |
| 3-3 | Mat_wall (Block, Inside, Hatch, ceilings) | plaster_room | (0.42, 0.38, 0.36) |
| 3-3 | Mat_step (the 13 steps) | wood_floor | (0.36, 0.24, 0.15) |
| 3-boss | Mat_boards (Boards) | wood_floor | (0.42, 0.32, 0.22) |
| 3-boss | Mat_beam (RoofWest, RoofEast, rafters) | wood_floor | (0.32, 0.22, 0.14) |
| 3-boss | Mat_wall (Block, Inside, ExitOpening) | wood_floor | (0.45, 0.38, 0.32) |

Unchanged on purpose:
- `Mat_wood` in 3-1: it's shared with the drifting chairs.
- `Mat_hearth`: the dark firebox.
- `Mat_runner`: the carpet.
- The furniture, decor, windows, lamps, cloth, water and vortex materials.

- [ ] **Step 1: Extend `surfaces_test`:**
  - `TEXTURED_AREAS` gets `"3-1"`, `"3-2"`, `"3-3"`, `"3-boss"`.
  - `check_level_surfaces` also expects each textured area to use at least one surface material.
  
  Run it. Expected: FAIL, "3-1 uses surface materials" and the same for 3-2, 3-3 and 3-boss.
- [ ] **Step 2: Edit the four `.tscn` files** per the table:
  - Write a small script that copies a base `.tres`'s `shader_parameter` lines into a local
    sub_resource, as in Chapter 2.
  - Replace only the sub_resource's property lines, and keep the `;` comment blocks after it.
  - Add the surface shader and texture ext_resources (ids `surface_shader`, `tex_<id>_<suffix>`).
- [ ] **Step 3: Run `surfaces_test`, `load_all`, `phase4a_test`, `phase4b_test`.** Expected: clean.

### Task 4: Brightness check, decoration lights, before/after sheet

**Files:**
- Create (only if needed): `scenes/props/wall_sconce.tscn` (a warm house lamp: an emissive
  shade like 3-1's `Mat_lamp`, plus an `OmniLight3D` with `shadow_enabled = false`, range about
  5 m, colour (1.0, 0.82, 0.55)), in the group `deco_light`
- Modify (only if needed): the flagged Ch. 3 `.tscn` files, `tests/surfaces_test.gd`

- [ ] **Step 1: Render "after"** into `<workspace>/after` and run
  `tools/brightness.gd -- <workspace>/before <workspace>/after`. Expected: the output has no
  `SHADER ERROR`, and a table with every shot.
- [ ] **Step 2: Check by eye:**
  - `3-1_house_outside`: the roof tiles run up the slope.
  - `3-1_fireplace`: the bricks are sized like real bricks.
  - The 3-2 rooms keep their blue, yellow and night colours.
- [ ] **Step 3: For each flagged shot that is meant to be lit** (Global Constraints list the
  exceptions): place `wall_sconce.tscn` lamps on walls near the dark spot until the shot
  reaches 85 % or more. Then add `check_deco_lights()`: no node in the group `deco_light` in a
  textured area has a `LightZone` descendant or is in `dawnbreak_target`. Run `surfaces_test`.
- [ ] **Step 4: Make the before/after sheet** (every Ch. 3 shot; before left, after right) and
  send it to the user.

### Task 5: Docs, full test run, commit

**Files:**
- Modify: `CLAUDE.md`
  - status: Ch. 3 built, waiting for approval;
  - photo-real conventions: the five new shared materials, the "no moving surfaces" rule;
  - the Test line: `check_static_surfaces`.
- Modify: `assets/NEEDED.md` ("Floor/wall textures" line: Chapters 1-3 done)
- Modify: `docs/superpowers/specs/2026-11-29-photoreal-surfaces-design.md` (status: Ch. 3
  built; note: wallpaper became `decrepit_wallpaper`, and the attic reuses `wood_planks` instead
  of a separate dark wood)

- [ ] **Step 1: Run every test one at a time:**
  - `load_all`
  - `phase2a_test` … `phase5b_test`
  - `freefly_test`, if it is committed by then
  - `surfaces_test`
  
  Expected: each ends with no failures.
- [ ] **Step 2: Show the user the sheet and wait for their OK.**
- [ ] **Step 3: Commit only this part's files:**
  1. Stage `CLAUDE.md` as Global Constraints say.
  2. Stage the rest: `git add assets/textures/sand_03 assets/textures/brown_planks_05 assets/textures/castle_brick_02_red assets/textures/decrepit_wallpaper scenes/props/materials/surfaces scenes/chapters/ch3 tests/surfaces_test.gd tests/screenshots_shots.gd assets/ASSETS.md assets/NEEDED.md docs/superpowers` (plus `wall_sconce.*` if made).
  3. Check `git diff --cached --stat`.
  4. Run `git commit -m "Photo-real surfaces for Chapter 3: lake bed, house siding, wallpaper, brick, floorboards"`.
