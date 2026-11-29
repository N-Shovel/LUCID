# Photo-real Surfaces, Part 2 (Chapter 2: the school) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Give Chapter 2's walls, floors, ceilings, stairwell and lecture hall (areas 2-1, 2-2, 2-3, 2-boss and the code-built hallway slices) CC0 photo textures through `surface.gdshader`. Also fix round walls, which smear today (the 1-boss parapet).

**Architecture:** `surface.gdshader` gets two optional modes. **Checker** draws the school's light/dark squares on the floor slot, lined up with the photo's grout. **Round walls** wraps the wall texture around a vertical axis with a whole number of repeats, so cylinders show no smear and no seam. Two new shared materials (`school.tres`, `school_checker.tres`) hold the school texture sets. The levels use local copies in their old colours. `hallway_module.gd` builds its materials from the same files.

**Tech Stack:** Godot 4.7.2, GDScript, Blender 5.2 via the Blender MCP (Poly Haven import only).

**Spec:** `docs/superpowers/specs/2026-11-29-photoreal-surfaces-design.md` (Chapter 1's plan: `2026-11-29-photoreal-surfaces-ch1.md`; CLAUDE.md "Code conventions (photo-real surfaces)").

## Global Constraints

- Textures: CC0 from Poly Haven through the user's Blender (`import_asset`, then save each image's
  `packed_file.data`), as `assets/textures/<id>/<id>_diff.jpg`, `_nor_gl.jpg`, `_rough.jpg`, 1k.
  Their `.import` files: `compress/mode=2`, `mipmaps/generate=true`, `detect_3d/compress_to=0`,
  and `compress/normal_map=1` for normals. Never Tripo or any generator.
- New sets: `concrete_wall_004` (painted concrete wall, 2 m, Charlotte Baglioni, Dario Barresi)
  and `floor_tiles_08` (beige square ceramic tiles, 1.5 m with 5 tiles per repeat, Rob Tuytel).
  Ceilings use the existing `painted_plaster_wall` (Poly Haven has no ceiling-tile set).
- Colour rule: each slot's `_color` = the surface's old flat colour, `_mean` = measured with
  `tools/texture_means.gd` (`surfaces_test` checks it to 0.03).
- **Loop rule:** every texture repeat used by `hallway_module.gd` (each slot's `_size` and
  `checker_size`) must divide `area_2_1.gd`'s `LOOP_LENGTH` (48 m) exactly. Otherwise the floor
  and walls visibly jump when the loop moves Ren back 48 m.
- No geometry, collision, navigation or gameplay changes. Environment (fog, ambient) untouched.
  Doors, desks, lockers, chalkboards, grade steps, lights, water and the pit stay as they are.
- Decoration lights (only if Task 5 needs them) never carry a `LightZone` and are never in
  `dawnbreak_target`. None in 2-boss (fight arena), the 2-3 pit, the 2-1 loop ends or a
  distorted/dark hallway slice. If a hallway slice itself is flagged too dark, ask the user (its
  light is part of the Loop's flicker gameplay).
- Tests run one at a time (`load_all`, `phase2a` to `phase5b`, `surfaces_test`); each must end
  clean. Commit only this part's files; no AI attribution. Never add `references/`,
  `phase3b.patch` or `blender-overlays-closeup.png`.

## Review Focus

1. The loop's wrap-around shows a jump in the floor or wall pattern: `check_hallway_module`
   asserts the loop rule (Task 3).
2. Checker squares and the photo's grout don't line up, leaving a sliver of the other colour at
   each square's edge: the `2-1_floor_close` shot is checked by eye and `checker_offset` adjusted
   (Task 1, Task 5).
3. Round walls smear or show a seam (1-boss parapet and tower base, lecture hall tiers and
   benches): `check_round_walls` (Task 2) and the `1-boss_parapet_close` and `2-boss_tiers_close`
   shots (Task 5).
4. Area 4-1's Floor of Loops reuses `hallway_module` and changes look in this part: the
   `4-1_loops_hallway` shot is in the brightness check and `phase5a_test` runs (Task 5, Task 6).
5. Puzzle readability (grade letters, lens text, Echoes against the walls): brightness check plus
   `phase3a_test` and `phase3b_test` (Task 5, Task 6).

---

### Task 1: Shader modes, school texture sets, shared materials

**Files:**
- Modify: `tests/screenshots_shots.gd`, `scenes/props/materials/surface.gdshader`,
  `tests/surfaces_test.gd`, `assets/ASSETS.md`
- Create: `assets/textures/concrete_wall_004/`, `assets/textures/floor_tiles_08/`
- Create: `scenes/props/materials/surfaces/school.tres`, `school_checker.tres`

**Interfaces:**
- Produces: 5 new shader uniforms (23 in all), all defaulting to "off", so the Chapter 1
  materials look the same as before:
  - `checker_size` (float, metres per square, 0 = off)
  - `checker_offset` (vec2, metres in world x, z)
  - `checker_dark` (vec4 source_color, the dark squares' colour; light squares use `floor_color`)
  - `wall_round` (bool)
  - `round_center` (vec2, world x, z of the vertical axis)
- Produces: `school.tres`: floor `floor_tiles_08` 2.4 m, wall `concrete_wall_004` 2.0 m, ceil
  `painted_plaster_wall` 2.0 m, `_color` = `_mean`, `checker_size` 0. `school_checker.tres`:
  the same plus `checker_size` 0.48, `checker_offset` (0.019, 0.007),
  `checker_dark` (0.16, 0.16, 0.18).

- [ ] **Step 1: Add the shots** to `SHOTS` in `tests/screenshots_shots.gd`:
  `["2-1", "2-1_floor_close", Vector3(0, 0, 2), Vector3(0.3, 0, 0.8)]`,
  `["2-boss", "2-boss_hall_from_doors", Vector3(0, 0, 12.5), Vector3(0, 2.5, -12)]`,
  `["2-boss", "2-boss_tiers_close", Vector3(-9, 0, 4), Vector3(-14.5, 1.2, 6)]`,
  `["1-boss", "1-boss_parapet_close", Vector3(0, 0, 10), Vector3(5, 0.5, 12.8)]`,
  `["4-1", "4-1_loops_hallway", Vector3(200, 0, -2), Vector3(200, 1.5, -30)]`.
- [ ] **Step 2: Render "before"** (windowed) into the plan workspace, before any other change:
  `Godot_v4.7.2-stable_win64_console.exe --path . -s res://tests/screenshots.gd -- <workspace>/before`.
  Expected: one PNG per shot. If a new shot doesn't frame what it names, fix its points first.
- [ ] **Step 3: Extend `surfaces_test`:** `check_shader_compiles` expects 23 uniforms;
  `_check_material` also checks: when `checker_size` > 0, `checker_dark` is a Color and
  `floor_size / checker_size` is a whole number (to 0.001); when `wall_round` is true,
  `round_center` is a Vector2. Run it. Expected: FAIL (18 uniforms, no school materials yet).
- [ ] **Step 4: Import the two sets** (1k) and fix their `.import` files per Global Constraints,
  then `--headless --path . --import`. Measure the means with `tools/texture_means.gd`.
- [ ] **Step 5: Add the uniforms to `surface.gdshader`** with header comments. Checker, in the
  floor branch:
  ```glsl
  vec4 target = floor_color;
  if (checker_size > 0.0) {
  	vec2 cell = floor((world_pos.xz - checker_offset) / checker_size);
  	if (mod(cell.x + cell.y, 2.0) > 0.5) { target = checker_dark; }
  }
  albedo = texture(floor_albedo, uv).rgb * shift(target, floor_mean);
  ```
  Round walls replace the wall slot's uv and frame. Compute this before the floor/wall/ceil
  branches, because derivatives are unreliable inside branches. The atan jump is
  hidden by a whole number of repeats. Its 1-pixel mip line is hidden by taking each
  derivative from whichever of two angle versions has no jump there (Tarini's trick):
  ```glsl
  vec2 d = world_pos.xz - round_center;
  float repeats = max(1.0, round(TAU * length(d) / wall_size));   // whole repeats: no seam
  float a1 = atan(-d.x, -d.y) / TAU;   // jumps at +Z
  float a2 = fract(a1);                // jumps at -Z
  vec2 round_uv = vec2(a1 * repeats, -world_pos.y / wall_size);
  float dx = abs(dFdx(a1)) <= abs(dFdx(a2)) ? dFdx(a1) : dFdx(a2);
  float dy = abs(dFdy(a1)) <= abs(dFdy(a2)) ? dFdy(a1) : dFdy(a2);
  vec2 round_gx = vec2(dx * repeats, dFdx(round_uv.y));
  vec2 round_gy = vec2(dy * repeats, dFdy(round_uv.y));
  // frame: t = normalize(vec3(d.y, 0.0, -d.x)) (the way the angle grows), b = (0, 1, 0)
  ```
  In the wall branch, when `wall_round` is on, sample the three wall maps with
  `textureGrad(map, round_uv, round_gx, round_gy)` and use the round `t`, `b` for
  `TANGENT`/`BINORMAL`.
- [ ] **Step 6: Write `school.tres` and `school_checker.tres`**; add the two `ASSETS.md` rows
  (format of the existing `textures/<id>/*` rows: description, maps, 1k, use "school walls" /
  "school floors", author, `https://polyhaven.com/a/<id>`, CC0).
- [ ] **Step 7: Run `surfaces_test` and `load_all`.** Expected: both `0 failures`.

### Task 2: Round walls (fixes the 1-boss parapet)

**Files:**
- Modify: `tests/surfaces_test.gd`, `scenes/chapters/ch1/area_1_boss.tscn`

**Interfaces:**
- Consumes: `wall_round`, `round_center` (Task 1).
- Produces: `func check_round_walls(areas: Array) -> void` in `surfaces_test`.

- [ ] **Step 1: Write `check_round_walls(TEXTURED_AREAS)`**, called from `_run`. For every
  `CSGCylinder3D` with `radius >= 1.0` and a surface material, it expects:
  - `wall_round == true`;
  - `round_center` within 0.01 of the cylinder's x, z position in the level. Get that
    position by multiplying the `transform`s up to the level root: the level isn't in the tree,
    so `global_position` can't be used.
  
  Run it. Expected: FAIL on 1-boss `Floor`, `Parapet`, `Parapet/Hole`, `TownBelow/TowerBase`.
- [ ] **Step 2: Edit `area_1_boss.tscn`:**
  - Add `Mat_stone_round`: a copy of `Mat_stone` with `wall_round = true` and
    `round_center = Vector2(0, 0)`. `Parapet`, `Hole` and `TowerBase` use it.
  - `LookoutGap` keeps `Mat_stone`: its cut faces are flat.
  - Set `wall_round` and `round_center` on `Mat_floor` (its only user is the `Floor` cylinder).
- [ ] **Step 3: Run `surfaces_test`.** Expected: `0 failures`.

### Task 3: Hallway module

**Files:**
- Modify: `scenes/props/hallway_module.gd`, `tests/surfaces_test.gd`

**Interfaces:**
- Consumes: `school.tres`, `school_checker.tres`.
- Produces: in `hallway_module.gd`, `const SCHOOL := preload("res://scenes/props/materials/surfaces/school.tres")`,
  `const SCHOOL_CHECKER := preload("res://scenes/props/materials/surfaces/school_checker.tres")`,
  `const FLOOR_LIGHT := Color(0.82, 0.8, 0.74)`,
  `const FLOOR_DARK := Color(0.16, 0.16, 0.18)` (the old checker shader's defaults) and
  `func _surface(base: ShaderMaterial, color: Color) -> ShaderMaterial` (like `town_house.gd`'s:
  a duplicate with all three `_color`s set).

- [ ] **Step 1: Write `check_hallway_module()`.** Instantiate `hallway_module.tscn` with
  `board_over_door = true`, add it to `root`, then expect:
  - The floor box: a surface material with `checker_size` > 0, `floor_color` ≈ `FLOOR_LIGHT`
    and `checker_dark` ≈ `FLOOR_DARK`.
  - The walls, including the board-over-door patch: a surface material with
    `wall_color` ≈ `WALL_COLOR`.
  - The ceiling box: a surface material with `ceil_color` ≈ `CEILING_COLOR`.
  - The light panel: still a `StandardMaterial3D` with emission (the flicker drives it).
  - The loop rule: `LOOP_LENGTH` from
    `load("res://scenes/chapters/ch2/area_2_1.gd").get_script_constant_map()` divided by every
    slot's `_size` and by `checker_size` is a whole number (to 0.001).
  
  Run it. Expected: FAIL.
- [ ] **Step 2: Implement:**
  - Walls and the patch use `_surface(SCHOOL, WALL_COLOR)`.
  - The ceiling uses `_surface(SCHOOL, CEILING_COLOR)`.
  - The floor uses `_surface(SCHOOL_CHECKER, FLOOR_LIGHT)` with `checker_dark = FLOOR_DARK`.
  - Remove `CHECKER_SHADER`. Lockers, the board, the papers and the panel stay as they are.
  - Change the header's "PLACEHOLDER look" line to say the surfaces are photo-real.
- [ ] **Step 3: Run `surfaces_test`, `load_all`, `phase3a_test`.** Expected: clean.

### Task 4: Chapter 2 level surfaces

**Files:**
- Modify: `scenes/chapters/ch2/area_2_1.tscn`, `area_2_2.tscn`, `area_2_3.tscn`,
  `area_2_boss.tscn`, `tests/surfaces_test.gd`
- Delete: `scenes/props/materials/checker.gdshader` (+ `.uid`) once nothing uses it

Each row becomes a local `ShaderMaterial` sub_resource. It keeps the same id, uses the base
file's textures and sizes, and gets the colours shown. "all" = the floor, wall and ceil
`_color`. Materials not listed stay as they are.

| area | material id | base | colours |
|---|---|---|---|
| 2-1 | Mat_wall (NewSection walls) | school | all (0.62, 0.66, 0.56) |
| 2-2 | Mat_floor | school_checker | all (0.78, 0.76, 0.7), dark (0.3, 0.32, 0.3) |
| 2-2 | Mat_wall | school | all (0.7, 0.68, 0.58) |
| 2-2 | Mat_ceiling | school | all (0.8, 0.8, 0.76) |
| 2-3 | Mat_floor | school_checker | all (0.78, 0.76, 0.7), dark (0.16, 0.16, 0.18) |
| 2-3 | Mat_wall (walls and Ceiling) | school | all (0.55, 0.6, 0.55) |
| 2-3 | Mat_landing | school | all (0.5, 0.48, 0.44) |
| 2-boss | Mat_floor (pit, cylinder) | school_checker, round | all (0.78, 0.76, 0.7), dark (0.16, 0.16, 0.18) |
| 2-boss | Mat_tier (tiers + Hollows) | wood_floor, round | all (0.32, 0.27, 0.24) |
| 2-boss | Mat_bench (rows) | wood_floor, round | all (0.55, 0.42, 0.3) |
| 2-boss | Mat_bench_flat (new: the `Gap` cut-outs) | wood_floor | all (0.55, 0.42, 0.3) |
| 2-boss | Mat_wall (EntryCut, DoorWall) | school | all (0.5, 0.55, 0.5) |

"round" = `wall_round = true`, `round_center = Vector2(0, 0)`.

- [ ] **Step 1: Extend `surfaces_test`:**
  - `TEXTURED_AREAS` gets `"2-1"`, `"2-2"`, `"2-3"`, `"2-boss"`.
  - `OLD_SHADERS` gets `"checker.gdshader"`.
  
  Run it. Expected: FAIL:
  - old shaders in 2-2, 2-3 and 2-boss;
  - "(no material)" on the 2-boss bench `Hollow`/`Gap` cut-outs;
  - `check_round_walls` failures in 2-boss.
- [ ] **Step 2: Edit the four `.tscn` files** per the table:
  - Bench `HollowN` cut-outs get `Mat_bench`, `GapN` get `Mat_bench_flat`.
  - Remove the `checker.gdshader` ext_resources.
  - Add the surface shader and texture ext_resources (ids `tex_<id>_<suffix>` as in Ch. 1).
- [ ] **Step 3: Delete `checker.gdshader`.** First check nothing references it with
  `git grep -n checker.gdshader -- scenes tests`. Expected: no hits outside docs.
- [ ] **Step 4: Run `surfaces_test`, `load_all`, `phase3a_test`, `phase3b_test`.** Expected: clean.

### Task 5: Brightness check, decoration lights, before/after sheet

**Files:**
- Create (only if needed): `scenes/props/ceiling_light.tscn` (a fluorescent panel: emissive box
  like 2-2's `Mat_panel` plus an `OmniLight3D`: `shadow_enabled = false`, range about 6 m, colour
  (0.9, 0.96, 1.0)), group `deco_light`
- Modify (only if needed): the flagged Ch. 2 `.tscn` files, `tests/surfaces_test.gd`

- [ ] **Step 1: Render "after"** into `<workspace>/after` (same command as Task 1 Step 2) and
  run `tools/brightness.gd -- <workspace>/before <workspace>/after`. Expected: the output has no
  `SHADER ERROR`, and a table with every shot.
- [ ] **Step 2: Check the close-ups by eye:**
  - `2-1_floor_close`: each colour square ends on a grout line. If a sliver shows, adjust
    `checker_offset` in `school_checker.tres` and the level copies, then re-render.
  - `1-boss_parapet_close` and `2-boss_tiers_close`: the texture runs around the wall, with no
    stripes and no seam.
- [ ] **Step 3: For each flagged shot that is meant to be lit** (Global Constraints list what
  stays dark): place `ceiling_light.tscn` panels on the ceiling near the dark spot until the
  shot reaches 85 % or more. Then add `check_deco_lights()`: no node in the group `deco_light`
  in a textured area has a `LightZone` descendant or is in `dawnbreak_target`. Run `surfaces_test`.
- [ ] **Step 4: Make the before/after sheet** (every Ch. 2, 1-boss and 4-1 shot; before left,
  after right) and send it to the user.

### Task 6: Docs, full test run, commit

**Files:**
- Modify: `CLAUDE.md`:
  - photo-real conventions: the checker and round-wall modes, the loop rule, `school*.tres`;
  - status: Ch. 2 built, waiting for approval.
- Modify: `assets/NEEDED.md`:
  - the line "Floor/wall textures" now covers Ch. 2;
  - the "Checkered floor tile texture" line: now `school_checker.tres`;
  - a new line "Drop-ceiling tile texture, CC0 (now plaster)".
- Modify: `docs/superpowers/specs/2026-11-29-photoreal-surfaces-design.md`:
  - status: Ch. 2 built;
  - a note: ceiling tiles became plaster, round walls were added.

- [ ] **Step 1: Run every test one at a time:** `load_all`, `phase2a_test` … `phase5b_test`,
  `surfaces_test`. Expected: each ends with no failures.
- [ ] **Step 2: Show the user the sheet and wait for their OK.**
- [ ] **Step 3: Commit only this part's files:**
  `git add scenes/props/materials/surface.gdshader scenes/props/materials/surfaces assets/textures scenes/props/materials/checker.gdshader scenes/props/materials/checker.gdshader.uid scenes/props/hallway_module.gd scenes/chapters/ch1/area_1_boss.tscn scenes/chapters/ch2 tests/surfaces_test.gd tests/screenshots_shots.gd assets/ASSETS.md assets/NEEDED.md CLAUDE.md docs/superpowers`
  (plus `ceiling_light.*` if made), then
  `git commit -m "Photo-real surfaces for Chapter 2: school textures, checker floors, round walls"`.
